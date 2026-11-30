"""Special building styles for the art pass (2026-11-30): bunkers, trench
lines, air-defense sites and tank obstacles, built from generic field
fortification anatomy (our own designs). Same part names and pivots as the
first versions (turret, barrel, muzzle_*), so the game sees no difference.
"""

from sf_common import box, chamfer_box, cylinder, empty, loft, set_origin, sphere


def _frustum(name, w0, d0, w1, d1, z0, z1, mat, parent=None, x=0.0, y=0.0):
    """A box with leaning walls: w0 x d0 at the bottom, w1 x d1 on top,
    centered on (x, y)."""
    return loft(name,
                [(x - w0 / 2, y - d0 / 2), (x + w0 / 2, y - d0 / 2), (x + w0 / 2, y + d0 / 2), (x - w0 / 2, y + d0 / 2)], z0,
                [(x - w1 / 2, y - d1 / 2), (x + w1 / 2, y - d1 / 2), (x + w1 / 2, y + d1 / 2), (x - w1 / 2, y + d1 / 2)], z1,
                mat, parent)


def _sandbags(prefix, m, parent, x0, x1, y, z, rows=2, depth=0.5, plain=False):
    """A short wall of staggered sandbags from x0 to x1 at depth y (plain
    boxes for long walls, to stay inside the triangle budget)."""
    bag = 0.7
    count = max(1, int(abs(x1 - x0) / bag))
    step = (x1 - x0) / count
    for r in range(rows):
        shift = step * 0.5 if r % 2 else 0.0
        for k in range(count - (1 if r % 2 else 0)):
            x = x0 + step * (k + 0.5) + shift
            size, at = (abs(step) * 0.96, depth, 0.24), (x, y, z + 0.12 + r * 0.22)
            if plain:
                box(f"{prefix}_bag_{r}_{k}", size, at, m["accent"], parent)
            else:
                chamfer_box(f"{prefix}_bag_{r}_{k}", size, at, m["accent"], 0.05, parent)


def bunker(spec, m, w, d, h):
    """Low concrete bunker: leaning walls, firing slits, a sandbag ring at
    the front, a rear entry and a roof hatch."""
    base = chamfer_box("base", (w, d, 0.3), (0, 0, 0.15), m["metal"], 0.1)
    main = _frustum("main", w * 0.86, d * 0.8, w * 0.68, d * 0.6, 0.3, 0.3 + h, m["body"], base, y=d * 0.03)
    for i, sx in enumerate((-1, 0, 1)):
        box(f"slit_{i}", (w * 0.16, 0.12, h * 0.1), (sx * w * 0.22, -d * 0.36 + abs(sx) * 0.08, 0.3 + h * 0.62), m["dark"], main)
    box("roof_hatch", (0.9, 0.9, 0.14), (w * 0.18, d * 0.1, 0.3 + h + 0.07), m["dark"], main)
    box("team_roof", (w * 0.4, d * 0.24, 0.04), (-w * 0.1, d * 0.02, 0.3 + h + 0.02), m["team"], main)
    box("entry", (w * 0.22, 0.2, h * 0.55), (0, d * 0.43, 0.3 + h * 0.28), m["dark"], main)
    _sandbags("front", m, base, -w * 0.45, w * 0.45, -d * 0.47, 0.3)
    empty("muzzle_0", (0, -d * 0.42, 0.3 + h * 0.62), parent=main)


