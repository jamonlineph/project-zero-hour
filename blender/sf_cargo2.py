"""More role mounts for wheeled vehicles, and the amphibious hull parts
(China and the Philippines, P3-26e1). Our own designs from generic vehicle
anatomy, in the style of sf_cargo.py:

- jeepney: a long passenger body with open window bays, a roof that runs
  over the cab, a row of lamps on the bumper, bright side bands and a roof
  rack of supply boxes (the Philippines' supply jeepney);
- coastal: twin long, square missile canisters side by side on a turntable,
  raised a little (the coastal missile launcher), unlike the rocket pods,
  the single round tube and the upright box;
- radar: an equipment shelter and a tall mast carrying a wide, flat radar
  array (the coastal radar truck);
- amphibious_parts(): a boat bow under the front, a folded trim vane on the
  glacis and two water-jet nozzles at the back, for the vehicles that swim
  (P3-26d2), on tracks or wheels.

Animated parts keep the names the game looks for ("turret", "barrel",
muzzle_N). Models face -Y; +Y is the back.
"""

from sf_common import box, cylinder, empty, prism_x, set_origin


def jeepney(spec, m, body, d):
    """Supply jeepney: open passenger body, long roof, lamps, side bands."""
    length, width, height, top = d["length"], d["width"], d["height"], d["top"]
    y0 = -length / 2
    cab_l = length * 0.28
    bay_y0, bay_y1 = y0 + cab_l * 0.85, length * 0.48
    bay_l = bay_y1 - bay_y0
    bay_mid = (bay_y0 + bay_y1) / 2
    wall_h = height * 0.34
    # The passenger body: low walls with open window bays between posts.
    for side, sx in (("l", -1), ("r", 1)):
        box(f"jeep_wall_{side}", (0.08, bay_l, wall_h * 0.45), (sx * width * 0.46, bay_mid, top + wall_h * 0.22), m["accent"], body)
        box(f"jeep_band_{side}", (0.05, bay_l * 0.96, wall_h * 0.12), (sx * (width * 0.46 + 0.05), bay_mid, top + wall_h * 0.3), m["team"], body)
        for i in range(5):
            y = bay_y0 + bay_l * (i / 4)
            box(f"jeep_post_{side}{i}", (0.08, 0.1, wall_h), (sx * width * 0.46, y, top + wall_h / 2), m["metal"], body)
    box("jeep_bench", (width * 0.5, bay_l * 0.9, wall_h * 0.18), (0, bay_mid, top + wall_h * 0.12), m["dark"], body)
    # The roof runs from over the cab to the back, with a short visor in front.
    roof_z = top + wall_h
    roof_y0 = y0 + cab_l * 0.4
    roof = box("jeep_roof", (width * 1.02, bay_y1 - roof_y0, 0.1), (0, (roof_y0 + bay_y1) / 2, roof_z), m["body"], body)
    prism_x("jeep_visor", [(roof_y0, roof_z - 0.05), (roof_y0 - 0.45, roof_z + 0.12), (roof_y0 - 0.45, roof_z + 0.2), (roof_y0, roof_z + 0.05)],
            width * 0.96, m["accent"], parent=roof)
    for side, sx in (("l", -1), ("r", 1)):
        box(f"jeep_roof_band_{side}", (0.12, bay_y1 - roof_y0, 0.05), (sx * width * 0.47, (roof_y0 + bay_y1) / 2, roof_z + 0.07), m["team"], roof)
    # A roof rack of supply boxes, the load you see from the RTS camera.
    rack_z = roof_z + 0.08
    for i in range(3):
        box(f"crate_top_{i}", (width * 0.62, bay_l * 0.22, height * 0.2), (0, bay_y0 + bay_l * (0.2 + i * 0.29), rack_z + height * 0.1), m["metal"], roof)
    for side, sx in (("l", -1), ("r", 1)):
        box(f"jeep_rail_{side}", (0.05, bay_l, 0.18), (sx * width * 0.36, bay_mid, rack_z + 0.09), m["metal"], roof)
    # The front: a row of lamps on the bumper and two upright chrome fins on the hood.
    box("jeep_bumper", (width * 0.98, 0.14, 0.14), (0, y0 - 0.1, d["body_z"] + height * 0.06), m["metal"], body)
    for i in range(6):
        x = -width * 0.4 + i * width * 0.16
        box(f"jeep_lamp_{i}", (0.12, 0.06, 0.1), (x, y0 - 0.19, d["body_z"] + height * 0.16), m["glass"], body)
    for i, sx in enumerate((-1, 1)):
        prism_x(f"jeep_fin_{i}", [(y0 + 0.1, d["body_z"] + height * 0.3), (y0 + 0.25, d["body_z"] + height * 0.48),
                                  (y0 + 0.5, d["body_z"] + height * 0.32)], 0.05, m["metal"], x=sx * width * 0.2, parent=body)
    # The open back: a step and a grab rail.
    box("jeep_step", (width * 0.5, 0.35, 0.08), (0, length / 2 + 0.1, d["body_z"] + 0.05), m["metal"], body)
    box("jeep_grab_rail", (0.06, 0.06, wall_h * 0.9), (width * 0.3, bay_y1 + 0.05, top + wall_h * 0.45), m["metal"], body)


