#!/bin/sh
# Still capture. Writes a PNG, then opens it in satty to annotate; satty saves
# over the same file and copies the annotation to the clipboard (wl-clipboard).
#   screenshot.sh region [delay]   -> pick an area with slurp (PRINT)
#   screenshot.sh output [delay]   -> the focused monitor (SHIFT + PRINT)
#
# delay = seconds to wait before the shutter, silently. It runs AFTER slurp picks
# the box, so a menu or hover state can be opened inside an already-chosen area
# (CTRL + PRINT). 0 (the default) captures at once. `ask` instead of a number
# opens a fuzzel box: Enter takes 1 s, typing any number wins.
#
# Every run appends one line to $dir/.screenshot.log: region captures used to
# fail with nothing on screen at all, so the stages are written down where they
# can be read afterwards.
set -eu

dir="$HOME/Pictures/Screenshots"
mode="${1:-region}"
delay="${2:-0}"
log="$dir/.screenshot.log"

mkdir -p "$dir"

note() { printf '%s %s %s\n' "$(date +%F_%H:%M:%S)" "$$" "$*" >>"$log" 2>/dev/null || true; }

# fuzzel's dmenu mode returns the typed text when there is any, and the
# highlighted entry when the box is empty — so Enter alone means the common 1 s,
# and 7 means 7 s. Esc (rc 2) cancels the shot. Verified on fuzzel 1.15.0.
if [ "$delay" = ask ]; then
  delay="$(printf '1\n2\n3\n5\n10\n15\n20\n30\n' \
    | fuzzel --dmenu --prompt 'screenshot delay (s) > ' --placeholder 1 --lines 8)" || {
    note "$mode ask=cancelled"
    exit 0
  }
  [ -n "$delay" ] || delay=1
  note "$mode asked delay=$delay"
fi

case "$delay" in
  '' | *[!0-9]*)
    note "$mode bad-delay=$delay"
    echo "delay must be a whole number of seconds or 'ask', got: $delay" >&2
    exit 2
    ;;
esac

# Silent wait: no toasts. The filename is stamped at the shutter, not at
# keypress, so a delayed grab does not look like it was taken early.
case "$mode" in
  region)
    geometry="$(slurp)" || {
      note "region slurp=cancelled"
      exit 0
    }
    [ -n "$geometry" ] || {
      note "region slurp=empty"
      exit 0
    }
    note "region slurp='$geometry' delay=$delay"
    # Let the compositor finish tearing down slurp's pointer grab; satty is
    # launched straight after this and raced it.
    [ "$delay" -gt 0 ] || sleep 0.15
    sleep "$delay"
    out="$dir/$(date +%F_%H-%M-%S).png"
    grim -g "$geometry" "$out" || {
      note "region grim=failed geometry='$geometry'"
      exit 1
    }
    ;;
  output)
    monitor="$(hyprctl monitors -j | python3 -c 'import json,sys; print(next(m["name"] for m in json.load(sys.stdin) if m["focused"]))')"
    note "output monitor=$monitor delay=$delay"
    sleep "$delay"
    out="$dir/$(date +%F_%H-%M-%S).png"
    grim -o "$monitor" "$out" || {
      note "output grim=failed monitor=$monitor"
      exit 1
    }
    ;;
  *)
    echo "usage: $0 [region|output] [delay-seconds]" >&2
    exit 2
    ;;
esac

note "$mode png=$out satty=start"

# satty is GTK4, and its default GL renderer draws a completely black window on
# this NVIDIA box — EGL cannot create a screen here ("failed to create dri2
# screen"), so nothing renders. cairo is GTK4's software renderer and satty needs
# no GPU anyway. Verified side by side 2026-11-29: default renderer = black
# window, cairo = image plus toolbar. No effect on the PNG or the clipboard.
#
# --floating-hack is not cosmetic: satty is a GTK toplevel and this layout tiles
# it, and a tiled window larger than the image makes satty panic before drawing
# ("background image is uploaded before drawing layers", femtovg_area/imp.rs:895)
# — a core dump and no editor, with nothing on screen to say why. Measured on
# 0.23.0 with a 320x240 PNG: plain 2/2 crashes, --floating-hack 3/3 fine. An
# annotator should float over the screen anyway.
GSK_RENDERER=cairo satty --floating-hack --filename "$out"
rc=$?
note "$mode satty=exit$rc png=$out"
exit $rc
