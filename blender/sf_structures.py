"""Special building styles for the art pass (2026-11-30): bunkers, trench
lines, air-defense sites and tank obstacles, and since P3-26e1 China's
Drone Mothership and unmanned sentry post, built from generic field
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


def mothership(spec, m, w, d, h):
    """China's Drone Mothership (P3-26e1): a long launch deck raised on
    pillars, rows of strike drones parked on it with their motors out, a
    control cabin with a glass front at the back and a tall antenna mast.
    Team color marks the landing circles under the drones."""
    base = chamfer_box("base", (w, d, 0.3), (0, 0, 0.15), m["metal"], 0.1)
    deck_z = 0.3 + h * 0.45
    deck = chamfer_box("launch_deck", (w * 0.92, d * 0.7, 0.35), (0, -d * 0.08, deck_z), m["body"], 0.06, base)
    for i, (sx, sy) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1), (0, -1), (0, 1))):
        box(f"deck_pillar_{i}", (0.6, 0.6, deck_z - 0.3), (sx * w * 0.38, -d * 0.08 + sy * d * 0.28, 0.3 + (deck_z - 0.3) / 2), m["accent"], base)
    top = deck_z + 0.18
    for r in range(2):
        for c in range(3):
            x = (c - 1) * w * 0.28
            y = -d * 0.08 + (r - 0.5) * d * 0.34
            box(f"landing_circle_{r}{c}", (w * 0.2, w * 0.2, 0.03), (x, y, top + 0.015), m["team"], deck)
            drone = chamfer_box(f"deck_drone_{r}{c}", (0.5, 1.0, 0.3), (x, y, top + 0.3), m["accent"], 0.05, deck)
            for k, (ax, ay) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
                box(f"deck_drone_{r}{c}_arm_{k}", (0.6, 0.08, 0.06), (x + ax * 0.35, y + ay * 0.35, top + 0.35), m["metal"], drone)
                cylinder(f"deck_drone_{r}{c}_rotor_{k}", 0.28, 0.04, (x + ax * 0.62, y + ay * 0.35, top + 0.4), m["dark"], segments=10, parent=drone)
    # Control cabin at the back with a glass front, and the antenna mast.
    cab = chamfer_box("control_cabin", (w * 0.5, d * 0.22, h * 0.7), (-w * 0.18, d * 0.36, 0.3 + h * 0.35), m["accent"], 0.08, base)
    box("cabin_glass", (w * 0.44, 0.06, h * 0.18), (-w * 0.18, d * 0.25 - 0.03, 0.3 + h * 0.52), m["glass"], cab)
    box("cabin_team_roof", (w * 0.4, d * 0.16, 0.04), (-w * 0.18, d * 0.36, 0.3 + h * 0.7 + 0.02), m["team"], cab)
    mast_h = h * 1.4
    cylinder("antenna_mast", 0.12, mast_h, (w * 0.3, d * 0.38, 0.3 + mast_h / 2), m["metal"], segments=8, parent=base)
    box("antenna_bar", (w * 0.3, 0.1, 0.1), (w * 0.3, d * 0.38, 0.3 + mast_h), m["metal"], base)
    sphere("antenna_dome", 0.45, (w * 0.3, d * 0.38, 0.3 + mast_h * 0.7), m["glass"], parent=base)


def sentry(spec, m, w, d, h):
    """China's unmanned sentry post (P3-26e1): a small concrete footing, a
    post with a team-colored band, and on top a turning sensor head with a
    camera ball and a gun. A small solar panel feeds it."""
    base = chamfer_box("base", (w, d, 0.25), (0, 0, 0.125), m["metal"], 0.08)
    _frustum("footing", w * 0.5, d * 0.5, w * 0.36, d * 0.36, 0.25, 0.65, m["body"], base)
    post_h = h * 0.6
    cylinder("post", 0.22, post_h, (0, 0, 0.65 + post_h / 2), m["accent"], segments=10, parent=base)
    cylinder("post_team_band", 0.24, 0.25, (0, 0, 0.65 + post_h * 0.6), m["team"], segments=10, parent=base)
    head_z = 0.65 + post_h
    turret = cylinder("turret", 0.4, 0.15, (0, 0, head_z + 0.07), m["metal"], segments=12, parent=base)
    housing = chamfer_box("sensor_housing", (0.7, 0.9, 0.5), (0, 0.05, head_z + 0.4), m["body"], 0.06, turret)
    sphere("camera_ball", 0.17, (0.22, -0.42, head_z + 0.5), m["glass"], parent=housing)
    gun_l = 1.2
    barrel = cylinder("barrel", 0.06, gun_l, (-0.12, -0.4 - gun_l / 2, head_z + 0.35), m["dark"], axis="Y", segments=8, parent=turret)
    empty("muzzle_0", (-0.12, -0.4 - gun_l, head_z + 0.35), parent=barrel)
    box("ammo_box", (0.3, 0.35, 0.3), (-0.45, 0.15, head_z + 0.3), m["accent"], turret)
    set_origin(turret, (0, 0, head_z))
    set_origin(barrel, (-0.12, -0.4, head_z + 0.35))
    # A solar panel on its own short pole, tilted at the sky.
    cylinder("solar_pole", 0.06, 1.2, (w * 0.32, d * 0.3, 0.25 + 0.6), m["metal"], segments=6, parent=base)
    panel_at = (w * 0.32, d * 0.3, 1.5)
    panel = box("solar_panel", (1.2, 0.8, 0.05), panel_at, m["glass"], base)
    set_origin(panel, panel_at)
    panel.rotation_euler = (0.5, 0, 0)


STYLES = {"bunker": bunker, "trench": trench, "sam": sam, "teeth": teeth, "mothership": mothership, "sentry": sentry}
