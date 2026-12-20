# silidev.github.io

- **3-Letter Code:** `SIO`
- **Live URL:** `https://silidev.github.io/` (GitHub Pages from `main` branch `/`, `.nojekyll` enabled).
- **Critical invariant:** NEVER delete or modify `.well-known/assetlinks.json` or `.nojekyll` (required for Android TWA Digital Asset Links).
- **Catalog data:** `tools.json` drives all rendered cards in `index.html` / `app.js` and `llms.txt`.
  - Categories: `antigravity`, `windows`, `dev`, `obsidian`, `web`.
  - Metadata fields per entry:
    - `since` (`YYYY-MM-DD`): first publication / initial commit date.
    - `usage`: `"daily"` (`Daily driver`), `"regular"` (`Regularly used`), `"occasional"` (`Occasional`), or `"new"` (`New / early`).
    - `activeDays` (optional integer): merged from `%LOCALAPPDATA%\silidev-usage\usage.json` via `scripts\sync-catalog.ps1 -ImportUsage`.
  - `WHEN` a new public tool is published -> append its entry to `tools.json`, run `pwsh -NoProfile -File .\scripts\sync-catalog.ps1` (pre-renders static HTML cards + `SoftwareApplication` JSON-LD in `index.html` and regenerates `llms.txt`), commit & push.
- **Usage tracker:**
  - `scripts\Track-ToolUsage.ps1` logs active tools on HP18 once per day into `%LOCALAPPDATA%\silidev-usage\usage.json` (never committed; pass `-SyncCatalog` to merge integer `activeDays` into `tools.json`).
  - Scheduled Task `\Silidev-UsageTracker-Daily` (registered via `scripts\Register-UsageTrackerTask.ps1`) runs daily at `18:30`.
- **Tests:** `pwsh -NoProfile -File .\tests\Test-CatalogAndTracker.ps1`.
