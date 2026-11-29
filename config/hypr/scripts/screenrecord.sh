#!/bin/sh
# Screen recording toggle (ALT + PRINT). gpu-screen-recorder finishes and writes
# its file on SIGINT, so the same script starts and stops it.
set -eu

dir="$HOME/Videos/recordings"
mkdir -p "$dir"

# hyprctl's toasts, not notify-send: no notification daemon runs on this box.
say() { hyprctl notify "$1" "${2:-3000}" 0 "$3" >/dev/null 2>&1 || true; }

# `pgrep -x` cannot see this process: the name is 19 characters and the kernel
# truncates comm to 15 ("gpu-screen-reco"), so -x matched nothing and the toggle
# could never stop a recording — every ALT + PRINT started another one. Match the
# head of the command line instead ('^' keeps the shell running this script out).
running() { pgrep -f '^gpu-screen-recorder' >/dev/null 2>&1; }

if running; then
  pkill -INT -f '^gpu-screen-recorder'
  say 2 3000 "recording stopped"
  exit 0
fi

# -c mp4, screen capture at 60 fps, audio from the default output monitor.
# ponytail: whole screen only; add -w region with a slurp geometry if a
# window/region recorder is ever needed.
log="$dir/.gpu-screen-recorder.log"
gpu-screen-recorder -w screen -f 60 -a "default_output" -c mp4 \
  -o "$dir/$(date +%F_%H-%M-%S).mp4" >"$log" 2>&1 &
pid=$!

# gsr either records or dies within a second. It used to die with no feedback at
# all, so ALT + PRINT looked like a dead key. The usual cause is a driver /
# userspace mismatch, where EGL falls back to llvmpipe and gsr refuses to start —
# name that case, because "reboot" is the fix; otherwise quote a short error.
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
