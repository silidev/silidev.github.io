$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$utf8 = [System.Text.UTF8Encoding]::new($false)
$tools = Get-Content (Join-Path $root 'tools.json') -Raw -Encoding UTF8 | ConvertFrom-Json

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

function Esc([string]$s) { [System.Net.WebUtility]::HtmlEncode($s) }

$cards = foreach ($t in $tools) {
  $catLabel = if ($catLabels.Contains($t.category)) { $catLabels[$t.category] } else { $t.category }
  $tagsHtml = ($t.tags | ForEach-Object { "            <span class=`"tag`">$(Esc $_)</span>" }) -join "`n"
  $demoHtml = if ($t.demo) { "`n            <a class=`"btn`" href=`"$(Esc $t.demo)`" target=`"_blank`" rel=`"noopener`">Live Demo</a>" } else { '' }
@"
      <article class="card">
        <div>
          <div class="card-top">
            <h2 class="card-title">$(Esc $t.name)</h2>
            <span class="badge badge-$(Esc $t.category)">$(Esc $catLabel)</span>
          </div>
          <p class="card-desc">$(Esc $t.description)</p>
        </div>
        <div>
          <div class="tags">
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
  [ordered]@{
    '@type'    = 'ListItem'
    position   = $i + 1
    item       = [ordered]@{
      '@type'             = 'SoftwareApplication'
      name                = $t.name
      description         = $t.description
      applicationCategory = $catLabel
      operatingSystem     = $os
      url                 = $(if ($t.demo) { $t.demo } else { $t.repo })
      codeRepository      = $t.repo
      author              = $author
    }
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
    $llmsLines.Add("- **[$($t.name)]($($t.repo))**$extra — $($t.description) (Tags: $tagStr)")
  }
  $llmsLines.Add('')
}
[System.IO.File]::WriteAllText((Join-Path $root 'llms.txt'), ($llmsLines -join "`n"), $utf8)
Write-Host "Synced $($tools.Count) tools to index.html and llms.txt"
