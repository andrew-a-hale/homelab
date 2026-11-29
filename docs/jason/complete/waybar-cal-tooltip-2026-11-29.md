# waybar clock: `cal -3` tooltip instead of the built-in calendar — 2026-11-29

**Decision.** The top-bar clock is a waybar *custom* module
(`custom/clock` → `~/.config/waybar/scripts/clock.sh`) whose tooltip is
`cal -3` — last month, this month, next month, with today's day number in bold.
The built-in `clock` module's `{calendar}` tooltip is gone.

## Why

Two reasons, one of them a bug:

1. **`{calendar}` only ever shows one month.** Its `calendar.mode` is
   `"month"` or `"year"`; there is no three-month mode. `cal -3` is the shape
   that was wanted.
2. **The built-in tooltip was unreliable.** On this box (Hyprland 0.56.2,
   waybar 0.16.0, two bars: `DP-2` landscape 0x0 and `DP-1` portrait at
   1920x-190) the GTK calendar tooltip on one bar had collapsed to an empty
   ~20x20 black box — reproduced on `DP-2` while `DP-1` rendered the full
   month. `systemctl --user restart waybar` was the only cure; hovering again,
   alternating bars, `hyprctl reload` and `dpms off/on` did not bring it back.
   A custom module's tooltip is a plain string handed to waybar, so it does not
   depend on that GTK tooltip widget behaving.

Neither cause was ever confirmed at the GTK/waybar source level — only the
symptom and the workaround were measured.

## How it works

`scripts/clock.sh` prints one line of waybar JSON
(`"return-type": "json"`, `"interval": 5`):

- `text` — `date '+%a %d %b  %H:%M'`, same string the built-in module showed.
- `tooltip` — `<tt>` + `cal -3` + `</tt>`, so the 20-char month columns line up
  in JetBrainsMono. Pango preserves runs of spaces, so `cal`'s alignment
  survives markup. `awk` bolds today's number, and only inside the middle
  month's character range (columns 23–42), so day `2` cannot hit the `2` in
  `12` and October's `29` is not bolded on the 29th. Trailing blank lines from
  `cal`'s padded 6th week row are stripped so the tooltip has no dead space at
  the bottom.

Both bars get it: there is one waybar config and one script, and the module is
in `modules-center`, which every bar renders. `style.css` moved its padding
rule from `#clock` to `#custom-clock`.

## Files

- `config/waybar/scripts/clock.sh` (new, executable) → `~/.config/waybar/scripts/`
- `config/waybar/config.jsonc` — `clock` module replaced by `custom/clock`
- `config/waybar/style.css` — `#clock` → `#custom-clock`

Deploy is the usual copy from `config/README.md` (`cp -a config/waybar
~/.config/`), then `systemctl --user restart waybar`.

## Verified

`grim` screenshots of both outputs with the pointer parked on each clock
(`hyprctl dispatch "hl.dsp.cursor.move({x=..,y=..})"`): three months side by
side, columns aligned, `29` bold in November, on `DP-1` and `DP-2` alike. The
minute rolled over 12:18 → 12:19 while watching, and waybar's journal has no
new errors.
