#!/usr/bin/env bash
# pp-secret — print one field from a Proton Pass item.
#
#   pp-secret.sh <item-title> <field> [vault]
#
# Uses the scoped `jason-scripts` PAT (viewer on the Homelab vault only, not
# Personal or Dev) at ~/.local/share/proton-pass-cli/jason-scripts.pat. A dedicated session dir
# keeps script logins from touching the interactive account session.
# Vault defaults to "Homelab". Docs: docs/security/README.md.
set -euo pipefail

item=${1:?usage: pp-secret.sh <item-title> <field> [vault]}
field=${2:?usage: pp-secret.sh <item-title> <field> [vault]}
vault=${3:-Homelab}

pat_file="${PP_PAT_FILE:-$HOME/.local/share/proton-pass-cli/jason-scripts.pat}"
export PROTON_PASS_SESSION_DIR="${PROTON_PASS_SESSION_DIR:-$HOME/.local/share/proton-pass-cli/pat-session}"
export PROTON_PASS_KEY_PROVIDER="${PROTON_PASS_KEY_PROVIDER:-fs}"

if [ -z "${PROTON_PASS_PERSONAL_ACCESS_TOKEN:-}" ]; then
  [ -r "$pat_file" ] || { echo "pp-secret: no PAT at $pat_file" >&2; exit 1; }
  PROTON_PASS_PERSONAL_ACCESS_TOKEN=$(<"$pat_file")
  export PROTON_PASS_PERSONAL_ACCESS_TOKEN
fi

# Reuse the cached session (2 h lifetime); log in only when it expires.
if ! out=$(pass-cli item view --vault-name "$vault" --item-title "$item" --field "$field" 2>/dev/null); then
  pass-cli logout >/dev/null 2>&1 || true
  pass-cli login >/dev/null 2>&1 || { echo "pp-secret: pass-cli login failed" >&2; exit 1; }
  out=$(pass-cli item view --vault-name "$vault" --item-title "$item" --field "$field")
fi
printf '%s\n' "$out"
