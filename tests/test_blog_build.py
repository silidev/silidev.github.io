"""Unit tests for the static blog generator (scripts/build-blog.py)."""

from __future__ import annotations

import importlib.util
import json
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

import blog_md  # noqa: E402

_SPEC = importlib.util.spec_from_file_location("build_blog", ROOT / "scripts" / "build-blog.py")
assert _SPEC is not None and _SPEC.loader is not None
build_blog_mod = importlib.util.module_from_spec(_SPEC)
_SPEC.loader.exec_module(build_blog_mod)


class TestBlogBuild(unittest.TestCase):
    def test_parse_frontmatter(self) -> None:
        raw = '---\ntitle: "Hello World"\ndate: 2026-12-20\ntype: major\ntags: [windows, dev]\n---\n\n## Why\nText.'
        meta, body = blog_md.parse_frontmatter(raw)
        self.assertEqual(meta["title"], "Hello World")
        self.assertEqual(meta["type"], "major")
        self.assertEqual(meta["tags"], ["windows", "dev"])
        self.assertEqual(body, "## Why\nText.")

    def test_render_markdown_inline_and_lists(self) -> None:
        html_out = blog_md.render_markdown("## Why\n\nUse `code` and **bold**.\n\n- [x] Done")
        self.assertEqual(
            html_out,
            "<h2>Why</h2>\n<p>Use <code>code</code> and <strong>bold</strong>.</p>\n<ul>\n<li>☑ Done</li>\n</ul>",
        )

    def test_build_blog_filtering_and_rss(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            tmp_root = Path(tmp)
            posts_dir = tmp_root / "blog" / "posts"
            posts_dir.mkdir(parents=True)
            (tmp_root / "blog" / "EDITORIAL.md").write_text("# Editorial\n\n## Why\nTrust.", encoding="utf-8")
            (posts_dir / "2026-12-20-major.md").write_text(
                '---\ntitle: "Big One"\ndate: 2026-12-20\ntype: major\ntags: [dev]\nsummary: "S1"\n---\n## Why\nA.',
                encoding="utf-8",
            )
            (posts_dir / "2026-12-19-update.md").write_text(
                '---\ntitle: "Small One"\ndate: 2026-12-19\ntype: update\ntags: [windows]\nsummary: "S2"\n---\n## Why\nB.',
                encoding="utf-8",
            )
            count = build_blog_mod.build_blog(tmp_root)
            self.assertEqual(count, 2)

            meta = json.loads((tmp_root / "blog" / "posts.json").read_text(encoding="utf-8"))
            self.assertEqual(len(meta), 2)
            self.assertEqual(meta[0]["slug"], "2026-12-20-major")

            index_html = (tmp_root / "blog" / "index.html").read_text(encoding="utf-8")
            self.assertEqual(index_html.count('data-type="update"'), 1)
            self.assertIn('data-type="update" data-tags="windows" data-project="" hidden>', index_html)

            highlights_rss = (tmp_root / "blog" / "highlights.xml").read_text(encoding="utf-8")
            self.assertIn("Big One", highlights_rss)
            self.assertNotIn("Small One", highlights_rss)

            all_rss = (tmp_root / "blog" / "feed.xml").read_text(encoding="utf-8")
            self.assertIn("Big One", all_rss)
            self.assertIn("Small One", all_rss)

    def test_repo_posts_valid_and_built(self) -> None:
        posts = build_blog_mod.load_posts(ROOT / "blog" / "posts")
        self.assertGreaterEqual(len(posts), 12)
        majors = [p for p in posts if p["type"] == "major"]
        updates = [p for p in posts if p["type"] == "update"]
        self.assertEqual(len(majors), 6)
        self.assertEqual(len(updates), 6)


if __name__ == "__main__":
    unittest.main()
