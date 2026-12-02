#!/bin/bash
# Run by cPanel Git Version Control ("Deploy HEAD Commit") via .cpanel.yml.
# Edit the four settings below if your cPanel layout differs.
set -euo pipefail

API_DIR="$HOME/apps/api"                                   # Setup Python App > Application root
WEB_DIR="$HOME/public_html"                                # document root of artsresearch.lk
VENV="$HOME/virtualenv/apps/api/3.12/bin/activate"         # shown on the Setup Python App page
LOG="$HOME/deploy.log"

REPO="$(cd "$(dirname "$0")/.." && pwd)"
exec >>"$LOG" 2>&1
echo "=== deploy $(date -Is) commit $(git -C "$REPO" rev-parse --short HEAD) ==="

# --- Backend: code only; server-side state is never touched ---
mkdir -p "$API_DIR"
rsync -a --delete \
  --exclude '.env' --exclude 'tmp/' --exclude '.htaccess' --exclude 'stderr.log' \
  --exclude 'chroma_db/' --exclude 'generated_plans/' --exclude 'app_database.db' \
  --exclude '__pycache__/' --exclude '*.pyc' --exclude '.idea/' \
  --exclude 'curriculum_data/' --exclude 'tests/' --exclude 'app/training/' \
  "$REPO/backend/" "$API_DIR/"
mkdir -p "$API_DIR/tmp" "$API_DIR/generated_plans"

# pip install only when requirements-prod.txt changed (it is slow)
REQ_HASH="$(md5sum "$API_DIR/requirements-prod.txt" | cut -d' ' -f1)"
if [ "$(cat "$API_DIR/tmp/.req_hash" 2>/dev/null)" != "$REQ_HASH" ]; then
  echo "installing Python requirements..."
  # shellcheck disable=SC1090
  source "$VENV"
  pip install --no-cache-dir -q -r "$API_DIR/requirements-prod.txt"
  echo "$REQ_HASH" > "$API_DIR/tmp/.req_hash"
fi
[ -d "$API_DIR/chroma_db" ] || echo "WARNING: $API_DIR/chroma_db missing - upload the vector index"
touch "$API_DIR/tmp/restart.txt"

# --- Frontend: static files. No --delete, so other files in public_html are kept. ---
rsync -a "$REPO/web-dist/" "$WEB_DIR/"

echo "=== done ==="
