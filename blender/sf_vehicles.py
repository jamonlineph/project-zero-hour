"""Tracked vehicles for the art pass (2026-11-30): the classic military RTS
look described in docs/04-art-pipeline.md, built from generic armored
vehicle anatomy (our own design, no reference to any game's models).

Compared with the first grey-box generator: a hull with a sloped glacis and
rear deck, fenders over the tracks, road wheels with a drive sprocket and an
idler, side skirts, a turret with a sloped front, gun mantlet, commander's
cupola, smoke dischargers, rear stowage basket and antenna, and a barrel with
a fume extractor and muzzle ring. Team color on the turret sides and a roof
panel, the large top-facing surfaces you see from the RTS camera.

The options, part names and pivots are the same as before (turret, barrel,
muzzle_0, upg_*), so the game and its tests see no difference.
"""

import sf_markings  # noqa: E402  (marking plates, P4-20c)
from sf_common import box, chamfer_box, cylinder, empty, loft, set_origin


def tracked(spec, palette):
    """Tracked vehicle: tank, howitzer, fighting vehicle or engineer."""
    # Late import: sf_generators imports this module for its ARCHETYPES.
    from sf_generators import _aps_parts, _cage_parts, _extras, _materials, _turret_extras

    m = _materials(spec, palette)
    length, width, height = spec["length"], spec["width"], spec["height"]
    track_w = width * 0.22
    track_h = height * 0.4
    hull_top = height * 0.66   # a low hull under a big turret: the chunky RTS proportion
    fender_z = track_h * 0.95
    half = length / 2

    # Lower hull between the tracks, and the upper hull over them (fenders),
    # with a sloped glacis at the front (-Y) and a short slope at the rear.
    hull = box("hull", (width - 2 * track_w, length * 0.86, fender_z - track_h * 0.3),
               (0, 0, track_h * 0.3 + (fender_z - track_h * 0.3) / 2), m["accent"])
    # Upper hull: fenders over the tracks at the bottom, a narrower deck on
    # top, so the sides slope in and the front is one long glacis.
    w0, w1 = width * 0.5, width * 0.43
    loft("upper_hull",
         [(-w0, -half * 0.86), (-w0 * 0.62, -half * 0.98), (w0 * 0.62, -half * 0.98), (w0, -half * 0.86), (w0, half * 0.97), (-w0, half * 0.97)],
         fender_z,
         [(-w1, -half * 0.46), (-w1 * 0.7, -half * 0.52), (w1 * 0.7, -half * 0.52), (w1, -half * 0.46), (w1, half * 0.9), (-w1, half * 0.9)],
         hull_top, m["body"], parent=hull)
    _running_gear(m, hull, length, width, track_w, track_h, fender_z)
    _hull_details(m, hull, length, width, height, hull_top, fender_z)
    _extras(spec, m, hull, width, length, hull_top)
    if spec.get("amphibious"):   # it swims (P3-26d2): a boat bow, a trim vane, water jets
        import sf_cargo2
        sf_cargo2.amphibious_parts(m, hull, -half * 0.98, half * 0.97, width, track_h * 0.3, fender_z)

    if not spec.get("turret", True):
        # No turret to carry the team color: put it on the skirts.
        for side, sx in (("l", -1), ("r", 1)):
            box(f"team_panel_{side}", (0.06, length * 0.5, track_h * 0.32),
                (sx * (width / 2 + 0.07), 0, fender_z - track_h * 0.12), m["team"], hull)
        # Markings on the skirts, either side of the team panel (P4-20c).
        mk = sf_markings.materials()
        size = min(track_h * 0.55, 0.6)
        sf_markings.pair("number", width / 2 + 0.1, length * 0.33, fender_z - track_h * 0.12, *sf_markings.number_size(size * 0.6), mk["number"], hull)
        sf_markings.pair("insignia", width / 2 + 0.1, -length * 0.33, fender_z - track_h * 0.12, size, size, mk["insignia"], hull)
        return

    ts = spec.get("turret_scale", 1.0)
    t_w, t_l, t_h = width * 0.74 * ts, length * 0.46 * ts, height * 0.36 * ts
    t_y = length * spec.get("turret_offset", 0.06)
    front, back = t_y - t_l / 2, t_y + t_l / 2
    # Wedge-fronted turret: angled cheeks meet at a narrow nose where the gun
    # sits, and the walls lean in toward a smaller roof.
    hw, tw = t_w / 2, t_w / 2 * 0.84
    turret = loft("turret",
                  [(-hw, back), (hw, back), (hw, front + t_l * 0.38), (hw * 0.32, front), (-hw * 0.32, front), (-hw, front + t_l * 0.38)],
                  hull_top,
                  [(-tw, back - t_l * 0.03), (tw, back - t_l * 0.03), (tw, front + t_l * 0.44), (tw * 0.3, front + t_l * 0.12),
                   (-tw * 0.3, front + t_l * 0.12), (-tw, front + t_l * 0.44)],
                  hull_top + t_h, m["body"], parent=hull)
    _turret_details(m, turret, t_w, t_l, t_h, t_y, hull_top)
    # Markings on the turret sides (P4-20c), painted on the team panel
    # (_turret_details): the number forward, the insignia back. Anywhere
    # else on the side the panel, which stands out from the leaning wall,
    # would hide them.
    mk = sf_markings.materials()
    side_x, side_z = t_w / 2 + 0.055, hull_top + t_h * 0.55
    sf_markings.pair("number", side_x, t_y - t_l * 0.06, side_z, *sf_markings.number_size(min(t_h * 0.42, 0.45)), mk["number"], turret)
    ins = min(t_h * 0.48, t_l * 0.2, 0.9)
    sf_markings.pair("insignia", side_x, t_y + t_l * 0.24, side_z, ins, ins, mk["insignia"], turret)

    barrel_len = spec.get("barrel_length", length * 0.62)
    barrel_r = spec.get("barrel_radius", 0.1)
    gun_z = hull_top + t_h * 0.5
    barrel_y = front - barrel_len / 2
    if barrel_len > 0:
        chamfer_box("mantlet", (t_w * 0.34, t_l * 0.14, t_h * 0.62), (0, front - t_l * 0.04, gun_z), m["accent"], 0.05, turret)
        barrel = cylinder("barrel", barrel_r, barrel_len, (0, barrel_y, gun_z), m["metal"], axis="Y", parent=turret)
        cylinder("fume_extractor", barrel_r * 1.55, barrel_len * 0.13, (0, front - barrel_len * 0.42, gun_z), m["metal"], axis="Y", parent=barrel)
        cylinder("muzzle_ring", barrel_r * 1.25, barrel_len * 0.05, (0, front - barrel_len * 0.975, gun_z), m["dark"], axis="Y", parent=barrel)
        empty("muzzle_0", (0, front - barrel_len, gun_z), parent=barrel)
    _turret_extras(spec, m, turret, t_w, t_l, t_h, t_y, hull_top)
    if spec.get("aps"):
        _aps_parts(m, turret, "", t_w, t_l, t_h, t_y, hull_top)
    if spec.get("cage"):
        _cage_parts(m, turret, "", t_w, t_l, t_h, t_y, hull_top)
    # Upgrade attachments (P2-05): hidden in the game until the upgrade is owned.
    for part in spec.get("upgrade_parts", []):
        holder = empty("upg_" + part, (0, t_y, hull_top + t_h), parent=turret)
        if part == "aps":
            _aps_parts(m, holder, "upg_", t_w, t_l, t_h, t_y, hull_top)
        elif part == "cage":
            _cage_parts(m, holder, "upg_", t_w, t_l, t_h, t_y, hull_top)
    # Pivots last, once every part hangs off the turret and barrel.
    set_origin(turret, (0, t_y, hull_top))
    if barrel_len > 0:
        set_origin(barrel, (0, front, gun_z))
        barrel.rotation_euler = (-spec.get("barrel_pitch", 0.0), 0, 0)   # a mortar's tube stands steep (P4-20c)


