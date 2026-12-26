#!/bin/bash
set -euo pipefail
cd /opt/skillsprout/current/deploy
docker run --rm -v /opt/skillsprout/certs:/etc/letsencrypt -v /opt/skillsprout/acme:/var/www/acme certbot/certbot renew --webroot -w /var/www/acme --quiet
docker compose exec -T nginx nginx -s reload
