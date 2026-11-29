# sbctl stale `/boot/vmlinuz-linux` entry — 2026-11-29

## Symptom

Every kernel/package upgrade ended with:

```
(37/37) Signing EFI binaries...
✓ Signed /boot/EFI/limine/BOOTIA32.EFI
✓ Signed /boot/EFI/limine/BOOTX64.EFI
failed signing /boot/vmlinuz-linux: /boot/vmlinuz-linux does not exist
error: command failed to execute correctly
```

## Cause

`/usr/share/libalpm/hooks/zz-sbctl.hook` runs `sbctl sign-all -g` after every
transaction. `sign-all` re-signs **every path in sbctl's database**, not what the
hook matched. Jason boots a Limine UKI (`/boot/EFI/Linux/arch_linux.efi`) and has
no separate kernel image — `/etc/mkinitcpio.d/linux.preset` is only a `.pacsave`,
so `/boot/vmlinuz-linux` has never existed on this layout. The database still held
an entry for it from the pre-UKI install.

Harmless to booting: Secure Boot is still in setup mode (no keys enrolled), so
nothing was actually being enforced.

## Fix

```
sudo sbctl remove-file /boot/vmlinuz-linux
sudo sbctl sign-all -g      # exit 0, no output beyond "already signed"
```

`sbctl list-files` now lists only `BOOTIA32.EFI` and `BOOTX64.EFI`. Do **not**
re-add `/boot/vmlinuz-linux`; if Secure Boot is ever enrolled here, sign the UKI
(`/boot/EFI/Linux/arch_linux.efi`) instead, after checking it does not race the
`limine-mkinitcpio-hook` deploy hook.
