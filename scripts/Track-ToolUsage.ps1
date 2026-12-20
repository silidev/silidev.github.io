param(
  [string]$StatePath = (Join-Path $env:LOCALAPPDATA 'silidev-usage\usage.json'),
  [switch]$SyncCatalog,
  [string]$Date = (Get-Date -Format 'yyyy-MM-dd')
)

$ErrorActionPreference = 'Stop'
$utf8 = [System.Text.UTF8Encoding]::new($false)
$todayDate = [datetime]::ParseExact($Date, 'yyyy-MM-dd', [System.Globalization.CultureInfo]::InvariantCulture).Date

function Add-DetectedTool {
  param(
    [hashtable]$Detected,
    [string]$ToolName,
    [string]$Signal
  )
  if (-not $Detected.ContainsKey($ToolName)) {
    $Detected[$ToolName] = [System.Collections.Generic.HashSet[string]]::new()
  }
  [void]$Detected[$ToolName].Add($Signal)
}

function Test-TaskRanToday {
  param([string]$TaskName, [datetime]$TargetDate)
  try {
    $info = Get-ScheduledTaskInfo -TaskName $TaskName -ErrorAction Stop
    return ($info.LastRunTime.Date -eq $TargetDate -and $info.LastTaskResult -eq 0)
  } catch {
    return $false
  }
}

function Test-FileModifiedToday {
  param([string]$Path, [datetime]$TargetDate)
  if (-not (Test-Path $Path)) { return $false }
  return ((Get-Item $Path).LastWriteTime.Date -eq $TargetDate)
}

$detected = @{}

# 1. Running processes
$procs = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue
$procChecks = @(
  @{ Tool = 'HandyASR'; Match = { param($p) $p.Name -eq 'handy.exe' } },
  @{ Tool = 'agy-model-switch'; Match = { param($p) $p.Name -eq 'AgyModelBadge.exe' -or $p.CommandLine -match 'agy-model-switch' } },
  @{ Tool = 'agySleepPC'; Match = { param($p) $p.CommandLine -match 'agySleepPC' } },
  @{ Tool = 'antigravity-GUI-viewer'; Match = { param($p) $p.CommandLine -match 'antigravity-GUI-viewer' } },
  @{ Tool = 'agy-notif-tray'; Match = { param($p) $p.CommandLine -match 'agy-notif-tray' } },
  @{ Tool = 'TrayIconsMenu'; Match = { param($p) $p.CommandLine -match 'TrayIconsMenu' } },
  @{ Tool = 'notif-sidebar'; Match = { param($p) $p.CommandLine -match 'notif-sidebar' } },
  @{ Tool = 'IdleAlert'; Match = { param($p) $p.Name -match '^IdleAlert' -or $p.CommandLine -match 'IdleAlert' } }
)

foreach ($p in $procs) {
  foreach ($check in $procChecks) {
    if (& $check.Match $p) {
      Add-DetectedTool -Detected $detected -ToolName $check.Tool -Signal 'process'
    }
  }
}

# 2. Scheduled tasks run successfully today
$taskChecks = @(
  @{ Tool = 'agySleepPC'; Task = 'agySleepPC' },
  @{ Tool = 'agyIdleTasks'; Task = 'agyIdleTasks' },
  @{ Tool = 'agy-rules-quota-monitor'; Task = 'AgyRulesQuotaMonitor' },
  @{ Tool = 'git-real-deletions'; Task = 'GitRealDeletions-O1' }
)
foreach ($tc in $taskChecks) {
  if (Test-TaskRanToday -TaskName $tc.Task -TargetDate $todayDate) {
    Add-DetectedTool -Detected $detected -ToolName $tc.Tool -Signal "task:$($tc.Task)"
  }
}

# 3. Local activity files & active plugin/app combinations
$handyDb = Join-Path $env:APPDATA 'com.pais.handy\history.db'
if (Test-FileModifiedToday -Path $handyDb -TargetDate $todayDate) {
  Add-DetectedTool -Detected $detected -ToolName 'HandyASR' -Signal 'history.db'
}

