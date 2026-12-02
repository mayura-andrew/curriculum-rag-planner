#!/bin/bash
# Run by cPanel Git Version Control ("Deploy HEAD Commit") via .cpanel.yml.
# Edit the four settings below if your cPanel layout differs.
set -euo pipefail

API_DIR="$HOME/apps/api"                                   # Setup Python App > Application root
WEB_DIR="$HOME/public_html"                                # document root of artsresearch.lk
# Python app virtualenv: newest version under ~/virtualenv/apps/api that LiteSpeed can run
# (LiteSpeed needs /opt/alt/pythonXY/bin/lswsgi; this host has none for 3.14).
VENV=""
for d in $(ls -d "$HOME"/virtualenv/apps/api/*/ 2>/dev/null | sort -rV); do
  v="$(basename "$d")"
  if [ -x "/opt/alt/python${v/./}/bin/lswsgi" ]; then VENV="${d}bin/activate"; break; fi
done
LOG="$HOME/deploy.log"

REPO="$(cd "$(dirname "$0")/.." && pwd)"
exec >>"$LOG" 2>&1
echo "=== deploy $(date -Is) commit $(git -C "$REPO" rev-parse --short HEAD) ==="

# --- Backend: code only; server-side state is never touched ---
mkdir -p "$API_DIR"
# 1) Remove old code, keeping server-side state and cPanel's own files.
find "$API_DIR" -mindepth 1 -maxdepth 1 \
  ! -name '.env' ! -name 'tmp' ! -name '.htaccess' ! -name 'stderr.log' ! -name 'public' \
  ! -name 'chroma_db' ! -name 'generated_plans' ! -name 'app_database.db' \
  -exec rm -rf {} +
# 2) Copy current code (tar instead of rsync, which this host does not have).
tar -C "$REPO/backend" -cf - \
  --exclude='./.env' --exclude='./tmp' --exclude='./chroma_db' --exclude='./chroma_db.zip' \
  --exclude='./generated_plans' --exclude='./app_database.db' \
  --exclude='__pycache__' --exclude='*.pyc' --exclude='./.idea' \
  --exclude='./curriculum_data' --exclude='./tests' --exclude='./app/training' \
  . | tar -C "$API_DIR" -xf -
mkdir -p "$API_DIR/tmp" "$API_DIR/generated_plans"

# pip install only when requirements-prod.txt changed (it is slow)
[ -n "$VENV" ] || { echo "ERROR: no Python app virtualenv with LiteSpeed support found in ~/virtualenv/apps/api"; exit 1; }
echo "using $VENV"
REQ_HASH="$({ cat "$API_DIR/requirements-prod.txt"; echo "$VENV"; } | md5sum | cut -d' ' -f1)"
if [ "$(cat "$API_DIR/tmp/.req_hash" 2>/dev/null)" != "$REQ_HASH" ]; then
  echo "installing Python requirements..."
  # shellcheck disable=SC1090
  source "$VENV"
  pip install --no-cache-dir -q -r "$API_DIR/requirements-prod.txt"
  echo "$REQ_HASH" > "$API_DIR/tmp/.req_hash"
fi
[ -d "$API_DIR/chroma_db" ] || echo "WARNING: $API_DIR/chroma_db missing - upload the vector index"
touch "$API_DIR/tmp/restart.txt"

# --- Frontend: static files. Only our _next/ build folder is replaced; other files in public_html are kept. ---
mkdir -p "$WEB_DIR"
rm -rf "$WEB_DIR/_next"
cp -a "$REPO/web-dist/." "$WEB_DIR/"

echo "=== done ==="
