#!/bin/sh
# Screen recording toggle. gpu-screen-recorder finishes and writes its file on
# SIGINT, so the same script starts and stops it — any mode pressed while a
# recording is running stops that recording.
#   screenrecord.sh region    -> an area picked with slurp          (ALT + PRINT)
#   screenrecord.sh pick      -> the monitor showing a workspace picked in fuzzel
#                                                                (CTRL + ALT + PRINT)
#   screenrecord.sh focused   -> the focused monitor  (CTRL + ALT + SHIFT + PRINT,
#                                and the default when no mode is given)
#
# gsr cannot record a workspace: its capture sources are a monitor, a region, a
# window, the portal or a camera (man gpu-screen-recorder.1). "Record this
# workspace" is therefore resolved to the monitor that workspace lives on.
set -eu

dir="$HOME/Videos/recordings"
mode="${1:-focused}"
mkdir -p "$dir"
log="$dir/.gpu-screen-recorder.log"

# hyprctl's toasts, not notify-send: no notification daemon runs on this box.
say() { hyprctl notify "$1" "${2:-3000}" 0 "$3" >/dev/null 2>&1 || true; }

# `pgrep -x` cannot see this process: the name is 19 characters and the kernel
# truncates comm to 15 ("gpu-screen-reco"), so -x matched nothing and the toggle
# could never stop a recording — every press started another one. Match the head
# of the command line instead ('^' keeps this script's own shell out).
running() { pgrep -f '^gpu-screen-recorder' >/dev/null 2>&1; }

if running; then
  pkill -INT -f '^gpu-screen-recorder'
  say 2 3000 "recording stopped"
  exit 0
fi

out="$dir/$(date +%F_%H-%M-%S).mp4"

# Start gsr and report what happened. It either records or dies within a second;
# the usual death is a driver/userspace mismatch, where EGL falls back to
# llvmpipe and gsr refuses to start, so name that case — "reboot" is the fix.
start() {
  # Record what is being captured into the same log gsr writes to, appended so
  # "what did that recording cover?" is answerable afterwards.
  printf '%s start %s\n' "$(date +%F_%H:%M:%S)" "$*" >>"$log"
  gpu-screen-recorder "$@" -f 60 -a default_output -c mp4 -o "$out" >>"$log" 2>&1 &
  pid=$!
  sleep 1
  if ! kill -0 "$pid" 2>/dev/null; then
    if grep -qi llvmpipe "$log" 2>/dev/null; then
      say 2 9000 "recording failed: GL fell back to llvmpipe, NVIDIA driver and kernel module disagree"
    else
      first="$(grep -m1 -i 'error' "$log" 2>/dev/null | cut -c1-120 || true)"
      say 2 9000 "recording failed: ${first:-see $log}"
    fi
    exit 1
  fi
  say 4 2000 "recording"
}

case "$mode" in
  region)
    # slurp's %w/%h/%x/%y are the pieces of gsr's region string, and its man page
    # calls that format "compatible with tools such as slop and slurp". Two
    # traps, both measured on 6.2.0:
    #   * -region is deprecated: the region goes in -w itself, `-w 800x600+100+100`
    #     (`-w region -region ...` still parses but warns).
    #   * the offsets are GLOBAL screen coordinates and must be non-negative:
    #     "+-190" is rejected as invalid. Verified which space it uses by
    #     recording 400x200+30+0 and comparing the frame: it matched a grim of
    #     global y=0 (mean diff 1.21) and not the screen-bounding-box reading
    #     (41.11). So a selection starting above y=0 has no valid encoding —
    #     DP-1 here begins at y=-190, and its top 190 px cannot be recorded.
    #     Refuse rather than silently record a different 190 px band.
    geom="$(slurp -f '%w %h %x %y')" || exit 0 # Esc in slurp = no recording
    [ -n "$geom" ] || exit 0
    set -- $geom
    [ $# -eq 4 ] || exit 0
    if [ "$3" -lt 0 ] || [ "$4" -lt 0 ]; then
      say 2 9000 "region recording: selection starts above y=0, gsr cannot take a negative offset"
      exit 1
    fi
    start -w "${1}x${2}+${3}+${4}"
    ;;
  pick)
    # fuzzel --index returns the index of the chosen line, not the line itself,
    # so a typed filter cannot smuggle a bogus monitor name through.
    map="$(hyprctl workspaces -j | python3 -c '
import json, sys
ws = [w for w in json.load(sys.stdin) if w.get("type") == "normal"]
ws.sort(key=lambda w: w["id"])
for w in ws:
    n = w["windows"]
    title = (w.get("lastwindowtitle") or "").strip()[:40]
    label = "ws %s · %s · %d window%s%s" % (
        w["id"], w["monitor"], n, "" if n == 1 else "s", (" · " + title) if title else "")
    print("%s\t%s" % (label, w["monitor"]))
')"
    [ -n "$map" ] || exit 0
    idx="$(printf '%s\n' "$map" | cut -f1 \
      | fuzzel --dmenu --index --prompt 'record workspace > ' --lines 10)" || exit 0
    case "$idx" in '' | *[!0-9]*) exit 0 ;; esac
    monitor="$(printf '%s\n' "$map" | sed -n "$((idx + 1))p" | cut -f2)"
    [ -n "$monitor" ] || exit 0
    start -w "$monitor"
    ;;
  focused)
    monitor="$(hyprctl monitors -j | python3 -c 'import json,sys; print(next(m["name"] for m in json.load(sys.stdin) if m["focused"]))')"
    start -w "$monitor"
    ;;
  *)
    echo "usage: $0 [region|pick|focused]" >&2
    exit 2
    ;;
esac
