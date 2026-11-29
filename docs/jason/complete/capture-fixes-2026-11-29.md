# Jason: capture was broken three ways — 2026-11-29

Follow-up to [the delayed-capture work](screenshot-delay-2026-11-29.md). The
report was "not sure it's working for me", and all three complaints were real.

## 1. `CTRL + PRINT` still waited 5 s with no prompt — my deploy miss

The `ask` version of the bind was edited into `config/hypr/binds.lua` and then
never copied to `~/.config/hypr/binds.lua`; only the *script* was copied. Hyprland
was faithfully running the older `region 5`. My check (`hyprctl binds -j` shows
five `PRINT` binds) proved the binds existed, not what they ran — the Lua
dispatcher hides its argument as `__lua 97`, so a bind can be present and stale at
the same time.

Rule for this repo, since it is copy-deploy and not symlinked: **copy every file
the change touches, then diff live against the repo.** Verified now:

```
$ grep PRINT ~/.config/hypr/binds.lua
hl.bind("CTRL + PRINT",         ... " region ask")
hl.bind("CTRL + SHIFT + PRINT", ... " output ask")
```

## 2. satty opened a black window — NVIDIA module/userspace mismatch (reboot pending)

`SHIFT + PRINT` produced a black window and `PRINT` seemed to do nothing at all
(same window, unreadable). Captured the window with `grim`: fully black.

| | |
|---|---|
| running kernel module | `615.78.08` (`/proc/driver/nvidia/version`) |
| installed `nvidia-utils` / `nvidia-open-dkms` | `620.73.04` |
| satty's stderr | `MESA-EGL: egl: failed to create dri2 screen` |
| installed / running kernel | `7.3.6-arch1-1` / `7.2.11-arch1-1` |

Both packages were upgraded at 10:29 today. The DKMS module for 620.73.04 is
already built for both kernels (`dkms status`), so **the fix is the reboot that is
already pending** — nothing to rebuild.

satty never needed a GPU, so the script now renders it with GTK4's software
renderer: `GSK_RENDERER=cairo exec satty --filename "$out"`. Measured side by side
on the same PNG: default renderer = black window, `cairo` = image and full
toolbar. This also covers any future driver-mismatch window.

**The same fault makes `SUPER + F` (nautilus) open a blank window** — same blank
black client area, and `GSK_RENDERER=cairo nautilus` renders sidebar and files
normally. Nothing was changed for nautilus: the app is fine, the driver pairing is
not, and the reboot below is the fix. If it has to work before that reboot:
`hl.env("GSK_RENDERER", "cairo")` in `config/hypr/hyprland.lua` does it for every
GTK4 app — at the cost of software rendering everywhere, so it is not in the file.

## 3. `ALT + PRINT` did nothing, and could never have stopped a recording

Two separate faults:

- **No feedback.** `gpu-screen-recorder` (gsr) refuses to start while OpenGL is on
  llvmpipe — `gsr error: your opengl environment is not properly setup ... using
  llvmpipe` — and the script exited silently. Now it waits a second, and on death
  shows a toast: *"recording failed: GL fell back to llvmpipe, NVIDIA driver and
  kernel module disagree"*. Same reboot fixes the cause; the toast means it is
  never mute again.
- **The stop half was dead code.** `pgrep -x gpu-screen-recorder` can never match:
  the name is 19 characters and the kernel truncates `comm` to 15
  (`gpu-screen-reco`), so `pgrep`/`pkill -x` silently found nothing and every
  `ALT + PRINT` started *another* recorder instead of stopping the first. Now
  `pgrep -f '^gpu-screen-recorder'` — anchored, so the shell running the script
  does not match itself.

## 4. Recording indicator: red `REC` left of the clock

`custom/recording` in `config/waybar/config.jsonc`, `modules-center`:
`["custom/recording", "custom/clock"]`.

