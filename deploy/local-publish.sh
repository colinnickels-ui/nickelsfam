#!/usr/bin/env bash
# Run ON THE VPS (root), from the git clone at /var/www/nickelsfam.
# Publishes the current working tree to nginx WITHOUT pulling from GitHub.
# Used by the auto-commit watcher when editing directly via VS Code Remote-SSH.
set -euo pipefail

REPO="/var/www/nickelsfam"
WEB_ROOT="/var/www/nickelsfam-web"

STAGE="$(mktemp -d)"
rsync -a \
  --exclude='.git' --exclude='CNAME' --exclude='.nojekyll' \
  --exclude='deploy' --exclude='README.md' --exclude='.vscode' \
  "$REPO/" "$STAGE/"
rm -rf "$WEB_ROOT"
mv "$STAGE" "$WEB_ROOT"
chown -R www-data:www-data "$WEB_ROOT"
chmod -R a+rX "$WEB_ROOT"

nginx -t
systemctl reload nginx

status="$(curl -s -o /dev/null -w '%{http_code}' https://nickelsfam.com/)"
echo "local-publish: https://nickelsfam.com/ -> $status"
[ "$status" = "200" ]
