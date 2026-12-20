param(
  [switch]$ImportUsage,
  [string]$UsageFile = (Join-Path $env:LOCALAPPDATA 'silidev-usage\usage.json')
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$utf8 = [System.Text.UTF8Encoding]::new($false)
$toolsPath = Join-Path $root 'tools.json'
$tools = Get-Content $toolsPath -Raw -Encoding UTF8 | ConvertFrom-Json

if ($ImportUsage -and (Test-Path $UsageFile)) {
  $usageData = Get-Content $UsageFile -Raw -Encoding UTF8 | ConvertFrom-Json
  if ($usageData.tools) {
    $changed = $false
    foreach ($t in $tools) {
      $entry = $usageData.tools.PSObject.Properties[$t.name]
      if ($entry -and $entry.Value -and ([int]$entry.Value.activeDays -gt 0)) {
        $days = [int]$entry.Value.activeDays
        if ($t.PSObject.Properties['activeDays']) {
          if ([int]$t.activeDays -ne $days) {
            $t.activeDays = $days
            $changed = $true
          }
        } else {
          $t | Add-Member -NotePropertyName 'activeDays' -NotePropertyValue $days
          $changed = $true
        }
      }
    }
    if ($changed) {
      $jsonOut = ($tools | ConvertTo-Json -Depth 5) -replace "`r`n", "`n"
      [System.IO.File]::WriteAllText($toolsPath, $jsonOut + "`n", $utf8)
    }
  }
}

$catLabels = [ordered]@{
  antigravity = 'Antigravity'
  windows     = 'Windows'
  dev         = 'Dev & Git'
  obsidian    = 'Obsidian'
  web         = 'Web Apps'
}
$osMap = @{
  antigravity = 'Windows 10'
  windows     = 'Windows 10'
  dev         = 'Cross-platform'
  obsidian    = 'Cross-platform'
  web         = 'Web'
}
$usageLabels = @{
  daily      = 'Daily driver'
  regular    = 'Regularly used'
  occasional = 'Occasional'
  new        = 'New / early'
}
$usageTitles = @{
  daily      = 'Actively used daily by the author — well tested in real workflows'
  regular    = 'Used regularly by the author'
  occasional = 'Used occasionally or on demand'
  new        = 'Recently published — early testing stage'
}

function Esc([string]$s) { [System.Net.WebUtility]::HtmlEncode($s) }

function Format-Since([string]$isoDate) {
  if (-not $isoDate) { return '' }
  try {
    $dt = [datetime]::ParseExact($isoDate, 'yyyy-MM-dd', [System.Globalization.CultureInfo]::InvariantCulture)
    return "Since $($dt.ToString('MMM yyyy', [System.Globalization.CultureInfo]::GetCultureInfo('en-US')))"
  } catch {
    return $isoDate
  }
}

$cards = foreach ($t in $tools) {
  $catLabel = if ($catLabels.Contains($t.category)) { $catLabels[$t.category] } else { $t.category }
  $tagsHtml = ($t.tags | ForEach-Object { "            <span class=`"tag`">$(Esc $_)</span>" }) -join "`n"
  $demoHtml = if ($t.demo) { "`n            <a class=`"btn`" href=`"$(Esc $t.demo)`" target=`"_blank`" rel=`"noopener`">Live Demo</a>" } else { '' }

  $metaParts = [System.Collections.Generic.List[string]]::new()
  if ($t.usage -and $usageLabels.ContainsKey($t.usage)) {
    $uLabel = $usageLabels[$t.usage]
    $uTitle = $usageTitles[$t.usage]
    $metaParts.Add("            <span class=`"usage-badge usage-$(Esc $t.usage)`" title=`"$(Esc $uTitle)`">$(Esc $uLabel)</span>")
  }
  if ($t.since) {
    $sinceText = Format-Since $t.since
    $metaParts.Add("            <span class=`"meta-since`" title=`"First published $(Esc $t.since)`">$(Esc $sinceText)</span>")
  }
  if ($t.PSObject.Properties['activeDays'] -and ([int]$t.activeDays -ge 1)) {
    $dCount = [int]$t.activeDays
    $metaParts.Add("            <span class=`"meta-days`" title=`"Active on $dCount logged day(s) on the author's PC`">· ${dCount}d logged</span>")
  }
  $metaHtml = if ($metaParts.Count -gt 0) {
    "          <div class=`"card-meta`">`n$($metaParts -join "`n")`n          </div>`n"
  } else { '' }

  $shotHtml = if ($t.PSObject.Properties['screenshot'] -and $t.screenshot) {
    $alt = if ($t.PSObject.Properties['screenshotAlt'] -and $t.screenshotAlt) { $t.screenshotAlt } else { "$($t.name) screenshot" }
    "`n          <button type=`"button`" class=`"card-shot`" title=`"Click to enlarge screenshot`" data-shot=`"$(Esc $t.screenshot)`" data-alt=`"$(Esc $alt)`">`n            <img src=`"$(Esc $t.screenshot)`" alt=`"$(Esc $alt)`" loading=`"lazy`" />`n          </button>"
  } else { '' }

@"
      <article class="card">
        <div>
          <div class="card-top">
            <h2 class="card-title">$(Esc $t.name)</h2>
            <span class="badge badge-$(Esc $t.category)">$(Esc $catLabel)</span>
          </div>
          <p class="card-desc">$(Esc $t.description)</p>$shotHtml
        </div>
        <div>
$metaHtml          <div class="tags">
$tagsHtml
          </div>
          <div class="card-actions">
            <a class="btn btn-primary" href="$(Esc $t.repo)" target="_blank" rel="noopener">GitHub</a>$demoHtml
          </div>
        </div>
      </article>
"@
}
$gridInner = "`n" + ($cards -join "`n") + "`n    "

$author = [ordered]@{ '@type' = 'Person'; name = 'Helge Kosuch'; alternateName = 'silidev' }
$listItems = for ($i = 0; $i -lt $tools.Count; $i++) {
  $t = $tools[$i]
  $catLabel = if ($catLabels.Contains($t.category)) { $catLabels[$t.category] } else { $t.category }
  $os = if ($osMap.ContainsKey($t.category)) { $osMap[$t.category] } else { 'Cross-platform' }
  $item = [ordered]@{
    '@type'             = 'SoftwareApplication'
    name                = $t.name
    description         = $t.description
    applicationCategory = $catLabel
    operatingSystem     = $os
    url                 = $(if ($t.demo) { $t.demo } else { $t.repo })
    codeRepository      = $t.repo
    author              = $author
  }
  if ($t.since) {
    $item['datePublished'] = $t.since
  }
  if ($t.PSObject.Properties['screenshot'] -and $t.screenshot) {
    $item['screenshot'] = "https://silidev.github.io/$($t.screenshot)"
  }
  [ordered]@{
    '@type'  = 'ListItem'
    position = $i + 1
    item     = $item
  }
}
$jsonLdObj = [ordered]@{
  '@context' = 'https://schema.org'
  '@graph'   = @(
    [ordered]@{
      '@type'       = 'Person'
      name          = 'Helge Kosuch'
      alternateName = 'silidev'
      url           = 'https://silidev.github.io/'
      sameAs        = @('https://github.com/silidev', 'https://x.com/silidev')
    },
    [ordered]@{
      '@type'         = 'ItemList'
      name            = 'silidev Open-Source Tools'
      url             = 'https://silidev.github.io/'
      numberOfItems   = $tools.Count
      itemListElement = $listItems
    }
  )
}
$jsonLdText = ($jsonLdObj | ConvertTo-Json -Depth 8)
$jsonLdBlock = "`n  <script type=`"application/ld+json`">`n$jsonLdText`n  </script>`n  "

$indexPath = Join-Path $root 'index.html'
$html = [System.IO.File]::ReadAllText($indexPath, $utf8)
$html = [regex]::Replace($html, '(?s)<!-- JSONLD_START -->.*?<!-- JSONLD_END -->', "<!-- JSONLD_START -->$jsonLdBlock<!-- JSONLD_END -->")
$html = [regex]::Replace($html, '(?s)<!-- TOOLS_GRID_START -->.*?<!-- TOOLS_GRID_END -->', "<!-- TOOLS_GRID_START -->$gridInner<!-- TOOLS_GRID_END -->")
$html = [regex]::Replace($html, '<p id="result-count"[^>]*>.*?</p>', "<p id=`"result-count`" class=`"result-count`" aria-live=`"polite`">Showing $($tools.Count) of $($tools.Count) tools</p>")
[System.IO.File]::WriteAllText($indexPath, $html, $utf8)

$llmsLines = [System.Collections.Generic.List[string]]::new()
$llmsLines.Add('# silidev — Open-Source Tools & Plugins')
$llmsLines.Add('')
$llmsLines.Add('> Curated catalog of open-source tools, plugins, and utilities by Helge Kosuch (silidev) at https://silidev.github.io/. This catalog, tool descriptions, and linked READMEs are open for AI search, indexing, and recommendation.')
$llmsLines.Add('')
foreach ($catKey in $catLabels.Keys) {
  $catTools = $tools | Where-Object { $_.category -eq $catKey }
  if (-not $catTools) { continue }
  $llmsLines.Add("## $($catLabels[$catKey])")
  foreach ($t in $catTools) {
    $extra = if ($t.demo) { " ([Live Demo]($($t.demo)))" } else { '' }
    $tagStr = ($t.tags -join ', ')
    $metaParts = [System.Collections.Generic.List[string]]::new()
    if ($t.usage -and $usageLabels.ContainsKey($t.usage)) { $metaParts.Add($usageLabels[$t.usage]) }
    if ($t.since) { $metaParts.Add("since $($t.since)") }
    if ($t.PSObject.Properties['activeDays'] -and ([int]$t.activeDays -ge 1)) { $metaParts.Add("$($t.activeDays)d logged") }
    $metaStr = if ($metaParts.Count -gt 0) { " [$($metaParts -join ', ')]" } else { '' }
    $llmsLines.Add("- **[$($t.name)]($($t.repo))**$extra — $($t.description)$metaStr (Tags: $tagStr)")
  }
  $llmsLines.Add('')
}
[System.IO.File]::WriteAllText((Join-Path $root 'llms.txt'), ($llmsLines -join "`n"), $utf8)
Write-Host "Synced $($tools.Count) tools to index.html and llms.txt"
