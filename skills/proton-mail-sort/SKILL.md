---
name: proton-mail-sort
description: >
  Audit, classify, unsubscribe from, and safely clean up Andrew's Proton Mail
  inbox on Jason using Proton Mail Bridge and scripts/proton-mail.py. Use when
  asked to sort/clean email, clear the inbox, find newsletters or ads, delete
  junk mail, unsubscribe, move bills/receipts, or work with Proton Mail over
  IMAP/Bridge.
  Triggers: email, mailbox, inbox, proton mail, protonmail, bridge, sort mail,
  clean inbox, clear inbox, unsubscribe, newsletter, marketing, spam, bills,
  receipts, trash messages, move mail.
---

# Sorting Proton Mail

Proton Mail is accessed only through **Proton Mail Bridge** on Jason. There is
no browser Proton session and no official CLI API key; do not use unofficial
Proton API scripts (risk of rate limits/lockouts).

## Access

- Host: **Jason** (`hostname` = `jason`). Bridge is a user service:
  `systemctl --user status protonmail-bridge.service`.
- Bridge listens on loopback only:
  - IMAP `127.0.0.1:1143`, STARTTLS with a local self-signed cert
  - SMTP `127.0.0.1:1025`, STARTTLS
- Account: `andrew@andrewahale.com` (Bridge account name `andrew-a-hale`).
- The Bridge-generated IMAP/SMTP password lives in the GNOME keyring:
  ```bash
  secret-tool lookup service proton-mail-bridge username andrew@andrewahale.com
  ```
  **Never print, echo, copy into a repo, or paste that password into logs.**
  `scripts/proton-mail.py` reads it directly.
- `himalaya` is installed but has no config; use the helper script instead.

### If Bridge is down or logged out

The systemd user service starts Bridge and keeps it running:

```bash
systemctl --user status protonmail-bridge.service
systemctl --user start protonmail-bridge.service
```

If the account was logged out, Bridge must be logged in interactively while the
service is stopped (two Bridge instances cannot share the vault lock):

```bash
systemctl --user stop protonmail-bridge.service
protonmail-bridge-core --cli
# >>> login
# Username: andrew@andrewahale.com
# Password: <from Proton Pass, never print it>
# Two factor code: <ask Andrew for the current 6-digit code>
# >>> exit
systemctl --user start protonmail-bridge.service
```

Notes from the first setup on 2026-12-29:

- Ask Andrew for the fresh 6-digit 2FA code. The note on the Proton Pass
  `proton.me` item is **not** a TOTP secret — trying it as a 2FA code fails with
  API code `8002`.
- Login prints `Account ... was added successfully.` and
  `A sync has begun for ...`.
- Interactive Bridge CLI automation can be done with a small Python `pty`
  script (`pexpect` and `expect` are not installed); mask secrets in any output
  and delete temporary scripts/files that contain them.
- The harmless startup warning about
  `~/.cache/protonmail/bridge-v3/unleash_startup_cache/...` can be ignored.

## The helper: `scripts/proton-mail.py`

Run from the repo root (`~/projects/homelab`):

```bash
./scripts/proton-mail.py list INBOX              # readable header-only list
./scripts/proton-mail.py list INBOX --json       # header-only audit input
./scripts/proton-mail.py move INBOX Folders/bills <UID> [<UID> ...]
./scripts/proton-mail.py trash INBOX <UID> [<UID> ...]
./scripts/proton-mail.py unsub INBOX <UID> [<UID> ...] --dry-run
./scripts/proton-mail.py unsub INBOX <UID> [<UID> ...]
```

UID arguments accept either space-separated UIDs or one comma-separated list
(`./scripts/proton-mail.py trash INBOX "$(jq -r '.delete | join(",")' plan.json)"`).
The script auto-starts the Bridge user service if IMAP is not listening. It
uses IMAP `MOVE` rather than expunge, so moves are reversible. `list` and
`unsub` use `BODY.PEEK[HEADER.FIELDS (...)]` and never fetch message bodies.

Useful mailboxes:

| Mailbox | Purpose |
|---|---|
| `INBOX` | Everything currently unsorted |
| `All Mail` | All synced mail |
| `Trash` | Reversible destination for junk/ads |
| `Spam` | Proton spam |
| `Folders/bills` | Receipts, invoices, statements, order confirmations |
| `Folders/important` | Account/security/medical/legal/personal mail worth keeping |
| `Sent`, `Drafts`, `Starred`, `Labels/*` | Existing folders/labels; don't reorganise without asking |

Never empty `Trash` or permanently expunge without explicit approval.

## Critical: Bridge sync is incremental

Bridge syncs the whole account into its local database, not just the inbox, and
IMAP only sees what has synced so far. Check progress without guessing:

