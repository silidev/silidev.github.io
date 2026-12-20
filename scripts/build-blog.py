"""Static blog generator for silidev.github.io/blog/ (stdlib only)."""

from __future__ import annotations

import datetime as dt
import html
import json
import sys
from pathlib import Path
from typing import Dict, List
from xml.sax.saxutils import escape as xml_escape

from blog_md import parse_frontmatter, render_markdown

SITE_URL = "https://silidev.github.io/blog"
TOPIC_ORDER = ["antigravity", "windows", "dev", "obsidian", "web", "meta"]


def load_posts(posts_dir: Path) -> List[Dict[str, object]]:
    posts: List[Dict[str, object]] = []
    for path in sorted(posts_dir.glob("*.md")):
        meta, body = parse_frontmatter(path.read_text(encoding="utf-8"))
        slug = path.stem
        post_type = str(meta.get("type", "major")).lower()
        if post_type not in ("major", "update"):
            raise ValueError(f"Invalid type '{post_type}' in {path}")
        raw_tags = meta.get("tags", [])
        tags = [str(t).lower() for t in raw_tags] if isinstance(raw_tags, list) else []
        posts.append(
            {
                "slug": slug,
                "url": f"{slug}.html",
                "title": str(meta.get("title", slug)),
                "date": str(meta.get("date", "1970-01-01")),
                "type": post_type,
                "tags": tags,
                "project": str(meta.get("project", "")),
                "summary": str(meta.get("summary", "")),
                "repo": str(meta.get("repo", "")),
                "demo": str(meta.get("demo", "")),
                "body_html": render_markdown(body),
            }
        )
    posts.sort(key=lambda p: (str(p["date"]), str(p["slug"])), reverse=True)
    return posts


def page_shell(title: str, description: str, body_html: str, active: str = "blog") -> str:
    esc_title = html.escape(title)
    esc_desc = html.escape(description)
    return f"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>{esc_title}</title>
  <meta name="description" content="{esc_desc}" />
  <link rel="alternate" type="application/rss+xml" title="silidev Blog (Highlights)" href="highlights.xml" />
  <link rel="alternate" type="application/rss+xml" title="silidev Blog (All posts)" href="feed.xml" />
  <link rel="stylesheet" href="../styles.css" />
  <link rel="stylesheet" href="blog.css" />
</head>
<body>
  <header class="site-header">
    <div class="container header-inner">
      <div>
        <p class="eyebrow"><a class="eyebrow-link" href="../">silidev.github.io</a> / blog</p>
        <h1>Notes &amp; Highlights</h1>
        <p class="subtitle">Why-first write-ups on tools I build. Lively headlines, calm zero-bullshit reading. Minor updates stay tucked away until you ask for them.</p>
      </div>
      <div class="header-actions">
        <a class="btn" href="../" title="Back to tools catalog">Tools</a>
        <a class="btn{' btn-primary' if active == 'blog' else ''}" href="index.html">Blog</a>
        <a class="btn{' btn-primary' if active == 'editorial' else ''}" href="editorial.html">Editorial</a>
        <a class="btn" href="highlights.xml" title="RSS feed: Highlights only">RSS</a>
        <button id="theme-toggle" class="btn" type="button" title="Toggle light/dark theme">Theme</button>
      </div>
    </div>
  </header>
  <main class="container">
{body_html}
  </main>
  <footer class="site-footer">
    <div class="container footer-inner">
      <span>Written by Helge Kosuch (silidev) · Plain Markdown in Git</span>
      <nav class="footer-links" aria-label="Blog links">
        <a href="highlights.xml">RSS Highlights</a>
        <a href="feed.xml">RSS All</a>
        <a href="editorial.html">Editorial Guidelines</a>
        <a href="../">Tools Catalog</a>
      </nav>
    </div>
  </footer>
  <script src="blog.js"></script>
