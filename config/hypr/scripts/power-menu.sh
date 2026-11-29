#!/bin/sh
# Power menu (SUPER + ESCAPE): fuzzel dmenu, no shell required.
set -eu

choice="$(printf '%s\n' lock logout reboot shutdown |
  fuzzel --dmenu --prompt 'power > ' --lines 4)" || exit 0

case "$choice" in
  lock) "$(dirname "$0")/lock.sh" ;;
  logout) hyprctl dispatch 'hl.dsp.exit()' ;;  # Lua config: legacy "dispatch exit" is rejected
  reboot) systemctl reboot ;;
  shutdown) systemctl poweroff ;;
esac
