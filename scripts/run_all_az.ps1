# FXJEFE A-Z runner — Windows (robust)
# Run from the project folder after clone.
$ErrorActionPreference = "Continue"
Write-Host "=== FXJEFE A-Z runner (Windows) ==="

$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

# Identity
$Identity = "FXJEFE_Node_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
$Target = Join-Path $env:USERPROFILE "Documents\$Identity"
New-Item -ItemType Directory -Force -Path $Target | Out-Null
$Identity | Out-File .identity -Encoding utf8
Write-Host "Identity folder: $Target"

# Python
$py = Get-Command python -ErrorAction SilentlyContinue
if (-not $py) {
  Write-Host "Python not found. Install from https://www.python.org/downloads/ (check 'Add to PATH')"
  Write-Host "Or: winget install Python.Python.3.11"
} else {
  python -m venv .venv
  .\.venv\Scripts\Activate.ps1
  pip install -q --upgrade pip
  pip install -q optuna "ray[tune]" xgboost scikit-learn pandas numpy lightgbm catboost huggingface_hub joblib
}

Write-Host "OG guard check..."
python -c "from pathlib import Path; import sys; sys.path.insert(0,'.'); from runtime.submodel_registry import refuse_og_write
try:
  refuse_og_write(Path('models/og_early_2025/test')); Write-Host 'ERROR'
except PermissionError:
  Write-Host 'OG write guard: OK'
" 2>$null

if ($env:RUN_TUNERS -eq "1") {
  python scripts/train_submodel_optuna.py
  python scripts/train_submodel_rf_optuna.py
  python scripts/train_submodel_lgbm_optuna.py
  python scripts/train_submodel_catboost_optuna.py
}

Write-Host ""
Write-Host "=== Done ==="
Write-Host "Re-run this script any time — it is safe."
Write-Host "Live signals stay on locked OG models."
