# Editorial Guidelines

This blog is inspired by [Simon Willison's weblog](https://simonwillison.net/) — clear chronology, honest technical notes, topic tags, RSS feeds, and plain ownership — trimmed down to a lightweight static setup with zero server overhead.

## 1. Signal First: Highlights vs. Updates
Visitors should never land on a wall of minor updates for tools they have never heard of.
- **`Highlights` (default view, `type: major`):** Self-contained posts that explain from the start what a tool or idea is, why it exists, and who it helps.
- **`Updates` (`type: update`):** Shorter, chronological notes about smaller changes, tweaks, and milestones — hidden by default, one click away when you want the full log.
- **`All`:** Every post in strict reverse-chronological order.
- Every view can be combined with topic tags (`antigravity`, `windows`, `dev`, `obsidian`, `web`, `meta`) and instant search.

## 2. Always Start With "Why"
Every post — especially every `major` highlight — opens with **Why**:
- What concrete problem or annoyance triggered it?
- Why would someone care?
- What is this thing in one or two plain sentences?

Only after the "Why" is clear do details, links, or technical notes follow.

## 3. Lively Headlines, Zero-Bullshit Body
Headlines are intentionally written with a light **clickbait / curiosity-gap** touch — a bit bold, engaging, and fun to click.
- **Why this choice:** I genuinely enjoy that style in AI newsletters I read — like *TLDR*, *AlphaSignal*, *Zvi Mowshowitz*, *The Neuron*, and *Digitale Optimisten*. A lively headline makes reading more enjoyable.
- **The hard line:** Headlines may spark curiosity, **never** break trust. Readers must never feel misled or tricked after clicking.
- **Body text:** Calm, readable, motivating, and grounded in reality. No hype, no filler, no invented claims. Trust comes first.

## 4. Ownership & Simplicity
- Every post lives as plain Markdown in Git (`blog/posts/YYYY-MM-DD-slug.md`).
- Static HTML, JSON index, and RSS feeds (`feed.xml` for everything, `highlights.xml` for major posts only) are generated locally with a tiny zero-dependency Python script.
- No lock-in: the content stays portable regardless of where it is hosted.
