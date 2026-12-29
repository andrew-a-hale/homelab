# config/

Jason's desktop session, without Omarchy. Plain Hyprland, waybar, fuzzel.

Everything here is derived from `docs/jason/`:

| This directory | Replaces | Evidence |
|---|---|---|
| `hypr/binds.lua` | `~/.config/hypr/bindings.lua` + Omarchy's `default/hypr/bindings/` | [`binds.md`](../docs/jason/binds.md), 40 binds incl. workspaces 1–6 and `SUPER+L` |
| `hypr/{hyprland,monitors,input,looknfeel,rules,autostart}.lua` | Omarchy's `default/hypr/*` | [`README.md`](../docs/jason/README.md), [`binds.md`](../docs/jason/binds.md) |
| `hypr/hypridle.conf`, `hypr/hyprlock.conf` | Omarchy's screensaver + `omarchy-system-lock` | lock at 150 s, no screensaver process |
| `hypr/hyprpaper.conf` | Quickshell's wallpaper layer | static wallpaper |
| `waybar/` | Omarchy's Quickshell bar | workspace indicator (colour = state: dim empty, light has windows, blue active; click a number to switch), clock + date, wifi, volume, and a red `REC` left of the clock while `gpu-screen-recorder` runs (`custom/recording`). The clock is a `custom/clock` module running `waybar/scripts/clock.sh`: `cal -3` (`<tt>`, today bold) as the hover tooltip, because `{calendar}` only renders one month ([why](../docs/jason/complete/waybar-cal-tooltip-2026-11-29.md)). Workspaces are capped at 6 — `SUPER + 7..0` unbound. Needs **waybar ≥ 0.16.0**: older releases send the legacy `dispatch workspace N`, which this Lua-config Hyprland rejects ([why](../docs/jason/complete/waybar-workspace-modes-2026-11-12.md)) |
| `fuzzel/fuzzel.ini` | Omarchy's menu | `SUPER + SPACE` |
| `hypr/scripts/` | `omarchy-*` helper scripts | capture (`screenshot.sh`), recording (`screenrecord.sh` — `region` / `pick` / `focused`), power menu (`power-menu.sh`), lock (`lock.sh` — flushes the gpg-agent cache before `hyprlock`), PRINT cheatsheet (`print-keys.sh`) |
| `shell/bashrc`, `shell/starship.toml` | `~/.bashrc`'s `source /usr/share/omarchy/default/bash/rc` | the prompt and history settings Omarchy's rc provided |
| `limine/zz-jason.conf` | `/etc/limine-entry-tool.d/zz-jason.conf` | the boot's UKI settings (enabled, name `arch_linux.efi`, title `Arch`, boot order, `FIND_BOOTLOADERS=no` so the menu stays current + rollback); `zz-` so it is read last and wins — see [`../docs/jason/README.md`](../docs/jason/README.md) |

## Deploy

Nothing here is secret. It is copied, not symlinked, so a bad edit cannot take
the session down on reload:

```sh
cp -a config/hypr    ~/.config/
cp -a config/waybar  ~/.config/
cp -a config/fuzzel  ~/.config/
cp    config/shell/bashrc   ~/.bashrc
cp    config/shell/starship.toml ~/.config/
sudo cp config/limine/zz-jason.conf /etc/limine-entry-tool.d/   # already done
# one knob is NOT in that directory — snapshot boot entries read it here:
sudo sed -i 's/^LIMIT_USAGE_PERCENT=.*/LIMIT_USAGE_PERCENT=70/' /etc/default/limine
```

Then enable the three that ship systemd user units — do **not** start them from
`hypr/autostart.lua`, that runs before uwsm exports `WAYLAND_DISPLAY` and the bar
silently fails to appear on the next login:

```sh
systemctl --user enable --now waybar hyprpaper hypridle
hyprctl reload
```

First run on a fresh plain-Hyprland install: back up the existing `~/.config/hypr`
first — Hyprland's sample config lives there and it is easier to keep it as
`hypr.orig/` than to regenerate it.

## The one plugin: hyprbars

