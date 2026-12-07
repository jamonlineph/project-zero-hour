#!/usr/bin/env python3
"""Launch checklist (P4-08): what can be checked from the repo, checked.

The checklist lives in docs/08-testing-and-qa.md ("Launch checklist"). Items
only a person can do (the trademark search, the Play console, the beta
crash rate) are ticked there by hand; this script reads those boxes. Every
other item it checks itself:

  name       the game's name is the same in project.godot, the export
             presets, the store listing and the README
  assets     no asset in ASSET_MANIFEST.csv is still marked "placeholder"
             (or it is listed in docs/store/kept_placeholders.txt)
  credits    game/data/credits.json matches the manifest
  listing    store title <= 30 characters, short description <= 80, full
             description <= 4000; every screenshot it names exists;
             a privacy policy exists (docs/store/privacy-policy.md) and is
             no longer a draft
  android    target API level >= REQUIRED_TARGET_SDK, 64-bit ARM build,
             a version name and code, a package id
  builds     the release export script and CI workflow exist

Usage: python3 tools/launch_check.py [--strict]
It prints every item as ok, TODO or OWNER (a box only the owner can tick).
With --strict it exits 1 unless every item is done: run it that way right
before a release, not in CI, since a pre-launch repo is expected to fail.
"""

import configparser
import csv
import os
import re
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# Google Play's minimum target API level for new apps and updates. Check
# https://developer.android.com/google/play/requirements/target-sdk before a
# release; it goes up every August.
REQUIRED_TARGET_SDK = 36
# The target API level of the Godot export templates (no Gradle build), by
# Godot version (platform/android/export/export_plugin.cpp,
# DEFAULT_TARGET_SDK_VERSION).
GODOT_TARGET_SDK = {"4.7": 36}

TITLE_MAX = 30
SHORT_MAX = 80
FULL_MAX = 4000


def read(rel):
    path = os.path.join(REPO, rel)
    if not os.path.exists(path):
        return None
    with open(path, encoding="utf-8") as f:
        return f.read()


def godot_setting(text, key):
    m = re.search(r'^%s="([^"]*)"' % re.escape(key), text or "", re.M)
    return m.group(1) if m else None


def export_presets():
    """The export presets as {name: {key: value}} (options merged in)."""
    text = read("game/export_presets.cfg") or ""
    parser = configparser.ConfigParser(interpolation=None, strict=False)
    parser.optionxform = str
    parser.read_string(text)
    presets = {}
    for section in parser.sections():
        if re.fullmatch(r"preset\.\d+", section):
            values = dict(parser[section])
            values.update(parser[section + ".options"] if parser.has_section(section + ".options") else {})
            name = values.get("name", "").strip('"')
            presets[name] = {k: v.strip('"') for k, v in values.items()}
    return presets


def listing_sections():
    """The store listing's sections as {heading: text}."""
    text = read("docs/store/listing.md") or ""
    sections = {}
    current = None
    for line in text.splitlines():
        if line.startswith("## "):
            current = line[3:].strip()
            sections[current] = []
        elif current is not None:
            sections[current].append(line)
    return {k: "\n".join(v).strip() for k, v in sections.items()}


def section(sections, prefix):
    for heading, text in sections.items():
        if heading.lower().startswith(prefix.lower()):
            return text
    return ""


def check_name():
    problems = []
    name = godot_setting(read("game/project.godot"), "config/name")
    if not name:
        return ["no config/name in game/project.godot"]
    android = export_presets().get("Android", {})
    if android.get("package/name") != name:
        problems.append("the Android preset's package/name is %r, not %r" % (android.get("package/name"), name))
    title = section(listing_sections(), "Title")
    if title != name:
        problems.append("the store listing's title is %r, not %r" % (title, name))
    readme = (read("README.md") or "").splitlines()
    if not readme or name not in readme[0]:
        problems.append("README.md's first line doesn't name %r" % name)
    return problems


def check_assets():
    kept_text = read("docs/store/kept_placeholders.txt") or ""
    kept = {l.strip() for l in kept_text.splitlines() if l.strip() and not l.startswith("#")}
    placeholders = []
    with open(os.path.join(REPO, "ASSET_MANIFEST.csv"), encoding="utf-8") as f:
        for row in csv.DictReader(f):
            if "placeholder" in (row.get("notes") or "").lower() and row["path"] not in kept:
                placeholders.append(row["path"])
    if not placeholders:
        return []
    return ["%d assets are still placeholders (e.g. %s)" % (len(placeholders), ", ".join(placeholders[:3]))]


