#!/usr/bin/env bash
# Run on a Mac (or any machine with git + ssh) from the repo root.
# One command: push to GitHub, then re-run deploy.sh on the VPS, then verify.
# Does NOT commit — commit first in VS Code (Source Control panel).
# Usage:  ./deploy/publish.sh
# Env overrides: VPS_HOST (default root@107.174.34.152), BRANCH (default main)
set -euo pipefail

VPS_HOST="${VPS_HOST:-root@107.174.34.152}"
BRANCH="${BRANCH:-main}"

cd "$(dirname "$0")/.."

if [ -n "$(git status --porcelain)" ]; then
  echo "Uncommitted changes — commit them first in VS Code (Source Control > Commit), then re-run this." >&2
  git status --short
  exit 1
fi

echo "Pushing $BRANCH to GitHub..."
git push origin "$BRANCH"

echo "Deploying on $VPS_HOST..."
# Run deploy.sh from the VPS's own git clone (not raw.githubusercontent.com,
# which can serve a stale cached copy right after a push). deploy.sh pulls
# itself, so this is still idempotent.
ssh "$VPS_HOST" 'if [ -d /var/www/nickelsfam/.git ]; then bash /var/www/nickelsfam/deploy/deploy.sh; else curl -fsSL https://raw.githubusercontent.com/colinnickels-ui/nickelsfam/main/deploy/deploy.sh | bash; fi'

echo "Verifying https://nickelsfam.com/ ..."
status="$(curl -s -o /dev/null -w '%{http_code}' https://nickelsfam.com/)"
if [ "$status" != "200" ]; then
  echo "Expected 200, got $status" >&2
  exit 1
fi
echo "Live: https://nickelsfam.com/ returned 200."
