"""Role mounts for wheeled vehicles (models pass 3c, P4-20c).

The silhouette audit (tools/silhouette_sheet.py) showed every truck reading
as the same box from the game camera: rockets, air defense, howitzers and
supply trucks all kept their load inside the hull's outline. Each mount here
breaks the outline its own way, so a role reads at a glance:

- sam: missile racks on arms out past both sides, a radar panel on a mast
- tube: one long missile canister on an erector, raised steeply
- howitzer: a turret at the back, a barrel past the cab, spades behind
- vls: a pack of canisters standing upright at the back
- cuas: long twin guns raised at the sky and a radar dome
- apc: an armored troop box with a small remote gun on top
- laser: the beam director on a mast
- ew: a shelter with a tall mast and a crossbar antenna array

Animated parts keep the names the game looks for: "turret" turns about its
vertical axis and "barrel" tilts (its rest angle is kept), muzzle_N empties
are where shots start. Models face -Y; +Y is the back.
"""

from sf_common import box, cylinder, empty, set_origin, sphere


def _team_panels(m, parent, w, l, h, y, z):
    for side, sx in (("l", -1), ("r", 1)):
        box(f"team_panel_{side}", (0.05, l * 0.6, h * 0.55), (sx * (w / 2 + 0.03), y, z), m["team"], parent)


def sam(spec, m, body, d):
    """Short-range air defense: racks out past the sides and a radar mast."""
    length, width, height, top = d["length"], d["width"], d["height"], d["top"]
    y = length * 0.22
    turret = cylinder("turret", width * 0.32, 0.3, (0, y, top + 0.15), m["metal"], parent=body)
    arm_z = top + 0.95
    barrel = box("barrel", (width * 1.6, 0.3, 0.3), (0, y, arm_z), m["metal"], turret)
    box("rack_post", (0.35, 0.35, 0.8), (0, y, top + 0.55), m["accent"], turret)
    rack_l = length * 0.32
    for i, sx in enumerate((-1, 1)):
        x = sx * width * 0.74
        box(f"rack_{i}", (width * 0.3, rack_l, height * 0.3), (x, y, arm_z), m["accent"], barrel)
        for j, (ox, oz) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
            cylinder(f"rack_{i}_cell_{j}", 0.1, 0.06, (x + ox * width * 0.07, y - rack_l / 2 - 0.02, arm_z + oz * height * 0.07),
                     m["dark"], axis="Y", segments=8, parent=barrel)
        empty(f"muzzle_{i}", (x, y - rack_l / 2, arm_z), parent=barrel)
    mast_h = 1.7
    cylinder("radar_mast", 0.09, mast_h, (0, y + 0.55, top + 0.3 + mast_h / 2), m["metal"], parent=turret)
    panel_at = (0, y + 0.6, top + 0.3 + mast_h + 0.35)
    panel = box("radar_panel", (width * 0.75, 0.14, 0.85), panel_at, m["accent"], turret)
    set_origin(panel, panel_at)   # tilt about its own middle, not the model's
    panel.rotation_euler = (0.3, 0, 0)
    set_origin(turret, (0, y, top))
    set_origin(barrel, (0, y, arm_z))
    barrel.rotation_euler = (-0.3, 0, 0)


def tube(spec, m, body, d):
    """A long-range missile in one big canister, raised on an erector."""
    length, width, top = d["length"], d["width"], d["top"]
    pivot_y = length * 0.44
    turret = box("turret", (width * 0.7, 0.9, 0.45), (0, pivot_y - 0.3, top + 0.22), m["accent"], body)
    radius = width * 0.25
    tube_l = length * 0.9
    tube_z = top + 0.45 + radius
    tube_y = pivot_y - tube_l / 2 + 0.5
    barrel = cylinder("barrel", radius, tube_l, (0, tube_y, tube_z), m["accent"], axis="Y", segments=14, parent=turret)
    for i, f in enumerate((0.25, 0.55, 0.85)):
        cylinder(f"tube_band_{i}", radius * 1.08, 0.18, (0, tube_y - tube_l / 2 + tube_l * f, tube_z), m["metal"], axis="Y", segments=10, parent=barrel)
    cylinder("tube_cap", radius * 0.9, 0.06, (0, tube_y - tube_l / 2 - 0.03, tube_z), m["dark"], axis="Y", segments=10, parent=barrel)
    box("tube_team_stripe", (radius * 2.1, tube_l * 0.12, 0.08), (0, tube_y - tube_l * 0.2, tube_z + radius * 0.9), m["team"], barrel)
    empty("muzzle_0", (0, tube_y - tube_l / 2, tube_z), parent=barrel)
    for i, sx in enumerate((-1, 1)):
        box(f"erector_ram_{i}", (0.16, length * 0.3, 0.16), (sx * width * 0.3, pivot_y - length * 0.2, top + 0.4), m["metal"], body)
    set_origin(turret, (0, pivot_y - 0.3, top))
    set_origin(barrel, (0, pivot_y, tube_z))
    barrel.rotation_euler = (-0.55, 0, 0)


