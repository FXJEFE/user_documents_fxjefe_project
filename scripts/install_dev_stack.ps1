# install_dev_stack.ps1
# Node 205 (Vantage Live 14) — one-shot elevated PowerShell
# Installs: Git, gh, Node (npx), Docker CLI, Podman, Miniconda, VirtualBox, MEGASync, Python 3.8, SQLite, VS Build Tools
# Hyper-V optional (commented; Pro/Enterprise + BIOS virt required)
# MT5: install Vantage Markets terminal separately (see notes)
# Run in elevated PowerShell

#Requires -RunAsAdministrator
$ErrorActionPreference = "Continue"

Write-Host "=============================================="
Write-Host "  FXJEFE Node 205 — Dev Stack Installer"
Write-Host "  Vantage Live 14"
Write-Host "=============================================="

function Install-Winget($id, $extra = "") {
    Write-Host "`nInstalling $id ..."
    $cmd = "winget install --id $id -e --accept-package-agreements --accept-source-agreements --silent $extra"
    Invoke-Expression $cmd
}

Install-Winget "Git.Git"
Install-Winget "GitHub.cli"
Install-Winget "OpenJS.NodeJS"          # npx
Install-Winget "Docker.DockerCLI"
Install-Winget "RedHat.Podman"
Install-Winget "Anaconda.Miniconda3"
Install-Winget "Oracle.VirtualBox"
Install-Winget "Mega.MEGASync"
Install-Winget "Python.Python.3.8"
Install-Winget "SQLite.SQLite"
Install-Winget "Microsoft.VisualStudio.2022.BuildTools" "--override `"--passive --wait --add Microsoft.VisualStudio.Workload.VCTools;includeRecommended`""

Write-Host "`n=== Hyper-V (optional) ==="
Write-Host "Uncomment the next line if this is Windows Pro/Enterprise and virt is enabled in BIOS:"
# Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All -NoRestart

Write-Host "`n=== MT5 (manual) ==="
Write-Host "Install Vantage Markets MT5 terminal."
Write-Host "Typical path: C:\Program Files\Vantage Markets MT5 Terminal\"
Write-Host "Confirm terminal and account after install."

Write-Host "`n=== Notes ==="
Write-Host "- VirtualBox Guest Additions: install inside the guest (Devices → Insert Guest Additions CD Image)."
Write-Host "- Python 3.8.11: winget gives 3.8.x (usually 3.8.10). Exact 3.8.11 from python.org if needed."
Write-Host "- MEGASync: if hash mismatch, add --ignore-security-hash."
Write-Host "- New terminal after install for PATH."
Write-Host "- Reboot recommended after Hyper-V / Build Tools."
Write-Host ""
Write-Host "Dev stack install finished. Open a new PowerShell and verify with:"
Write-Host "  git --version ; gh --version ; node --version ; docker --version ; podman --version ; conda --version ; python --version"
