---
title: "AdminGate: Elevated Commands With an Audit Log Instead of Endless UAC Prompts"
date: 2026-12-20
type: update
tags: [antigravity, windows]
project: AdminGate
summary: "Initial release of AdminGate, a Windows system tray runner for elevated commands with per-conversation tabs and destructive-command approval."
repo: https://github.com/silidev/AdminGate
demo: ""
---

## Why

Approving repetitive Windows UAC popups slows down automation workflows while giving surprisingly little visibility into what actually ran. `AdminGate` moves elevated execution into a dedicated system tray runner with full audit logging, per-conversation tabs, and explicit approval gates for destructive commands.

## Status

Published `2026-12-20` — early daily testing on Windows 10.
