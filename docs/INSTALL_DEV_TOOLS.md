# INSTALL_DEV_TOOLS.md
# Node 205 (Vantage Live 14) — individual winget commands + notes

## Quick winget (elevated PowerShell)

```powershell
winget install --id Git.Git -e --accept-package-agreements --accept-source-agreements --silent
winget install --id GitHub.cli -e --accept-package-agreements --accept-source-agreements --silent
winget install --id OpenJS.NodeJS -e --accept-package-agreements --accept-source-agreements --silent   # npx
winget install --id Docker.DockerCLI -e --accept-package-agreements --accept-source-agreements --silent
winget install --id RedHat.Podman -e --accept-package-agreements --accept-source-agreements --silent
winget install --id Anaconda.Miniconda3 -e --accept-package-agreements --accept-source-agreements --silent
winget install --id Oracle.VirtualBox -e --accept-package-agreements --accept-source-agreements --silent
winget install --id Mega.MEGASync -e --accept-package-agreements --accept-source-agreements --silent
winget install --id Python.Python.3.8 -e --accept-package-agreements --accept-source-agreements --silent
winget install --id SQLite.SQLite -e --accept-package-agreements --accept-source-agreements --silent
winget install --id Microsoft.VisualStudio.2022.BuildTools -e --accept-package-agreements --accept-source-agreements --silent --override "--passive --wait --add Microsoft.VisualStudio.Workload.VCTools;includeRecommended"
```

## Hyper-V
```powershell
Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All -NoRestart
```
(Pro/Enterprise only; BIOS virt required; reboot after)

## Notes
- **MT5**: broker-specific. On 205 use Vantage Markets installer; typical path `C:\Program Files\Vantage Markets MT5 Terminal\`. Confirm terminal/account.
- **VirtualBox Guest Additions**: install *inside* the guest (Devices → Insert Guest Additions CD Image).
- **Python 3.8.11**: winget gives 3.8.x (usually 3.8.10). Exact 3.8.11 from python.org if needed.
- **MEGAsync**: if hash mismatch, add `--ignore-security-hash`.
- New terminal after install for PATH. Reboot recommended after Hyper-V / Build Tools.

Run the `.ps1` or the individual lines.
