# Jason's scheduled services

Source of truth for the scripts and systemd units that run on Jason without a
package behind them. The installed units run these scripts **from this repo path**
— there is no second copy and no `~/services` tree.

Nothing secret is here. The repo is public. Secrets live in Proton Pass
(`Personal`, `Homelab`, `Dev`); machine secrets are read with
`scripts/pp-secret.sh` (scoped `jason-scripts` PAT, viewer on `Homelab` only).
The Proton Drive units authenticate with the Drive CLI's own
`auth-session.json` (`PROTON_DRIVE_CREDENTIALS_STORE=unsafe_file`). `pass` is not
installed.

## What runs

| Script | Unit | Schedule | What it does |
|---|---|---|---|
| `protondrive-documents.sh` | `protondrive-documents.service` (`Restart=always`) | continuous | `~/Documents` → Proton Drive, skips the API entirely when nothing changed (`~/last-sync` marker + `fd --newer`) |
| `protondrive-weekly.sh` | `protondrive-backup.service` + `protondrive-backup.timer` | weekly, `Persistent=true` | `/mnt/storage/backup` → Proton Drive `/my-files` |

Both uploads use the official Proton Drive CLI at `~/.local/bin/proton-drive` with
`-f create-new-revision -d merge`, i.e. they never delete remote content (that was
the rclone behaviour that kept dying on stale 2FA tokens — see
`docs/backups/README.md`).

qBittorrent is **not** a Jason service and is not in this repo: it used to run on
Ralph until it was retired 2026-12-29 with Ralph's Proton tunnel
(`docs/media/complete/torrents-retired-2026-12-29.md`). Jason's October leftovers
(package, hand-written unit, config, session data) were removed 2026-11-12.

## Deploying a change

```bash
# on Jason, after committing and pushing from wherever
cd ~/projects/homelab && git pull
sudo install -m 644 services/jason/systemd/protondrive-backup.timer /etc/systemd/system/
sudo systemctl daemon-reload
systemctl list-timers protondrive-backup.timer
```

Deployment is done — units load from
`/home/andy/projects/homelab/services/jason/…` since 2026-11-11.
