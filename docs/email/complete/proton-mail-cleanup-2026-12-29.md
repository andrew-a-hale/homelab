# Proton Mail inbox cleanup — 2026-12-29

## What was done

- Set up Proton Mail Bridge on Jason as a user service and connected over local
  IMAP; credentials are stored in GNOME keyring, not in the repo.
- Added reusable tooling: `scripts/proton-mail.py` and
  `scripts/proton-mail-classify.py`, plus the `proton-mail-sort` skill
  (`skills/proton-mail-sort/SKILL.md`).
- Waited for the account sync to finish (20,506 messages total). Initial mbox
  backups were deleted on request; cleanup is assessed from headers only and no
  email backups are retained.
- Processed remaining HTTP `List-Unsubscribe` links: 56 requests accepted;
  Master.dev returned CloudFront 403. Senders with no HTTP header or
  browser-only flows remain documented in the skill.
- Applied the approved classification plan:
  - 175 receipts/statements → `Folders/bills`
  - 730 account/security/medical/legal/personal messages → `Folders/important`
  - 946 ads/newsletters/social notifications → `Trash` (reversible; Trash not
    emptied)
- Verified `INBOX` is empty. Current counts: `Folders/bills` 180,
  `Folders/important` 736, `Trash` 5,143 (includes pre-existing Trash).

## Decisions

- Use Proton Mail Bridge + IMAP rather than unofficial Proton API clients:
  supported path, no API rate-limit/account lockout risk.
- Default unknown senders to `important`; never auto-delete unknown mail.
- Assess from headers only (`From`, `To`, `Subject`, `Date`,
  `List-Unsubscribe`, etc.); never read bodies or create email backups.
- Move to Trash rather than permanently expunge; Trash is the safety net.
- Treat Bridge sync as incremental and verify the sync counter before claiming
  a complete audit.

## Unresolved

- Master.dev / Element14 unsubscribe endpoints return 403; LeetCode blocks
  automated flows with Cloudflare verification.
- Some senders only offer browser forms, no HTTP header, or have no marketing
  opt-out for transactional mail. Header-only sorting reports these as
  unresolved rather than reading bodies.
