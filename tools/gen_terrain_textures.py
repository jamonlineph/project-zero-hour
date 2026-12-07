#!/usr/bin/env python3
"""Ground layers for the terrain (P4-17): tileable color textures that the
terrain shader mixes per 2 m cell.

- grass: temperate ground, tufts and clover-dark patches over earth showing through
- dirt: bare earth with pebbles and dry cracks (hollows, worn ground, paths)
- rock: layered stone with cracks and lichen (steep slopes and cliffs)
- sand: warm sand with wind ripples (desert ground, beaches)
- snow: soft drifts with blue shadows and sparkle (winter ground)
- road: a compacted gravel track with two wheel ruts along it

Every texture wraps at its edges (noise is made in frequency space), so the
shader can tile it; the shader also mixes two scales to hide the repeat.
Everything is drawn here from seeded noise (CC BY-SA 4.0). Needs numpy and
pillow.

Usage: python3 tools/gen_terrain_textures.py
"""

import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_textures as gt  # noqa: E402  (update_manifest, REPO)

SIZE = 512
OUT_DIR = os.path.join(gt.REPO, "game", "assets", "textures", "terrain")
rng = np.random.default_rng(20261202)


def noise(scale, size=SIZE):
    white = rng.standard_normal((size, size))
    fy = np.fft.fftfreq(size)[:, None]
    fx = np.fft.fftfreq(size)[None, :]
    falloff = np.exp(-((fx * fx + fy * fy) * (scale * scale)) * 4.0)
    out = np.real(np.fft.ifft2(np.fft.fft2(white) * falloff))
    out -= out.min()
    return out / max(out.max(), 1e-9)


def fbm(base_scale, octaves=4):
    total = np.zeros((SIZE, SIZE))
    amp, norm, scale = 1.0, 0.0, base_scale
    for _ in range(octaves):
        total += amp * noise(scale)
        norm += amp
        amp *= 0.5
        scale /= 2.0
    return total / norm


def col(hex_color):
    h = hex_color.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


def mix(a, b, t):
    return a * (1.0 - t[..., None]) + b * t[..., None]


def speckle(density, size=SIZE):
    return (rng.random((size, size)) < density).astype(float)


def blur_wrap(x, radius):
    """A soft, wrapping blur (frequency space)."""
    fy = np.fft.fftfreq(SIZE)[:, None]
    fx = np.fft.fftfreq(SIZE)[None, :]
    k = np.exp(-((fx * fx + fy * fy) * (radius * radius)) * 20.0)
    return np.real(np.fft.ifft2(np.fft.fft2(x) * k))


def cracks(cells, width):
    """Polygonal cracks (cell edges of a wrapping Voronoi pattern), 0..1."""
    pts = rng.random((cells, 2)) * SIZE
    yy, xx = np.mgrid[0:SIZE, 0:SIZE].astype(float)
    f1 = np.full((SIZE, SIZE), 1e9)
    f2 = np.full((SIZE, SIZE), 1e9)
    for px, py in pts:
        dx = np.abs(xx - px)
        dy = np.abs(yy - py)
        dx = np.minimum(dx, SIZE - dx)
        dy = np.minimum(dy, SIZE - dy)
        d = np.sqrt(dx * dx + dy * dy)
        f2 = np.where(d < f1, f1, np.minimum(f2, d))
        f1 = np.minimum(f1, d)
    edge = f2 - f1
    jitter = (fbm(12.0, 2) - 0.5) * width
    return np.clip(1.0 - (edge + jitter) / width, 0, 1)


def grass():
    earth = col("#5a4d35")
    greens = [col("#4f6b31"), col("#5f7a37"), col("#6c843f")]
    patches = fbm(70.0)
    base = mix(greens[0], greens[2], np.clip((patches - 0.35) * 2.5, 0, 1))
    tufts = fbm(4.0, 2)
    base = mix(base, greens[1] * 1.12, np.clip((tufts - 0.5) * 3.0, 0, 1) * 0.6)
    clumps = fbm(14.0, 3)
    base = base * (0.82 + 0.36 * clumps)[..., None]
    dark = np.clip((fbm(9.0, 2) - 0.62) * 4.0, 0, 1)
    base = mix(base, greens[0] * 0.7, dark * 0.5)
    bald = np.clip((fbm(40.0) - 0.68) * 5.0, 0, 1)
    base = mix(base, earth, bald * 0.75)
    blades = speckle(0.05)
    base = base * (1.0 + 0.16 * blades - 0.12 * speckle(0.04))[..., None]
    return np.clip(base * (0.9 + 0.2 * fbm(10.0))[..., None], 0, 1)


