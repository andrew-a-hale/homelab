#!/usr/bin/env python3
"""Classify a `proton-mail.py list --json` audit into a cleanup plan.

Output: JSON with delete / bills / important arrays of UID strings.
Defaults to `important` for every sender not listed below; never guess-delete.
"""
import argparse
import email.utils
import json
import re
import sys

DELETE_SENDERS = {
    "discover@airbnb.com",
    "messages-noreply@linkedin.com",
    "updates-noreply@linkedin.com",
    "inmail-hit-reply@linkedin.com",
    "notifications-noreply@linkedin.com",
    "messaging-digest-noreply@linkedin.com",
    "no-reply@mail.proton.me",
    "no-reply@news.proton.me",
    "no-reply@offers.proton.me",
    "noreply@notifications.auspost.com.au",
    "computerenhance+programming-courses@substack.com",
    "computerenhance@substack.com",
    "computerenhance+wading-through-ai@substack.com",
    "platformweekly@substack.com",
    "noreply@email.openai.com",
    "friendlyjordies@creator.patreon.com",
    "anotherroof@creator.patreon.com",
    "softwareunscripted@creator.patreon.com",
    "tsoding@creator.patreon.com",
    "no-reply@marketing.patreon.com",
    "no-reply@updates.patreon.com",
    "noreply@email.wework.com",
    "noreply@welcome.wework.com",
    "sarup@mail.codecrafters.io",
    "welcome@openrouter.ai",
    "noreply@steampowered.com",
    "replies@m.lastpass.com",
    "streaks@chess.com",
    "no-reply@leetcode.com",
    "no-reply@google.com",
    "businessbankinganz@team.anz.com",
    "no-reply@team.anz.com",
    "events@emails.juliahub.com",
    "newsletter@emails.juliahub.com",
    "marc@master.dev",
    "marc@frontendmasters.com",
    "no-reply@spotify.com",
    "ecco_bistro@talkbox.email",
    "members@arc.net",
    "events@platformcon.com",
    "karolina@platformcon.com",
    "karolina@platformengineering.org",
    "adi@platformcon.com",
    "sci.advancement@uq.edu.au",
    "customerservice@audika.com.au",
    "hello@anyday.com.au",
    "info@hellosmiles.com.au",
    "info@mail.betashares.com.au",
    "direct@mail.betashares.com.au",
    "m@calloctoplus.com.au",
    "jbhifi@feedback.jbhifi.com.au",
    "team@news.opencode.ai",
    "noreply@neo4j.com",
    "connerhabib@mail.beehiiv.com",
    "no-reply@mail.translink.com.au",
    "noreply@noip.com",
    "element14@email.element14.com",
    "support@umart.com.au",
    "newsletter@frame.work",
    "info@cleancoders.com",
    "boots@mail.boot.dev",
    "help@theoodie.com",
    "info@meetup.com",
    "no-reply@zoom.us",
}

BILLS_SENDERS = {
    "service@paypal.com.au",
    "statements@anzcommunications.anz.com",
    "notices@anzcommunications.anz.com",
    "invoicing@aws.com",
    "receipts@anoma.ly",
    "invoice+statements@anoma.ly",
    "receipts@openrouter.ai",
    "receipt@chess.com",
    "info@order.jbhifi.com.au",
    "noreply@umart.com.au",
    "info@umart.com.au",
    "no-reply@australiancomputertraders.com.au",
    "noreply@australiancomputertraders.com.au",
    "orders@petstock.com.au",
    "info@nzbgeek.info",
    "noreply@battle.net",
    "betashares@cm.mpms.mufg.com",
    "donotreply@rates.brisbane.qld.gov.au",
    "noreply@ato.gov.au",
    "ordering@restaurantlogin.com",
    "noreply-purchases@youtube.com",
    "no-reply@console.opencode.ai",
    "donotreply@targetnewsletter.com.au",
}

# Subject overrides for mixed senders: (address, regex) -> bucket.
SUBJECT_OVERRIDES = [
    ("replies@m.lastpass.com", r"^Updates to the LastPass Terms of Service", "important"),
    ("donotreply@targetnewsletter.com.au", r"^How did we do", "delete"),
]


def classify(row):
    addr = (email.utils.parseaddr(row.get("from", ""))[1] or row.get("from", "")).lower()
    subject = re.sub(r"\s+", " ", row.get("subject", "")).strip()
    for rule_addr, pattern, bucket in SUBJECT_OVERRIDES:
        if addr == rule_addr and re.search(pattern, subject, re.I):
            return bucket, f"subject override for {addr}"
    if addr in DELETE_SENDERS:
        return "delete", addr
    if addr in BILLS_SENDERS:
        return "bills", addr
    return "important", "unlisted sender (default keep)"


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("audit", nargs="?", default="-", help="audit JSON from list --json (default stdin)")
    ap.add_argument("-o", "--output", default="-", help="plan JSON path (default stdout)")
    ap.add_argument("--summary", action="store_true", help="print bucket counts to stderr")
    args = ap.parse_args()

    src = sys.stdin if args.audit == "-" else open(args.audit)
    rows = json.load(src)
    plan = {"delete": [], "bills": [], "important": []}
    senders = {k: set() for k in plan}
    for row in rows:
        bucket, reason = classify(row)
        plan[bucket].append(str(row["uid"]))
        senders[bucket].add(reason)

    if args.summary:
        print(f"total={len(rows)} " + " ".join(f"{k}={len(v)}" for k, v in plan.items()), file=sys.stderr)
        for bucket in ("delete", "bills", "important"):
            print(f"{bucket} senders: {', '.join(sorted(senders[bucket]))}", file=sys.stderr)

    if args.output == "-":
        json.dump(plan, sys.stdout, indent=2)
        print()
    else:
        with open(args.output, "w") as out:
            json.dump(plan, out, indent=2)
            out.write("\n")


if __name__ == "__main__":
    main()