</body>
</html>
"""


def _render_badges(post: Dict[str, object]) -> str:
    ptype = str(post["type"])
    label = "Highlight" if ptype == "major" else "Update"
    parts = [f'<span class="post-type post-type-{ptype}">{label}</span>']
    project = str(post["project"])
    if project:
        parts.append(f'<span class="tag">{html.escape(project)}</span>')
    for tag in post["tags"]:  # type: ignore[union-attr]
        t = html.escape(str(tag))
        parts.append(f'<span class="badge badge-{t}">{t}</span>')
    return " ".join(parts)


def render_index(posts: List[Dict[str, object]]) -> str:
    seen_tags = sorted(
        {str(t) for p in posts for t in p["tags"]},  # type: ignore[union-attr]
        key=lambda t: (TOPIC_ORDER.index(t) if t in TOPIC_ORDER else 99, t),
    )
    tag_pills = ['<button class="pill active" type="button" data-tag="all">All topics</button>']
    for tag in seen_tags:
        et = html.escape(tag)
        tag_pills.append(f'<button class="pill" type="button" data-tag="{et}">{et}</button>')

    cards: List[str] = []
    for p in posts:
        ptype = str(p["type"])
        tags_attr = " ".join(str(t) for t in p["tags"])  # type: ignore[union-attr]
        hidden = " hidden" if ptype != "major" else ""
        cards.append(
            f'<article class="post-card" data-type="{ptype}" data-tags="{html.escape(tags_attr)}"'
            f' data-project="{html.escape(str(p["project"]))}"{hidden}>'
            f'<div class="post-meta"><time datetime="{html.escape(str(p["date"]))}">{html.escape(str(p["date"]))}</time>'
            f'<div class="post-badges">{_render_badges(p)}</div></div>'
            f'<h2 class="post-title"><a href="{html.escape(str(p["url"]))}">{html.escape(str(p["title"]))}</a></h2>'
            f'<p class="post-summary">{html.escape(str(p["summary"]))}</p>'
            f'</article>'
        )

    body = f"""    <section class="blog-controls" aria-label="Filter posts">
      <div class="controls-row">
        <div class="tabs" role="tablist" aria-label="Post importance">
          <button class="tab active" type="button" role="tab" aria-selected="true" data-view="major" title="Self-contained major posts (default)">Highlights</button>
          <button class="tab" type="button" role="tab" aria-selected="false" data-view="update" title="Smaller chronological project updates">Updates</button>
          <button class="tab" type="button" role="tab" aria-selected="false" data-view="all" title="All posts sorted by date">All</button>
        </div>
        <div class="search-wrap">
          <input id="blog-search" type="search" placeholder="Search posts, projects, tags…" aria-label="Search blog posts" />
        </div>
      </div>
      <div class="tag-filter" aria-label="Filter by topic">
        {' '.join(tag_pills)}
      </div>
    </section>
    <p id="post-count" class="result-count"></p>
    <section id="post-list" class="post-list" aria-label="Blog posts">
      {chr(10).join(cards)}
    </section>"""
    return page_shell(
        "silidev Blog — Highlights & Project Updates",
        "Why-first technical posts and optional chronological project updates by Helge Kosuch (silidev).",
        body,
        active="blog",
    )


def render_post(post: Dict[str, object], prev_p: Dict[str, object] | None, next_p: Dict[str, object] | None) -> str:
    links: List[str] = []
    if post["repo"]:
        u = html.escape(str(post["repo"]), quote=True)
        links.append(f'<a class="btn" href="{u}" target="_blank" rel="noopener">GitHub Repo</a>')
    if post["demo"]:
        u = html.escape(str(post["demo"]), quote=True)
        links.append(f'<a class="btn btn-primary" href="{u}" target="_blank" rel="noopener">Live Demo</a>')
    links_html = f'<div class="post-links">{" ".join(links)}</div>' if links else ""

    nav_parts: List[str] = []
    if prev_p:
        nav_parts.append(f'<a class="btn" href="{html.escape(str(prev_p["url"]))}">← {html.escape(str(prev_p["title"]))}</a>')
    if next_p:
        nav_parts.append(f'<a class="btn" href="{html.escape(str(next_p["url"]))}">{html.escape(str(next_p["title"]))} →</a>')
    nav_html = f'<nav class="post-nav" aria-label="Adjacent posts">{" ".join(nav_parts)}</nav>' if nav_parts else ""

    body = f"""    <article class="post-full">
      <div class="post-meta">
        <time datetime="{html.escape(str(post["date"]))}">{html.escape(str(post["date"]))}</time>
        <div class="post-badges">{_render_badges(post)}</div>
      </div>
      <h1 class="post-full-title">{html.escape(str(post["title"]))}</h1>
      <p class="post-lead">{html.escape(str(post["summary"]))}</p>
      {links_html}
      <div class="post-body">
        {post["body_html"]}
      </div>
      {nav_html}
    </article>"""
    return page_shell(f"{post['title']} — silidev Blog", str(post["summary"]), body, active="blog")


def render_rss(posts: List[Dict[str, object]], title: str, link_file: str) -> str:
    items: List[str] = []
    for p in posts:
        d = dt.date.fromisoformat(str(p["date"]))
        pub = d.strftime("%a, %d %b %Y 12:00:00 +0000")
        prefix = "[Highlight]" if p["type"] == "major" else "[Update]"
        url = f"{SITE_URL}/{p['url']}"
        rss_title = f"{prefix} {p['title']}"
        items.append(
            f"    <item>\n"
            f"      <title>{xml_escape(rss_title)}</title>\n"
            f"      <link>{xml_escape(url)}</link>\n"
            f"      <guid>{xml_escape(url)}</guid>\n"
            f"      <pubDate>{pub}</pubDate>\n"
            f"      <description>{xml_escape(str(p['summary']))}</description>\n"
            f"    </item>"
        )
    return (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<rss version="2.0">\n'
        "  <channel>\n"
        f"    <title>{xml_escape(title)}</title>\n"
        f"    <link>{SITE_URL}/{link_file}</link>\n"
        "    <description>Why-first notes on tools built by Helge Kosuch (silidev).</description>\n"
        f"{chr(10).join(items)}\n"
        "  </channel>\n"
        "</rss>\n"
    )


def build_blog(root: Path) -> int:
    blog_dir = root / "blog"
    posts = load_posts(blog_dir / "posts")
    (blog_dir / "index.html").write_text(render_index(posts), encoding="utf-8")

    public_meta = [
        {k: v for k, v in p.items() if k != "body_html"} for p in posts
    ]
    (blog_dir / "posts.json").write_text(json.dumps(public_meta, indent=2) + "\n", encoding="utf-8")

    for i, post in enumerate(posts):
        newer = posts[i - 1] if i > 0 else None
        older = posts[i + 1] if i + 1 < len(posts) else None
        (blog_dir / str(post["url"])).write_text(render_post(post, newer, older), encoding="utf-8")

    highlights = [p for p in posts if p["type"] == "major"]
    (blog_dir / "feed.xml").write_text(render_rss(posts, "silidev Blog — All Posts", "feed.xml"), encoding="utf-8")
    (blog_dir / "highlights.xml").write_text(
        render_rss(highlights, "silidev Blog — Highlights", "highlights.xml"), encoding="utf-8"
    )

    editorial_md = (blog_dir / "EDITORIAL.md").read_text(encoding="utf-8")
    editorial_html = f'<article class="post-full"><div class="post-body">{render_markdown(editorial_md)}</div></article>'
    (blog_dir / "editorial.html").write_text(
        page_shell("Editorial Guidelines — silidev Blog", "Why-first writing, lively headlines, and zero-bullshit reading.", editorial_html, active="editorial"),
        encoding="utf-8",
    )
    return len(posts)


if __name__ == "__main__":
    repo_root = Path(__file__).resolve().parent.parent
    count = build_blog(repo_root)
    print(f"Built blog with {count} post(s) in {repo_root / 'blog'}")
    sys.exit(0)
