# Jason keymap — for the Omarchy-free Hyprland config

Hand-edited source of truth. One row per bind; delete a row to drop the bind, add a
row to add one. `?` in the notes column is a question I could not settle from
evidence — decide it here.

Style: `SUPER + X` means Super held. `SHIFT`/`CTRL`/`ALT` are spelled the same way
the config spells them. Mouse binds are named as Hyprland names them.

## Windows

| Bind | Action | Notes |
|---|---|---|
| `SUPER + LEFT` | focus left | |
| `SUPER + RIGHT` | focus right | |
| `SUPER + UP` | focus up | |
| `SUPER + DOWN` | focus down | |
| `SUPER + SHIFT + LEFT` | swap window left | |
| `SUPER + SHIFT + RIGHT` | swap window right | |
| `SUPER + SHIFT + UP` | swap window up | |
| `SUPER + SHIFT + DOWN` | swap window down | |
| `SUPER + LEFT MOUSE` | move window | works on floating windows |
| `SUPER + RIGHT MOUSE` | resize window | works on floating windows |
| `SUPER + MINUS` | resize narrower | |
| `SUPER + EQUAL` | resize wider | |
| `SUPER + CTRL + MINUS` | resize narrower, big step | |
| `SUPER + CTRL + EQUAL` | resize wider, big step | |
| `SUPER + SHIFT + F` | fullscreen | was files on the old config, swapped |
| `SUPER + T` | toggle this window floating | floating sizes it to 60% of the monitor and centres it; tiling hands the space back |
| `SUPER + J` | toggle split | |
| `SUPER + P` | pseudo-tile | |
| `SUPER + O` | pop window out: float + pin | keep. floats at 60% like `SUPER + T` |
| `SUPER + W` | close window | polite close: WM_DELETE. Steam's XWayland window ignores it |
| `SUPER + SHIFT + W` | force-close window | `kill`, for apps that ignore the polite close (Steam) |

## Workspaces

| Bind | Action | Notes |
|---|---|---|
| `SUPER + 1` … `SUPER + 6` | switch to workspace 1–6 | nothing above 6 exists; `SUPER + 7..0` unbound on purpose |
| `SUPER + SHIFT + 1` … `SUPER + 6` | move window to workspace 1–6 | same cap |
| `SUPER + L` | toggle this workspace tiling ↔ floating | the one layout key, `arch-desktop-spec.md` §2.1 |

## Apps

| Bind | Action | Notes |
|---|---|---|
| `SUPER + RETURN` | ghostty | |
| `SUPER + B` | firefox | |
| `SUPER + SHIFT + B` | chromium, Profile 4 | |
| `SUPER + ALT + RETURN` | tmux | |
| `SUPER + CTRL + RETURN` | herdr | the one Omarchy app that survives |
| `SUPER + F` | nautilus | |
| `SUPER + N` | nvim | |
| `SUPER + A` | btop | |
| `SUPER + D` | discord | was vesktop until its streams broke, 2026-11-12 |
| `SUPER + S` | steam | |
| `SUPER + SPACE` | fuzzel launcher | replaces Omarchy's menu |

## Capture

| Bind | Action | Notes |
|---|---|---|
| `PRINT` | region screenshot → annotate in satty → clipboard + save | `grim -g "$(slurp)" - \| satty --filename -` |
| `CTRL + PRINT` | region screenshot, delay asked first | fuzzel box: Enter = 1 s, type any number for longer, Esc cancels; the wait runs after the box is picked |
| `SHIFT + PRINT` | whole focused monitor → satty | `grim -o "$(hyprctl monitors -j ...)"` |
| `CTRL + SHIFT + PRINT` | whole focused monitor, delay asked first | same fuzzel box |
| `ALT + PRINT` | record the area picked with slurp; press again to stop | `gpu-screen-recorder -w WxH+X+Y`, 60 fps, system audio, mp4 → `~/Videos/recordings/`. The selection must start at x≥0 **and** y≥0: gsr rejects negative offsets, so the top 190 px of `DP-1` (which sits at y=−190) cannot be recorded |
| `CTRL + ALT + PRINT` | record the monitor showing a workspace picked in fuzzel; press again to stop | gsr records monitors, not workspaces — the pick resolves the workspace to its monitor (DP-2/DP-1) |
| `CTRL + ALT + SHIFT + PRINT` | record the focused monitor; press again to stop | what `ALT + PRINT` used to do implicitly, now explicit. Any of the three stops a running recording |
| `SUPER + PRINT` | show every PRINT bind in a fuzzel list | `scripts/print-keys.sh` reads the rows out of this table, so the cheatsheet cannot drift from the keymap; Esc closes. It replaced Omarchy's colour picker |

## System

| Bind | Action | Notes |
|---|---|---|
| `SUPER + CTRL + L` | lock | `scripts/lock.sh`: flushes the gpg-agent passphrase cache, then `hyprlock`. Proton Pass and `pp-secret.sh` do not depend on gpg-agent — this only drops a cached GPG passphrase (e.g. for the retired pass-store archive). The power menu's `lock` calls the same script |
| `SUPER + ESCAPE` | power menu: lock / logout / reboot / shutdown ||

## Deliberately not bound

Kept here so nothing gets re-added by accident.

- **Colour picker and OCR**: `SUPER+PRINT` (colour picker) and
  `SUPER+CTRL+PRINT` (OCR) are Omarchy's, both gone — the colour-picker key now
  shows the PRINT cheatsheet.
- **Omarchy furniture**: menu (`SUPER+SPACE` old), panels 1–9, audio/network/power/
  display/hardware/share/calendar/weather/time/reminders menus, keybindings
  cheatsheet (`SUPER+K`), theme menu, `SUPER+CTRL+O` menu toggle.
- **Webapps** (no web apps at all): `SUPER+M`, `SUPER+Y`,
  `SUPER+SHIFT+S`, `SUPER+D`, `SUPER+SHIFT+A`, `SUPER+SHIFT+ALT+A`,
  `SUPER+SHIFT+ALT+G`, `SUPER+SHIFT+ALT+E`.
- **Gone with the app**: `SUPER+R` (VNC to Tom, tigervnc dropped), `SUPER+CTRL+RETURN`
  stays because herdr stays.
- **Gone with the dock**: `SUPER+M` minimise to dock.
- **Gone with the Omarchy shell**: notification keys (dismiss, silence, history),
  bar panel keys, `SUPER+CTRL+SPACE`/`SUPER+CTRL+W` background switcher,
  `SUPER+BACKSPACE` transparency, `SUPER+ALT+BRACKETLEFT/RIGHT` webcam overlay.
- **Gone with the layout engine**: `SUPER+ALT+L` layout cycle back.
- **Never used**: scratchpad (`SUPER+ALT+S`, `SUPER+ALT+SPACE`), Quake console
  (`SUPER+~`), `SUPER+CTRL+F` tiled fullscreen, `SUPER+ALT+F` full width,
  `SUPER+ALT+Home`/`SUPER+Home` save/restore width, `SUPER+CTRL+BACKSPACE` square
  aspect, `CTRL+ALT+DELETE` close all, `SUPER+Ctrl+PRINT` OCR,
  `SUPER+CTRL+V` clipboard manager, `SUPER+CTRL+E` emoji,
  `CTRL+SPACE` terminal prefix, `SUPER+CTRL+ALT+*` info keys, monitor scaling,
  `SUPER+CTRL+I` idle lock toggle, `SUPER+DELETE`/laptop-display keys (desktop, no
  internal panel), webapp URL/download keys, the `hw-*` machine-profile keys.
