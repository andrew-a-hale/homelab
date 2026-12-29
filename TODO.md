# TODO

## Home Lab

- [x] Investigate usenet instead of torrents — **usenet is now the preferred path** (2026-11-29): NZBGet has 187 completed jobs and 350 GB this month, qBittorrent sits at 0 torrents as the fallback. Open questions answered (XS News only, no second backbone, no *arr automation): `docs/media/complete/usenet-vs-torrents-2026-11-29.md`
- [ ] Guest SSID

## Jason Desktop

- [x] Leave Omarchy for plain Arch + Hyprland with only the apps actually used — done 2026-11-11: `docs/jason/complete/left-omarchy-2026-11-11.md` (one reboot to prove the stock kernel)
- [x] After that boot: dropped `linux-omarchy` + its UKI (snapshot boot entries now work — one, capped by UKI size), retired `mise-bin` for npm/pacman equivalents, and wiped both data disks to ext4 — 2026-11-11: `docs/jason/complete/post-cutover-sweep-2026-11-11.md`
- [ ] Decide what to do with 332G of Steam (`common` 263G, `compatdata` 69G): uninstall unplayed, or add `/mnt/storage` as a second library — `docs/jason/complete/space-reclaim-2026-11-11.md`
- [x] Strip the last Omarchy residue (os-release said Omarchy, mirrorlist was Omarchy-only, NOPASSWD reboot rule, its Hyprland `.conf`s) — `docs/jason/complete/omarchy-residue-2026-11-11.md`
- [x] Reboot to prove the new `/etc/fstab` (two ext4 volumes) and the snapshot boot entry survive a cold boot — booted 2026-11-12 07:30 with `/mnt/games`, `/mnt/storage` and the one snapshot entry present
- [x] Tidy the docs to describe the machine as it is, not the migration plan; delete the generated inventory, the stale config copy and the finished walkthrough — `docs/jason/complete/simplify-jason-docs-2026-11-12.md`
- [x] Workspaces capped at 6, colour-coded state on the bar, and the Lua-dispatch fix so clicks and the power menu work — `docs/jason/complete/waybar-workspace-modes-2026-11-12.md`
- [x] Fill the gaps in `docs/jason/README.md` — decided 2026-11-11: `docs/jason/complete/what-jason-needs-2026-11-11.md`, keymap in `docs/jason/binds.md`
- [x] **Reboot** to load the pending kernel 7.3.6 + NVIDIA 620.73.04 — done 2026-11-29 ~13:05, `nvidia-smi` reports 620.73.04 and `ALT + PRINT` records again: `docs/jason/complete/capture-fixes-2026-11-29.md`
- [ ] `DP-1` sits at `y=-190`, so the top 190 px of that screen cannot be recorded as a gsr region (negative offsets are rejected). Align it to `y=0` in `config/hypr/monitors.lua`, or accept the dead band
- [ ] Make the boot rollback a real pre-update state (it is a Nov 11 snapshot today) and settle how package updates are done — `/boot` and the two-entry Limine menu are already sorted: `docs/jason/todo/kernel-upgrade-rollback-2026-11-29.md`
- [ ] Replace herdr with rex — **staged 2026-12-10, blocked upstream**: Rex is server-only on Linux, so `SUPER + CTRL + RETURN` has no native target and installing now would only add a daemon plus a third-party pacman repo. Trigger is a Rex Linux client: `docs/jason/todo/herdr-to-rex-2026-12-10.md`

## Rose

- [ ] Same shape as Jason, minus the four system units: plain Arch + Hyprland from `config/`, on the tailnet and the LAN, plays Steam games, nothing scheduled. A dev laptop. Record the machine first (OS/arch are not written down yet), then start from `docs/jason/whitelist.md`

## Purchases

- [x] Google TV Streamer or Nvidia Shield — Streamer bought, on the LAN at `192.168.1.11` 2026-11-22, Jellyfin app is the remaining manual step: `docs/media/complete/google-tv-streamer-2026-11-22.md`
- [ ] **Buy the Geekria boom-mic cable for the HD 599** (~$45, Amazon `B09C5TM8SP`) — the mic decision is closed; the cable is the chosen hardware because the HD 599's detachable 2.5 mm cup connector takes a boom without gluing anything to an open-back grille, and its inline mute is push-to-talk in hardware. Verify the Sennheiser 2.5 mm pinout before relying on it: `docs/jason/complete/microphone-two-people-2026-11-29.md`
- [ ] Smart blub + Lamp: https://www.smarthome.com.au/product/shelly-multicolor-wi-fi-bulb-gen3-e27/

## Trades

- [ ] Electrician: move the internet port + Power and Ethernet

