#!/bin/bash
# Creates the MySQL user the site logs in as, with rights on the site's own databases only.
# Run it once, on your own computer, from the project folder. See docs/production-host.md.
#
# The new password goes straight into a gitignored key file and to MySQL; it is never shown.
# Running it again keeps the same password.
set -euo pipefail
cd "$(dirname "$0")/../.."

HOST=${DEPLOY_HOST:-deploy@bdlm-eusa-ed-ac-uk}
DB_USER=black_lightning
KEY=config/credentials/mysql_app.key

git check-ignore -q "$KEY" || { echo "$KEY is not ignored by git, stopping." >&2; exit 1; }
if [ ! -s "$KEY" ]; then
  (umask 077; openssl rand -hex 32 | tr -d '\n' > "$KEY")
fi
password=$(cat "$KEY")

# The backslashes matter: a bare _ in a GRANT is a wildcard.
sql() {
  echo "CREATE USER IF NOT EXISTS '$DB_USER'@'%' IDENTIFIED BY '$password';"
  echo "ALTER USER '$DB_USER'@'%' IDENTIFIED BY '$password';"
  for suffix in '' '\_queue' '\_cache'; do
    printf 'GRANT ALL PRIVILEGES ON `bedlam\\_blacklightning\\_production%s`.* TO '"'$DB_USER'@'%%'"';\n' "$suffix"
  done
}

# Root's password is read on the server, as the backup does.
# shellcheck disable=SC2016 # expands on the server
sql | ssh "$HOST" 'MYSQL_PWD=$(sed -n "s/^password[[:space:]]*=[[:space:]]*//p" ~/.my.cnf | tr -d "\042\047\r\n"); export MYSQL_PWD
  docker exec -i -e MYSQL_PWD blacklightning-mysql mysql -uroot --protocol=TCP -h127.0.0.1'

# Log in as the new user: it must see the site's three databases and nothing else.
# shellcheck disable=SC2016
seen=$(printf '%s' "$password" | ssh "$HOST" 'read -r MYSQL_PWD || true; export MYSQL_PWD
  docker exec -e MYSQL_PWD blacklightning-mysql mysql -u'"$DB_USER"' --protocol=TCP -h127.0.0.1 -N \
    -e "SELECT COUNT(*) FROM information_schema.schemata WHERE schema_name NOT IN (\"information_schema\", \"performance_schema\")"')
[ "$seen" = 3 ] || { echo "The new user sees $seen databases instead of 3. Tell Claude before going on." >&2; exit 1; }
echo "Done: $DB_USER can log in and sees only the site's three databases. The site itself still uses root until the next deploy."
