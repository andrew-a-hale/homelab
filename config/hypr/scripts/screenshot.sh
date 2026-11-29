#!/bin/sh
# Still capture. Writes a PNG, then opens it in satty to annotate; satty saves
# over the same file and copies the annotation to the clipboard (wl-clipboard).
#   screenshot.sh region [delay]   -> pick an area with slurp (PRINT)
#   screenshot.sh output [delay]   -> the focused monitor (SHIFT + PRINT)
#
# delay = seconds to wait, counted down on screen before the shutter. It runs
# AFTER slurp picks the box, so a menu or hover state can be opened inside an
# already-chosen area (CTRL + PRINT). 0 (the default) captures at once.
# `ask` instead of a number opens a fuzzel box: Enter takes 1 s, typing any
# number wins.
set -eu

dir="$HOME/Pictures/Screenshots"
mode="${1:-region}"
delay="${2:-0}"

# fuzzel's dmenu mode returns the typed text when there is any, and the
# highlighted entry when the box is empty — so Enter alone means the common 1 s,
# and 7 means 7 s. Esc (rc 2) cancels the shot. Verified on fuzzel 1.15.0.
if [ "$delay" = ask ]; then
  delay="$(printf '1\n2\n3\n5\n10\n15\n20\n30\n' \
    | fuzzel --dmenu --prompt 'screenshot delay (s) > ' --placeholder 1 --lines 8)" || exit 0
  [ -n "$delay" ] || delay=1
fi

case "$delay" in
  '' | *[!0-9]*)
    echo "delay must be a whole number of seconds or 'ask', got: $delay" >&2
    exit 2
    ;;
esac

mkdir -p "$dir"

# hyprctl's own toasts need no notification daemon (none is running here, so
# notify-send would go nowhere). The last second is spent letting the final
# toast fade, so the countdown itself never lands in the frame.
countdown() {
  n="$1"
  if [ "$n" -ge 1 ]; then
    while [ "$n" -ge 2 ]; do
      hyprctl notify 1 1000 0 "screenshot in ${n}s" >/dev/null 2>&1 || true
      sleep 1
      n=$((n - 1))
    done
    hyprctl notify 1 400 0 "screenshot" >/dev/null 2>&1 || true
    sleep 1
  fi
}

# The filename is stamped at the shutter, not at keypress, so a delayed grab
# does not look like it was taken early.
case "$mode" in
  region)
    geometry="$(slurp)" || exit 0 # Esc in slurp = no screenshot
    countdown "$delay"
    out="$dir/$(date +%F_%H-%M-%S).png"
    grim -g "$geometry" "$out"
    ;;
  output)
    monitor="$(hyprctl monitors -j | python3 -c 'import json,sys; print(next(m["name"] for m in json.load(sys.stdin) if m["focused"]))')"
    countdown "$delay"
    out="$dir/$(date +%F_%H-%M-%S).png"
    grim -o "$monitor" "$out"
    ;;
  *)
    echo "usage: $0 [region|output] [delay-seconds]" >&2
    exit 2
    ;;
esac

# satty is GTK4, and its default GL renderer draws a completely black window on
# this NVIDIA box — EGL cannot create a screen here ("failed to create dri2
# screen"), so nothing renders. cairo is GTK4's software renderer and satty needs
# no GPU anyway. Verified side by side 2026-11-29: default renderer = black
# window, cairo = image plus toolbar. No effect on the PNG or the clipboard.
GSK_RENDERER=cairo exec satty --filename "$out"
