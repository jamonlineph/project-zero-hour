#!/usr/bin/env python3
"""Vehicle markings and surface detail (models pass 3c, P4-20c).

- markings/insignia_<faction>.png: one original tactical insignia per
  faction, white with a dark rim, for the plates on vehicles and aircraft.
  They are plain geometric marks of our own: no national flags, stars,
  roundels or emblems (docs/design/factions.md), nothing from any game.
    us  a chevron under a bar        ph  a diamond split by a bar (the former UAE mark until P3-26e)
    cn  a sight ring (four ticks, a dot) (the former North Korea mark until P3-26e)
    eu  a hexagon with three bars
- markings/unit_numbers.png: "00" to "99" in stencil digits drawn here from
  bars (no font), ten to a row, for the number plates (cell = n % 10,
  row = n / 10).
- panels_n.png / blocks_n.png: tileable normal maps, armor panel seams and
  rivets for vehicles and concrete blocks for buildings. ModelLook adds them
  to the shared textured materials when the High preset's surface detail is
  on (they cost a texture read per pixel, so not on phones by default).

Everything is drawn here (CC BY-SA 4.0). Needs numpy and Pillow.

    python3 tools/gen_markings.py
"""

import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_textures as gt  # noqa: E402  (REPO, update_manifest)

TEX = os.path.join(gt.REPO, "game", "assets", "textures")
MARKS = os.path.join(TEX, "markings")
WHITE = (236, 234, 224, 255)
RIM = (24, 24, 22, 255)
INSIGNIA = 128
CELL_W, CELL_H = 64, 32


def _outlined(shape_fn, size=INSIGNIA, rim=7):
    """Draws a shape white over a dark rim of `rim` pixels, on transparency."""
    mask = Image.new("L", (size * 4, size * 4), 0)
    shape_fn(ImageDraw.Draw(mask), size * 4)
    mask = mask.resize((size, size), Image.LANCZOS)
    rim_mask = mask.filter(ImageFilter.MaxFilter(rim | 1))
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(Image.new("RGBA", (size, size), RIM), (0, 0), rim_mask)
    out.paste(Image.new("RGBA", (size, size), WHITE), (0, 0), mask)
    return out


def _poly(d, pts, s, fill=255):
    d.polygon([(x * s, y * s) for x, y in pts], fill=fill)


def _us(d, s):   # a chevron under a bar
    _poly(d, [(0.14, 0.40), (0.50, 0.70), (0.86, 0.40), (0.86, 0.56), (0.50, 0.86), (0.14, 0.56)], s)
    _poly(d, [(0.18, 0.18), (0.82, 0.18), (0.82, 0.31), (0.18, 0.31)], s)


def _ph(d, s):   # a diamond split by a bar
    _poly(d, [(0.50, 0.08), (0.92, 0.50), (0.50, 0.92), (0.08, 0.50)], s)
    _poly(d, [(0.50, 0.24), (0.76, 0.50), (0.50, 0.76), (0.24, 0.50)], s, 0)
    _poly(d, [(0.20, 0.44), (0.80, 0.44), (0.80, 0.56), (0.20, 0.56)], s)


def _cn(d, s):   # a sight ring: four ticks and a center dot (no direction, so a roof plate reads the same any way round)
    d.ellipse([0.08 * s, 0.08 * s, 0.92 * s, 0.92 * s], fill=255)
    d.ellipse([0.20 * s, 0.20 * s, 0.80 * s, 0.80 * s], fill=0)
    for x0, y0, x1, y1 in ((0.44, 0.16, 0.56, 0.38), (0.44, 0.62, 0.56, 0.84), (0.16, 0.44, 0.38, 0.56), (0.62, 0.44, 0.84, 0.56)):
        _poly(d, [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], s)
    d.ellipse([0.42 * s, 0.42 * s, 0.58 * s, 0.58 * s], fill=255)


def _eu(d, s):   # a hexagon with three bars
    hexagon = [(0.5 + 0.44 * math.cos(math.radians(a)), 0.5 + 0.44 * math.sin(math.radians(a))) for a in range(0, 360, 60)]
    inner = [(0.5 + 0.31 * math.cos(math.radians(a)), 0.5 + 0.31 * math.sin(math.radians(a))) for a in range(0, 360, 60)]
    _poly(d, hexagon, s)
    _poly(d, inner, s, 0)
    for y in (0.36, 0.47, 0.58):
        _poly(d, [(0.30, y), (0.70, y), (0.70, y + 0.07), (0.30, y + 0.07)], s)


# Stencil digits from bars: segments a (top), b, c (right), d (bottom),
# e, f (left), g (middle); each bar stops short of the corners, which leaves
# the stencil bridges.
SEGMENTS = {
    "0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc",
    "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcfgd",
}


