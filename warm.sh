#!/bin/bash
# Fill Vercel's CDN cache with the UI files after a deploy, one at a time.
# Fetching them in parallel would make Vercel start a new LiteLLM copy per
# request, each taking 20-45 seconds to boot.
set -euo pipefail
B="${1:-https://daves-ai-gateway.vercel.app}"
curl -s -m 300 -o /dev/null "$B/health/liveliness"
files=$( (curl -s -m 120 "$B/ui/"; curl -sL -m 120 "$B/ui/login/") \
  | grep -oE '/litellm-asset-prefix/_next/static/[^"\\ ]+\.(js|css|woff2)' | sort -u)
for f in $files; do curl -s -m 120 -o /dev/null -H 'Accept-Encoding: br, gzip' "$B$f"; done
echo "Warmed $(echo "$files" | wc -l | tr -d ' ') files on $B"
