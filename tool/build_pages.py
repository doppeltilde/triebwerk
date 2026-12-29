#!/usr/bin/env python3
"""Build the Triebwerk GitHub Pages site from Markdown sources."""

from __future__ import annotations

import argparse
import html
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"
SRC = DOCS / "src"
PACKAGES = [
    "triebwerk_narrative_session",
    "triebwerk_narrative_actors",
    "triebwerk_npc_sheet",
    "triebwerk_flora",
    "triebwerk_aquatic",
    "triebwerk_meadow",
    "triebwerk_world_map",
    "triebwerk_traffic_sim",
]

NAV = [
    ("Guide", [("Overview", "index.html"), ("Getting started", "getting-started.html"), ("Example", "example.html"), ("Develop", "develop.html")]),
    (
        "Packages",
        [
            ("triebwerk_narrative_session", "packages/triebwerk_narrative_session.html"),
            ("triebwerk_narrative_actors", "packages/triebwerk_narrative_actors.html"),
            ("triebwerk_npc_sheet", "packages/triebwerk_npc_sheet.html"),
            ("triebwerk_flora", "packages/triebwerk_flora.html"),
            ("triebwerk_aquatic", "packages/triebwerk_aquatic.html"),
            ("triebwerk_meadow", "packages/triebwerk_meadow.html"),
            ("triebwerk_world_map", "packages/triebwerk_world_map.html"),
            ("triebwerk_traffic_sim", "packages/triebwerk_traffic_sim.html"),
        ],
    ),
    ("Reference", [("API", "api/index.html")]),
]


def slug(text: str) -> str:
    value = re.sub(r"[^a-zA-Z0-9]+", "-", text.strip().lower()).strip("-")
    return value or "section"


def rewrite_href(href: str, page: str) -> str:
    if href.startswith(("http://", "https://", "mailto:", "#")):
        return href
    if href == "banner.png" and page.startswith("packages/"):
        name = Path(page).stem
        return f"../assets/packages/{name}.png"
    if href.endswith("README.md"):
        name = Path(href).name
        parent = Path(href).parent
        if name == "README.md" and (href == "../../README.md" or href == "../README.md"):
            return "../index.html" if page.startswith("packages/") else "index.html"
        if href.endswith("/README.md") or href == "README.md":
            stem = parent.name
            if stem in PACKAGES:
                prefix = "" if page.startswith("packages/") else "packages/"
                return f"{prefix}{stem}.html"
    if href == "example" or href == "example/":
        return "example.html" if not page.startswith("packages/") else "../example.html"
    return href


def inline(text: str, page: str) -> str:
    parts: list[str] = []
    pattern = re.compile(r"(!\[[^\]]*\]\([^)]+\))|(`[^`]+`)|(\*\*[^*]+\*\*)|(\[[^\]]+\]\([^)]+\))")
    pos = 0
    for match in pattern.finditer(text):
        parts.append(html.escape(text[pos : match.start()]))
        token = match.group(0)
        if token.startswith("!["):
            alt, href = re.match(r"!\[([^\]]*)\]\(([^)]+)\)", token).groups()
            parts.append(
                f'<img src="{html.escape(rewrite_href(href, page), quote=True)}" alt="{html.escape(alt, quote=True)}">'
            )
        elif token.startswith("`"):
            parts.append(f"<code>{html.escape(token[1:-1])}</code>")
        elif token.startswith("**"):
            parts.append(f"<strong>{inline(token[2:-2], page)}</strong>")
        else:
            label, href = re.match(r"\[([^\]]+)\]\(([^)]+)\)", token).groups()
            parts.append(
                f'<a href="{html.escape(rewrite_href(href, page), quote=True)}">{inline(label, page)}</a>'
            )
        pos = match.end()
    parts.append(html.escape(text[pos:]))
    return "".join(parts)


