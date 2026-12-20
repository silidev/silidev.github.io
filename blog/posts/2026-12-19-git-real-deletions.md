---
title: "Git Diff Lies About Deletions — This Tool Shows What Actually Vanished"
date: 2026-12-19
type: major
tags: [dev]
project: git-real-deletions
summary: "A CLI tool that filters out cross-file moves, additions, and context so you only see lines that were truly deleted."
repo: https://github.com/silidev/git-real-deletions
demo: ""
---

## Why

During refactoring — especially with AI coding agents or large note vaults — `git diff` happily shows hundreds of scary red lines even when you only moved paragraphs or split one file into two. Checking whether something important actually disappeared becomes tedious fast.

`git-real-deletions` answers one narrow, high-trust question: **what content is genuinely gone?**

## What It Does

- Parses a Git diff and strips out additions, unchanged context, and lines that were merely **moved across files**.
- Optionally checks for remaining duplicates across the repository before flagging a line as truly deleted.
- Leaves you with a short, readable review list so you catch accidental losses without reading pages of red noise.

## Why It Matters

Small tools that eliminate review anxiety pay for themselves on day one. Instead of blindly trusting a huge refactor, you can verify real deletions in seconds.
