#!/bin/bash
# Lets only Cloudflare open connections to ports 80 and 443. See docs/production-host.md.
#
#   sudo ./cloudflare-only.sh install   # put it in place, also after a reboot
#   sudo ./cloudflare-only.sh remove    # undo all of it
#   sudo ./cloudflare-only.sh status
#
# Docker's own rules pass its ports around firewalld and INPUT, so this sits in DOCKER-USER.
# IPv4 only: the host has no public IPv6 address.
set -euo pipefail

CHAIN=CLOUDFLARE-ONLY
TARGET=/usr/local/sbin/cloudflare-only
UNIT=/etc/systemd/system/cloudflare-only.service
SITE=https://bedlamtheatre.co.uk/up

# https://www.cloudflare.com/ips-v4
# shortcut: a fixed list. When Cloudflare adds a range, add it here and run install again.
RANGES="173.245.48.0/20 103.21.244.0/22 103.22.200.0/22 103.31.4.0/22 141.101.64.0/18
  108.162.192.0/18 190.93.240.0/20 188.114.96.0/20 197.234.240.0/22 198.41.128.0/17
  162.158.0.0/15 104.16.0.0/13 104.24.0.0/14 172.64.0.0/13 131.0.72.0/22"

ipt() { iptables -w 10 "$@"; }

stop() {
  local rule
  ipt -S DOCKER-USER 2>/dev/null | grep -- "-j $CHAIN\$" | while read -r rule; do
    # shellcheck disable=SC2086 # the rule is a list of arguments
    ipt -D ${rule#-A }
  done || true
  ipt -F "$CHAIN" 2>/dev/null || true
  ipt -X "$CHAIN" 2>/dev/null || true
}

start() {
  local interface range
  interface=${INTERFACE:-$(ip -4 route show default | awk '{ for (i = 1; i < NF; i++) if ($i == "dev") { print $(i + 1); exit } }')}
  [ -n "$interface" ] || { echo "No default network interface found." >&2; exit 1; }

  stop
  ipt -N "$CHAIN"
  for range in $RANGES; do ipt -A "$CHAIN" -s "$range" -j RETURN; done
  ipt -A "$CHAIN" -j DROP
  # Last, so that a failure above leaves the ports as they were.
  ipt -I DOCKER-USER -i "$interface" -p tcp -m multiport --dports 80,443 -m conntrack --ctstate NEW -j "$CHAIN"
}

install_unit() {
  install -m 0755 "$0" "$TARGET"
  cat > "$UNIT" <<UNIT_FILE
[Unit]
Description=Only Cloudflare may reach ports 80 and 443
After=docker.service network-online.target
Wants=network-online.target
PartOf=docker.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=$TARGET start
ExecStop=$TARGET stop

[Install]
WantedBy=docker.service
UNIT_FILE
  systemctl daemon-reload
  systemctl enable cloudflare-only
  systemctl restart cloudflare-only

  for _ in 1 2 3; do
    if ! curl -fsS -m 15 -o /dev/null "$SITE"; then
      echo "The site did not answer through Cloudflare, so everything is being put back." >&2
      remove
      exit 1
    fi
  done
  echo "Done: the site answers through Cloudflare, and only Cloudflare can reach the server."
}

remove() {
  systemctl disable --now cloudflare-only 2>/dev/null || true
  stop
  rm -f "$UNIT" "$TARGET"
  systemctl daemon-reload
  echo "Removed: ports 80 and 443 are open to everyone again."
}

[ "$(id -u)" = 0 ] || { echo "Run this with sudo." >&2; exit 1; }

case "${1:-}" in
  start) start ;;
  stop) stop ;;
  install) install_unit ;;
  remove) remove ;;
  status) ipt -L DOCKER-USER -n -v; ipt -L "$CHAIN" -n -v ;;
  *) sed -n '2,9s/^# \{0,1\}//p' "$0"; exit 2 ;;
esac
