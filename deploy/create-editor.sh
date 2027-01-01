#!/usr/bin/env bash
# Run ON THE VPS (root) once. Creates a non-root `editor` user for
# VS Code Remote-SSH editing: she can edit site files, but she has
# no sudo, no password login, and cannot write .git, deploy/ or the
# web root. The root auto-commit watcher still commits + publishes.
set -euo pipefail

REPO="/var/www/nickelsfam"

if ! id editor >/dev/null 2>&1; then
  useradd -m -s /bin/bash editor
fi
# No password login: key-only. (Locking does not block SSH keys.)
passwd --lock editor

# SSH key directory; add her ~/.ssh/id_ed25519.pub here (see MAC-DEPLOY.md)
mkdir -p /home/editor/.ssh
chown editor:editor /home/editor/.ssh
chmod 700 /home/editor/.ssh
touch /home/editor/.ssh/authorized_keys
chown editor:editor /home/editor/.ssh/authorized_keys
chmod 600 /home/editor/.ssh/authorized_keys

# Editor owns site content only. .git and deploy/ stay root-owned so
# she cannot alter history or the root-run watcher/publish scripts.
chown editor:editor "$REPO"
chown editor:editor "$REPO/index.html" "$REPO/README.md" "$REPO/CNAME" \
  "$REPO/.gitattributes" "$REPO/.nojekyll" 2>/dev/null || true
chown -R editor:editor "$REPO/clementine" "$REPO/solar" "$REPO/.vscode" 2>/dev/null || true
chown root:root "$REPO/.git" "$REPO/deploy"
chmod 755 "$REPO/deploy"

echo "editor created. Add her public key:"
echo "  ssh root@107.174.34.152 \"cat >> /home/editor/.ssh/authorized_keys\" < ~/.ssh/id_ed25519.pub"
echo "Then test: ssh editor@107.174.34.152 \"hostname\""
