# Deploying from a Mac — easiest way (VS Code)

The site is static HTML/CSS/CSV, hosted on a VPS at `107.174.34.152`
(nginx + Let's Encrypt). There is **no build step**. Publishing is:

1. Edit in VS Code
2. Commit in VS Code (Source Control panel)
3. Run **Deploy to VPS** (one click)

That runs `deploy/publish.sh`, which pushes to GitHub, re-runs
`deploy/deploy.sh` on the VPS (pull + restage + nginx reload), and
checks `https://nickelsfam.com/` returns 200.

> No new program/IDE is needed — VS Code is enough. No GitHub Actions,
> no server-side changes. The only one-time work is login + an SSH key.

## One-time setup (Mac)

### 1. Git + GitHub login

```bash
brew install git gh        # if Homebrew is not installed: https://brew.sh
gh auth login             # GitHub, HTTPS, paste the code — this also sets git credentials
gh auth setup-git
git clone https://github.com/colinnickels-ui/nickelsfam.git ~/nickelsfam
```

`gh` is the easiest GitHub login on a Mac — it replaces a personal
access token. She needs GitHub write access to the repo (invite her
as a collaborator if she has her own account).

### 2. SSH key for the VPS

```bash
ssh-keygen -t ed25519 -C "mac"   # press Enter through the prompts (no passphrase)
```

Then add the public key to the VPS once. Colin can do this, or she
can run it if she already has a password login:

```bash
ssh-copy-id root@107.174.34.152
# or: ssh root@107.174.34.152 "mkdir -p ~/.ssh && cat >> ~/.ssh/authorized_keys" < ~/.ssh/id_ed25519.pub
ssh root@107.174.34.152 "hostname"   # should print vps165989-rnr, no password prompt
```

Optional `~/.ssh/config` alias:

```
Host vps
  HostName 107.174.34.152
  User root
  IdentityFile ~/.ssh/id_ed25519
```

`publish.sh` uses `root@107.174.34.152` directly, so the alias is
optional.

### 3. Open in VS Code + install recommended extensions

Open `~/nickelsfam` in VS Code. VS Code will offer the recommended
extensions from `.vscode/extensions.json`:

| Extension | Why |
|---|---|
| **Remote – SSH** (`ms-vscode-remote.remote-ssh`) | Optional: browse/edit the VPS directly |
| **GitLens** (`eamodio.gitlens`) | Optional: nicer Git history/diff |
| **Live Server** (`ritwickdey.LiveServer`) | Preview the site locally before publishing |

Git itself is built into VS Code — no plugin needed.

## Daily workflow

1. Edit the HTML in VS Code. Preview with **Go Live** (Live Server).
2. Source Control panel (left): stage files, write a message, **Commit**.
   `publish.sh` refuses to run with uncommitted changes, on purpose.
3. **⌘⇧P → Tasks: Run Task → Deploy to VPS** — or in a VS Code
   terminal: `./deploy/publish.sh`
4. Check the terminal ends with `Live: https://nickelsfam.com/ returned 200.`

## Troubleshooting

- `Permission denied (publickey)` → SSH key not added to the VPS
  (step 2).
- `git push` fails → `gh auth login` again; check she is a repo
  collaborator.
- Deploy runs but site looks stale → the VPS `git pull --ff-only`
  needs `main` to be fast-forward; check the terminal output.
- Never run `deploy.sh` from a Mac — it is a root-on-VPS script.
  Always use `publish.sh`.

## Why not GitHub Actions / Remote-SSH editing?

Push-to-deploy via Actions would need a private SSH key stored as a
GitHub secret — more setup, and a failed action is harder to see.
`publish.sh` + a VS Code task is one click, visible in the terminal,
and reuses the already-verified `deploy.sh`. Remote-SSH editing
directly on the VPS would bypass Git, so edits could be lost — keep
Git as the source of truth.
