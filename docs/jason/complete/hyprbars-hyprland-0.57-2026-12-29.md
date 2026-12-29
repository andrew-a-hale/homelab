# hyprbars failed to build on Hyprland 0.57 — boot config error (2026-12-29)

## What happened

On boot after the 2026-12-29 Hyprland 0.57.2-6 update, the session showed a
Hyprland/hyprpm error and no hyprbars. `hyprpm list` reported every plugin
`failed to build`; `hyprpm reload` said `headers are not up-to-date, please run
hyprpm update`; `hyprctl plugin list` was empty.

## Cause

The `hyprland-plugins` repository was pinned to tag `v0.56.0` while the installed
Hyprland is `0.57.2` (upgraded 2026-11-29, rebuilt 2026-12-29). `hyprpm update`
refreshed headers for 0.57.2 but rebuilt the v0.56.0 plugin sources against them,
so all four plugins failed and no plugin could load. `autostart.lua`'s
`hyprland.start` hook then ran `hyprpm reload -n` and surfaced the failure; the
config itself was fine (`hyprland --verify-config` → `config ok`,
`hyprctl configerrors` empty).

## Fix

Moved the plugin repo pin to the matching upstream tag:

```sh
hyprpm remove https://github.com/hyprwm/hyprland-plugins
hyprpm update                                    # headers for 0.57.2
hyprpm add https://github.com/hyprwm/hyprland-plugins v0.57.0
hyprpm enable hyprbars
hyprpm reload -n && hyprctl reload
```

All four plugins built; only `hyprbars` is enabled (`hyprbars.so` loaded).
`config/README.md` now records that the pin must match Hyprland's major.minor and
the upgrade procedure.

## Verified

- `hyprpm list` → `hyprbars` enabled, not failed; repo `rev = 'v0.57.0'`.
- `hyprctl plugin list` → `Plugin hyprbars by Vaxry`.
- `hyprctl configerrors` → empty; `hyprland --verify-config` → `config ok`.
- `hyprctl getoption plugin:hyprbars:bar_color` → `set: true`.
