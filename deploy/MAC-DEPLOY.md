# Deploying from a Mac — Remote-SSH (no GitHub for her)

**Primary way (no GitHub account/login needed):** edit directly on the
VPS with VS Code **Remote – SSH**. A watcher on the VPS auto-commits
local changes and re-publishes to nginx whenever a file changes —
no manual commit, no deploy step, no GitHub.

## One-time setup (Mac)

1. Install VS Code (already have it) and the **Remote – SSH**
   extension (`ms-vscode-remote.remote-ssh`). VS Code will install
   its server on the VPS on first connect.
2. Create an SSH key and add it to the VPS once:

   ```bash
   ssh-keygen -t ed25519 -C "mac"   # Enter through prompts, no passphrase
   ssh-copy-id root@107.174.34.152   # or Colin adds ~/.ssh/id_ed25519.pub
   ssh root@107.174.34.152 "hostname"   # should print vps165989-rnr
   ```

3. In VS Code: **Remote Explorer → Connect to Host → `root@107.174.34.152`**
   (or add a `Host vps` alias in `~/.ssh/config`), then open the
   folder `/var/www/nickelsfam`.

Colin runs the VPS-side setup once (after a `git pull`):

```bash
ssh root@107.174.34.152 "bash /var/www/nickelsfam/deploy/install-remote-ssh.sh"
```

That sets a git identity, installs/enables the
`nickelsfam-auto-commit` systemd watcher, which polls every 5s,
commits locally and runs `deploy/local-publish.sh`.

## Daily workflow

1. Edit HTML in the Remote-SSH window. VS Code auto-saves
   (`files.autoSave` in `.vscode/settings.json`).
2. That's it — the watcher commits + publishes automatically.
   Check with `tail /var/log/nickelsfam-auto-commit.log` or
   `journalctl -u nickelsfam-auto-commit`.
3. Verify: https://nickelsfam.com/ (should update within ~10s).

Manual fallback: **⌘⇧P → Tasks: Run Task → Commit & Publish (VPS
local, no GitHub)**.

## Why this, not GitHub?

- No `gh`, no GitHub login, no push — the VPS git repo is the
  source of truth; history is kept locally on the VPS.
- Auto-commit avoids forgetting to commit/deploy.
- `deploy/publish.sh` (GitHub push) and `deploy/deploy.sh` remain
  as Colin's fallback only. Do **not** run `deploy.sh` from a Mac;
  it pulls from GitHub and would overwrite direct edits.

## Troubleshooting

- `Permission denied (publickey)` → SSH key not added to the VPS.
- Edits not going live → check the watcher service:
  `systemctl status nickelsfam-auto-commit` on the VPS.
- Remote-SSH won't connect → the extension installs the VS Code
  server on first connect; wait, then retry.