- `exec: pgrep -f '^gpu-screen-recorder' >/dev/null && echo '● REC'`, interval 2 s,
  so idle prints nothing and the bar is unchanged (no padding of its own — the
  clock's 10px provides the gap).
- `#custom-recording { color: #f7768e; }` in `config/waybar/style.css`.
- `on-click` runs the same toggle script, so the dot can also stop a recording.

Verified with `grim`: red `● REC` appears immediately left of `Sun 29 Nov 12:36`
while a process with that `argv[0]` runs, and the idle bar is pixel-identical to
before.

## Lock folded into the repo (`lock.sh`)

`SUPER + CTRL + L` ran `~/.config/hypr/scripts/lock.sh`, which existed only on the
machine; the repo copy of `binds.lua` said bare `hyprlock`. The script is now
`config/hypr/scripts/lock.sh` and the bind uses it, via `home ..` like the other
script paths. `power-menu.sh`'s `lock` entry pointed at bare `hyprlock` too — it
now calls the same script, so the power menu also flushes the gpg-agent cache
(`gpgconf --reload gpg-agent`; a reload flushes where RESET does not).

Repo and live are byte-identical for `binds.lua`, `lock.sh` and `power-menu.sh`
(diffed, not assumed).

## 4. Region captures: satty panicked and never appeared

`PRINT` and `CTRL + PRINT` (both region) showed no editor, while `SHIFT + PRINT`
and `CTRL + SHIFT + PRINT` (both whole-monitor) worked. The difference was never
satty's launch — it was the *image*: satty 0.23.0 panics before drawing when its
GTK toplevel is tiled larger than the image.

```
thread 'main' panicked at src/femtovg_area/imp.rs:895:14:
background image is uploaded before drawing layers
```

Reproduced by hand with plain PNGs on the same monitor, `GSK_RENDERER=cairo`:

| image | plain | `--floating-hack` |
|---|---|---|
| 320x240 / 200x200 / 100x80 / 100x100 | **core dump** | — |
| 320x240 | **core dump 2/2** | **ok 3/3** |
| 400x300, 512x512, 800x600, 2960x1080 | ok | ok |

This layout tiles satty to roughly half a monitor (~941x1026), so a small crop is
zoomed ~2.5-3x to fit and the panic fires; a full-monitor grab does not. Hence
"region broken, monitor fine".

**Fix: `satty --floating-hack`** — a floating window sized near the image, so no
zoom-to-fit and no panic. It also matches what an annotator should be: an overlay,
not a tile. Annotator windows are now `floating=True` at 954x240 for a 320x240
crop, image drawn at 1:1 with the full toolbar.

## 5. Nothing is silent any more: `.screenshot.log`

Region captures failed repeatedly with no trace, which is why this took three
rounds. `screenshot.sh` now appends one line per stage to
`~/Pictures/Screenshots/.screenshot.log` — delay asked, slurp result, grim
result, satty start and **satty's exit code** (satty no longer `exec`d, so its
status is recorded). Cancelled slurp, empty geometry and failed grim each log
their own reason instead of exiting quietly.

```
2026-11-29_12:53:12 267331 region slurp='200,200 320x240' delay=0
2026-11-29_12:53:12 267331 region png=/home/andy/Pictures/Screenshots/2026-11-29_12-53-12.png satty=start
```

## 6. `ALT + PRINT` still cannot record: driver, not script

`gpu-screen-recorder` refuses to start while OpenGL is on llvmpipe —
`gsr error: your opengl environment is not properly setup ... using llvmpipe`. That
is the same 615-module / 620-userspace mismatch as satty's black window, and no
script change can record through it: **the reboot is the fix.** What the script
can do, it now does — a failure toast naming the mismatch, and no red `REC` dot
when nothing is recording.

It is not an encoder problem, so `-encoder` cannot be traded for a working
recording. gsr dies in **capture**, before encoding:

```
$ gpu-screen-recorder -w screen -f 30 -c mp4 -encoder cpu -fallback-cpu-encoding yes -o /tmp/rec-cpu.mp4
gsr warning: gsr_egl_create_display_from_card failed: eglInitialize failed for /dev/dri/card1
gsr error: failed to load opengl          → rc=1, no file
```

