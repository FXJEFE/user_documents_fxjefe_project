# install_scheduled_task.ps1
# Ready-to-run Scheduled Task installer for FXJEFE Watchdog
# Edit the three path variables at the top, then run in elevated PowerShell.

#Requires -RunAsAdministrator

param(
    [string]$PythonExe = "C:\Users\$env:USERNAME\Documents\FXJEFE_Project\venv\Scripts\python.exe",
    [string]$WatchdogPy = "C:\Users\$env:USERNAME\Documents\FXJEFE_Project\watchdog.py",
    [string]$WorkingDir = "C:\Users\$env:USERNAME\Documents\FXJEFE_Project"
)

$ErrorActionPreference = "Continue"

$TaskName = "FXJEFE_Watchdog"

Write-Host "=============================================="
Write-Host "  FXJEFE Scheduled Task Installer"
Write-Host "  Task: $TaskName"
Write-Host "=============================================="

# Validate paths
if (-not (Test-Path $PythonExe)) {
    Write-Host "WARNING: PythonExe not found at $PythonExe"
    Write-Host "Edit the variable at the top of this script and re-run."
}
if (-not (Test-Path $WatchdogPy)) {
    Write-Host "WARNING: WatchdogPy not found at $WatchdogPy"
    Write-Host "Place watchdog.py next to pipeline_runner.py first."
}
if (-not (Test-Path $WorkingDir)) {
    Write-Host "Creating WorkingDir: $WorkingDir"
    New-Item -ItemType Directory -Force -Path $WorkingDir | Out-Null
}

# Unregister existing task if present
if (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) {
    Write-Host "Removing existing task $TaskName..."
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
}

$Action = New-ScheduledTaskAction -Execute $PythonExe -Argument "`"$WatchdogPy`"" -WorkingDirectory $WorkingDir
$Trigger = New-ScheduledTaskTrigger -AtStartup
$Settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -RestartCount 999 -RestartInterval (New-TimeSpan -Minutes 1) -ExecutionTimeLimit ([TimeSpan]::Zero) -MultipleInstances IgnoreNew
$Principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest

Register-ScheduledTask -TaskName $TaskName -Action $Action -Trigger $Trigger -Settings $Settings -Principal $Principal -Force | Out-Null

Write-Host ""
Write-Host "Task registered: $TaskName"
Write-Host "  Trigger: At system startup"
Write-Host "  Principal: SYSTEM (highest privileges)"
Write-Host "  Restart: up to 999 times, every 1 minute on exit"
Write-Host "  Multiple instances: IgnoreNew"
Write-Host "  Execution time limit: None"
Write-Host ""
Write-Host "Control commands:"
Write-Host "  Start-ScheduledTask -TaskName `"$TaskName`""
Write-Host "  Stop-ScheduledTask  -TaskName `"$TaskName`""
Write-Host "  Get-ScheduledTask   -TaskName `"$TaskName`" | Get-ScheduledTaskInfo"
Write-Host "  Unregister-ScheduledTask -TaskName `"$TaskName`" -Confirm:`$false"
Write-Host ""
Write-Host "The task launches watchdog.py, which keeps pipeline_runner.py alive."
Write-Host "OG models and the signal-contract band remain untouched."
Write-Host "First-deploy rule: no hard wall-clock kill; verify progress by stdout / .heartbeat / data in-out."
