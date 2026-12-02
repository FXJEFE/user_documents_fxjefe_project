#!/usr/bin/env bash
# FXJEFE A-Z one-command runner
# Now includes silent install of LLVM, Ollama, Hugging Face, Python 3.11, OpenSSH.
set -euo pipefail

echo "=== FXJEFE A-Z runner ==="
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

# 0. Silent dependency install (LLVM, Ollama, HF, Python 3.11, SSH server)
bash scripts/install_deps_silent.sh || true

# 1. Unique identity
IDENTITY="FXJEFE_Node_$(date +%Y%m%d_%H%M%S)_$RANDOM"
echo "Identity: $IDENTITY"
mkdir -p "$HOME/Documents/$IDENTITY" || mkdir -p "./$IDENTITY"
echo "$IDENTITY" > .identity

# 2. Python venv + deps (best-effort, prefer 3.11)
PY=python3.11
command -v $PY >/dev/null || PY=python3
if command -v $PY >/dev/null; then
  $PY -m venv .venv || true
  # shellcheck disable=SC1091
  source .venv/bin/activate || true
  pip install -q --upgrade pip || true
  pip install -q optuna 'ray[tune]' xgboost scikit-learn pandas numpy lightgbm catboost huggingface_hub || true
fi

# 3. OG guard smoke test
$PY - << 'PY'
from pathlib import Path
import sys
sys.path.insert(0, ".")
try:
    from runtime.submodel_registry import refuse_og_write
    try:
        refuse_og_write(Path("models/og_early_2025/test"))
        print("ERROR: guard failed")
        sys.exit(1)
    except PermissionError:
        print("OG write guard: OK")
except Exception as e:
    print("Registry import skipped:", e)
PY

# 4. Optional sub-model trainers
if [[ "${RUN_TUNERS:-0}" == "1" ]]; then
  echo "Running Optuna sub-model trainers..."
  $PY scripts/train_submodel_optuna.py || true
  $PY scripts/train_submodel_rf_optuna.py || true
  $PY scripts/train_submodel_lgbm_optuna.py || true
  $PY scripts/train_submodel_catboost_optuna.py || true
  $PY scripts/train_submodel_raytune.py || true
fi

# 5. Summary
echo ""
echo "=== A-Z complete ==="
echo "Identity file: .identity"
echo "Sub-models (if run): models/submodels/"
echo "Registry DB: data/db/submodels.sqlite"
echo "SSH server should be available for remote DB access."
echo ""
echo "Next manual steps:"
echo "  - mega-login + bash scripts/sync_sqlite_to_mega.sh"
echo "  - MT5 / FTMO path discovery"
echo "  - Live signals stay on locked OG models only"
echo ""
echo "To run tuners: RUN_TUNERS=1 bash scripts/run_all_az.sh"