def render_markdown(source: str, page: str) -> str:
    lines = source.replace("\r\n", "\n").split("\n")
    out: list[str] = []
    i = 0
    while i < len(lines):
        line = lines[i]
        if line.startswith("```"):
            fence = []
            i += 1
            while i < len(lines) and not lines[i].startswith("```"):
                fence.append(lines[i])
                i += 1
            out.append("<pre><code>" + html.escape("\n".join(fence)) + "</code></pre>")
            i += 1
            continue
        if re.match(r"^#{1,3} ", line):
            level = len(line) - len(line.lstrip("#"))
            text = line[level + 1 :]
            out.append(f'<h{level} id="{slug(text)}">{inline(text, page)}</h{level}>')
            i += 1
            continue
        if line.startswith("|") and i + 1 < len(lines) and re.match(r"^\|?\s*:?-{3,}", lines[i + 1]):
            rows = []
            while i < len(lines) and lines[i].startswith("|"):
                rows.append([cell.strip() for cell in lines[i].strip("|").split("|")])
                i += 1
            header, body = rows[0], rows[2:]
            table = ["<table><thead><tr>"]
            table.extend(f"<th>{inline(cell, page)}</th>" for cell in header)
            table.append("</tr></thead><tbody>")
            for row in body:
                table.append("<tr>")
                table.extend(f"<td>{inline(cell, page)}</td>" for cell in row)
                table.append("</tr>")
            table.append("</tbody></table>")
            out.append("".join(table))
            continue
        if re.match(r"^[-*] ", line):
            items = []
            while i < len(lines) and re.match(r"^[-*] ", lines[i]):
                items.append(f"<li>{inline(lines[i][2:], page)}</li>")
                i += 1
            out.append("<ul>" + "".join(items) + "</ul>")
            continue
        if re.match(r"^\d+\. ", line):
            items = []
            while i < len(lines) and re.match(r"^\d+\. ", lines[i]):
                item = re.sub(r"^\d+\. ", "", lines[i])
                items.append(f"<li>{inline(item, page)}</li>")
                i += 1
            out.append("<ol>" + "".join(items) + "</ol>")
            continue
        if not line.strip():
            i += 1
            continue
        para = [line]
        i += 1
        while i < len(lines) and lines[i].strip() and not re.match(r"^(#{1,3} |```|[-*] |\d+\. |\|)", lines[i]):
            para.append(lines[i])
            i += 1
        out.append(f"<p>{inline(' '.join(para), page)}</p>")
    return "\n".join(out)


def asset_depth(page: str) -> str:
    return "../" if "/" in page else ""


def nav_html(page: str) -> str:
    depth = asset_depth(page)
    blocks = [
        f'<a class="brand" href="{depth}index.html">Triebwerk</a>',
        '<div class="tag">Narrative game engine</div>',
    ]
    for title, links in NAV:
        blocks.append(f'<div class="section">{html.escape(title)}</div><ul>')
        for label, href in links:
            blocks.append(f'<li><a href="{depth}{href}">{html.escape(label)}</a></li>')
        blocks.append("</ul>")
    return "\n".join(blocks)


def wrap(title: str, body: str, page: str) -> str:
    depth = asset_depth(page)
    return f"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>{html.escape(title)} · Triebwerk</title>
  <link rel="stylesheet" href="{depth}assets/site.css">
</head>
<body>
  <div class="layout">
    <nav>
      {nav_html(page)}
    </nav>
    <main>
      {body}
      <footer>BSD 3-Clause License · <a href="https://github.com/doppeltilde/triebwerk">doppeltilde/triebwerk</a></footer>
    </main>
  </div>
</body>
</html>
"""


def write_page(rel: str, markdown: str) -> None:
    title_match = re.search(r"^# (.+)$", markdown, re.M)
    title = title_match.group(1) if title_match else "Triebwerk"
    target = DOCS / rel
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(wrap(title, render_markdown(markdown, rel), rel), encoding="utf-8")


def copy_api() -> None:
    api = DOCS / "api"
    if api.exists():
        shutil.rmtree(api)
    api.mkdir(parents=True)
    jobs = [(".", api / "triebwerk")]
    jobs.extend((f"packages/{name}", api / name) for name in PACKAGES)
    index_items = []
    for cwd, output in jobs:
        subprocess.run(
            ["dart", "doc", "--output", str(output)],
            cwd=ROOT / cwd,
            check=True,
        )
        label = "triebwerk" if cwd == "." else Path(cwd).name
        rel = output.relative_to(api).as_posix()
        index_items.append(f'<li><a href="{rel}/index.html">{html.escape(label)}</a></li>')
    (api / "index.html").write_text(
        wrap(
            "API reference",
            "<h1>API reference</h1><p>Generated dartdoc for the umbrella package and each module.</p><ul>"
            + "".join(index_items)
            + "</ul>",
            "api/index.html",
        ),
        encoding="utf-8",
    )


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--api", action="store_true", help="Also generate dartdoc into docs/api")
    args = parser.parse_args()

    (DOCS / ".nojekyll").write_text("", encoding="utf-8")
    for name in ["index", "getting-started", "example", "develop"]:
        write_page(f"{name}.html", (SRC / f"{name}.md").read_text(encoding="utf-8"))
    for name in PACKAGES:
        write_page(
            f"packages/{name}.html",
            (ROOT / "packages" / name / "README.md").read_text(encoding="utf-8"),
        )
    if args.api:
        copy_api()
    elif not (DOCS / "api" / "index.html").exists():
        (DOCS / "api").mkdir(exist_ok=True)
        (DOCS / "api" / "index.html").write_text(
            wrap(
                "API reference",
                "<h1>API reference</h1><p>API pages are generated by <code>python3 tool/build_pages.py --api</code> and by the GitHub Pages workflow.</p>",
                "api/index.html",
            ),
            encoding="utf-8",
        )
    print(f"Wrote GitHub Pages site to {DOCS}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
