#!/usr/bin/env python3
"""Watch /var/www/nickelsfam and auto-commit + publish on changes.

Runs on the VPS as a systemd service (see install-remote-ssh.sh).
Polls every 5s; when the working tree is dirty it commits locally
(no GitHub push) and runs deploy/local-publish.sh, so editing via
VS Code Remote-SSH needs no manual commit or deploy step.
"""
import subprocess, time, os, sys

REPO = "/var/www/nickelsfam"
PUBLISH = os.path.join(REPO, "deploy", "local-publish.sh")
LOG = "/var/log/nickelsfam-auto-commit.log"

def run(args, **kw):
    return subprocess.run(args, cwd=REPO, capture_output=True, text=True, **kw)

def log(msg):
    line = f"{time.strftime('%Y-%m-%d %H:%M:%S')} {msg}\n"
    with open(LOG, "a") as f:
        f.write(line)
    print(line, flush=True)

def main():
    while True:
        try:
            r = run(["git", "status", "--porcelain"])
            if r.returncode != 0 or not r.stdout.strip():
                time.sleep(5)
                continue
            changed = [l[3:] for l in r.stdout.splitlines() if l[:2].strip()]
            msg = f"Auto-commit: {', '.join(changed[:5])}" + (f" (+{len(changed)-5} more)" if len(changed) > 5 else "")
            log(f"changes: {changed}")
            run(["git", "add", "-A"])
            c = run(["git", "commit", "-m", msg])
            if c.returncode != 0:
                log(f"commit failed: {c.stderr.strip()}")
                time.sleep(5)
                continue
            log(f"committed {c.stdout.strip().splitlines()[0] if c.stdout else ''}")
            p = subprocess.run(["bash", PUBLISH], capture_output=True, text=True)
            log(f"publish rc={p.returncode} out={p.stdout.strip()} err={p.stderr.strip()}")
        except Exception as e:
            log(f"error: {e}")
        time.sleep(5)

if __name__ == "__main__":
    main()
