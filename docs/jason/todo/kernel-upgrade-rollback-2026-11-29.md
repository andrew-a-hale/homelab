# Jason: kernel upgrade 7.3.6 + rollback that actually rolls back (2026-11-29)

TODO: "Package updates on Jason: make the rollback a real one". Split out of the
2026-11-29 upgrade that upgraded `linux` 7.2.11 → 7.3.6 and `nvidia-open-dkms`
615.78.08 → 620.73.04. All measurements below are from **jason** that day.

## Already done (2026-11-29)

- `sbctl` database had `/boot/vmlinuz-linux`, a file that cannot exist on a Limine
  UKI layout, so every transaction ended in
  `failed signing /boot/vmlinuz-linux` — `sbctl remove-file` fixed it:
  [`../complete/sbctl-stale-kernel-path-2026-11-29.md`](../complete/sbctl-stale-kernel-path-2026-11-29.md)
- Boot menu trimmed to two entries (`Arch → linux`, `Arch → Snapshots → 16`):
  `FIND_BOOTLOADERS=no` in `config/limine/zz-jason.conf` dropped the redundant
  `/EFI fallback` item:
  [`../complete/boot-menu-two-entries-2026-11-29.md`](../complete/boot-menu-two-entries-2026-11-29.md)

## The state this left

- The UKI on disk is 7.3.6, DKMS built the 620.73.04 nvidia modules into it, but
  the machine has not rebooted yet — the running kernel is still 7.2.11 and
  `nvidia-smi` reports `Driver/library version mismatch` (userspace 620 vs loaded
  module 615). Nothing else is pending: no `.pacnew` blocks a boot.
- The rollback entry is snapshot **16, 2026-11-11**, and its copied UKI is the
  7.2.11 kernel. Booting it recovers the old kernel *and* an 18-day-old root
  filesystem — not "undo last night's kernel update".
- Nothing snapshots pacman here (`snap-pac` is not installed), so that entry only
  moves when someone runs `snapper -c root create` by hand.

## Tasks

### 1. Reboot and verify 7.3.6

`uname -r` → `7.3.6-arch1-1`, `nvidia-smi` reports 620.73.04, DP-1 still portrait
(`transform=3`), DP-2 144 Hz, LUKS prompt appears, tailnet SSH and
`amp --no-tui reaching tom/ralph` still work.

### 2. Make the rollback a pre-update state

```
sudo snapper -c root delete 16                       # frees its 267 MiB UKI copy
sudo snapper -c root create -d known-good-7.3.6      # watcher rewrites the entry
```

Order matters: /boot is 1022 MiB and 522 MiB used (two 265 MiB UKIs) against a 70%
ceiling, so the old copy has to go before a new one can be written. Usage stays
~51% after the swap.

Then the update ritual is: `sudo snapper -c root create -d pre-update` →
`sudo pacman -Syu` → reboot when `linux`/`nvidia-*`/`dkms`/`mesa` changed.

Recovery if a new kernel misbehaves: boot `Snapshots → <pre-update>`, then
`sudo snapper -c root rollback <ID>`, `sudo limine-snapper-restore --kernels <new-ID>`,
`sudo reboot`.

### 3. Optional — shrink the UKIs 265 MiB → ~100 MiB

The initramfs is 247 MiB: a 165 MiB *uncompressed* early archive of already-`.zst`
firmware plus an 82 MiB zstd main archive. ~105 MiB of the early archive is
`nvidia/ga102|tu102/gsp/*`, which arrives via the **nouveau** module that the `kms`
hook adds because it matches `10de:2488`. nouveau is never used, and the card is
GA104 — those blobs are for GPUs this machine does not have. The main archive also
carries `nvidia/620.73.04/{gsp,ucodes}_*.bin` (103 MiB raw, includes tu10x).

A test build with `-S kms` produced a 96 MiB initramfs (nvidia modules still in,
nouveau + amdgpu firmware gone). Not applied yet: it is boot-critical and drops
early KMS — acceptable here (no plymouth, the LUKS prompt is on the plain console).
If applied: drop `kms` from `HOOKS` in `/etc/mkinitcpio.conf`, `sudo limine-update`,
reboot, and then `MAX_SNAPSHOT_ENTRIES=2` in `config/limine/zz-jason.conf` so two
kernel versions can be rolled back to.

### 4. Optional — automate the pre-update snapshot

`snap-pac` takes a pre/post snapshot per pacman transaction. Caveat: its newest
snapshot is the *post* one, which is what the boot entry would show, so it needs
`EXCLUDE_SNAPSHOT_TYPES="post"` tuning (in `/etc/limine-snapper-sync.conf`) to keep
the rollback entry pointing at the pre-upgrade state.

### 5. Housekeeping, not urgent

- 9 `.pacnew` files (`mkinitcpio.conf`, `pacman.conf`, `locale.gen`,
  `faillock.conf`, tpm2 fapi profiles, walker config, `conf.d/wireless-regdom`,
  `makepkg.conf.d/fortran.conf`).
- 1441 packages cached in `/var/cache/pacman/pkg`; `sudo paccache -rk2` if the space
  matters (root fs is 48% used).
- `/etc/mkinitcpio.d/linux.preset.pacsave` is leftover from the UKI move — the
  Limine hook builds the UKI, so that file is dead weight, not a missing config.