```bash
python3 - <<'PY'
import json, time, os, glob
for f in glob.glob(os.path.expanduser('~/.config/protonmail/bridge-v3/imap-sync/sync-*')):
    d = json.load(open(f))
    s = json.loads(d['Data'])['Status']
    print(s['NumSyncedMessages'], '/', s['TotalMessageCount'],
          time.strftime('%H:%M:%S', time.localtime(os.path.getmtime(f))))
PY
```

As of 2026-12-29 the account had ~20,506 total messages; only ~1,300–1,400 had
synced at ~64 messages/minute (roughly 1 message/second; a full sync takes
hours). The synced set is newest-first (the first ~1,300 messages covered
2026-06 through 2026-12). Therefore:

- `list INBOX` / `--json` only audits the **currently synced** slice. Say so.
- Do not call an audit "the whole inbox" until the sync counter is essentially at
  `TotalMessageCount` (or the user agrees to clean only the synced window).
- Old messages will continue appearing while you work; take a fresh snapshot
  before executing a plan, and expect UIDs from an earlier snapshot to remain
  valid for messages already present (but re-audit before moving).
- Repeated Bridge journal lines like `Failed to parse address ... expected " for
  quoted string end` are a known nuisance, not a reason to abort.

## Safety rule: show the plan before deleting

Destructive actions need a plan first:

1. Refresh the audit: `./scripts/proton-mail.py list INBOX --json > /tmp/inbox-audit.json`.
2. Classify into `delete`, `bills`, `important` (see below).
3. Present counts and the sender/subject breakdown to the user, including any
   uncertain sender, and say which folder each bucket goes to. Get approval
   before moving/trashing messages. (Unsubscribe requests are reversible-ish and
   non-destructive, so they can be processed first; still report failures.)
4. **Do not back up or export emails**, and do not fetch or read message
   bodies/attachments. Assess from headers only (`From`, `To`, `Subject`,
   `Date`, `List-Unsubscribe`, `List-Unsubscribe-Post`, `List-ID`, etc.).
   `Trash` is the safety net: moves are reversible and nothing is expunged.
   Re-audit the INBOX headers immediately before executing.

Default destinations: `bills` → `Folders/bills`; `important` → 
`Folders/important`; `delete` (ads/newsletters/social noise) → `Trash` or stay
in `INBOX` only if the user wants to review before trashing. Do not move mail
that is already in the right folder.

## Classification rules

Use sender + subject, not sender alone: companies send both marketing and
transactional/security mail. **When uncertain, choose `important` / keep.** Never
delete personal correspondence, medical, legal, government, finance, security,
or account-recovery mail.

- **`bills`** — receipts, invoices, statements, tax, order confirmations,
  shipping notifications, subscription/renewal receipts, registrations,
  appointment confirmations. Examples: `service@paypal.com.au`, ANZ statements
  and notices, AWS/OpenRouter/Anoma receipts, JB Hi-Fi/Umart/Australian Computer
  Traders orders, Petstock, NZBGeek, Battle.net, Brisbane rates, ATO.
- **`important`** — personal mail, medical/legal (e.g. City Fertility, Page
  Provan, Apiam, Lotus HP), government/identity (myID, ATO, council), security
  alerts and breach notices (Microsoft account security, Frame.work breach,
  Firefox sign-in), domain/registrar actions (Namecheap), account terms/legal
  updates, job/recruitment correspondence, and anything unrecognised.
  Mixed senders need subject rules: e.g. LastPass Terms-of-Service update is
  important while LastPass marketing is delete; PayPal legal/transaction mail
  is important/bills while PayPal promotions are delete.
- **`delete`** — obvious bulk marketing/newsletters/social notifications with
  no transactional value: LinkedIn notifications, marketing Proton mail,
  Substack newsletters, OpenAI/Patreon/WeWork/Steam/OpenRouter promotional
  mail, event/conference promotions, store sales, surveys, product updates.
  Prefer senders with `List-Unsubscribe` headers; if a sender also sends
  receipts/security mail, split by subject.

A quick first pass can group by address:

```bash
python3 - <<'PY'
import json, email.utils, collections
rows = json.load(open('/tmp/inbox-audit.json'))
g = collections.defaultdict(lambda: {'n': 0, 'unsub': 0, 'subjects': []})
for r in rows:
    addr = (email.utils.parseaddr(r['from'])[1] or r['from']).lower()
    x = g[addr]; x['n'] += 1; x['unsub'] += bool(r.get('list_unsubscribe'))
    if len(x['subjects']) < 3: x['subjects'].append(r['subject'][:80])
for addr, x in sorted(g.items(), key=lambda kv: -kv[1]['n']):
    print(f"{x['n']:4d} {'U' if x['unsub'] else '-'} {addr:48} | {' ; '.join(x['subjects'])}")
PY
```

