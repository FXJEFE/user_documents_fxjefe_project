# FXJEFE A-Z one-command runner (Windows)
# Never touches og_early_2025\
$ErrorActionPreference = "Continue"
Write-Host "=== FXJEFE A-Z runner ==="
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

$Identity = "FXJEFE_Node_$(Get-Date -Format 'yyyyMMdd_HHmmss')_$([guid]::NewGuid().ToString().Substring(0,8))"
Write-Host "Identity: $Identity"
New-Item -ItemType Directory -Force -Path "$env:USERPROFILE\Documents\$Identity" | Out-Null
$Identity | Out-File -FilePath .identity -Encoding utf8

if (Get-Command python -ErrorAction SilentlyContinue) {
    python -m venv .venv
    .\.venv\Scripts\Activate.ps1
    pip install -q --upgrade pip
    pip install -q optuna "ray[tune]" xgboost scikit-learn pandas numpy
}

Write-Host "OG write guard check..."
python -c "from pathlib import Path; import sys; sys.path.insert(0,'.'); from runtime.submodel_registry import refuse_og_write; 
try:
    refuse_og_write(Path('models/og_early_2025/test')); print('ERROR')
except PermissionError:
    print('OG write guard: OK')
"

if ($env:RUN_TUNERS -eq "1") {
    Write-Host "Running Optuna..."
    python scripts/train_submodel_optuna.py
    Write-Host "Running Ray Tune..."
    python scripts/train_submodel_raytune.py
}

Write-Host ""
Write-Host "=== A-Z complete ==="
Write-Host "Identity: .identity"
Write-Host "Next: MT5/FTMO sync, Cloudflare NS switch, Mega import"
Write-Host "Live signals remain on locked OG models only"
