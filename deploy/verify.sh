#!/bin/bash
set -euo pipefail
site=cherugonditech.site
check() {
  curl -fsS --retry 4 --retry-connrefused --max-time 15 "https://$1" | grep -F "$2" >/dev/null
  echo "Verified $1"
}
check "$site/" 'Open SkillSprout'
check "app.$site/" 'flutter_bootstrap.js'
check "api.$site/healthz" '"ready"'
for page in privacy terms delete-account; do
 check "$site/$page" 'Cherugondi Technologies Private Limited'
 check "$site/$page.html" 'teamintuition77@gmail.com'
done
for route in session course report delete-account; do
 [[ $(curl -sS --max-time 12 -o /dev/null -w '%{http_code}' -H 'Content-Type: application/json' -d '{}' "https://api.$site/api/$route") == 401 ]]
done
echo 'Protected routes rejected unauthenticated requests'
