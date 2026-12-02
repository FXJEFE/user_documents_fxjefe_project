#!/usr/bin/env bash
# Sync FXJEFE SQLite registry + optional sub-model artifacts to Mega.
# Requires MEGAcmd (mega-login already done) and a target remote folder.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DB="$ROOT/data/db/submodels.sqlite"
REMOTE_DIR="${MEGA_REMOTE_DIR:-/FXJEFE/submodels}"

if ! command -v mega-put >/dev/null 2>&1; then
  echo "MEGAcmd not found. Install it and run: mega-login your@email.com"
  exit 1
fi

if [[ ! -f "$DB" ]]; then
  echo "No SQLite DB yet at $DB — run a trainer first."
  exit 0
fi

echo "Uploading SQLite registry to Mega:$REMOTE_DIR"
mega-mkdir -p "$REMOTE_DIR" || true
mega-put "$DB" "$REMOTE_DIR/submodels.sqlite"

# Optional: also upload recent sub-model artifacts
if [[ "${UPLOAD_ARTIFACTS:-0}" == "1" ]]; then
  ART_DIR="$ROOT/models/submodels"
  if [[ -d "$ART_DIR" ]]; then
    echo "Uploading artifacts..."
    mega-put -c "$ART_DIR" "$REMOTE_DIR/artifacts"
  fi
fi

echo "Mega sync complete."
mega-ls "$REMOTE_DIR"
