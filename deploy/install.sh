#!/bin/bash
set -euo pipefail
# Run on the dedicated SkillSprout EC2 host after verifying the release checksum.
[[ $EUID == 0 ]] || { echo 'Run with sudo bash'; exit 1; }
cd "$(dirname "$0")/.."
source /etc/os-release
[[ $ID == amzn && $VERSION_ID == 2023 ]] || { echo "Expected Amazon Linux 2023, found $PRETTY_NAME"; exit 1; }
base=/opt/skillsprout
if [[ ! -e "$base/current" ]] && ss -ltnH '( sport = :80 or sport = :443 )' | grep .; then
 echo 'Web ports are already occupied. No changes made.'; exit 1
fi
[[ -f build/web/main.dart.js && -s deploy/site/learn.png && -s deploy/google-client-id ]]
install -d -m 700 "$base" "$base/releases"
install -d "$base/certs" "$base/acme"
if ! command -v docker >/dev/null; then dnf install -y docker; fi
systemctl enable --now docker
if ! docker compose version >/dev/null 2>&1; then
  (
   temp=$(mktemp -d)
   cd "$temp"
   bin=docker-compose-linux-$(uname -m)
   for name in "$bin" "$bin.sha256"; do
    curl -fLsS --retry 3 "https://github.com/docker/compose/releases/download/v2.39.4/$name" -o "$name"
   done
   echo "$(awk 'NR==1 {print $1}' "$bin.sha256")  $bin" | sha256sum -c -
   install -D -m755 "$bin" /usr/local/lib/docker/cli-plugins/docker-compose
  )
fi
docker compose version
if [[ ! -s "$base/settings" ]]; then
  read -rs -p 'Enter Indus API key (hidden): ' secret </dev/tty
  echo
  [[ -n "$secret" && "$secret" != *"'"* && "$secret" != *" "* ]] || exit 1
  (umask 077; printf "DB_PASSWORD=%s\nSARVAM_API_KEY='%s'\nGOOGLE_WEB_CLIENT_ID=%s\n" "$(openssl rand -hex 32)" "$secret" "$(cat deploy/google-client-id)" > "$base/settings.tmp")
  unset secret
  mv "$base/settings.tmp" "$base/settings"
fi
release=$(mktemp -d "$base/releases/build.XXXXXXXX")
cp -R api deploy build "$release/"
ln -s "$base/settings" "$release/deploy/.env"
cd "$release/deploy"
docker compose config -q
docker compose build api
docker compose pull db nginx
if [[ ! -s "$base/certs/live/skillsprout/fullchain.pem" ]]; then
 echo 'HTTPS requires the Let’s Encrypt subscriber agreement at https://letsencrypt.org/repository/'
 read -rp 'Accept for this deployment? [yes/no] ' consent </dev/tty
 [[ "$consent" == yes ]] || exit 1
 docker run --rm -p 80:80 -v "$base/certs:/etc/letsencrypt" certbot/certbot certonly --standalone --non-interactive --agree-tos --email teamintuition77@gmail.com --cert-name skillsprout -d cherugonditech.site -d app.cherugonditech.site -d api.cherugonditech.site
fi
docker compose up -d --wait --wait-timeout 150
docker compose exec -T nginx nginx -t
ln -sfnT "$release" "$base/current"
cat >/etc/systemd/system/skillsprout-renew.service <<'UNIT'
[Unit]
Description=Renew SkillSprout TLS certificates
After=docker.service
[Service]
Type=oneshot
ExecStart=/bin/bash /opt/skillsprout/current/deploy/renew.sh
UNIT
cat >/etc/systemd/system/skillsprout-renew.timer <<'UNIT'
[Unit]
Description=Check SkillSprout certificate expiry daily
[Timer]
OnCalendar=daily
RandomizedDelaySec=2h
Persistent=true
[Install]
WantedBy=timers.target
UNIT
systemctl daemon-reload
systemctl enable --now skillsprout-renew.timer
bash verify.sh
echo 'SkillSprout services installed. Test Google login and a live lesson next.'
