# Boot menu: exactly two entries — 2026-11-29

## Ask

One current entry, one rollback. Not a third "EFI fallback" entry.

## What was there

`/boot/limine.conf` had three top-level entries:

- `Arch` → `linux` (current UKI, 7.3.6)
- `Arch` → `Snapshots` → `16 │ 2026-11-11` (rollback)
- `/EFI fallback` → `boot():/EFI/BOOT/BOOTX64.EFI`, added by `limine-install`
  because `FIND_BOOTLOADERS=yes` in `zz-jason.conf`. That path is Limine's own
  firmware fallback copy, so the entry only ever booted Limine again.

## Fix

1. `FIND_BOOTLOADERS=no` in `config/limine/zz-jason.conf` → deployed to
   `/etc/limine-entry-tool.d/`, so `limine-install` stops adding the entry
   (`/usr/bin/limine-install:522`). `ENABLE_LIMINE_FALLBACK=yes` is untouched:
   `/boot/EFI/BOOT/BOOTX64.EFI` is still written and signed, it is just not a
   menu item anymore.
2. It does not *remove* an existing entry, and `limine-entry-tool
   --remove-efi-path 'boot():/EFI/BOOT/BOOTX64.EFI'` did nothing. Deleted the
   block from `/boot/limine.conf` by hand (backup: `/boot/limine.conf.bak-2026-11-29`).

Verified with `limine-entry-tool --tree 3`:

```
Arch
├─ linux          (7.3.6-arch1-1)
└─ Snapshots
   └─ 16 │ 2026-11-11 23:32:36
```

## The rollback entry, and what keeps it useful

The rollback entry is whatever the newest snapper snapshot is — `limine-snapper-sync`
takes it from `/etc/limine-snapper-sync.conf` + `MAX_SNAPSHOT_ENTRIES` in
`zz-jason.conf` and copies that snapshot's UKI to
`/boot/<machine-id>/limine_history/`. Nothing here snapshots pacman
automatically (`snap-pac` is not installed), so the newest snapshot is only as
fresh as the last manual `snapper -c root create`.

Today that is **2026-11-11**, i.e. 18 days stale, and its UKI is the 7.2.11 kernel.
Booting it recovers the old kernel but also the Nov 11 root filesystem — not the
"undo last night's kernel update" the entry is there for.

To keep it fresh, snapshot before a kernel upgrade:

```
sudo snapper -c root create -d pre-kernel-update
```

`limine-snapper-sync` (with the `limine-snapper-watcher` running) rewrites the
entry within a second. /boot is 51% used of a 70% ceiling, so a *second* snapshot
UKI (266 MiB) does not fit while the 2026-11-11 one is still there — delete
snapshot 16 first (`sudo snapper -c root delete 16`), which releases its copied
UKI, then create the new one.

Not done: installing `snap-pac` to take a pre/post snapshot per pacman
transaction automatically. It is the tidy version of the manual step above, but
its newest snapshot is the *post* one, so it needs `EXCLUDE_SNAPSHOT_TYPES` tuning
to make the boot entry be the pre-upgrade state.

## Why the UKIs are 265 MiB each

Measured 2026-11-29 on the 7.3.6 UKI (264,776,760 B): `.linux` 17 MiB, `.initrd`
247 MiB. That initrd is an *uncompressed* early cpio of 165 MiB plus a
zstd-compressed 82 MiB main archive. The 165 MiB is firmware that is already
`.zst` on disk, so it is copied verbatim: `nvidia/ga102|tu102/gsp/*` GSP blobs
(~110 MiB, 51.7 + 26.3 + 14 + 13). Those arrive via the **nouveau** module, which
`/usr/lib/initcpio/install/kms` adds because it matches the GPU's PCI ID — nouveau
is never used here, and the card is GA104, not GA102/TU102. The main archive
carries the real driver firmware, `nvidia/620.73.04/{gsp,ucodes}_*.bin` (103 MiB raw).

A test build with `-S kms` (skipping that hook) produced a 96 MiB initramfs instead
of 247 MiB — no nouveau or amdgpu modules/firmware, nvidia modules still in.
Not applied: it is a boot-critical config change and removes early KMS (nothing
here needs it — no plymouth, the LUKS prompt is on the plain console), so it is an
optional follow-up rather than a pre-reboot change.
