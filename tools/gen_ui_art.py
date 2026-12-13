#!/usr/bin/env python3
"""Interface art (P4-21): riveted metal plates and beveled buttons, skinned per
faction, and the resource bar's icons.

Our own design, in the rugged military style the art direction asks for
(docs/04-art-pipeline.md): painted steel plates with chamfered corners, an
engraved inner line and corner rivets; buttons are raised plates with a bevel
that lights from the top left. Each faction gets its own paint and accent:
olive and amber (menus), slate and pale blue (America), sand and gold (the
Philippines), dark olive-brown and red (China), green-grey and teal (the EU).
Everything is drawn here from shapes and seeded noise, four times larger and
then scaled down for smooth edges (CC BY-SA 4.0).

Writes game/assets/ui/<skin>/{panel,button,button_hover,button_pressed,
button_disabled}.png, game/assets/ui/icons/*.png and their manifest rows.
UiTheme slices them with StyleBoxTexture (PANEL_MARGIN, BUTTON_MARGIN).

Usage: python3 tools/gen_ui_art.py
"""

import os
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_textures as gt  # noqa: E402  (update_manifest)

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(REPO, "game", "assets", "ui")
SS = 4   # supersampling

SKINS = {
    "neutral": {"plate": (0.17, 0.20, 0.15), "edge": (0.40, 0.43, 0.32), "accent": (0.96, 0.74, 0.26)},
    "us": {"plate": (0.16, 0.19, 0.23), "edge": (0.42, 0.48, 0.55), "accent": (0.62, 0.82, 1.0)},
    "ph": {"plate": (0.26, 0.22, 0.15), "edge": (0.58, 0.50, 0.36), "accent": (1.0, 0.82, 0.42)},
    "cn": {"plate": (0.19, 0.17, 0.12), "edge": (0.46, 0.40, 0.28), "accent": (1.0, 0.45, 0.32)},
    "eu": {"plate": (0.15, 0.19, 0.18), "edge": (0.38, 0.47, 0.45), "accent": (0.52, 0.92, 0.80)},
}


def _grid(w, h):
    y, x = np.mgrid[0:h * SS, 0:w * SS].astype(float)
    return (x + 0.5) / SS, (y + 0.5) / SS


def _chamfer_dist(x, y, w, h, c):
    """Distance inside a rectangle with cut corners, and which side is nearest
    (+1 lit: top and left; -1 shaded: bottom and right; 0 the other corners)."""
    s2 = np.sqrt(2.0)
    sides = np.stack([y, x, h - y, w - x, (x + y - c) / s2, (w - x + h - y - c) / s2,
                      (w - x + y - c) / s2, (x + h - y - c) / s2])
    light = np.array([1, 1, -1, -1, 1, -1, 0, 0], dtype=float)
    nearest = np.argmin(sides, axis=0)
    return np.min(sides, axis=0), light[nearest]


