# Lean into Proton Pass: organized vaults, no `pass` (2026-12-29)

**Status:** done 2026-12-29. Supersedes the todo brief of the same name. Source:
`docs/security/README.md`, `docs/backups/README.md`.

## Why

The old two-store split (Proton Pass for humans, GPG `pass` for machine tokens)
left Jason with a second set of credentials in `~/.password-store` (100 entries,
mostly an old `pass.csv` export), a git remote that no longer exists
(`andrew-a-hale/pass` → 404), and a one-off `services/jason/pass-sync.py` that
printed passwords to stdout. Proton Pass CLI (`pass-cli`) now gives scripts
scoped token access, and the Proton Drive CLI can run headless from its own
app-data session, so `pass` can go completely.

## Final layout (Proton Pass)

| Vault | Contents |
|---|---|
| `Personal` | personal accounts (100+ logins; untouched except homelab duplicates removed) |
| `Homelab` | `qBittorrent`, `NZBGeek` (+ hidden `apikey`), `XS News`, `Jellyfin`, `Jellyfin (Callum)`, `Router (D-Link DSL-X1852E)`, `Cloudflare`, `Namecheap`, `tom raspi bot` |
| `Dev` | `OpenRouter`, `Brave Search`, `OpenCode`, `OpenCode Go` (custom items, hidden `apikey` field) |

- `qBittorrent` merges the old `bittorrent` + `nzb` duplicates into one login
  (username `andy`, URLs `http://ralph/bt` + `http://ralph/nzb`, since nginx uses
  the same basic auth password for both).
- `Jellyfin` merges the two `jellyfin` items and `tom` (same username/password,
  five URLs).
- `NZBGeek` holds username/password plus an `apikey` extra field; the password
  and API key are the same 32-char value, verified against both old stores.
- `XS News` replaces `xsnews.com`; `Router…`, `Cloudflare`, `Namecheap` are
  renamed copies of the old Personal items; `tom raspi bot` was moved intact.
- Old machines vault `Homelab Machines` and its 8 slash-named items
  (`homelab/*`, `dev/*`) were deleted after the clean copies were verified.

## Service access

- `jason-scripts` PAT (`~/.local/share/proton-pass-cli/jason-scripts.pat`, 0600,
  1 y expiry) is **viewer on the `Homelab` vault only** — `Personal` and `Dev`
  are not visible to it. Item-level grants exist in the CLI docs but could not
  resolve headlessly in `pass-cli` 2.8.2, so vault-level on `Homelab` is the
  working least-privilege boundary.
- `scripts/pp-secret.sh <item> <field> [vault]` defaults to `--vault Homelab`,
  uses a separate session dir `~/.local/share/proton-pass-cli/pat-session`
  (`PROTON_PASS_KEY_PROVIDER=fs`), reuses a 2 h session, and logs out/re-logs in
  if it expired. `scripts/nzb-dl.sh` calls it for `NZBGeek apikey`.
- `pass-cli` interactive session remains for account edits; scripts never use it.

## Retiring `pass`

- Proton Drive auth moved from the dedicated `pass` store to the Drive CLI's own
  `~/.local/share/proton-drive-cli/auth-session.json` (0600),
  `PROTON_DRIVE_CREDENTIALS_STORE=unsafe_file`. Chosen because `keychain` needs
  an unlocked GUI session and `pass` is gone; `unsafe_file` is Proton-labeled
  testing-only but is equivalent in threat model to the previous
  passphrase-less GPG key on Jason's LUKS disk. `protondrive-*` scripts export
  the env var; `protondrive-documents.service` restarted to pick it up.
- Deleted `~/.password-store-proton` and the dedicated
  `proton-drive-backup (session token only)` GPG key.
- Removed old `~/.password-store`; `services/jason/pass-sync.py` deleted.
- Uninstalled `pass` (and its `tree` dependency) with `pacman -Rns`; no script,
  unit or doc path uses it.
- Old encrypted store archived at
  `/mnt/storage/backup/retired-password-store-2026-12-29.tar.gz` (not used by
  anything). It is still decryptable with the main personal GPG key
  (`A1767BCFB67D5445`), which remains in Jason's keyring. Delete archive + key
  after a retention period if no rollback is wanted.

## Reconciliation

- All 100 old pass entries were compared by exact value against Proton Pass:
  95 matched, 2 were stale duplicates already updated in Proton
  (`cloudflare.com`, `signin.aws.cert2`), 2 existed only in the old store
  (`ingenia`, `vlp-vibe`) and were added to `Personal`, 1 was banned
  (`dev/amp/home-orbs`, ORBS). Nothing was lost.
- Homelab duplicates from the machine migration were merged into `Homelab`;
  `Personal` lost 11 superseded items.

## Verified

- `scripts/pp-secret.sh` returns exact expected values for `NZBGeek` (`apikey`),
  `qBittorrent` (`password`), `XS News` (`username`); PAT cannot see `Personal`.
- `PROTON_DRIVE_CREDENTIALS_STORE=unsafe_file proton-drive filesystem list
  /my-files` works after `~/.password-store-proton` deletion.
- `which pass` → not found; no `~/.password-store*`; GPG keyring has only the
  personal key; `rg 'pass show|pass-sync|password-store'` clean outside
  historical `complete/` records.
- `pass-cli vault list` → `Personal`, `Homelab`, `Dev`; all Homelab/Dev items
  Active and field-verified.

## Follow-ups

- Retention clock on the cold archive + main GPG key.
- If Proton ships another Drive credential backend (or `unsafe_file` is removed),
  switch the two `protondrive-*` scripts and `auth-session.json` accordingly.
- Refresh the PAT before 2027-12-28 (`pass-cli personal-access-token renew`).
