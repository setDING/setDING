#!/usr/bin/env bash
# Sets up setding-watch on the owner's Proxmox host or in a container there
# (#2037, #2038;
# docs/operations/server.md, Off-site copy and Monitoring). Runs as root on that host,
# with the other files of this folder next to it; safe to run again. Started by
# `make server-watch-setup`.
#
#   setup.sh <ssh-target-of-the-server> <public-gpg-key.asc> <mail-address>
set -euo pipefail

source_host="${1:?usage: setup.sh <ssh-target-of-the-server> <public-gpg-key.asc> <mail-address>}"
key="${2:?usage: setup.sh <ssh-target-of-the-server> <public-gpg-key.asc> <mail-address>}"
mail_to="${3:?usage: setup.sh <ssh-target-of-the-server> <public-gpg-key.asc> <mail-address>}"
here="$(cd "$(dirname "$0")" && pwd)"
etc=/etc/setding-watch
home=/var/lib/setding-watch

[ "$(id -u)" -eq 0 ] || { echo "setup.sh: must run as root" >&2; exit 1; }
[ -s "$key" ] || { echo "setup.sh: no public key in $key" >&2; exit 1; }

export DEBIAN_FRONTEND=noninteractive
apt-get -o DPkg::Lock::Timeout=300 install -y -q ca-certificates curl gnupg openssh-client sqlite3 unzip >/dev/null
[ -x /usr/sbin/sendmail ] ||
  echo "warning: no /usr/sbin/sendmail here; the mails need one (Proxmox has postfix)" >&2

id setding-watch >/dev/null 2>&1 ||
  useradd --system --home-dir "$home" --shell /usr/sbin/nologin setding-watch
install -d -m 700 -o setding-watch -g setding-watch "$home" "$home/backups"
install -d -m 750 -o root -g setding-watch "$etc"
install -m 755 "$here/setding-watch.sh" /usr/local/bin/setding-watch
install -m 644 "$key" "$etc/recipient.asc"
if [ ! -f "$etc/config" ]; then
  printf 'SOURCE=%q\nBACKUP_DIR=%s/backups\nKEEP_DAYS=14\nMAIL_TO=%q\n' "$source_host" "$home" "$mail_to" >"$etc/config"
fi
if [ ! -f "$etc/id_ed25519" ]; then
  ssh-keygen -q -t ed25519 -N '' -C setding-watch -f "$etc/id_ed25519"
fi
chown setding-watch:setding-watch "$etc/id_ed25519"
chmod 400 "$etc/id_ed25519"

for unit in "$here"/*.service "$here"/*.timer; do
  install -m 644 "$unit" "/etc/systemd/system/$(basename "$unit")"
done
systemctl daemon-reload
for timer in "$here"/*.timer; do
  systemctl enable --now "$(basename "$timer")"
done

cat <<EOF

Installed. Now add this line to ~/.ssh/authorized_keys on $source_host
(the key can run setding-remote and nothing else):

command="sudo -n /usr/local/bin/setding-remote \"\$SSH_ORIGINAL_COMMAND\"",restrict $(cat "$etc/id_ed25519.pub")

Then try it here:

systemctl start setding-watch-fetch.service; journalctl -u setding-watch-fetch -n 20
runuser -u setding-watch -- setding-watch test
EOF