def trench(spec, m, w, d, h):
    """A trench line: sandbag walls along the width, open to the rear, with
    a firing step and a few posts."""
    base = box("base", (w, d, 0.1), (0, 0, 0.05), m["dark"])
    box("firing_step", (w * 0.96, d * 0.3, h * 0.35), (0, -d * 0.12, 0.1 + h * 0.17), m["body"], base)
    _sandbags("front", m, base, -w / 2 + 0.2, w / 2 - 0.2, -d * 0.38, 0.1, rows=3, depth=d * 0.24, plain=True)
    _sandbags("back", m, base, -w / 2 + 0.2, w / 2 - 0.2, d * 0.38, 0.1, rows=2, depth=d * 0.2, plain=True)
    for i in range(max(2, int(w // 6))):
        cylinder(f"post_{i}", 0.08, h * 1.1, (-w / 2 + 1 + i * 6, -d * 0.45, 0.1 + h * 0.55), m["metal"], segments=6, parent=base)
    box("team_flag", (0.03, 0.9, 0.55), (w * 0.45, d * 0.38, 0.1 + h * 1.5), m["team"], base)
    cylinder("flag_pole", 0.05, h * 1.8, (w * 0.45, d * 0.38 - 0.45, 0.1 + h * 0.9), m["metal"], segments=6, parent=base)
    empty("muzzle_0", (0, -d * 0.45, 0.1 + h), parent=base)


def sam(spec, m, w, d, h):
    """Air-defense site: a concrete pad, a turntable carrying an angled
    missile pack, a radar on a mast, a generator and fence posts."""
    base = chamfer_box("base", (w, d, 0.3), (0, 0, 0.15), m["metal"], 0.1)
    box("pad", (w * 0.6, d * 0.6, 0.06), (0, d * 0.05, 0.33), m["body"], base)
    table = cylinder("turret", min(w, d) * 0.28, 0.4, (0, d * 0.05, 0.5), m["accent"], segments=16, parent=base)
    chamfer_box("table_base", (w * 0.36, d * 0.3, 0.35), (0, d * 0.12, 0.85), m["accent"], 0.06, table)
    rack = chamfer_box("barrel", (w * 0.5, d * 0.55, h * 0.45), (0, d * 0.05, 0.7 + h * 0.3), m["body"], 0.06, table)
    for i, (sx, sz) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
        cylinder(f"tube_{i}", w * 0.09, 0.12, (sx * w * 0.12, -d * 0.24, 0.7 + h * 0.3 + sz * h * 0.1), m["dark"], axis="Y", segments=10, parent=rack)
        empty(f"muzzle_{i}", (sx * w * 0.12, -d * 0.26, 0.7 + h * 0.3 + sz * h * 0.1), parent=rack)
    box("team_band", (w * 0.52, d * 0.12, h * 0.1), (0, d * 0.3, 0.7 + h * 0.45), m["team"], rack)
    set_origin(table, (0, d * 0.05, 0.3))
    set_origin(rack, (0, d * 0.05, 0.7 + h * 0.3))
    rack.rotation_euler = (-0.6, 0, 0)
    # Radar: a lattice mast and a flat panel array.
    for i, sx in enumerate((-1, 1)):
        box(f"mast_leg_{i}", (0.1, 0.1, h * 0.9), (w * 0.38 + sx * 0.18, d * 0.36, 0.3 + h * 0.45), m["metal"], base)
    box("radar_panel", (w * 0.3, 0.1, h * 0.36), (w * 0.38, d * 0.34, 0.3 + h * 0.95), m["dark"], base)
    box("radar_face", (w * 0.26, 0.04, h * 0.3), (w * 0.38, d * 0.34 - 0.06, 0.3 + h * 0.95), m["glass"], base)
    chamfer_box("generator", (w * 0.2, d * 0.14, h * 0.3), (-w * 0.36, d * 0.36, 0.3 + h * 0.15), m["accent"], 0.05, base)
    for i in range(4):
        x = -w * 0.45 + i * w * 0.3
        cylinder(f"fence_{i}", 0.04, 0.9, (x, -d * 0.46, 0.75), m["metal"], segments=4, parent=base)
    sphere("light", 0.12, (w * 0.38, d * 0.36, 0.3 + h * 1.2), m["glass"], parent=base)


def teeth(spec, m, w, d, h):
    """Tank obstacles: rows of concrete pyramids on gravel, close enough to
    stop a vehicle, far enough apart for a soldier."""
    base = box("base", (w, d, 0.08), (0, 0, 0.04), m["dark"])
    rows = max(2, int(d // 1.6))
    cols = max(2, int(w // 1.6))
    for r in range(rows):
        for c in range(cols):
            x = -w / 2 + (c + 0.5) * w / cols + (0.3 if r % 2 else -0.3)
            y = -d / 2 + (r + 0.5) * d / rows
            _frustum(f"tooth_{r}_{c}", 0.95, 0.95, 0.22, 0.22, 0.08, 0.08 + h, m["body"], base, x=x, y=y)
    box("team_post", (0.15, 0.15, h * 1.3), (w * 0.46, d * 0.46, 0.08 + h * 0.65), m["team"], base)


STYLES = {"bunker": bunker, "trench": trench, "sam": sam, "teeth": teeth}
