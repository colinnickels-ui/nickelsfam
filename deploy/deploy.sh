#!/usr/bin/env bash
# Run on the VPS as root once SSH is restored:
#   ssh root@107.174.34.152
#   curl -fsSL https://raw.githubusercontent.com/colinnickels-ui/nickelsfam/main/deploy/deploy.sh | bash
# or copy this file to the VPS and run: bash deploy.sh
# Idempotent: safe to re-run. Does NOT touch DNS.
set -euo pipefail

REPO="https://github.com/colinnickels-ui/nickelsfam.git"
WEB_ROOT="/var/www/nickelsfam"
DOMAIN="nickelsfam.com"

apt-get update
apt-get install -y nginx git rsync certbot python3-certbot-nginx

# Clone or update the site (excludes .git, CNAME, .nojekyll from the web root)
if [ -d "$WEB_ROOT/.git" ]; then
  git -C "$WEB_ROOT" pull --ff-only
else
  rm -rf "$WEB_ROOT"
  git clone "$REPO" "$WEB_ROOT"
fi

# Stage a clean web root (no CNAME/.nojekyll exposed)
STAGE="$(mktemp -d)"
rsync -a --exclude='.git' --exclude='CNAME' --exclude='.nojekyll' --exclude='deploy' --exclude='MIGRATION.md' \
  "$WEB_ROOT/" "$STAGE/"
rm -rf /var/www/nickelsfam-web
mv "$STAGE" /var/www/nickelsfam-web
chown -R www-data:www-data /var/www/nickelsfam-web
chmod -R a+rX /var/www/nickelsfam-web

# Install the nginx site config (written by this script, see deploy/nginx-nickelsfam.conf).
# If a certbot certificate already exists, certbot has rewritten this file to add
# TLS — do not overwrite it, or HTTPS is lost.
if [ ! -f /etc/letsencrypt/live/nickelsfam.com/fullchain.pem ]; then
cat > /etc/nginx/sites-available/nickelsfam <<'EOF'
server {
    listen 80;
    listen [::]:80;
    server_name nickelsfam.com www.nickelsfam.com;

    root /var/www/nickelsfam-web;
    index index.html;

    location / {
        try_files $uri $uri/ =404;
    }

    # Security / cache basics for a static site
    add_header X-Content-Type-Options nosniff always;
    add_header Referrer-Policy no-referrer always;

    # Let certbot verify the domain before TLS is added
    location /.well-known/acme-challenge/ {
        root /var/www/nickelsfam-web;
    }
}
EOF
fi
ln -sf /etc/nginx/sites-available/nickelsfam /etc/nginx/sites-enabled/nickelsfam
# Remove the default site if present
rm -f /etc/nginx/sites-enabled/default

nginx -t
systemctl enable --now nginx
systemctl reload nginx

echo "HTTP check (from the VPS itself):"
curl -s -I http://127.0.0.1/ | head -n 5

cat <<'EOF'

Next, once http://107.174.34.152/ works from outside:
  1. Issue TLS (after DNS is pointed here — see MIGRATION.md):
       certbot --nginx -d nickelsfam.com -d www.nickelsfam.com --redirect
  2. Then switch DNS in GoDaddy (apex A + www A -> 107.174.34.152).
  3. Re-run this script after each git push, or pull manually:
       git -C /var/www/nickelsfam pull && rsync ... (see MIGRATION.md)
EOF
