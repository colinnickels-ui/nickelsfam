# Migrate nickelsfam.com from GitHub Pages to the VPS

VPS (Virtualizor MCP): **70015 / `vps165989-rnr` / 107.174.34.152** — Debian 12,
1.5 GB RAM, 1 core, 15 GB. SSH (root) verified working 31 Dec 2026.

> Note: the old entry "70004 / 192.210.150.181" was wrong — that VM is not
> owned/visible in Virtualizor and that IP times out on all ports. Use 70015
> / 107.174.34.152 everywhere.

Current state: DNS still points at GitHub Pages — apex `nickelsfam.com` A →
185.199.108–111.153, `www` CNAME → `colinnickels-ui.github.io` — so the live
site is unaffected until DNS is changed. DNS is changed by the owner in
GoDaddy (not via the Virtualizor MCP).

## 1. SSH — done
```powershell
ssh -o ConnectTimeout=10 root@107.174.34.152 "hostname && uptime"
# → vps165989-rnr, up
```

## 2. Deploy
```powershell
ssh root@107.174.34.152
curl -fsSL https://raw.githubusercontent.com/colinnickels-ui/nickelsfam/main/deploy/deploy.sh | bash
# or: scp deploy/deploy.sh root@107.174.34.152:/root/ && ssh root@107.174.34.152 "bash /root/deploy.sh"
```

This installs nginx, clones this repo to `/var/www/nickelsfam`, stages a clean
web root at `/var/www/nickelsfam-web` (no `.git`, `CNAME`, `.nojekyll`,
`deploy`), and serves it on port 80.

## 3. Verify before touching DNS
```powershell
curl -s -I http://107.174.34.152/          # expect 200, Server: nginx
curl -s http://107.174.34.152/ | Select-String "The Nickels Family"
```

## 4. Switch DNS (only after step 3 passes) — owner, in GoDaddy
- Apex `nickelsfam.com`: replace the GitHub Pages A records
  (185.199.108/109/110/111.153) with a single **A** record → `107.174.34.152`.
- `www`: replace the CNAME `colinnickels-ui.github.io` with an **A** record →
  `107.174.34.152` (a CNAME cannot point at an IP).
- Then wait for propagation. The `CNAME` file in this repo is no longer used.

## 5. HTTPS
After DNS propagates:
```bash
certbot --nginx -d nickelsfam.com -d www.nickelsfam.com --redirect
```

## Updating the site
Push to GitHub, then re-run `deploy.sh` on the VPS (it pulls and re-stages).
GitHub Pages can stay enabled as a fallback until you are confident in the VPS.