def dirt():
    base = mix(col("#5e4b34"), col("#7a6247"), fbm(50.0))
    base = base * (0.85 + 0.3 * fbm(6.0, 3))[..., None]
    dried = cracks(70, 5.0) * np.clip((fbm(60.0) - 0.4) * 3.0, 0, 1)   # only where it's dry
    base = base * (1.0 - 0.35 * dried)[..., None]
    pebbles = blur_wrap(speckle(0.004), 1.2) * 6.0
    base = base + np.clip(pebbles, 0, 1)[..., None] * (col("#a09482") - base) * 0.8
    return np.clip(base, 0, 1)


def rock():
    y = np.arange(SIZE)[:, None] * np.ones((1, SIZE))
    warp = fbm(60.0) * 40.0
    strata = 0.5 + 0.5 * np.sin((y + warp) * 2 * np.pi / 64.0)
    base = mix(col("#6b6862"), col("#8a867d"), strata * 0.6 + fbm(20.0) * 0.4)
    base = base * (0.8 + 0.35 * fbm(5.0, 3))[..., None]
    joints = cracks(28, 4.0)
    base = base * (1.0 - 0.4 * joints)[..., None]
    base = base * (1.0 + 0.12 * np.roll(joints, 2, axis=0))[..., None]   # a lit lip above each joint
    lichen = np.clip((fbm(30.0) - 0.72) * 6.0, 0, 1)
    base = mix(base, col("#7c7f52"), lichen * 0.45)
    return np.clip(base, 0, 1)


def sand():
    x = np.arange(SIZE)[None, :] * np.ones((SIZE, 1))
    warp = fbm(80.0) * 60.0
    ripples = 0.5 + 0.5 * np.sin((x + warp) * 2 * np.pi / 16.0)
    base = mix(col("#c9ad7e"), col("#dcc497"), fbm(60.0))
    base = base * (0.93 + 0.1 * ripples)[..., None]
    base = base * (0.94 + 0.12 * fbm(3.0, 2))[..., None]
    grit = speckle(0.03)
    return np.clip(base * (1.0 - 0.1 * grit)[..., None], 0, 1)


def snow():
    drifts = fbm(70.0)
    base = mix(col("#c9d3de"), col("#eef2f6"), np.clip(drifts * 1.3 - 0.1, 0, 1))
    base = base * (0.96 + 0.06 * fbm(8.0, 3))[..., None]
    sparkle = speckle(0.006)
    base = base + sparkle[..., None] * 0.12
    tracks = np.clip((fbm(30.0) - 0.75) * 5.0, 0, 1)
    base = mix(base, col("#aab6c4"), tracks * 0.4)
    return np.clip(base, 0, 1)


def road():
    """A gravel track along the texture's V axis, with two darker wheel ruts.
    The shader turns it to follow the road; across it, it tiles."""
    x = np.arange(SIZE)[None, :] * np.ones((SIZE, 1)) / SIZE
    base = mix(col("#7d7465"), col("#958b79"), fbm(30.0))
    base = base * (0.8 + 0.4 * fbm(3.0, 2))[..., None]
    base = base * (1.0 - 0.15 * speckle(0.05))[..., None]
    gravel = blur_wrap(speckle(0.03), 0.8) * 3.0
    base = base + np.clip(gravel, 0, 1)[..., None] * (col("#b3aa98") - base) * 0.6
    wobble = (fbm(90.0) - 0.5) * 0.04
    ruts = np.exp(-(((x - 0.3 - wobble) / 0.05) ** 2)) + np.exp(-(((x - 0.7 - wobble) / 0.05) ** 2))
    base = base * (1.0 - 0.22 * ruts)[..., None]
    return np.clip(base, 0, 1)


LAYERS = {"grass": grass, "dirt": dirt, "rock": rock, "sand": sand, "snow": snow, "road": road}


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    rows = []
    for name, make in LAYERS.items():
        path = os.path.join(OUT_DIR, name + ".png")
        Image.fromarray((make() * 255).astype(np.uint8), "RGB").save(path, optimize=True)
        rel = os.path.relpath(path, gt.REPO).replace(os.sep, "/")
        rows.append([rel, "Project Zero Hour contributors", "tools/gen_terrain_textures.py (procedural)",
                     "CC-BY-SA-4.0", "script", "terrain layer (P4-17)"])
        print("[gen_terrain_textures] %s" % rel)
    gt.update_manifest(rows)


if __name__ == "__main__":
    main()
