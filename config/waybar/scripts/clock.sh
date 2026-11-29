#!/bin/sh
# waybar clock: date/time text, and `cal -3` (last, this, next month) as the
# hover tooltip, printed as waybar custom-module JSON.
#
# Why not the built-in clock module: its {calendar} renders one month (or a
# whole year), never three, and on this box its GTK tooltip window sometimes
# collapses to an empty ~20x20 black box on one bar until waybar restarts
# (Hyprland 0.56.2 + waybar 0.16.0, 2026-11-29). A custom module's tooltip is
# plain text from here, so what `cal` prints is what you get.
#
# <tt> keeps cal's 20-char month columns aligned (JetBrainsMono), and today's
# day number is wrapped in bold so the middle month still reads like the
# old calendar tooltip.
set -eu

text=$(date '+%a %d %b  %H:%M')
today=$(date '+%-d')

cal3=$(cal -3 | awk -v d="$today" '
  # cal -3 columns: months 1-20, 23-42, 45-64. Highlight today only in the
  # middle (current) month, and only as a whole day cell: day 2 must not hit
  # the 2 inside 12.
  {
    line = $0
    if (d + 0 > 0 && length(line) >= 42) {
      pre  = substr(line, 1, 22)
      mid  = substr(line, 23, 20)
      post = substr(line, 43)
      if (match(mid, "(^|[^0-9])" d "([^0-9]|$)")) {
        cell = substr(mid, RSTART, RLENGTH)
        hit  = cell
        sub(d, "<b>" d "</b>", hit)
        mid = substr(mid, 1, RSTART - 1) hit substr(mid, RSTART + RLENGTH)
      }
      line = pre mid post
    }
    print line
  }')

# cal pads the 6th week row with blanks; drop trailing blank lines so the
# tooltip has no dead space at the bottom.
cal3=$(printf '%s\n' "$cal3" | sed -e '/^[[:space:]]*$/d' -e 's/[[:space:]]*$//')

jq -cn --arg text "$text" --arg cal "$cal3" \
  '{text: $text, tooltip: ("<tt>" + $cal + "</tt>")}'
