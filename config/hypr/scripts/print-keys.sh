#!/bin/sh
# SUPER + PRINT: what the whole PRINT family does, as a fuzzel list.
#
# The rows are read out of docs/jason/binds.md — the file this repo treats as the
# source of truth for binds — so a key added there shows up here without a second
# copy to forget. Esc (or Enter on any row) just closes the list; nothing is run.
set -eu

doc="$HOME/projects/homelab/docs/jason/binds.md"

# Everything between "## Capture" and the next "## ", one line per bind:
# backticks stripped, notes cut down so a row stays legible in a 40-char window.
list="$(
  awk '
    /^## Capture[ \t]*$/ { capture = 1; next }
    capture && /^## /    { exit }
    capture && /^\|/ {
      n = split($0, f, "|")
      if (n < 4) next
      bind = f[2]; act = f[3]
      gsub(/`/, "", bind); gsub(/`/, "", act)
      gsub(/^[ \t]+|[ \t]+$/, "", bind); gsub(/^[ \t]+|[ \t]+$/, "", act)
      if (bind == "" || bind == "Bind" || bind ~ /^-+$/) next
      sub(/;.*/, "", act)
      if (length(act) > 70) act = substr(act, 1, 67) "..."
      printf "%-27s %s\n", bind, act
    }
  ' "$doc" 2>/dev/null || true
)"

if [ -z "$list" ]; then
  list="$(printf '%s\n' \
    "PRINT                       region screenshot -> satty" \
    "CTRL + PRINT                region screenshot, delay asked first" \
    "SHIFT + PRINT               focused monitor -> satty" \
    "CTRL + SHIFT + PRINT        focused monitor, delay asked first" \
    "ALT + PRINT                 record a region picked with slurp" \
    "CTRL + ALT + PRINT          record the monitor of a workspace you pick" \
    "CTRL + ALT + SHIFT + PRINT  record the focused monitor")"
fi

# A read-only list: fuzzel's dmenu mode is the cheapest overlay that closes on
# Esc. The output is discarded on purpose.
printf '%s\n' "$list" \
  | fuzzel --dmenu --prompt 'PRINT keys > ' --lines 12 --width 100 >/dev/null || true
