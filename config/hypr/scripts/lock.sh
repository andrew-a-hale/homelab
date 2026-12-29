#!/bin/sh
# Lock the session and drop the gpg-agent passphrase cache, so a locked screen
# also means any cached GPG passphrase is gone (the retired pass-store archive,
# or any other GPG key). Proton Pass and scripts/pp-secret.sh do not use
# gpg-agent — they keep their own sessions.
#
# `gpgconf --reload gpg-agent` re-reads the config AND flushes the cache
# (verified: a cached passphrase stops decrypting afterwards). Note that the
# agent's RESET command does *not* flush it. Reload is preferable to
# `--kill`, which would also drop gpg-agent's ssh sockets.

gpgconf --reload gpg-agent >/dev/null 2>&1

exec hyprlock "$@"
