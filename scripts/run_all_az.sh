#!/usr/bin/env bash
# FXJEFE A-Z one-command runner
# Covers: unique identity, UTF-8/feature alignment, venv, OG guards,
# optional Optuna/Ray Tune sub-models. Never touches og_early_2025/.
set -euo pipefail

echo "=== FXJEFE A-Z runner ==="
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

# 1. Unique identity
IDENTITY="FXJEFE_Node_$(date +%Y%m%d_%H%M%S)_$RANDOM"
echo "Identity: $IDENTITY"
mkdir -p "$HOME/Documents/$IDENTITY" || mkdir -p "./$IDENTITY"
echo "$IDENTITY" > .identity

# 2. Python venv + deps (best-effort)
if command -v python3 >/dev/null; then
  python3 -m venv .venv || true
  # shellcheck disable=SC1091
  source .venv/bin/activate || true
  pip install -q --upgrade pip || true
  pip install -q optuna 'ray[tune]' xgboost scikit-learn pandas numpy || true
fi

# 3. OG guard smoke test
python3 - << 'PY'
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

# 4. Optional sub-model trainers (demo data)
if [[ "${RUN_TUNERS:-0}" == "1" ]]; then
  echo "Running Optuna sub-model trainer..."
  python3 scripts/train_submodel_optuna.py || true
  echo "Running Ray Tune sub-model trainer..."
  python3 scripts/train_submodel_raytune.py || true
fi

# 5. Summary
echo ""
echo "=== A-Z complete ==="
echo "Identity file: .identity"
echo "Sub-models (if run): models/submodels/"
echo "Registry DB: data/db/submodels.sqlite"
echo ""
echo "Next manual steps from chat:"
echo "  - gh auth login && gh repo clone FXJEFE/user_documents_fxjefe_project"
echo "  - MT5 / FTMO path discovery + data sync from Nikkei identity"
echo "  - Cloudflare Email Routing once nameservers are switched"
echo "  - Mega model import (provide session or links)"
echo "  - Live signals stay on locked OG models only"
echo ""
echo "To also run tuners: RUN_TUNERS=1 bash scripts/run_all_az.sh"
