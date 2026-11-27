#!/bin/bash
# One-time setup: database, secrets, first production deploy.
set -euo pipefail
cd "$(dirname "$0")"
v() { npx -y vercel@latest "$@"; }
add() { printf '%s' "$2" | v env add "$1" production --sensitive --force >/dev/null && echo "  set $1"; }

read -rsp "Choose an admin password for the public site (12+ characters): " pw; echo
[ "${#pw}" -ge 12 ] || { echo "Too short. Nothing was changed."; exit 1; }
read -rsp "Type it again: " pw2; echo
[ "$pw" = "$pw2" ] || { echo "They don't match. Nothing was changed."; exit 1; }

echo "Adding a Neon Postgres database. Review any terms and plan it shows you."
v integration add neon

echo "Saving settings to Vercel..."
existing="$(v env ls production 2>/dev/null || true)"
# Keys are created once: changing the salt key would break stored credentials.
grep -q LITELLM_MASTER_KEY <<<"$existing" || add LITELLM_MASTER_KEY "sk-$(openssl rand -hex 32)"
grep -q LITELLM_SALT_KEY <<<"$existing" || add LITELLM_SALT_KEY "sk-$(openssl rand -hex 32)"
add UI_USERNAME admin
add UI_PASSWORD "$pw"
add STORE_MODEL_IN_DB True
add PORT 4000

echo "Deploying (the first build takes a few minutes)..."
v deploy --prod
echo "Done. Sign in with username admin and the password you chose."