def _running_gear(m, hull, length, width, track_w, track_h, fender_z):
    """Tracks, road wheels, sprocket, idler and side skirts on both sides."""
    wheel_r = track_h * 0.34
    count = max(5, min(7, int(length / 1.15)))
    span = length * 0.72
    for side, sx in (("l", -1), ("r", 1)):
        x = sx * (width - track_w) / 2
        box(f"track_{side}", (track_w, length * 0.94, track_h * 0.82), (x, 0, track_h * 0.43), m["dark"], hull)
        for i in range(count):
            y = -span / 2 + i * span / (count - 1)
            cylinder(f"road_wheel_{side}{i}", wheel_r, track_w * 1.04, (x, y, wheel_r + track_h * 0.08), m["metal"], axis="X", segments=10, parent=hull)
        cylinder(f"sprocket_{side}", wheel_r * 0.9, track_w * 1.06, (x, -length * 0.44, track_h * 0.58), m["metal"], axis="X", segments=10, parent=hull)
        cylinder(f"idler_{side}", wheel_r * 0.85, track_w * 1.06, (x, length * 0.44, track_h * 0.55), m["metal"], axis="X", segments=10, parent=hull)
        # Skirt plates hang from the fender over the upper half of the wheels.
        box(f"skirt_{side}", (0.07, length * 0.8, track_h * 0.42), (sx * (width / 2 + 0.03), -length * 0.04, fender_z - track_h * 0.2), m["accent"], hull)


