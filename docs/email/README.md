# Email

Proton Mail for `andrew@andrewahale.com` is accessed on Jason through Proton
Mail Bridge (`protonmail-bridge.service`), IMAP `127.0.0.1:1143` (STARTTLS).

- Tooling: `scripts/proton-mail.py` (header-only list/move/trash/unsub) and
  `scripts/proton-mail-classify.py` (rule-based cleanup plan).
- Skill: `skills/proton-mail-sort/SKILL.md`.
- Bridge password lives in the GNOME keyring; never print or store it.
- Assess mail from headers only (`From`, `To`, `Subject`, `Date`,
  `List-Unsubscribe`, etc.). Do not read bodies or make email backups.
- `Folders/bills` holds receipts/statements; `Folders/important` holds
  account/security/medical/legal/personal mail; ads/newsletters go to the
  reversible `Trash`.

Cleanup decisions and results: `complete/proton-mail-cleanup-2026-12-29.md`.
