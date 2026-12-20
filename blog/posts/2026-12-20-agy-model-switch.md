---
title: "Stop Clicking Three Menus Every Time You Want a Smarter AI Model"
date: 2026-12-20
type: major
tags: [antigravity, windows]
project: agy-model-switch
summary: "A one-key AutoHotkey v2 switcher for Google Antigravity on Windows that changes both model and thinking effort — plus a live quota badge."
repo: https://github.com/silidev/agy-model-switch
demo: ""
---

## Why

When you work with Google Antigravity all day, switching between a fast model for tiny edits and a deeper model for hard debugging happens constantly. Doing that by hand through nested dropdown menus breaks focus every single time.

`agy-model-switch` is a small Windows utility built with **AutoHotkey v2** and UI Automation so switching models — and thinking effort — takes a single keypress.

## What It Does

- Switches model and thinking effort in one hotkey press.
- Works directly against Antigravity's desktop UI on Windows 10.
- Includes a live overlay badge showing weekly quota right next to the model selector, so you know what each switch costs before burning your budget.

## Trade-Offs

Because it relies on Windows UI Automation rather than a private API, it is Windows-only and assumes Antigravity's selector remains discoverable. In exchange, it needs zero patches to Antigravity itself and stays easy to inspect and tweak.