The reboot is prepared, checked rather than assumed: `dkms status` has
nvidia/620.73.04 built for 7.3.6-arch1-1, `modinfo -k 7.3.6-arch1-1 nvidia` says
`version: 620.73.04`, and the UKI (`/boot/EFI/Linux/arch_linux.efi`, rebuilt 10:31)
carries `usr/lib/modules/7.3.6-arch1-1/updates/dkms/nvidia*.ko.zst` — so the
boot's early-KMS modules match userspace instead of repeating the mismatch.

Only alternative before the reboot: a recorder that does not touch EGL, i.e.
`wf-recorder` with software `libx264`. It is not installed and not on
[`whitelist.md`](../whitelist.md) (which lists gpu-screen-recorder), so it would be
a second recorder for the hour before a reboot — not worth adding unless recording
is needed today.

## 7. Recording: three modes, and what gsr actually records (2026-11-29)

After the reboot (§ still-pending below) gsr records again. The key map is now
explicit, and one real bug surfaced on the way: the old `-w screen` means *"the
first monitor found"* (man page), which on this box is **DP-1**, the portrait
screen — not the one being worked on, and not a choice that survives replugging.

| Bind | Mode | gsr command |
|---|---|---|
| `ALT + PRINT` | `region` | `-w WxH+X+Y` from `slurp -f '%w %h %x %y'` |
| `CTRL + ALT + PRINT` | `pick` | `-w <monitor of the workspace picked in fuzzel>` |
| `CTRL + ALT + SHIFT + PRINT` | `focused` | `-w <focused monitor>` |

Any of the three stops a recording that is already running. `SUPER + PRINT` is
unbound — Omarchy had a colour picker there.

**gsr cannot record a workspace.** Its capture sources are monitor, region,
window, portal and camera, so `pick` resolves the chosen workspace to its monitor
and records that. fuzzel runs with `--index`, which returns the index of the
chosen line rather than its text, so a typed filter cannot smuggle a bogus
monitor name into `-w`.

### What a region means to gsr (measured, not assumed)

- **`-region` is deprecated:** the region goes in `-w` itself — `-w 800x600+100+100`
  (`-w region -region ...` still parses, but warns).
- **The offsets are global screen coordinates.** Recording `400x200+30+0` and
  comparing the frame against a `grim` of global `y=0` gave mean absolute
difference **1.21**; the same against the screen-bounding-box reading gave
  **41.11**. Global it is.
- **They must be non-negative.** `-w 800x600+1900-190` is rejected outright:
  `invalid value for option -region`. DP-1 starts at `y=-190`, so **the top
  190 px of DP-1 cannot be recorded at all**. The script refuses with a toast
  instead of silently recording a band 190 px off. Fixing it properly is a
  monitor decision: aligning DP-1 to `y=0` in `config/hypr/monitors.lua` puts
every pixel at a non-negative coordinate.

Region recordings were verified end to end: `-w 300x200+100+100` with a stubbed
slurp produced a 300x200 h264 file, and `-w DP-2` produced 1920x1080. Each run
writes its own `start ...` line into `~/Videos/recordings/.gpu-screen-recorder.log`,
so what a file covered is answerable afterwards.

## Done: the reboot

Rebooted 2026-11-29 ~13:05. `nvidia-smi` works and reports `620.73.04`, so the
module/userspace mismatch is gone: gsr records, nautilus draws, satty's GL path is
available again (it stays on `cairo` — an annotator needs no GPU). The panics in §4
were unrelated to the driver and are fixed by `--floating-hack`.

## Still open

- **`DP-1` at `y=-190`** means the top 190 px of that screen cannot be recorded as
  a region (gsr rejects negative offsets, §7). Align DP-1 to `y=0` in
  `config/hypr/monitors.lua` to remove the dead band.
