---
title: "Obsidian 1.16 Broke My 3-Row Mobile Toolbar — Here's the One-Tap Fix"
date: 2026-12-25
type: major
tags: [obsidian]
project: obsidian-mobile-toolbar-fix
summary: "Restore a compact 3-row mobile toolbar after Obsidian 1.16's Native Interface update, sync legacy and new command keys, and hide the space-wasting X button."
repo: https://github.com/silidev/obsidian-mobile-toolbar-fix
demo: ""
---

## Why

When Obsidian 1.16 rolled out its new **Native Interface** by default on mobile, my carefully built 3-row, 30-command Android toolbar suddenly vanished into a single scrolling row.

Switching Native Interface off brought the WebView toolbar back, **Commander** could style rows again — and yet 30 commands still overflowed onto 5 cramped rows because Obsidian's built-in **Toggle keyboard (`X`)** button stole an entire column on the right.

Yes, building a whole Obsidian plugin for a single annoying update sounds slightly overkill. But a plugin is far easier for other affected users to discover, install, and configure than a buried gist or shell script.

## What Happened Under the Hood

Obsidian 1.16 splits mobile toolbar state across three keys in `<configDir>/app.json`:

- `mobileNativeInterface`: switches between the new native UI (`true`) and the legacy WebView UI (`false`).
- `mobileToolbarCommands`: your pre-1.16 command list.
- `mobileToolbarButtons`: the new 1.16 toolbar button list.

Because the new Native Interface renders a native Android UI instead of a WebView, community plugins like **Commander** cannot apply `advancedToolbar.rowCount` multi-row styling there.

## What the Plugin Does

**[Mobile Toolbar Fix](https://github.com/silidev/obsidian-mobile-toolbar-fix)** fixes both issues safely inside Obsidian:

- **One-click legacy restore:** backs up `app.json` (`app.json.mtf-backup.json`), sets `mobileNativeInterface: false`, strips the 4 native-only 1.16 buttons, and mirrors your commands into both `mobileToolbarCommands` and `mobileToolbarButtons`.
- **Optional native migration:** if you actually prefer Obsidian 1.16's single-row Native Interface, one button copies `mobileToolbarCommands` into `mobileToolbarButtons` so you don't lose your icons.
- **Configurable compact CSS:** hides the right-side **Toggle keyboard (`X`)** button and sizes icons evenly across the full width (default: `10` icons/row → 30 commands in exactly 3 rows without scrolling).
- **Backup restore:** revert `app.json` in one tap if needed.

> **Note:** The underlying `app.json` changes and CSS rules were verified on **Obsidian Mobile 1.16.2 (Android, Samsung Galaxy S24+)** with **Commander v0.7.0** (`rowCount: 3`). The packaged plugin itself has not been tested on a device yet — if you try it, feedback or bug reports are very welcome.

## Install Without Waiting for the Community Store

1. Install **BRAT** from Obsidian Community Plugins.
2. Open **Settings → BRAT → Add Beta plugin** and paste: `https://github.com/silidev/obsidian-mobile-toolbar-fix`
3. Enable **Mobile Toolbar Fix** under **Settings → Community plugins**.

Don't want another plugin? The [README](https://github.com/silidev/obsidian-mobile-toolbar-fix#fallback-standalone-css-snippet-no-plugin) also includes the standalone CSS snippet and a copy-paste AI prompt.
