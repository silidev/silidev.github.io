$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$toolsPath = Join-Path $root 'tools.json'
$indexPath = Join-Path $root 'index.html'
$llmsPath = Join-Path $root 'llms.txt'
$trackerScript = Join-Path $root 'scripts\Track-ToolUsage.ps1'

function Assert-Equals {
  param($Expected, $Actual, [string]$Message, [string]$TestName)
  if ($Expected -ne $Actual) {
    $file = $MyInvocation.ScriptName
    throw "FAILED [$TestName] in ${file}: $Message (expected='$Expected', actual='$Actual')"
  }
}

function Assert-True {
  param([bool]$Condition, [string]$Message, [string]$TestName)
  if (-not $Condition) {
    $file = $MyInvocation.ScriptName
    throw "FAILED [$TestName] in ${file}: $Message"
  }
}

# Test 1: tools.json schema and contents
function Test-ToolsJsonSchema {
  $testName = 'Test-ToolsJsonSchema'
  $tools = Get-Content $toolsPath -Raw -Encoding UTF8 | ConvertFrom-Json
  Assert-Equals 24 $tools.Count 'Expected 24 tools in tools.json' $testName

  $handy = $tools | Where-Object { $_.name -eq 'HandyASR' } | Select-Object -First 1
  Assert-True ($null -ne $handy) 'HandyASR must be present' $testName
  Assert-Equals 'daily' $handy.usage 'HandyASR usage must be daily' $testName
  Assert-Equals '2026-12-12' $handy.since 'HandyASR since must be 2026-12-12' $testName

  $modelDuel = $tools | Where-Object { $_.name -eq 'model-duel' } | Select-Object -First 1
  Assert-Equals 'occasional' $modelDuel.usage 'model-duel usage must be occasional' $testName
  Assert-True (-not ($modelDuel.PSObject.Properties['featured'])) 'model-duel must not be featured' $testName

  $validUsage = @('daily', 'regular', 'occasional', 'new')
  foreach ($t in $tools) {
    Assert-True ($t.since -match '^\d{4}-\d{2}-\d{2}$') "$($t.name) must have YYYY-MM-DD since" $testName
    Assert-True ($validUsage -contains $t.usage) "$($t.name) must have valid usage" $testName
    if ($t.PSObject.Properties['screenshot'] -and $t.screenshot) {
      $shotPath = Join-Path $root ($t.screenshot -replace '/', '\')
      Assert-True (Test-Path $shotPath) "$($t.name) screenshot file must exist at $shotPath" $testName
      Assert-True ($t.PSObject.Properties['screenshotAlt'] -and [bool]$t.screenshotAlt) "$($t.name) must have screenshotAlt when screenshot is set" $testName
    }
  }
  foreach ($reqName in @('agy-model-switch', 'TrayIconsMenu', 'HandyASR', 'agySleepPC')) {
    $entry = $tools | Where-Object { $_.name -eq $reqName } | Select-Object -First 1
    Assert-True ($null -ne $entry -and [bool]$entry.screenshot) "$reqName must have screenshot configured" $testName
  }
}

# Test 2: index.html and llms.txt synced output
function Test-SyncedOutputs {
  $testName = 'Test-SyncedOutputs'
  $html = Get-Content $indexPath -Raw -Encoding UTF8
  $llms = Get-Content $llmsPath -Raw -Encoding UTF8

  Assert-True ($html.Contains('id="daily-only-toggle"')) 'index.html must contain daily-only-toggle' $testName
  Assert-True ($html.Contains('Showing 24 of 24 tools')) 'index.html must show 24 of 24 tools' $testName
  Assert-True ($html.Contains('usage-badge usage-daily')) 'index.html must contain usage-daily badge' $testName
  Assert-True ($html.Contains('"datePublished": "2026-12-12"')) 'index.html JSON-LD must include datePublished' $testName
  Assert-True ($html.Contains('class="card-shot"')) 'index.html must contain card-shot preview button' $testName
  Assert-True ($html.Contains('id="screenshot-lightbox"')) 'index.html must contain screenshot-lightbox dialog' $testName
  Assert-True ($html.Contains('"screenshot": "https://silidev.github.io/screenshots/agy-model-switch.png"')) 'index.html JSON-LD must include screenshot URL' $testName
  Assert-True ($llms.Contains('**[HandyASR](https://github.com/silidev/Handy)**')) 'llms.txt must include HandyASR' $testName
  Assert-True ($llms.Contains('[Daily driver, since 2026-12-12')) 'llms.txt must include usage and since metadata' $testName
}

# Test 3: Track-ToolUsage.ps1 idempotency in isolated temp state
function Test-UsageTrackerIdempotency {
  $testName = 'Test-UsageTrackerIdempotency'
  $tempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("sio-test-" + [guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory -Path $tempDir -Force | Out-Null
  $tempState = Join-Path $tempDir 'usage.json'
  try {
    & $trackerScript -StatePath $tempState -Date '2026-12-20' | Out-Null
    Assert-True (Test-Path $tempState) 'usage.json must be created' $testName
    $first = Get-Content $tempState -Raw -Encoding UTF8 | ConvertFrom-Json

    & $trackerScript -StatePath $tempState -Date '2026-12-20' | Out-Null
    $second = Get-Content $tempState -Raw -Encoding UTF8 | ConvertFrom-Json

    $firstKeys = @($first.tools.PSObject.Properties.Name)
    $secondKeys = @($second.tools.PSObject.Properties.Name)
    Assert-Equals $firstKeys.Count $secondKeys.Count 'Idempotent run must keep same tool count' $testName
    foreach ($k in $secondKeys) {
      Assert-Equals 1 ([int]$second.tools.$k.activeDays) "$k activeDays must remain 1 on same-day rerun" $testName
    }
  } finally {
    Remove-Item -Path $tempDir -Recurse -Force -ErrorAction SilentlyContinue
  }
}

Test-ToolsJsonSchema
Test-SyncedOutputs
Test-UsageTrackerIdempotency
Write-Host 'ALL TESTS PASSED (3/3)'