def _hull_details(m, hull, length, width, height, hull_top, fender_z):
    """Engine deck grille, exhausts, fender stowage, headlights, tow hooks."""
    half = length / 2
    box("engine_grille", (width * 0.46, length * 0.2, 0.05), (0, half * 0.6, hull_top + 0.02), m["dark"], hull)
    for i, sx in enumerate((-1, 1)):
        box(f"exhaust_{i}", (width * 0.16, 0.1, height * 0.1), (sx * width * 0.26, half * 0.98, hull_top - height * 0.1), m["dark"], hull)
        chamfer_box(f"stowage_{i}", (width * 0.16, length * 0.22, height * 0.12),
                    (sx * width * 0.4, half * 0.45, hull_top + height * 0.05), m["accent"], 0.04, hull)
        box(f"headlight_{i}", (0.18, 0.06, 0.1), (sx * width * 0.36, -half * 0.97 - 0.02, fender_z + height * 0.05), m["glass"], hull)
        box(f"tow_hook_{i}", (0.12, 0.12, 0.12), (sx * width * 0.2, -half * 0.97 - 0.04, fender_z - height * 0.04), m["metal"], hull)


def _turret_details(m, turret, t_w, t_l, t_h, t_y, hull_top):
    """Team color, cupola and hatch, smoke dischargers, basket, antenna."""
    top = hull_top + t_h
    for side, sx in (("l", -1), ("r", 1)):
        box(f"team_panel_{side}", (0.05, t_l * 0.55, t_h * 0.5), (sx * (t_w / 2 + 0.03), t_y + t_l * 0.08, hull_top + t_h * 0.55), m["team"], turret)
        for k in range(3):   # smoke dischargers, a short row at each front corner
            cylinder(f"smoke_{side}{k}", 0.07, 0.22, (sx * (t_w * 0.5 + 0.06), t_y - t_l * 0.28 + k * 0.17, top - t_h * 0.2),
                     m["metal"], axis="Y", segments=6, parent=turret)
    box("team_roof", (t_w * 0.5, t_l * 0.3, 0.03), (-t_w * 0.08, t_y + t_l * 0.26, top + 0.015), m["team"], turret)
    cylinder("cupola", t_w * 0.13, t_h * 0.28, (t_w * 0.22, t_y + t_l * 0.08, top + t_h * 0.14), m["accent"], segments=10, parent=turret)
    cylinder("cupola_hatch", t_w * 0.1, 0.05, (t_w * 0.22, t_y + t_l * 0.08, top + t_h * 0.3), m["dark"], segments=10, parent=turret)
    box("loader_hatch", (t_w * 0.2, t_l * 0.16, 0.04), (-t_w * 0.22, t_y - t_l * 0.02, top + 0.02), m["dark"], turret)
    # Rear stowage basket: an open frame behind the turret.
    by = t_y + t_l / 2 + t_l * 0.09
    for i, sx in enumerate((-1, 1)):
        box(f"basket_side_{i}", (0.05, t_l * 0.18, t_h * 0.4), (sx * t_w * 0.42, by, hull_top + t_h * 0.45), m["metal"], turret)
    box("basket_back", (t_w * 0.86, 0.05, t_h * 0.4), (0, by + t_l * 0.09, hull_top + t_h * 0.45), m["metal"], turret)
    box("basket_load", (t_w * 0.7, t_l * 0.14, t_h * 0.25), (0, by, hull_top + t_h * 0.4), m["accent"], turret)
    cylinder("antenna", 0.025, t_h * 3.2, (-t_w * 0.4, t_y + t_l * 0.45, top + t_h * 1.6), m["metal"], segments=4, parent=turret)