def _noise(w, h, scale, seed):
    rng = np.random.default_rng(seed)
    small = rng.random((max(2, h * SS // scale + 2), max(2, w * SS // scale + 2)))
    img = Image.fromarray((small * 255).astype(np.uint8)).resize((w * SS, h * SS), Image.BICUBIC)
    return np.asarray(img, dtype=float) / 255.0 - 0.5


def _finish(rgb, alpha, w, h):
    rgba = np.dstack([np.clip(rgb, 0, 1), np.clip(alpha, 0, 1)[..., None]])
    img = Image.fromarray((rgba * 255).astype(np.uint8), "RGBA")
    return img.resize((w, h), Image.LANCZOS)


def _band(d, start, width):
    """1 inside the band start <= d < start + width (soft edges)."""
    return np.clip(d - start + 0.5, 0, 1) * np.clip(start + width - d + 0.5, 0, 1)


def _rivet(rgb, x, y, cx, cy, r, base):
    dx, dy = x - cx, y - cy
    d = np.sqrt(dx * dx + dy * dy)
    inside = np.clip(r - d + 0.5, 0, 1)[..., None]
    shade = np.clip(1.0 - (dx + dy) / (r * 1.6), 0.35, 1.6)[..., None]
    head = np.array(base) * shade
    ring = np.clip(r + 0.9 - d, 0, 1)[..., None] * (1 - inside) * 0.6
    return rgb * (1 - inside) * (1 - ring) + head * inside


def panel(skin, seed):
    """A painted steel plate: chamfered, a beveled rim, an engraved line and rivets."""
    w = h = 128
    x, y = _grid(w, h)
    plate, edge = np.array(skin["plate"]), np.array(skin["edge"])
    d, lit = _chamfer_dist(x, y, w, h, 9.0)
    grain = _noise(w, h, 64, seed) * 0.10 + _noise(w, h, 6, seed + 1) * 0.04
    streaks = (_noise(1, h, 3, seed + 2)[:, :1] * 0.05) * np.ones((1, w * SS))
    shade = 1.0 + grain + streaks + 0.08 * (0.5 - y / h)
    rgb = plate[None, None, :] * shade[..., None]
    rim = _band(d, 0, 2.5)[..., None]
    rgb = rgb * (1 - rim) + (edge * 0.35)[None, None, :] * rim
    bevel = _band(d, 2.5, 2.0)[..., None]
    rgb = rgb * (1 - bevel) + edge[None, None, :] * (1.0 + 0.45 * lit[..., None]) * bevel
    groove_dark = _band(d, 10.0, 1.0)[..., None]
    groove_light = _band(d, 11.0, 1.0)[..., None]
    rgb = rgb * (1 - 0.45 * groove_dark) + edge[None, None, :] * 0.5 * groove_light
    for cx, cy in ((7.0, 7.0), (w - 7.0, 7.0), (7.0, h - 7.0), (w - 7.0, h - 7.0)):
        rgb = _rivet(rgb, x, y, cx, cy, 3.0, edge * 1.35)
    alpha = np.clip(d + 0.5, 0, 1) * 0.96
    return _finish(rgb, alpha, w, h)


def button(skin, state, seed):
    """A raised plate. hover: lighter with an accent rim; pressed: sunk; disabled: dull."""
    w, h = 64, 48
    x, y = _grid(w, h)
    plate, edge, accent = np.array(skin["plate"]), np.array(skin["edge"]), np.array(skin["accent"])
    face = plate * 1.25
    if state == "hover":
        face = plate * 1.55
    elif state == "pressed":
        face = plate * 0.9
    elif state == "disabled":
        grey = plate.mean()
        face = (plate * 0.4 + grey * 0.6) * 0.8
    d, lit = _chamfer_dist(x, y, w, h, 5.0)
    if state == "pressed":
        lit = -lit
    grad = (0.12 * (0.5 - y / h)) * (-1 if state == "pressed" else 1)
    grain = _noise(w, h, 24, seed) * 0.06
    rgb = face[None, None, :] * (1.0 + grad + grain)[..., None]
    outline_col = accent if state == "hover" else (accent * 0.7 if state == "pressed" else edge * 0.3)
    outline = _band(d, 0, 1.6 if state in ("hover", "pressed") else 1.2)[..., None]
    rgb = rgb * (1 - outline) + outline_col[None, None, :] * outline
    bevel = _band(d, 1.6, 2.2)[..., None] * (0.35 if state == "disabled" else 1.0)
    rgb = rgb * (1 - bevel) + (face * 1.4)[None, None, :] * (1.0 + 0.5 * lit[..., None]) * bevel * 0.85
    alpha = np.clip(d + 0.5, 0, 1)
    return _finish(rgb, alpha, w, h)


def _icon(draw_fn):
    size = 32
    img = Image.new("RGBA", (size * SS, size * SS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    draw_fn(draw, SS)
    return img.resize((size, size), Image.LANCZOS)


def _outlined(draw, shape, points, s, width=2):
    light, dark = (236, 238, 226, 255), (14, 16, 12, 255)
    if shape == "poly":
        draw.polygon([(px * s, py * s) for px, py in points], fill=light, outline=dark, width=width * s)
    elif shape == "rect":
        x0, y0, x1, y1 = points
        draw.rectangle([x0 * s, y0 * s, x1 * s, y1 * s], fill=light, outline=dark, width=width * s)
    elif shape == "ellipse":
        x0, y0, x1, y1 = points
        draw.ellipse([x0 * s, y0 * s, x1 * s, y1 * s], fill=light, outline=dark, width=width * s)


def icon_credits(draw, s):
    """Credits: three bullion bars, two below and one on top."""
    for x0, y0 in ((1, 18), (16, 18), (8.5, 7)):
        _outlined(draw, "poly", [(x0 + 3, y0), (x0 + 12, y0), (x0 + 15, y0 + 10), (x0, y0 + 10)], s)


def icon_power(draw, s):
    """Power: a lightning bolt."""
    _outlined(draw, "poly", [(18, 2), (6, 18), (14, 18), (11, 30), (26, 12), (17, 12), (21, 2)], s)


def icon_rank(draw, s):
    """Commander rank: a five-pointed star."""
    pts = []
    for k in range(10):
        r = 14 if k % 2 == 0 else 6
        a = -np.pi / 2 + k * np.pi / 5
        pts.append((16 + r * np.cos(a), 17 + r * np.sin(a)))
    _outlined(draw, "poly", pts, s)


def icon_clock(draw, s):
    """Match time: a stopwatch."""
    _outlined(draw, "rect", (13, 1, 19, 5), s)
    _outlined(draw, "ellipse", (4, 5, 28, 29), s)
    dark = (14, 16, 12, 255)
    draw.line([(16 * s, 17 * s), (16 * s, 9 * s)], fill=dark, width=2 * s)
    draw.line([(16 * s, 17 * s), (22 * s, 20 * s)], fill=dark, width=2 * s)


ICONS = {"credits": icon_credits, "power": icon_power, "rank": icon_rank, "clock": icon_clock}


def _save(img, rel_dir, name, rows, note):
    out = os.path.join(OUT_DIR, rel_dir, name + ".png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    img.save(out, optimize=True)
    rel = os.path.relpath(out, REPO).replace(os.sep, "/")
    rows.append([rel, "Project Zero Hour contributors", "tools/gen_ui_art.py (procedural)",
                 "CC-BY-SA-4.0", "script", note])
    print("[gen_ui_art] %s" % rel)


def main():
    rows = []
    for k, (name, skin) in enumerate(SKINS.items()):
        seed = 20261202 + k * 10
        _save(panel(skin, seed), name, "panel", rows, "interface plate (P4-21)")
        for state in ("normal", "hover", "pressed", "disabled"):
            file = "button" if state == "normal" else "button_" + state
            _save(button(skin, state, seed + 3), name, file, rows, "interface button (P4-21)")
    for name, fn in ICONS.items():
        _save(_icon(fn), "icons", name, rows, "interface icon (P4-21)")
    gt.update_manifest(rows)
    print("[gen_ui_art] done: %d images" % len(rows))


if __name__ == "__main__":
    main()
