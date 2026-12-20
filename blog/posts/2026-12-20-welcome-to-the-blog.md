---
title: "Why I Built a Blog That Hides Half Its Own Posts by Default"
date: 2026-12-20
type: major
tags: [meta, dev]
project: silidev.github.io
summary: "A Simon Willison-inspired static blog built to protect your attention: Highlights first, small project updates on demand, and zero fluff."
repo: https://github.com/silidev/silidev.github.io
demo: "https://silidev.github.io/blog/"
---

## Why

Most personal developer blogs fail new visitors in one of two ways: either they go silent for a year, or they bury good ideas under tiny updates for tools you have never heard of.

I wanted a place inspired by [Simon Willison's weblog](https://simonwillison.net/) — clear chronology, honest notes, topic tags, and RSS feeds — without running Django, PostgreSQL, or a server. Everything here is plain Markdown in Git, compiled into static HTML.

## How Filtering Works

- **Highlights (default):** Self-contained posts that always start with **Why**. If you have never seen a project before, the first paragraph still makes sense.
- **Updates:** Smaller chronological changes, new utilities, and tweaks — hidden until you click **Updates** or **All**.
- **Topic tags:** Filter both views by `antigravity`, `windows`, `dev`, `obsidian`, `web`, or `meta`.
- **Two RSS feeds:** Subscribe to `highlights.xml` for big posts only, or `feed.xml` for everything.

## About the Headlines

You might notice the headlines lean a little lively — closer to light **clickbait / curiosity-gap** writing than dry changelog titles. That is deliberate. I enjoy that style in AI newsletters like *TLDR*, *AlphaSignal*, *Zvi Mowshowitz*, *The Neuron*, and *Digitale Optimisten*. It makes reading more fun.

The rule is simple: the headline may spark curiosity, but the body text has to earn your trust completely. No hype, no filler, no feeling misled after clicking. Read the full [Editorial Guidelines](editorial.html) if you are curious.
