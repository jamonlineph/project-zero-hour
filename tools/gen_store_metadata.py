#!/usr/bin/env python3
"""Store metadata for F-Droid (P3-24), generated from docs/store/listing.md.

F-Droid reads an app's title and descriptions from the repository, in the
fastlane layout:

  fastlane/metadata/android/en-US/title.txt
  fastlane/metadata/android/en-US/short_description.txt
  fastlane/metadata/android/en-US/full_description.txt   (simple HTML)
  fastlane/metadata/android/en-US/changelogs/<versionCode>.txt

The listing in docs/store/listing.md is the one place to edit; run this
afterwards. tools/check_repo.py fails while these files are out of date.
Screenshots and the icon aren't copied yet: the current ones are placeholder
art (see listing.md); add images/phoneScreenshots/ once the final art is in.

Usage: python3 tools/gen_store_metadata.py
"""

import html
import os
import re
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(REPO, "fastlane", "metadata", "android", "en-US")
LISTING = os.path.join(REPO, "docs", "store", "listing.md")
PRESETS = os.path.join(REPO, "game", "export_presets.cfg")

CHANGELOG = ("Open beta: skirmish against the computer on 12 maps, four Operations, the Gauntlet, "
             "LAN and online games (with rejoining after a dropped connection), and a map editor. "
             "The art is still placeholder art.")


def _sections():
    with open(LISTING, encoding="utf-8") as f:
        text = f.read()
    sections = {}
    current = None
    for line in text.splitlines():
        if line.startswith("## "):
            current = line[3:].strip()
            sections[current] = []
        elif current is not None:
            sections[current].append(line)
    return {k: "\n".join(v).strip() for k, v in sections.items()}


def _section(sections, prefix):
    for heading, text in sections.items():
        if heading.lower().startswith(prefix.lower()):
            return text
    return ""


def _inline(text):
    """Markdown bold and code to HTML, everything else escaped."""
    text = html.escape(text, quote=False)
    text = re.sub(r"\*\*(.+?)\*\*", r"<b>\1</b>", text)
    return re.sub(r"`(.+?)`", r"\1", text)


def _to_html(markdown):
    """The listing's paragraphs and "- " lists as the simple HTML F-Droid shows."""
    out = []
    for block in re.split(r"\n\s*\n", markdown.strip()):
        lines = [l.rstrip() for l in block.splitlines() if l.strip()]
        items = [l for l in lines if l.startswith("- ")]
        head = [l for l in lines if not l.startswith("- ")]
        if head:
            out.append("<p>" + "<br>".join(_inline(l) for l in head) + "</p>")
        if items:
            out.append("<ul>" + "".join("<li>%s</li>" % _inline(l[2:]) for l in items) + "</ul>")
    return "\n".join(out) + "\n"


def _version_code():
    with open(PRESETS, encoding="utf-8") as f:
        m = re.search(r"^version/code=(\d+)", f.read(), re.M)
    return int(m.group(1)) if m else 1


def files():
    """Relative path -> text of every generated file."""
    s = _sections()
    return {
        "title.txt": _section(s, "Title") + "\n",
        "short_description.txt": _section(s, "Short description") + "\n",
        "full_description.txt": _to_html(_section(s, "Full description")),
        os.path.join("changelogs", "%d.txt" % _version_code()): CHANGELOG + "\n",
    }


def stale():
    """The generated files that are missing or differ from the listing."""
    out = []
    for rel, text in files().items():
        path = os.path.join(OUT, rel)
        current = open(path, encoding="utf-8").read() if os.path.exists(path) else None
        if current != text:
            out.append(os.path.relpath(path, REPO))
    return out


def main():
    for rel, text in files().items():
        path = os.path.join(OUT, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)
        print("wrote %s" % os.path.relpath(path, REPO))
    return 0


if __name__ == "__main__":
    sys.exit(main())
