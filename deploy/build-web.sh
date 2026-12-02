#!/usr/bin/env bash
# Build the static frontend into web-dist/ (committed; cPanel copies it into public_html).
# Run on your PC before committing frontend changes:  bash deploy/build-web.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
API_URL="${NEXT_PUBLIC_API_BASE_URL:-https://api.artsresearch.lk}"

cd "$ROOT/frontend"
if command -v npm >/dev/null; then npm ci --no-audit --no-fund; else bun install --no-save; fi
rm -rf .next out
NEXT_PUBLIC_API_BASE_URL="$API_URL" node node_modules/next/dist/bin/next build

rm -rf "$ROOT/web-dist"
cp -r out "$ROOT/web-dist"
echo "Built web-dist/ with API $API_URL. Now: git add web-dist && git commit && git push"
