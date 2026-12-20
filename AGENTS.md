# silidev.github.io

- **3-Letter Code:** `SIO`
- **Live URL:** `https://silidev.github.io/` (GitHub Pages from `main` branch `/`, `.nojekyll` enabled).
- **Critical invariant:** NEVER delete or modify `.well-known/assetlinks.json` or `.nojekyll` (required for Android TWA Digital Asset Links).
- **Catalog data:** `tools.json` drives all rendered cards in `index.html` / `app.js` and `llms.txt`.
  - Categories: `antigravity`, `windows`, `dev`, `obsidian`, `web`.
  - `WHEN` a new public tool is published -> append its entry to `tools.json`, run `pwsh -NoProfile -File .\scripts\sync-catalog.ps1` (pre-renders static HTML cards + `SoftwareApplication` JSON-LD in `index.html` and regenerates `llms.txt`), commit & push.
