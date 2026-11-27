#!/bin/bash
# Update the Neon database schema. Run before deploying a new LiteLLM version. Needs Docker.
set -euo pipefail
cd "$(dirname "$0")"
npx -y vercel@latest env pull .env.local --yes
set -a; . ./.env.local; set +a
export DATABASE_URL="$DATABASE_URL_UNPOOLED"
image="$(awk '/^FROM/ {print $2; exit}' Dockerfile.vercel)"
docker run --rm -e DATABASE_URL "$image" migrations
