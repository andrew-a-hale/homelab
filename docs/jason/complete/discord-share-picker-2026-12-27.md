# Discord screen share picker (2026-12-27)

Discord's "Make Selection" did nothing on Jason. `xdg-desktop-portal-hyprland`
and PipeWire were healthy; the problem was the custom picker configured in
`~/.config/hypr/xdph.conf`:

    custom_picker_binary = hyprland-preview-share-picker

`hyprland-preview-share-picker` 0.2.1 (AUR) cannot parse Hyprland 0.57.2's
monitor JSON (`unable to get monitors from hyprland socket: missing field \`id\``),
so its windows and outputs views fail to build and the picker shows nothing.
The built-in `hyprland-share-picker` opens normally.

**Decision:** drop `custom_picker_binary` and use the portal's built-in picker.
Config lives in `config/hypr/xdph.conf`; after deploying, restart
`xdg-desktop-portal-hyprland` and `xdg-desktop-portal` (and Discord if it still
holds the old portal session).
