"""Minimal zero-dependency Markdown and frontmatter helpers for the blog."""

from __future__ import annotations

import html
import re
from typing import Dict, List, Tuple


def parse_frontmatter(raw: str) -> Tuple[Dict[str, object], str]:
    """Parse simple YAML-like frontmatter delimited by --- lines."""
    text = raw.replace("\r\n", "\n").lstrip("\ufeff")
    if not text.startswith("---\n"):
        return {}, text
    end = text.find("\n---\n", 4)
    if end == -1:
        return {}, text
    meta_block = text[4:end]
    body = text[end + 5 :].lstrip("\n")
    meta: Dict[str, object] = {}
    for line in meta_block.splitlines():
        if not line.strip() or line.strip().startswith("#") or ":" not in line:
            continue
        key, value = line.split(":", 1)
        key = key.strip()
        val = value.strip()
        if val.startswith("[") and val.endswith("]"):
            items = [i.strip().strip("\"'") for i in val[1:-1].split(",") if i.strip()]
            meta[key] = items
        elif (val.startswith('"') and val.endswith('"')) or (
            val.startswith("'") and val.endswith("'")
        ):
            meta[key] = val[1:-1]
        else:
            meta[key] = val
    return meta, body


def _inline(text: str) -> str:
    """Render inline Markdown (code, bold, italic, links) safely."""
    placeholders: List[str] = []

    def stash(snippet: str) -> str:
        placeholders.append(snippet)
        return f"\x00{len(placeholders) - 1}\x00"

    text = re.sub(
        r"`([^`]+)`",
        lambda m: stash(f"<code>{html.escape(m.group(1))}</code>"),
        text,
    )
    text = re.sub(
        r"\[([^\]]+)\]\((https?://[^)\s]+|\.?\.?/[A-Za-z0-9_./#-]+|[A-Za-z0-9_.-]+\.html)\)",
        lambda m: stash(
            f'<a href="{html.escape(m.group(2), quote=True)}">{html.escape(m.group(1))}</a>'
        ),
        text,
    )
    escaped = html.escape(text)
    escaped = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", escaped)
    escaped = re.sub(r"(?<!\*)\*([^*]+)\*(?!\*)", r"<em>\1</em>", escaped)
    for idx, snippet in enumerate(placeholders):
        escaped = escaped.replace(f"\x00{idx}\x00", snippet)
    return escaped


def render_markdown(md: str) -> str:
    """Convert a focused subset of Markdown into semantic HTML."""
    lines = md.replace("\r\n", "\n").splitlines()
    out: List[str] = []
    para: List[str] = []
    in_ul = False
    in_code = False
    code_lines: List[str] = []

    def flush_para() -> None:
        if para:
            out.append(f"<p>{_inline(' '.join(para))}</p>")
            para.clear()

    def close_ul() -> None:
        nonlocal in_ul
        if in_ul:
            out.append("</ul>")
            in_ul = False

    for line in lines:
        if line.startswith("```"):
            flush_para()
            close_ul()
            if in_code:
                out.append(f"<pre><code>{html.escape(chr(10).join(code_lines))}</code></pre>")
                code_lines.clear()
                in_code = False
            else:
                in_code = True
            continue
        if in_code:
            code_lines.append(line)
            continue
        stripped = line.strip()
        if not stripped:
            flush_para()
            close_ul()
            continue
        if stripped.startswith("#"):
            flush_para()
            close_ul()
            level = min(len(stripped) - len(stripped.lstrip("#")), 4)
            content = stripped[level:].strip()
            out.append(f"<h{level}>{_inline(content)}</h{level}>")
            continue
        if stripped.startswith("- "):
            flush_para()
            if not in_ul:
                out.append("<ul>")
                in_ul = True
            item = stripped[2:].strip()
            if item.startswith("[ ] "):
                item = "☐ " + item[4:]
            elif item.startswith("[x] "):
                item = "☑ " + item[4:]
            out.append(f"<li>{_inline(item)}</li>")
            continue
        if stripped.startswith("> "):
            flush_para()
            close_ul()
            out.append(f"<blockquote>{_inline(stripped[2:].strip())}</blockquote>")
            continue
        close_ul()
        para.append(stripped)

    flush_para()
    close_ul()
    if in_code and code_lines:
        out.append(f"<pre><code>{html.escape(chr(10).join(code_lines))}</code></pre>")
    return "\n".join(out)