Keep the reviewed sender/subject decisions for the run in the plan file (with a
reason per bucket/sender) so the user can audit the plan. Do not commit personal
mail metadata or plans to git; `/tmp` is fine for transient plans. The existing
helper `scripts/proton-mail-classify.py` implements the baseline sender rules
and writes a `delete`/`bills`/`important` UID plan; review and extend it rather
than deleting from an unseen sender list.

## Unsubscribe workflow

Unsubscribe only from genuine bulk marketing/newsletters, using headers first.

1. **Dry-run** the header-driven flow for UIDs in the delete bucket:
   ```bash
   ./scripts/proton-mail.py unsub INBOX "$(jq -r '.delete | join(",")' plan.json)" --dry-run
   ```
2. **Send** where the dry run shows `POST one-click` or a sensible HTTP GET:
   ```bash
   ./scripts/proton-mail.py unsub INBOX "$(jq -r '.delete | join(",")' plan.json)" \
     | tee /tmp/unsub-$(date +%F).log
   ```
   The script honours `List-Unsubscribe-Post` (`List-Unsubscribe=One-Click`) and
   falls back to GET. A 2xx response means the request was accepted, not always
   that the sender's preference centre was updated; record the URL/status.
3. **Browser flows** for links that require JavaScript, a preference centre, or
   click-through:
   - Start headless Chromium on Jason if needed:
     ```bash
     /usr/bin/chromium --headless=new --remote-debugging-port=9222 \
       --user-data-dir=/tmp/proton-mail-chrome \
       --no-first-run --disable-gpu about:blank &
     ```
   - Drive it with the Chrome DevTools MCP on `127.0.0.1:9222`; open the
     unsubscribe URL, find the explicit opt-out/uncheck-all control, submit,
     and verify the success/confirmation text before claiming success.
   - Do not use a logged-in personal browser profile for this; no secrets in
     automation logs.
4. **No HTTP header** (`mailto:` only or no `List-Unsubscribe`) — leave it
   unresolved and report it; do not open or read the message body to look for a
   unsubscribe link, and do not invent an address.
5. **Known quirks from the 2026-12-29 run**:
   - LinkedIn one-click category links work; Patreon, Substack/Mailchimp,
     Airbnb and Platform Weekly unsubscribe links work.
   - Proton marketing and Proton daily notifications unsubscribe in browser
     settings (`Emailing preference saved` / unsubscribed confirmation).
   - No-IP preference form: uncheck newsletter/promo before saving.
   - AusPost survey: choose “This survey and all future surveys”.
   - Translink preference centre: use the account email and postcode `4170`,
     uncheck all optional categories.
   - Steam notification settings: enable “Opt out from all email marketing
     communications” and reload to verify it stayed enabled.
   - LeetCode is blocked by Cloudflare/security verification; Master.dev /
     Element14 link returned CloudFront 403 after submit. Report these as
     unresolved rather than retrying in a loop.
   - Some mail is transactional (e.g. Everyday Rewards) and has no marketing
     opt-out; don't force it.
6. Unsubscribing affects future mail; existing messages still need moving to
   `Trash` or archiving per the approved plan. Report successful, skipped,
   failed, and no-header counts.

## Execute and verify

After user approval and a fresh header-only audit:

```bash
# 1. Unsubscribe/process delete-bucket UIDs (dry-run first)
./scripts/proton-mail.py unsub INBOX "$(jq -r '.delete | join(",")' plan.json)" --dry-run

# 2. Move bills and important mail out of the inbox
./scripts/proton-mail.py move INBOX Folders/bills "$(jq -r '.bills | join(",")' plan.json)"
./scripts/proton-mail.py move INBOX Folders/important "$(jq -r '.important | join(",")' plan.json)"

# 3. Move ads/newsletters to reversible Trash
./scripts/proton-mail.py trash INBOX "$(jq -r '.delete | join(",")' plan.json)"

# 4. Verify folder counts
./scripts/proton-mail.py list INBOX --json | python3 -c 'import json,sys; print(len(json.load(sys.stdin)))'
./scripts/proton-mail.py list Folders/bills --json | python3 -c 'import json,sys; print(len(json.load(sys.stdin)))'
./scripts/proton-mail.py list Folders/important --json | python3 -c 'import json,sys; print(len(json.load(sys.stdin)))'
```

Do one final sanity pass on the plan for special senders before moving; never
apply unsub to `important` or `bills` UIDs. If the user wants the inbox empty
and all keepers filed, say what remains and leave `Trash` intact for review.
