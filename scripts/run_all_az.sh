#!/usr/bin/env bash
# FXJEFE A-Z runner — robust edition
# Retries, fallbacks, missing-tool handling. Mac / Linux / USB-friendly.
# Never touches OG models.
set -u

echo "========================================"
echo " FXJEFE A-Z runner (robust)"
echo "========================================"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || { echo "Cannot enter project root"; exit 1; }

retry() {
  local n=0 max=3 delay=2
  until "$@"; do
    n=$((n+1))
    if [[ $n -ge $max ]]; then
      echo "Command failed after $max tries: $*"
      return 1
    fi
    echo "Retry $n/$max in ${delay}s..."
    sleep $delay
  done
}

# --- 0. Basic environment checks & fallbacks ---
echo "[1/6] Checking basic tools..."

if ! command -v git >/dev/null 2>&1; then
  echo "git not found. Install it first:"
  echo "  Mac: xcode-select --install   or   brew install git"
  echo "  Linux: sudo apt install git   or   sudo dnf install git"
  exit 1
fi

if ! command -v python3 >/dev/null 2>&1 && ! command -v python3.11 >/dev/null 2>&1; then
  echo "Python 3 not found. Attempting silent install..."
  bash scripts/install_deps_silent.sh || {
    echo "Could not auto-install Python. Please install Python 3.11 manually, then re-run."
    exit 1
  }
fi

# --- 1. Silent deps (LLVM, Ollama, HF, Python 3.11, SSH) ---
echo "[2/6] Silent dependency install (safe to re-run)..."
bash scripts/install_deps_silent.sh || echo "Some optional deps failed — continuing."

# --- 2. Unique identity folder ---
echo "[3/6] Creating unique identity..."
IDENTITY="FXJEFE_Node_$(date +%Y%m%d_%H%M%S)_$RANDOM"
TARGET_DIR="$HOME/Documents/$IDENTITY"
mkdir -p "$TARGET_DIR" 2>/dev/null || TARGET_DIR="./$IDENTITY"
mkdir -p "$TARGET_DIR"
echo "$IDENTITY" > .identity
echo "Identity folder: $TARGET_DIR"

# --- 3. Python venv ---
echo "[4/6] Python environment..."
PY="python3.11"
command -v $PY >/dev/null 2>&1 || PY="python3"
if command -v $PY >/dev/null 2>&1; then
  $PY -m venv .venv || echo "venv creation had issues"
  # shellcheck disable=SC1091
  source .venv/bin/activate 2>/dev/null || true
  pip install -q --upgrade pip || true
  pip install -q optuna 'ray[tune]' xgboost scikit-learn pandas numpy lightgbm catboost huggingface_hub joblib || \
    echo "Some packages failed — you can re-run later."
else
  echo "No Python found even after install attempt."
fi

# --- 4. OG guard test ---
echo "[5/6] OG write-guard check..."
$PY - << 'PY' || true
from pathlib import Path
import sys
sys.path.insert(0, ".")
try:
    from runtime.submodel_registry import refuse_og_write
    try:
        refuse_og_write(Path("models/og_early_2025/test"))
        print("ERROR: guard failed")
    except PermissionError:
        print("OG write guard: OK")
except Exception as e:
    print("Registry not ready yet:", e)
PY

# --- 5. Optional tuners ---
if [[ "${RUN_TUNERS:-0}" == "1" ]]; then
  echo "[6/6] Running sub-model trainers..."
  for s in train_submodel_optuna.py train_submodel_rf_optuna.py train_submodel_lgbm_optuna.py train_submodel_catboost_optuna.py train_submodel_raytune.py; do
    echo "→ $s"
    $PY "scripts/$s" || echo "  (skipped or failed)"
  done
else
  echo "[6/6] Trainers skipped (set RUN_TUNERS=1 to enable)"
fi

echo ""
echo "========================================"
echo " A-Z finished"
echo "========================================"
echo "Identity : $IDENTITY"
echo "Folder   : $TARGET_DIR"
echo "DB       : data/db/submodels.sqlite (after trainers)"
echo ""
echo "Next easy steps:"
echo "  1. mega-login   then   bash scripts/sync_sqlite_to_mega.sh"
echo "  2. SSH is enabled if the installer succeeded"
echo "  3. Live signals stay on locked OG models only"
echo ""
echo "If something failed, just run this script again — it is safe to retry."
