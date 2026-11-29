# Jason: a delay on the screenshot key — 2026-11-29

## Ask

"Print screen hotkey, but I need a delay on the capture sometimes." The existing
binds are instant: `PRINT` = region → satty, `SHIFT + PRINT` = focused monitor →
satty. Instant is wrong for anything that disappears the moment you touch the
keyboard — an open menu, a hover tooltip, a dropdown, a transient dialog.

**Decision: two more binds, `CTRL + PRINT` and `CTRL + SHIFT + PRINT`, that ask
for the delay in a fuzzel box — Enter takes 1 s, since that is the usual value.
Nothing existing changed.**

## How it works

`screenshot.sh` grew an optional second argument, `delay`: whole seconds, or the
word `ask` for a fuzzel prompt (`config/hypr/scripts/screenshot.sh`):

| Call | Bind | Order |
|---|---|---|
| `screenshot.sh region` | `PRINT` | slurp → grim |
| `screenshot.sh region ask` | `CTRL + PRINT` | **fuzzel delay → slurp → countdown → grim** |
| `screenshot.sh output` | `SHIFT + PRINT` | grim |
| `screenshot.sh output ask` | `CTRL + SHIFT + PRINT` | **fuzzel delay → countdown → grim** |

Two details that took the deciding:

- **The delay runs *after* slurp, not before.** The box is chosen first, then the
  countdown starts, so the seconds are spent putting the menu or tooltip into the
  already-selected area. A delay before slurp would just be a wait before you
  could drag a box.

## Asking for the number: fuzzel's dmenu mode

The prompt is `fuzzel --dmenu` fed a candidate list `1 2 3 5 10 15 20 30`, and the
behaviour was measured rather than assumed (fuzzel 1.15.0, driven with `wtype`):

| Input | fuzzel returns |
|---|---|
| Enter on an empty box | the highlighted first entry, `1` — one keypress for the common case |
| `3` then Enter | `3`: the typed text wins even when it is not in the list |
| Esc | exit code 2, so the shot is cancelled and nothing is captured |

**`--prompt-only` was rejected** for this reason: Esc in that mode exits 0 *and*
prints the prefilled `--search` text, which the script would have taken as a
request to capture. A cancel has to be distinguishable from a value.

`delay` is validated as digits-only, so a stray keystroke exits 2 with a usage
line instead of producing a surprise instant capture.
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

- **One bind, always delayed** — most grabs want the frame now; dead time on
  every screenshot is worse than a second key.
- **A fixed 5 s bind** — the first cut; replaced by the prompt because the real
  delay is usually 1 s, and a fixed value cannot express that.
- **`sleep` inside a `binds.lua` closure** — Hyprland blocks the compositor on a
  bind's Lua; the countdown has to be a detached script, which it already is.
- **`grim -d <delay>`** — no such flag; `wlr-screencopy` has no timer.
- **`slurp -d`** — that delays slurp's *selection* prompt, not the capture, and
  the selection is exactly the interactive part that should never be delayed.

## Files

- `config/hypr/scripts/screenshot.sh` — `[region|output] [delay-seconds|ask]`
- `config/hypr/binds.lua` — the two `CTRL + PRINT` binds
- `docs/jason/binds.md` — Capture table
