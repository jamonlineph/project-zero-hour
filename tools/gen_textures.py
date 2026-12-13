#!/usr/bin/env python3
"""Generates the shared surface textures for the generated models (art pass,
2026-11-30): tileable 512 px images, made from filtered noise with a fixed
seed, so they are original, reproducible and licensed like the rest of the
game's assets (CC-BY-SA-4.0). Needs numpy and Pillow.

Writes game/assets/textures/*.png and their ASSET_MANIFEST.csv rows. Godot
maps them onto the models by material name (game/src/view/model_look.gd);
Blender uses the same files for the build icons (blender/sf_finish.py).

    python3 tools/gen_textures.py
"""

import csv
import os

import numpy as np
from PIL import Image

REPO = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT_DIR = os.path.join(REPO, "game", "assets", "textures")
MANIFEST = os.path.join(REPO, "ASSET_MANIFEST.csv")
SIZE = 512
rng = np.random.default_rng(20261130)


def noise(scale, size=SIZE):
    """Tileable noise in 0..1: white noise low-passed in frequency space, so
    it wraps at the edges. `scale` is the feature size in pixels."""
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


def rgb(hex_color):
    h = hex_color.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


def seams(spacing, width=2, strength=0.18):
    """Faint panel seams: a grid of darker lines (wraps at the edges)."""
    grid = np.ones((SIZE, SIZE))
    for k in range(0, SIZE, spacing):
        grid[k:k + width, :] -= strength
        grid[:, k:k + width] -= strength
    return np.clip(grid, 0.0, 1.0)


def scratches(count, length, strength):
    """Light scratches and chips, mostly along one direction."""
    out = np.zeros((SIZE, SIZE))
    for _ in range(count):
        y, x = rng.integers(0, SIZE, 2)
        ang = rng.normal(0.0, 0.5)
        n = int(rng.integers(length // 3, length))
        for t in range(n):
            out[int(y + np.sin(ang) * t) % SIZE, int(x + np.cos(ang) * t) % SIZE] = strength
    return out


def camo(colors, scale, threshold_a, threshold_b):
    """Three-tone camouflage: a base, and two blob layers from noise."""
    a = fbm(scale) > threshold_a
    b = fbm(scale * 0.8) > threshold_b
    img = np.ones((SIZE, SIZE, 3)) * rgb(colors[0])
    img[a] = rgb(colors[1])
    img[b & ~a] = rgb(colors[2])
    return img


def weather(img, grime=0.22, speck=0.06, seam_spacing=128, scratch=0.25):
    """Grime, specks, panel seams and scratches over a base image."""
    g = fbm(90.0)
    img = img * (1.0 - grime * (g - 0.5) * 2.0)[..., None]
    img = img * (1.0 - speck * rng.random((SIZE, SIZE)))[..., None]
    if seam_spacing:
        img = img * seams(seam_spacing)[..., None]
    img = img + scratches(45, 26, scratch)[..., None] * 0.3   # a few light chips, not a scribble
    return np.clip(img, 0.0, 1.0)


def save(name, img):
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, name + ".png")
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8), "RGB").save(path, optimize=True)
    return os.path.relpath(path, REPO).replace(os.sep, "/")


