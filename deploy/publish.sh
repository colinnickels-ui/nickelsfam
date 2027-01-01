#!/usr/bin/env bash
# Run on a Mac (or any machine with git + ssh) from the repo root.
# One command: push to GitHub, then re-run deploy.sh on the VPS, then verify.
# Does NOT commit — commit first in VS Code (Source Control panel).
# Usage:  ./deploy/publish.sh
# Env overrides: VPS_HOST (default root@107.174.34.152), BRANCH (default main)
set -euo pipefail

VPS_HOST="${VPS_HOST:-root@107.174.34.152}"
BRANCH="${BRANCH:-main}"
DEPLOY_URL="https://raw.githubusercontent.com/colinnickels-ui/nickelsfam/main/deploy/deploy.sh"

cd "$(dirname "$0")/.."

if [ -n "$(git status --porcelain)" ]; then
  echo "Uncommitted changes — commit them first in VS Code (Source Control > Commit), then re-run this." >&2
  git status --short
  exit 1
fi

echo "Pushing $BRANCH to GitHub..."
git push origin "$BRANCH"

echo "Deploying on $VPS_HOST..."
ssh "$VPS_HOST" "curl -fsSL $DEPLOY_URL | bash"

echo "Verifying https://nickelsfam.com/ ..."
status="$(curl -s -o /dev/null -w '%{http_code}' https://nickelsfam.com/)"
if [ "$status" != "200" ]; then
  echo "Expected 200, got $status" >&2
  exit 1
fi
echo "Live: https://nickelsfam.com/ returned 200."
