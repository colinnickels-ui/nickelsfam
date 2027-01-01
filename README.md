# nickelsfam.com — VPS hosting

Static site for **nickelsfam.com** (homepage, `clementine/`, `solar/`).
Hosted on a Virtualizor VPS with nginx + Let's Encrypt, **not** GitHub Pages.
Repo: `https://github.com/colinnickels-ui/nickelsfam.git` (branch `main`).

Verified 2027-01-01 via SSH and the Virtualizor MCP.

## VPS identity

| Field | Value |
|---|---|
| Virtualizor VPS ID | `70015` |
| `vps_name` | `v67425` |
| Hostname | `vps165989-rnr` |
| IP | `107.174.34.152` (`/26` on `eth0`) |
| Server / UID | `serid` `392` / `uid` `29525` |
| Virtualisation | KVM |
| Spec | 1 core, 1536 MiB RAM, 15 GB disk |
| OS | Debian 12 (bookworm), kernel `6.1.0-59-amd64` |
| Status | Running |

> Do **not** use the old `70004 / 192.210.150.181` entry — that VM is not
> owned/visible in Virtualizor and the IP times out on all ports.

MCP notes (2027-01-01): no firewall rules/plans, no snapshots, no host
firewall (`ufw` not installed). `get_vps_stats` returned `0` for used RAM/disk/
bandwidth — trust SSH (`free`, `df`, `ss`) over that. `list_backups` errored
(JSON parse error) — do not assume backups exist.

## Access

```powershell
ssh vps                       # alias in ~/.ssh/config -> root@107.174.34.152
ssh root@107.174.34.152 "hostname && uptime"   # also works
```

Key auth with `~/.ssh/id_ed25519` (`IdentitiesOnly yes`, `ConnectTimeout 8`).
Aliases `vps`, `v67425`, `vps165989-rnr` all work. `PermitRootLogin yes` on the
host; `~/.ssh/authorized_keys` present.

## Live state (2027-01-01)

- DNS (managed by the owner in GoDaddy, **not** via the Virtualizor MCP):
  apex and `www` are both `A -> 107.174.34.152` (TTL 600). The `CNAME` file
  in this repo is now unused.
- `https://nickelsfam.com/` returns **200** (nginx). HTTP for a named host
  301-redirects to HTTPS; HTTP to the bare IP returns **404** (certbot-managed
  port-80 block) — verify by domain, not by IP.
- Certificate: `nickelsfam.com` + `www.nickelsfam.com`, ECDSA, issued
  2027-01-01, **expires 2027-04-01**, auto-renews via `certbot.timer`.
  `certbot certificates` / `openssl x509` on the VPS confirm it.
- Snapshot at check: up ~15h42, load 0.00, 229 MiB / 1.4 GiB RAM used,
  1.4 GB / 15 GB disk used (10%), listening on 22, 80, 443 only.
  Running services: nginx, ssh, cron, qemu-guest-agent, systemd basics.

## Deployment layout

```
 /var/www/nickelsfam        git clone of this repo (source of truth)
/var/www/nickelsfam-web    staged, clean web root served by nginx (www-data)
/etc/nginx/sites-available/nickelsfam   certbot-managed TLS config
/etc/letsencrypt/live/nickelsfam.com/   certificate
```

`deploy/deploy.sh` installs nginx/git/rsync/certbot, clones/pulls the repo,
rsyncs a clean staging copy (excluding `.git`, `CNAME`, `.nojekyll`,
`deploy/`, `README.md`), and installs the nginx config. It is **idempotent**
and does **not** touch DNS. If a certificate already exists it does **not**
overwrite the TLS config (re-running must not lose HTTPS).

## Updating the site

From a Mac in VS Code: commit, then run the **Deploy to VPS** task
(or `./deploy/publish.sh`). See `deploy/MAC-DEPLOY.md` for the
one-time setup. `publish.sh` pushes to GitHub, re-runs `deploy.sh`
on the VPS, and verifies `https://nickelsfam.com/` returns 200.

Manual fallback (any machine):

```powershell
# 1. Push to GitHub, then re-run the deploy on the VPS:
ssh vps "curl -fsSL https://raw.githubusercontent.com/colinnickels-ui/nickelsfam/main/deploy/deploy.sh | bash"
# or: scp deploy/deploy.sh vps:/root/ && ssh vps "bash /root/deploy.sh"
# 2. Verify:
curl.exe -s -I https://nickelsfam.com/
```

## MCP / VPS operations

Use the Virtualizor MCP for inspection (`list_vps`, `get_vps`, `get_vps_status`,
`get_vps_stats`, `get_vps_firewall`, `list_snapshots`). Prefer SSH for anything
about the running system. **Destructive actions** (`stop_vps`, `restart_vps`,
`rebuild_vps`, `rollback_snapshot`, password changes) need explicit user
approval — do not run them casually.

## Future-session checklist

1. `ssh vps "hostname && uptime"` — expect `vps165989-rnr`.
2. `curl.exe -s -I https://nickelsfam.com/` — expect 200.
3. Virtualizor `get_vps` for `70015` — expect Running, `107.174.34.152`.
4. Check cert expiry with `ssh vps "certbot certificates"` (next expiry:
   2027-04-01, then renewed automatically).