$agyRunning = [bool]($procs | Where-Object { $_.Name -match 'Antigravity' } | Select-Object -First 1)
$pluginsJsonPath = Join-Path $env:USERPROFILE '.gemini\config\plugins.json'
if ($agyRunning -and (Test-Path $pluginsJsonPath)) {
  try {
    $pluginsCfg = Get-Content $pluginsJsonPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $included = @()
    foreach ($entry in $pluginsCfg.entries) {
      if ($entry.include_only) { $included += $entry.include_only }
    }
    foreach ($pTool in @('antigravity-quota-hook', 'antigravity-GUI-viewer', 'agySleepPC')) {
      if ($included -contains $pTool) {
        Add-DetectedTool -Detected $detected -ToolName $pTool -Signal 'antigravity-plugin'
      }
    }
  } catch { }
}

$obsidianRunning = [bool]($procs | Where-Object { $_.Name -eq 'Obsidian.exe' } | Select-Object -First 1)
$obsPluginsPath = 'L:\ObsSync\o1\.obsidian\community-plugins.json'
if ($obsidianRunning -and (Test-Path $obsPluginsPath)) {
  try {
    $obsPlugins = Get-Content $obsPluginsPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $obsMap = @{
      'id-from-title'        = 'obsidian-id-from-title'
      'move-to-subfolder'    = 'obsidian-move-to-subfolder'
      'move-to-linking-file' = 'obsididan-move-to-linking-file'
    }
    foreach ($k in $obsMap.Keys) {
      if ($obsPlugins -contains $k) {
        Add-DetectedTool -Detected $detected -ToolName $obsMap[$k] -Signal 'obsidian-plugin'
      }
    }
  } catch { }
}

# 4. Load & update state file idempotently
$stateDir = Split-Path -Parent $StatePath
if (-not (Test-Path $stateDir)) {
  New-Item -ItemType Directory -Path $stateDir -Force | Out-Null
}

$state = [ordered]@{
  version   = 1
  updatedAt = (Get-Date).ToString('o')
  tools     = [ordered]@{}
}

if (Test-Path $StatePath) {
  try {
    $existing = Get-Content $StatePath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($existing.tools) {
      foreach ($prop in $existing.tools.PSObject.Properties) {
        $daysList = @()
        if ($prop.Value.days) { $daysList = @($prop.Value.days | Select-Object -Unique | Sort-Object) }
        $sigList = @()
        if ($prop.Value.signals) { $sigList = @($prop.Value.signals | Select-Object -Unique | Sort-Object) }
        $state.tools[$prop.Name] = [ordered]@{
          firstSeen  = $prop.Value.firstSeen
          lastSeen   = $prop.Value.lastSeen
          activeDays = $daysList.Count
          days       = $daysList
          signals    = $sigList
        }
      }
    }
  } catch { }
}

foreach ($toolName in ($detected.Keys | Sort-Object)) {
  $signalsNow = @($detected[$toolName] | Sort-Object)
  if ($state.tools.Contains($toolName)) {
    $entry = $state.tools[$toolName]
    $daysSet = [System.Collections.Generic.HashSet[string]]::new([string[]]$entry.days)
    [void]$daysSet.Add($Date)
    $sigSet = [System.Collections.Generic.HashSet[string]]::new([string[]]$entry.signals)
    foreach ($s in $signalsNow) { [void]$sigSet.Add($s) }

    $sortedDays = @($daysSet | Sort-Object)
    $entry.firstSeen = $sortedDays[0]
    $entry.lastSeen = $sortedDays[-1]
    $entry.activeDays = $sortedDays.Count
    $entry.days = $sortedDays
    $entry.signals = @($sigSet | Sort-Object)
  } else {
    $state.tools[$toolName] = [ordered]@{
      firstSeen  = $Date
      lastSeen   = $Date
      activeDays = 1
      days       = @($Date)
      signals    = $signalsNow
    }
  }
}

$jsonOut = ($state | ConvertTo-Json -Depth 6) -replace "`r`n", "`n"
[System.IO.File]::WriteAllText($StatePath, $jsonOut + "`n", $utf8)
Write-Host "Logged $($detected.Count) active tools for $Date -> $StatePath"

if ($SyncCatalog) {
  $syncScript = Join-Path $PSScriptRoot 'sync-catalog.ps1'
  & $syncScript -ImportUsage -UsageFile $StatePath
}