def textures():
    out = {}
    # Vehicle camouflage per faction (docs/04-art-pipeline.md, faction looks).
    out["camo_us"] = weather(camo(["#b7a57c", "#7d7a52", "#8f7a55"], 55.0, 0.58, 0.6))
    out["camo_ph"] = weather(camo(["#cdb98f", "#a89e88", "#b9a47a"], 40.0, 0.6, 0.62))
    out["camo_cn"] = weather(camo(["#4d5a33", "#384426", "#5b5236"], 60.0, 0.57, 0.6))
    out["camo_eu"] = weather(camo(["#6f7a68", "#4f5a4c", "#3f453d"], 50.0, 0.58, 0.6))
    # Shared materials: tinted by each material's own color in the game.
    grey = np.ones((SIZE, SIZE, 3)) * 0.78
    out["metal"] = weather(grey * (0.85 + 0.15 * fbm(20.0))[..., None], grime=0.15, seam_spacing=0, scratch=0.35)
    rubber = np.ones((SIZE, SIZE, 3)) * 0.55
    tread = ((np.arange(SIZE) // 16) % 2)[:, None] * np.ones((1, SIZE))
    out["rubber"] = weather(rubber * (0.75 + 0.25 * tread)[..., None], grime=0.3, seam_spacing=0, scratch=0.1)
    concrete = np.ones((SIZE, SIZE, 3)) * 0.82 * (0.8 + 0.2 * fbm(30.0))[..., None]
    stains = fbm(120.0)
    concrete = concrete * (1.0 - 0.25 * np.clip(stains - 0.55, 0, 1) * 3.0)[..., None]
    out["concrete"] = weather(concrete, grime=0.12, seam_spacing=256, scratch=0.15)
    gravel = np.ones((SIZE, SIZE, 3)) * 0.5 * (0.7 + 0.3 * rng.random((SIZE, SIZE)))[..., None]
    out["roof"] = weather(gravel * (0.85 + 0.15 * fbm(40.0))[..., None], grime=0.2, seam_spacing=0, scratch=0.05)
    # Ground detail for the terrain shader (grey, multiplied with the biome's
    # colors): soft clumps, pebbles and a few hairline cracks.
    clumps = 0.72 + 0.2 * fbm(25.0) + 0.08 * fbm(6.0)
    pebbles = rng.random((SIZE, SIZE))
    clumps = clumps - 0.18 * (pebbles > 0.992) + 0.12 * ((pebbles > 0.985) & (pebbles <= 0.992))
    cracks = scratches(30, 60, 1.0)
    clumps = clumps - 0.12 * cracks
    out["ground"] = np.clip(np.repeat(clumps[..., None], 3, axis=2), 0.0, 1.0)
    return out


# Effect sprites (P4-11): white or colored shapes with alpha, tinted by the
# particle color ramps in game/src/view/fx_look.gd. A separate generator so
# adding them didn't change the textures above.
fx_rng = np.random.default_rng(20261201)


def _radial(size):
    c = (size - 1) / 2.0
    yy, xx = np.mgrid[0:size, 0:size]
    return np.sqrt((xx - c) ** 2 + (yy - c) ** 2) / c   # 0 at the center, 1 at the edge


def _fx_noise(scale, size):
    white = fx_rng.standard_normal((size, size))
    fy = np.fft.fftfreq(size)[:, None]
    fx = np.fft.fftfreq(size)[None, :]
    out = np.real(np.fft.ifft2(np.fft.fft2(white) * np.exp(-((fx * fx + fy * fy) * (scale * scale)) * 4.0)))
    out -= out.min()
    return out / max(out.max(), 1e-9)


def fx_textures():
    out = {}
    n = 128
    r = _radial(n)
    # Smoke puff: a soft lumpy ball (white, alpha in the lumps).
    lumps = 0.6 + 0.4 * _fx_noise(10.0, n)
    a = np.clip(1.0 - r, 0, 1) ** 1.4 * lumps
    a = np.clip(a * 1.6, 0, 1)
    shade = 0.75 + 0.25 * _fx_noise(14.0, n)
    out["fx_puff"] = np.dstack([shade, shade, shade, a])
    # Flame: a hot core fading out, ragged at the edge (tinted by the ramp).
    rag = 0.7 + 0.3 * _fx_noise(6.0, n)
    a = np.clip((1.0 - r * 1.1) * rag * 1.8, 0, 1)
    core = np.clip(1.0 - r * 1.6, 0, 1)
    out["fx_flame"] = np.dstack([np.ones((n, n)), 0.55 + 0.45 * core, 0.2 + 0.8 * core ** 2, a])
    # Glow: a plain soft dot (sparks, muzzle flashes, missile exhaust).
    g = np.clip(1.0 - r, 0, 1) ** 2.2
    out["fx_glow"] = np.dstack([np.ones((n, n)), np.ones((n, n)), np.ones((n, n)), g])
    # Shockwave ring: a thin bright band near the edge.
    m = 256
    rr = _radial(m)
    band = np.exp(-((rr - 0.85) / 0.06) ** 2)
    out["fx_ring"] = np.dstack([np.ones((m, m)), np.ones((m, m)), np.ones((m, m)), band])
    # Scorch mark: a dark irregular blotch, darkest in the middle.
    blot = _fx_noise(30.0, m)
    edge = np.clip(1.0 - rr + (blot - 0.5) * 0.5, 0, 1)
    a = np.clip(edge * 1.8, 0, 1) ** 1.2 * (0.75 + 0.25 * _fx_noise(8.0, m))
    dark = 0.05 + 0.1 * _fx_noise(12.0, m)
    out["fx_scorch"] = np.dstack([dark, dark * 0.95, dark * 0.9, np.clip(a, 0, 0.92)])
    return out


def save_rgba(name, img):
    os.makedirs(os.path.join(OUT_DIR, "fx"), exist_ok=True)
    path = os.path.join(OUT_DIR, "fx", name + ".png")
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8), "RGBA").save(path, optimize=True)
    return os.path.relpath(path, REPO).replace(os.sep, "/")


def update_manifest(rows):
    with open(MANIFEST, newline="", encoding="utf-8") as f:
        existing = list(csv.reader(f))
    header, body = existing[0], existing[1:]
    by_path = {r[0]: r for r in body}
    for r in rows:
        by_path[r[0]] = r
    with open(MANIFEST, "w", newline="", encoding="utf-8") as f:
        out = csv.writer(f, lineterminator="\n")
        out.writerow(header)
        for p in sorted(by_path):
            out.writerow(by_path[p])


def main():
    rows = []
    for name, img in textures().items():
        rel = save(name, img)
        rows.append([rel, "Project Zero Hour contributors", "tools/gen_textures.py (procedural)",
                     "CC-BY-SA-4.0", "script", "placeholder"])
        print("[gen_textures] %s" % rel)
    for name, img in fx_textures().items():
        rel = save_rgba(name, img)
        rows.append([rel, "Project Zero Hour contributors", "tools/gen_textures.py (procedural)",
                     "CC-BY-SA-4.0", "script", "placeholder"])
        print("[gen_textures] %s" % rel)
    update_manifest(rows)
    print("[gen_textures] done: %d textures" % len(rows))


if __name__ == "__main__":
    main()
