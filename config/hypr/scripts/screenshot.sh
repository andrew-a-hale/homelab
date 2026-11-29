#!/bin/sh
# Still capture. Writes a PNG, then opens it in satty to annotate; satty saves
# over the same file and copies the annotation to the clipboard (wl-clipboard).
#   screenshot.sh region [delay]   -> pick an area with slurp (PRINT)
#   screenshot.sh output [delay]   -> the focused monitor (SHIFT + PRINT)
#
# delay = seconds to wait, counted down on screen before the shutter. It runs
# AFTER slurp picks the box, so a menu or hover state can be opened inside an
# already-chosen area (CTRL + PRINT). 0 (the default) captures at once.
set -eu

dir="$HOME/Pictures/Screenshots"
mode="${1:-region}"
delay="${2:-0}"

case "$delay" in
  '' | *[!0-9]*)
    echo "delay must be a whole number of seconds, got: $delay" >&2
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

exec satty --filename "$out"