def coastal(spec, m, body, d):
    """Coastal missile launcher: two long square canisters, raised a little."""
    length, width, height, top = d["length"], d["width"], d["height"], d["top"]
    y = length * 0.18
    turret = cylinder("turret", width * 0.34, 0.3, (0, y, top + 0.15), m["metal"], parent=body)
    can_l = length * 0.62
    can_s = width * 0.42
    cz = top + 0.3 + can_s / 2 + 0.1
    barrel = box("barrel", (width * 0.9, can_l * 0.3, 0.2), (0, y, top + 0.35), m["accent"], turret)
    for i, sx in enumerate((-1, 1)):
        x = sx * width * 0.23
        can = box(f"canister_{i}", (can_s, can_l, can_s), (x, y, cz), m["body"], barrel)
        box(f"canister_cap_{i}", (can_s * 0.9, 0.08, can_s * 0.9), (x, y - can_l / 2 - 0.04, cz), m["dark"], can)
        box(f"canister_band_{i}", (can_s * 1.02, can_l * 0.12, can_s * 1.02), (x, y + can_l * 0.3, cz), m["team"], can)
        empty(f"muzzle_{i}", (x, y - can_l / 2 - 0.1, cz), parent=barrel)
    # Stabilizer legs at the corners, down to the ground.
    for i, (sx, sy) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
        box(f"outrigger_{i}", (0.18, 0.18, d["body_z"] + 0.2), (sx * width * 0.55, sy * length * 0.22 + length * 0.1, (d["body_z"] + 0.2) / 2), m["metal"], body)
    set_origin(turret, (0, y, top))
    set_origin(barrel, (0, y + can_l * 0.3, top + 0.35))
    barrel.rotation_euler = (-0.28, 0, 0)


def radar(spec, m, body, d):
    """Radar truck: a shelter and a tall mast with a wide flat array."""
    length, width, height, top = d["length"], d["width"], d["height"], d["top"]
    sh = height * 0.5
    shelter = box("radar_shelter", (width * 0.9, length * 0.32, sh), (0, length * 0.32, top + sh / 2 - height * 0.05), m["accent"], body)
    box("radar_team_band", (width * 0.92, length * 0.08, 0.06), (0, length * 0.32, top + sh - height * 0.05 + 0.03), m["team"], shelter)
    mast_h = 4.2
    mast_y = length * 0.04
    for i, sx in enumerate((-1, 1)):
        cylinder(f"radar_mast_leg_{i}", 0.08, mast_h, (sx * 0.22, mast_y, top + mast_h / 2), m["metal"], parent=body)
    array_at = (0, mast_y, top + mast_h + 0.6)
    array = box("radar_array", (width * 1.5, 0.22, 1.3), array_at, m["metal"], body)
    box("radar_array_face", (width * 1.4, 0.05, 1.15), (0, mast_y - 0.13, top + mast_h + 0.6), m["dark"], array)
    set_origin(array, array_at)
    array.rotation_euler = (0.2, 0, 0)
    box("radar_generator", (width * 0.6, length * 0.12, height * 0.3), (0, length * 0.12, top + height * 0.15), m["metal"], body)


def amphibious_parts(m, parent, front_y, back_y, width, low_z, high_z):
    """A boat bow below the front, a trim vane folded on it, water jets at the back."""
    bow_l = (high_z - low_z) * 0.9
    prism_x("bow", [(front_y + 0.1, high_z), (front_y - bow_l, high_z - 0.05), (front_y + 0.2, low_z)], width * 0.86, m["accent"], parent=parent)
    vane_at = (0, front_y - bow_l * 0.45, high_z + 0.05)
    vane = box("trim_vane", (width * 0.82, bow_l * 0.9, 0.06), vane_at, m["body"], parent)
    set_origin(vane, vane_at)
    vane.rotation_euler = (-0.2, 0, 0)
    for side, sx in (("l", -1), ("r", 1)):
        cylinder(f"water_jet_{side}", 0.2, 0.35, (sx * width * 0.25, back_y + 0.12, low_z + 0.35), m["dark"], axis="Y", segments=10, parent=parent)


BUILDERS = {
    "jeepney": jeepney,
    "coastal": coastal,
    "radar": radar,
}