def _digit(d, ox, oy, w, h, ch):
    t = w * 0.2       # bar thickness
    gap = t * 0.35    # stencil bridge
    bars = {
        "a": (ox + gap, oy, ox + w - gap, oy + t),
        "g": (ox + gap, oy + h / 2 - t / 2, ox + w - gap, oy + h / 2 + t / 2),
        "d": (ox + gap, oy + h - t, ox + w - gap, oy + h),
        "f": (ox, oy + gap, ox + t, oy + h / 2 - gap),
        "e": (ox, oy + h / 2 + gap, ox + t, oy + h - gap),
        "b": (ox + w - t, oy + gap, ox + w, oy + h / 2 - gap),
        "c": (ox + w - t, oy + h / 2 + gap, ox + w, oy + h - gap),
    }
    for seg in SEGMENTS[ch]:
        d.rectangle(bars[seg], fill=255)


def unit_numbers():
    k = 4   # drawn 4x larger, then shrunk for clean edges
    mask = Image.new("L", (CELL_W * 10 * k, CELL_H * 10 * k), 0)
    d = ImageDraw.Draw(mask)
    for n in range(100):
        cx, cy = (n % 10) * CELL_W * k, (n // 10) * CELL_H * k
        w, h = CELL_W * k * 0.3, CELL_H * k * 0.72
        top = cy + CELL_H * k * 0.14
        for i, ch in enumerate("%02d" % n):
            _digit(d, cx + CELL_W * k * (0.14 + i * 0.4), top, w, h, ch)
    mask = mask.resize((CELL_W * 10, CELL_H * 10), Image.LANCZOS)
    rim_mask = mask.filter(ImageFilter.MaxFilter(5))
    out = Image.new("RGBA", mask.size, (0, 0, 0, 0))
    out.paste(Image.new("RGBA", mask.size, RIM), (0, 0), rim_mask)
    out.paste(Image.new("RGBA", mask.size, WHITE), (0, 0), mask)
    return out


def _wrap_blur(h, passes=2):
    for _ in range(passes):
        h = (h + np.roll(h, 1, 0) + np.roll(h, -1, 0) + np.roll(h, 1, 1) + np.roll(h, -1, 1)) / 5.0
    return h


def _to_normal(height, strength):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 0.5 * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 0.5 * strength
    n = np.stack([-dx, dy, np.ones_like(height)], axis=-1)   # OpenGL style (green up), Godot's default
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8), "RGB")


def panels_normal(size=256):
    """Armor panels: seams every 64 px (staggered rows), rivets along them."""
    h = gt.noise(24, size) * 0.15
    yy, xx = np.mgrid[0:size, 0:size]
    row = yy // 64
    seam_x = ((xx + (row % 2) * 32) % 64 < 2)
    seam_y = (yy % 64 < 2)
    h = h - (seam_x | seam_y) * 0.9
    rivet = np.zeros((size, size))
    for y0 in range(0, size, 64):
        for x0 in range(4, size, 12):
            rivet += np.exp(-(((xx - x0) % size) ** 2 + ((yy - y0 - 6) % size) ** 2) / 3.0)
    h = _wrap_blur(h + rivet * 0.6, 1)
    return _to_normal(h, 6.0)


def blocks_normal(size=256):
    """Concrete blocks: courses every 32 px, joints staggered, pitted faces."""
    h = gt.noise(6, size) * 0.35 + gt.noise(30, size) * 0.3
    yy, xx = np.mgrid[0:size, 0:size]
    course = yy // 32
    joint = ((xx + (course % 2) * 32) % 64 < 3) | (yy % 32 < 3)
    h = _wrap_blur(h - joint * 1.0, 1)
    return _to_normal(h, 4.0)


def main():
    os.makedirs(MARKS, exist_ok=True)
    out = {
        "markings/insignia_us.png": _outlined(_us),
        "markings/insignia_ph.png": _outlined(_ph),
        "markings/insignia_cn.png": _outlined(_cn),
        "markings/insignia_eu.png": _outlined(_eu),
        "markings/unit_numbers.png": unit_numbers(),
        "panels_n.png": panels_normal(),
        "blocks_n.png": blocks_normal(),
    }
    rows = []
    for rel, img in out.items():
        path = os.path.join(TEX, rel)
        img.save(path)
        rel_repo = os.path.relpath(path, gt.REPO).replace(os.sep, "/")
        rows.append([rel_repo, "Project Zero Hour contributors", "tools/gen_markings.py (procedural)",
                     "CC-BY-SA-4.0", "script", "placeholder"])
        print("[gen_markings] %s" % rel_repo)
    gt.update_manifest(rows)


if __name__ == "__main__":
    main()
