# Jason: a delay on the screenshot key — 2026-11-29

## Ask

"Print screen hotkey, but I need a delay on the capture sometimes." The existing
binds are instant: `PRINT` = region → satty, `SHIFT + PRINT` = focused monitor →
satty. Instant is wrong for anything that disappears the moment you touch the
keyboard — an open menu, a hover tooltip, a dropdown, a transient dialog.

**Decision: two more binds, `CTRL + PRINT` and `CTRL + SHIFT + PRINT`, that wait
5 s before the shutter. Nothing existing changed.**

## How it works

`screenshot.sh` grew an optional second argument, `delay` in whole seconds
(`config/hypr/scripts/screenshot.sh`):

| Call | Bind | Order |
|---|---|---|
| `screenshot.sh region` | `PRINT` | slurp → grim |
| `screenshot.sh region 5` | `CTRL + PRINT` | **slurp → 5 s countdown → grim** |
| `screenshot.sh output` | `SHIFT + PRINT` | grim |
| `screenshot.sh output 5` | `CTRL + SHIFT + PRINT` | **5 s countdown → grim** |

Two details that took the deciding:

- **The delay runs *after* slurp, not before.** The box is chosen first, then the
  countdown starts, so the 5 s is spent putting the menu or tooltip into the
  already-selected area. A delay before slurp would just be a wait before you
  could drag a box.
- **The countdown is `hyprctl notify`, not `notify-send`.** No notification
  daemon runs on this box (no mako/dunst/swaync — checked), so `notify-send` goes
  nowhere. Hyprland's own toasts render without one. They *do* land in a `grim`
  capture (verified: a 6 s toast showed up in a `grim -o` grab), so the countdown
  ends with a 400 ms "screenshot" toast and one more second of silence; captured
  frames with delay 0 and delay 3 were compared and the delayed one is clean.

The filename is stamped at the shutter rather than at keypress, so a delayed grab
is not named 5 s early. Measured: `screenshot.sh output 3` returns in 3.10 s.

`delay` is validated as digits-only; a non-numeric second argument exits 2 with a
usage line rather than producing a surprise instant capture.

## Not chosen

- **One bind, always delayed** — most grabs want the frame now; 5 s of dead time
  on every screenshot is worse than a second key.
- **`sleep` inside a `binds.lua` closure** — Hyprland blocks the compositor on a
  bind's Lua; the countdown has to be a detached script, which it already is.
- **`grim -d <delay>`** — no such flag; `wlr-screencopy` has no timer.
- **`slurp -d`** — that delays slurp's *selection* prompt, not the capture, and
  the selection is exactly the interactive part that should never be delayed.

## Files

- `config/hypr/scripts/screenshot.sh` — `[region|output] [delay-seconds]`
- `config/hypr/binds.lua` — the two `CTRL + PRINT` binds
- `docs/jason/binds.md` — Capture table
