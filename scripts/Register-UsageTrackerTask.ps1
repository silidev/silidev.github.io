param(
  [string]$Time = '18:30',
  [string]$TaskName = 'Silidev-UsageTracker-Daily'
)

$ErrorActionPreference = 'Stop'
$scriptPath = Join-Path $PSScriptRoot 'Track-ToolUsage.ps1'
$pwshExe = 'C:\Users\helge\AppData\Local\Microsoft\WindowsApps\pwsh.exe'
$conhostExe = 'C:\Windows\System32\conhost.exe'
$args = "--headless `"$pwshExe`" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$scriptPath`""

$action = New-ScheduledTaskAction -Execute $conhostExe -Argument $args
$trigger = New-ScheduledTaskTrigger -Daily -At $Time
$principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Limited
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 5) -MultipleInstances IgnoreNew

Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force | Out-Null
Write-Host "Registered scheduled task '$TaskName' daily at $Time"
