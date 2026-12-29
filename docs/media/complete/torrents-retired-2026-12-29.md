# qBittorrent and Ralph's Proton tunnel retired (2026-12-29)

## Decision

Usenet (NZBGet) is the only media downloader. qBittorrent is no longer a
fallback, and Ralph no longer carries a VPN for it. Stated by the owner on
2026-12-29; this supersedes question 3 in
[`usenet-vs-torrents-2026-11-29.md`](usenet-vs-torrents-2026-11-29.md)
("Keep qBittorrent?").

## What was removed on Ralph

- Stopped and disabled `qbittorrent-nox@qbittorrent`, `proton-guard.timer`,
  `wg-quick@proton0`, and `proton.VPN.service`.
- Removed the nginx `/bt/` block (live `/etc/nginx/conf.d/ralph.conf` and repo
  `docs/ralph/nginx-ralph.conf`); `/nzb/` remains with the same basic auth and
  `CF-Ray` 404 guard.
- Removed qBittorrent state/config: `/var/lib/qbittorrent`, `/etc/qbittorrent`,
  the service drop-ins, and the temporary `/etc/tmpfiles.d/qbittorrent.conf`
  ownership override (only needed while qBittorrent was installed).
- Removed the Proton WireGuard tunnel: `/etc/wireguard/proton0.conf`,
  `proton-guard.service/timer`, and `/usr/local/bin/proton-guard.sh`
  (`scripts/proton-guard.sh` deleted from this repo).
- Uninstalled `qbittorrent-nox`, `proton-vpn-cli`, `proton-vpn-daemon`, and the
  121 unneeded dependencies pacman marked — 124 packages, 779.5 MiB total.
  `wireguard-tools`, `openvpn`, and the Proton Python/GTK stack went with them.

## What was updated in this repo

- `scripts/homelab-health.sh`: dropped the qBittorrent service check, `proton0`
  check, `bt-401` counter, and `bt-guard` ingress check.
- `.pi/skills/homelab-health/SKILL.md`, `docs/ralph/README.md`,
  `docs/media/README.md`, `docs/vpn/README.md`, `scripts/README.md`,
  `docs/ralph/cloudflared.service`, `docs/ralph/nginx-ralph.conf`, and the
  usenet skill now describe usenet as the only downloader and Ralph with no VPN.

## Verified 2026-12-29

- `ip link show proton0` → no such device; `pacman -Q` has no
  qbittorrent/proton packages.
- `nzbget`, `nginx`, `jellyfin`, `cloudflared`, `petcam`, `petcam-detect`,
  `dht`, `tailscaled`, and all other Ralph units active; `systemctl --failed`
  empty.
- `nginx -t` clean, nginx reloaded.
- `scripts/homelab-health.sh --selftest` passes.

## Not touched

- `/srv/media` library and downloads.
- The shared basic-auth password in Proton Pass `Homelab` → `qBittorrent` (since 2026-12-29; was `pass show homelab/qbittorrent`) keeps its
  old name but now protects only `/nzb/`.
- Jason's Proton VPN CLI (`scripts/vpn`) is unchanged.
