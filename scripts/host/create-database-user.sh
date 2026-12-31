#!/bin/bash
# Creates the MySQL user the site logs in as, with rights on the site's own databases only.
# Run it once, on your own computer. See docs/production-host.md.
#
# The new password goes straight into a gitignored key file and to MySQL; it is never shown.
# Running it again keeps the same password. Everyone who deploys needs a copy of the key file.
set -euo pipefail
cd "$(dirname "$0")/../.."

HOST=${DEPLOY_HOST:-deploy@bdlm-eusa-ed-ac-uk}
DB_USER=black_lightning
KEY=config/credentials/mysql_app.key

# Runs the SQL on stdin as root, whose password is read on the server, as the backup does.
as_root() {
  # shellcheck disable=SC2016 # expands on the server
  ssh "$HOST" 'MYSQL_PWD=$(sed -n "s/^password[[:space:]]*=[[:space:]]*//p" ~/.my.cnf | tr -d "\042\047\r\n"); export MYSQL_PWD
    docker exec -i -e MYSQL_PWD blacklightning-mysql mysql -N -uroot --protocol=TCP -h127.0.0.1'
}

git check-ignore -q "$KEY" || { echo "$KEY is not ignored by git, stopping." >&2; exit 1; }

if [ ! -s "$KEY" ]; then
  # A new password for an existing user would lock the live site out.
  existing=$(echo "SELECT COUNT(*) FROM mysql.user WHERE user = '$DB_USER';" | as_root)
  if [ "$existing" != 0 ]; then
    echo "$DB_USER exists already. Nothing was changed: copy $KEY from whoever deployed last." >&2
    exit 1
  fi
  (umask 077; openssl rand -hex 32 | tr -d '\n' > "$KEY")
fi
password=$(cat "$KEY")

# The backslashes matter: a bare _ in a GRANT is a wildcard.
as_root <<SQL
CREATE USER IF NOT EXISTS '$DB_USER'@'%' IDENTIFIED BY '$password';
ALTER USER '$DB_USER'@'%' IDENTIFIED BY '$password';
GRANT ALL PRIVILEGES ON \`bedlam\\_blacklightning\\_production\`.* TO '$DB_USER'@'%';
GRANT ALL PRIVILEGES ON \`bedlam\\_blacklightning\\_production\\_queue\`.* TO '$DB_USER'@'%';
GRANT ALL PRIVILEGES ON \`bedlam\\_blacklightning\\_production\\_cache\`.* TO '$DB_USER'@'%';
SQL

# Log in as the new user: it must see the site's three databases and nothing else.
# shellcheck disable=SC2016
seen=$(printf '%s' "$password" | ssh "$HOST" 'read -r MYSQL_PWD || true; export MYSQL_PWD
  docker exec -e MYSQL_PWD blacklightning-mysql mysql -u'"$DB_USER"' --protocol=TCP -h127.0.0.1 -N \
    -e "SELECT COUNT(*) FROM information_schema.schemata WHERE schema_name NOT IN (\"information_schema\", \"performance_schema\")"')
[ "$seen" = 3 ] || { echo "The new user sees $seen databases instead of 3. Do not deploy." >&2; exit 1; }
echo "Done: $DB_USER can log in and sees only the site's three databases. The site itself uses it from the next deploy."