def howitzer(spec, m, body, d):
    """Self-propelled gun: turret at the back, barrel past the cab, spades."""
    length, width, height, top, wheel_r = d["length"], d["width"], d["height"], d["top"], d["wheel_r"]
    t_w, t_l, t_h = width * 0.82, length * 0.3, height * 0.42
    t_y = length * 0.28
    turret = box("turret", (t_w, t_l, t_h), (0, t_y, top + t_h / 2), m["accent"], body)
    _team_panels(m, turret, t_w, t_l, t_h, t_y, top + t_h / 2)
    box("turret_bustle", (t_w * 0.8, t_l * 0.3, t_h * 0.7), (0, t_y + t_l * 0.6, top + t_h * 0.45), m["accent"], turret)
    bl = spec.get("barrel_length", length * 0.88)
    br = spec.get("barrel_radius", 0.13)
    bz = top + t_h * 0.6
    by = t_y - t_l / 2 - bl / 2
    barrel = cylinder("barrel", br, bl, (0, by, bz), m["metal"], axis="Y", parent=turret)
    box("muzzle_brake", (br * 3.2, br * 4.0, br * 2.6), (0, by - bl / 2 + br * 1.5, bz), m["dark"], barrel)
    cylinder("fume_extractor", br * 1.5, bl * 0.12, (0, by - bl * 0.1, bz), m["metal"], axis="Y", parent=barrel)
    empty("muzzle_0", (0, by - bl / 2 - br * 2.0, bz), parent=barrel)
    for i, sx in enumerate((-1, 1)):
        x = sx * width * 0.3
        arm_at = (x, length / 2 + 0.5, wheel_r * 1.1)
        arm = box(f"spade_arm_{i}", (0.2, 1.3, 0.2), arm_at, m["metal"], body)
        set_origin(arm, arm_at)
        arm.rotation_euler = (-0.35, 0, 0)
        box(f"spade_{i}", (width * 0.34, 0.12, 0.75), (x, length / 2 + 1.1, 0.4), m["dark"], body)
    set_origin(turret, (0, t_y, top))
    set_origin(barrel, (0, t_y - t_l / 2, bz))
    barrel.rotation_euler = (-0.22, 0, 0)


def vls(spec, m, body, d):
    """Long-range air defense: canisters standing upright at the back."""
    length, width, top = d["length"], d["width"], d["top"]
    pivot_y, pivot_z = length * 0.47, top + 0.5
    turret = box("turret", (width * 0.9, 0.7, 0.5), (0, pivot_y, top + 0.25), m["metal"], body)
    can_l = length * 0.55
    r = width * 0.17
    barrel = box("barrel", (width * 0.85, can_l * 0.9, 0.12), (0, pivot_y - can_l / 2, pivot_z + 0.06), m["metal"], turret)
    for i, (sx, sz) in enumerate(((-1, 0), (1, 0), (-1, 1), (1, 1))):
        x = sx * width * 0.22
        z = pivot_z + 0.12 + r + sz * (r * 2.1)
        cylinder(f"canister_{i}", r, can_l, (x, pivot_y - can_l / 2, z), m["accent"], axis="Y", segments=10, parent=barrel)
        cylinder(f"canister_cap_{i}", r * 0.85, 0.05, (x, pivot_y - can_l - 0.03, z), m["dark"], axis="Y", segments=12, parent=barrel)
        empty(f"muzzle_{i}", (x, pivot_y - can_l, z), parent=barrel)
    box("vls_team_band", (width * 0.95, 0.3, r * 4.4), (0, pivot_y - can_l * 0.6, pivot_z + 0.12 + r * 2.05), m["team"], barrel)
    set_origin(turret, (0, pivot_y, top))
    set_origin(barrel, (0, pivot_y, pivot_z))
    barrel.rotation_euler = (-1.2, 0, 0)


def cuas(spec, m, body, d):
    """Gun-drone interceptor: long twin guns raised at the sky, a radar dome."""
    length, width, height, top = d["length"], d["width"], d["height"], d["top"]
    t_w, t_l, t_h = width * 0.62, length * 0.24, height * 0.34
    t_y = length * 0.24
    turret = box("turret", (t_w, t_l, t_h), (0, t_y, top + t_h / 2), m["accent"], body)
    _team_panels(m, turret, t_w, t_l, t_h, t_y, top + t_h / 2)
    bl = spec.get("barrel_length", length * 0.5)
    bz = top + t_h * 0.65
    by = t_y - t_l / 2 - bl / 2
    barrel = box("barrel", (t_w * 0.7, 0.35, 0.3), (0, t_y - t_l / 2 - 0.1, bz), m["metal"], turret)
    for i, sx in enumerate((-1, 1)):
        cylinder(f"gun_{i}", 0.13, bl, (sx * t_w * 0.28, by, bz), m["metal"], axis="Y", parent=barrel)
        cylinder(f"gun_jacket_{i}", 0.2, bl * 0.35, (sx * t_w * 0.28, by + bl * 0.3, bz), m["accent"], axis="Y", parent=barrel)
        empty(f"muzzle_{i}", (sx * t_w * 0.28, by - bl / 2, bz), parent=barrel)
    sphere("radar_dome", width * 0.28, (0, t_y + t_l * 0.2, top + t_h + width * 0.12), m["metal"], scale=(1, 1, 0.7), parent=turret)
    set_origin(turret, (0, t_y, top))
    set_origin(barrel, (0, t_y - t_l / 2, bz))
    barrel.rotation_euler = (-0.75, 0, 0)