`hypr/looknfeel.lua` sets `plugin:hyprbars:*` and `hypr/rules.lua` limits bars to
floating windows. The package does **not** ship the plugin — `hyprpm` builds it
against the installed Hyprland headers, so it has to be rebuilt on every
Hyprland upgrade:

```sh
sudo pacman -S --needed hyprpm cmake meson
hyprpm update                                        # headers for the running build
hyprpm add https://github.com/hyprwm/hyprland-plugins v0.57.0   # pinned to 0.57.x
hyprpm enable hyprbars && hyprpm reload
```

The pinned tag must match the installed Hyprland major.minor (`v0.57.0` for
0.57.x). If the pin is left on an older tag, `hyprpm update` fails to build the
plugins against the new headers and the `hyprland.start` hook surfaces an error
on every boot. After a Hyprland upgrade: `hyprpm remove <url>`, `hyprpm add <url>
v0.XX.0`, `hyprpm enable hyprbars`, `hyprpm reload -n`, `hyprctl reload`
([why](../docs/jason/complete/hyprbars-hyprland-0.57-2026-12-29.md)).

Skipping it is not fatal: `plugin_loaded("hyprbars")` is false, so the
`plugin:hyprbars` keys and the `hyprbars:no_bar` rule are skipped rather than
logged as errors, and floating windows simply have no grab bar
([why](../../docs/jason/complete/floating-window-handle-2026-11-12.md)).

## Decisions worth knowing

- **Wallpaper**: `hypr/hyprpaper.conf` points at `~/Pictures/wallpaper.png`, static,
  converted once from an Omarchy `.webp` theme (hyprpaper has no libwebp).
- **No notification daemon, no OSD, no tray**: deliberate. The scripts do not call
  `notify-send` for that reason.
- **hyprbars is loaded by `hyprpm`, not Hyprland**: `hypr/autostart.lua` runs
  `hyprpm reload -n && hyprctl reload` on the `hyprland.start` event — a plain
  exec runs while the config is parsed, before the socket exists, and fails —
  and `hyprland.lua`'s `plugin_loaded()` keeps `looknfeel.lua`/`rules.lua` from
  setting plugin keys the plugin cannot answer for
  ([why](../../docs/jason/complete/hyprbars-startup-load-2026-11-24.md)).
- **Theming** is static and hand-written. There is no theme switcher; change the
  colours in `hypr/looknfeel.lua`, `waybar/style.css` and `fuzzel/fuzzel.ini` if
  they ever need to change (`#7aa2f7` is the accent in all three).
- **No workspace slide**: `looknfeel.lua` disables the `workspaces`,
  `workspacesIn` and `workspacesOut` animation leaves (Hyprland 0.56's Lua form
  of `animation = workspaces, 0`). Switching workspace is instant; window
  open/close, fades and borders keep their defaults.

## Verified

Loaded against the live Hyprland 0.56.2 Lua API on 2026-11-11 (rebuilt and
re-verified on Hyprland 0.57.2 on 2026-12-29) via
`hyprctl eval "dofile(...)"` — `binds.lua` registered all 40 binds with no error,
`looknfeel.lua` and `input.lua` applied cleanly (their values are the ones the
desktop already ran with). `monitors.lua` is the live config unchanged, so it was
not re-applied. `autostart.lua` was syntax-checked only; loading it would have
started the bar and the wallpaper daemon.

## systemd user drop-ins

| File | Installed to | Why |
|---|---|---|
| `systemd/user/hyprpaper.service.d/10-wait-for-compositor.conf` | `~/.config/systemd/user/hyprpaper.service.d/` | The shipped unit is `Restart=on-failure`, and at login hyprpaper often loses the race with the compositor's Wayland socket (`wl_display_connect failed`), hits the start limit and stays dead — no wallpaper for the session. `Restart=always` + `RestartSec=3` + `StartLimitIntervalSec=0` makes it retry until the socket is up. Verified by killing it and watching it come back |

```bash
install -Dm644 config/systemd/user/hyprpaper.service.d/10-wait-for-compositor.conf \
  ~/.config/systemd/user/hyprpaper.service.d/10-wait-for-compositor.conf
systemctl --user daemon-reload && systemctl --user restart hyprpaper
```