def check_credits():
    sys.path.insert(0, os.path.join(REPO, "tools"))
    import gen_credits
    current = read("game/data/credits.json") or ""
    return [] if current == gen_credits.text() else ["game/data/credits.json is out of date: run python3 tools/gen_credits.py"]


def check_listing():
    sections = listing_sections()
    if not sections:
        return ["no store listing at docs/store/listing.md"]
    problems = []
    title = section(sections, "Title")
    short = section(sections, "Short description")
    full = section(sections, "Full description")
    if not title or len(title) > TITLE_MAX:
        problems.append("the title must be 1 to %d characters (it is %d)" % (TITLE_MAX, len(title)))
    if not short or len(short) > SHORT_MAX:
        problems.append("the short description must be 1 to %d characters (it is %d)" % (SHORT_MAX, len(short)))
    if not full or len(full) > FULL_MAX:
        problems.append("the full description must be 1 to %d characters (it is %d)" % (FULL_MAX, len(full)))
    shots = re.findall(r"`([^`]+\.png)`", section(sections, "Screenshots"))
    if not shots:
        problems.append("the listing names no screenshots")
    for shot in shots:
        if not os.path.exists(os.path.join(REPO, "docs", "screenshots", shot)):
            problems.append("screenshot docs/screenshots/%s is missing" % shot)
    policy = read("docs/store/privacy-policy.md")
    if policy is None:
        problems.append("no privacy policy at docs/store/privacy-policy.md (P4-07)")
    elif "**Draft" in policy or "<" in policy:
        problems.append("the privacy policy is still a draft: the owner reviews it, fills in the <...> parts and removes the draft note (P4-07)")
    return problems


def check_android():
    android = export_presets().get("Android")
    if android is None:
        return ["no Android export preset"]
    problems = []
    if android.get("gradle_build/use_gradle_build") == "true":
        target = int(android.get("gradle_build/target_sdk") or 0)
    else:
        target = GODOT_TARGET_SDK.get(godot_version(), 0)
    if target < REQUIRED_TARGET_SDK:
        problems.append("target API level %d is below Play's %d" % (target, REQUIRED_TARGET_SDK))
    if android.get("architectures/arm64-v8a") != "true":
        problems.append("no 64-bit ARM (arm64-v8a) build")
    if not android.get("version/name") or int(android.get("version/code") or 0) < 1:
        problems.append("set version/name and version/code in the Android preset")
    if not re.fullmatch(r"[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+", android.get("package/unique_name", "")):
        problems.append("the package id %r isn't valid" % android.get("package/unique_name"))
    return problems


def godot_version():
    m = re.search(r'GODOT_VERSION:\s*"(\d+\.\d+)', read(".github/workflows/ci.yml") or "")
    return m.group(1) if m else ""


def check_builds():
    problems = []
    for rel in ("tools/export_builds.sh", ".github/workflows/ci.yml"):
        if read(rel) is None:
            problems.append("%s is missing" % rel)
    return problems


AUTOMATED = [
    ("name", "The game's name is the same everywhere", check_name),
    ("assets", "No placeholder assets left (or knowingly kept)", check_assets),
    ("credits", "Credits list every asset author and license", check_credits),
    ("listing", "Store listing text, screenshots and privacy policy", check_listing),
    ("android", "Android target API level, 64-bit build, version", check_android),
    ("builds", "Release builds can be made", check_builds),
]


def owner_items():
    """The launch checklist's boxes in docs/08-testing-and-qa.md: (done, text)."""
    text = read("docs/08-testing-and-qa.md") or ""
    m = re.search(r"^## Launch checklist.*?$(.*?)(?=^## |\Z)", text, re.M | re.S)
    items = []
    for line in (m.group(1) if m else "").splitlines():
        box = re.match(r"- \[( |x|X)\] (.*)", line.strip())
        if box and "(owner)" in box.group(2):
            items.append((box.group(1).lower() == "x", box.group(2)))
    return items


def main():
    strict = "--strict" in sys.argv[1:]
    done = True
    for key, title, check in AUTOMATED:
        problems = check()
        print("%-5s %s" % ("ok" if not problems else "TODO", title))
        for p in problems:
            print("        - " + p)
        done = done and not problems
    for ticked, text in owner_items():
        print("%-5s %s" % ("ok" if ticked else "OWNER", text))
        done = done and ticked
    print("Ready to launch." if done else "Not ready to launch yet.")
    return 1 if strict and not done else 0


if __name__ == "__main__":
    sys.exit(main())