def apc(spec, m, body, d):
    """Armored troop carrier: a sloped armored box with a small remote gun."""
    length, width, height, top = d["length"], d["width"], d["height"], d["top"]
    box_h = height * 0.4
    hull = box("troop_box", (width * 0.96, length * 0.64, box_h), (0, length * 0.16, top + box_h / 2), m["accent"], body)
    glacis_at = (0, -length * 0.15, top + box_h * 0.35)
    glacis = box("troop_glacis", (width * 0.96, 0.9, box_h * 0.9), glacis_at, m["accent"], hull)
    set_origin(glacis, glacis_at)
    glacis.rotation_euler = (0.7, 0, 0)
    for i, sx in enumerate((-1, 1)):
        box(f"side_skirt_{i}", (0.12, length * 0.6, box_h * 0.8), (sx * width * 0.5, length * 0.16, top + box_h * 0.3), m["body"], hull)
    roof = top + box_h
    mount_y = length * 0.02
    turret = cylinder("turret", 0.4, 0.3, (0, mount_y, roof + 0.15), m["metal"], parent=body)
    gun_l = length * 0.18
    barrel = box("barrel", (0.12, gun_l, 0.12), (0, mount_y - gun_l / 2, roof + 0.45), m["dark"], turret)
    box("rws_sight", (0.3, 0.3, 0.3), (0.3, mount_y, roof + 0.45), m["glass"], turret)
    empty("muzzle_0", (0, mount_y - gun_l, roof + 0.45), parent=barrel)
    box("roof_team_hatch", (width * 0.5, length * 0.14, 0.06), (0, length * 0.3, roof + 0.03), m["team"], hull)
    set_origin(turret, (0, mount_y, roof))
    set_origin(barrel, (0, mount_y, roof + 0.45))


def laser(spec, m, body, d):
    """Counter-drone laser: the beam director on a mast."""
    length, width, top = d["length"], d["width"], d["top"]
    y = length * 0.2
    mast_h = 1.5
    turret = cylinder("turret", width * 0.28, 0.35, (0, y, top + 0.17), m["metal"], parent=body)
    cylinder("laser_mast", 0.16, mast_h, (0, y, top + 0.35 + mast_h / 2), m["metal"], parent=turret)
    head_z = top + 0.35 + mast_h + width * 0.2
    head = box("barrel", (width * 0.5, width * 0.45, width * 0.4), (0, y, head_z), m["accent"], turret)
    cylinder("laser_lens", width * 0.16, 0.12, (0, y - width * 0.25, head_z), m["glass"], axis="Y", parent=head)
    box("laser_sensor", (width * 0.18, width * 0.25, width * 0.22), (width * 0.35, y, head_z + width * 0.08), m["dark"], head)
    box("laser_team_band", (width * 0.52, 0.12, width * 0.12), (0, y + width * 0.2, head_z + width * 0.1), m["team"], head)
    empty("muzzle_0", (0, y - width * 0.32, head_z), parent=head)
    set_origin(turret, (0, y, top))
    set_origin(head, (0, y, head_z))


def ew(spec, m, body, d):
    """Electronic warfare: a shelter, a dome and a tall mast with an array."""
    length, width, height, top = d["length"], d["width"], d["height"], d["top"]
    sh = height * 0.55
    shelter = box("ew_shelter", (width * 0.88, length * 0.5, sh), (0, length * 0.2, top + sh / 2 - height * 0.05), m["accent"], body)
    roof = top + sh - height * 0.05
    sphere("ew_dome", width * 0.24, (0, length * 0.36, roof), m["metal"], scale=(1, 1, 0.6), parent=shelter)
    mast_h = 3.4
    mast_y = length * 0.04
    cylinder("ew_mast", 0.1, mast_h, (0, mast_y, roof + mast_h / 2), m["metal"], parent=shelter)
    bar_z = roof + mast_h
    box("ew_array_bar", (width * 1.5, 0.14, 0.14), (0, mast_y, bar_z), m["metal"], shelter)
    for i, f in enumerate((-0.7, -0.35, 0.35, 0.7)):
        box(f"ew_element_{i}", (0.08, 0.08, 1.0), (f * width, mast_y, bar_z + 0.3), m["metal"], shelter)
    box("ew_team_band", (width * 0.9, length * 0.1, 0.06), (0, length * 0.2, roof + 0.03), m["team"], shelter)


BUILDERS = {
    "sam": sam,
    "tube": tube,
    "howitzer": howitzer,
    "vls": vls,
    "cuas": cuas,
    "apc": apc,
    "laser": laser,
    "ew": ew,
}
