#!/usr/bin/env bash
# Run ON THE VPS (root) once, after `git -C /var/www/nickelsfam pull`.
# Sets up direct editing via VS Code Remote-SSH with automatic commits:
# a systemd watcher commits local changes and re-publishes to nginx.
set -euo pipefail

REPO="/var/www/nickelsfam"

# Identity for auto-commits (local commits only; no GitHub push)
git -C "$REPO" config user.name "Nickels Family"
git -C "$REPO" config user.email "nickelsfam@nickelsfam.com"

cat > /etc/systemd/system/nickelsfam-auto-commit.service <<'EOF'
[Unit]
Description=Auto-commit and publish nickelsfam edits
After=network.target

[Service]
ExecStart=/usr/bin/python3 /var/www/nickelsfam/deploy/auto-commit.py
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now nickelsfam-auto-commit.service
systemctl status nickelsfam-auto-commit.service --no-pager | head -n 12

echo "Done. Edit /var/www/nickelsfam via VS Code Remote-SSH — saves are auto-committed and published."
echo "Check: journalctl -u nickelsfam-auto-commit -n 20  or  tail /var/log/nickelsfam-auto-commit.log"
