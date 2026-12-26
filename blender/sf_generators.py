"""Procedural placeholder generators: one function per archetype.

These build clean, readable grey-box models from simple shapes so the game
has something to show before final art exists. Final art replaces them
(docs/04-art-pipeline.md). Every generator gets (spec, palette) and builds
objects in the current scene. Models face -Y (the front), with z = 0 as ground.

Parts the game animates are named "turret" (turns about its vertical axis)
and "barrel" (tilts up and down), with origins set at their pivots. A
negative X rotation raises the front (-Y) of a part.
"""

import sf_rig  # noqa: E402
import sf_aircraft  # noqa: E402  (helicopters and jets, art pass 2026-11-30)
import sf_structures  # noqa: E402  (special building styles, art pass 2026-11-30)
import sf_buildings  # noqa: E402  (faction architecture, models pass 3, P4-20)
import sf_roles  # noqa: E402  (a shape per building role, models pass 3b, P4-20b)
import sf_vehicles  # noqa: E402  (tracked vehicles, art pass 2026-11-30)
import sf_markings  # noqa: E402  (marking plates, P4-20c)
import sf_cargo  # noqa: E402  (role mounts on wheeled vehicles, models pass 3c, P4-20c)
import sf_cargo2  # noqa: E402  (China's and the Philippines' mounts, amphibious hulls, P3-26e1)
import sf_robots  # noqa: E402  (China's robot squad, P3-26e1)
from sf_common import TEAM_MATERIAL, box, chamfer_box, cylinder, empty, get_material, loft, prism_x, set_origin, sphere

sf_cargo.BUILDERS.update(sf_cargo2.BUILDERS)


def _materials(spec, palette):
    faction = palette["factions"][spec["faction"]]
    return {
        "body": get_material(f"{spec['faction']}_body", faction["body"], roughness=0.8),
        "accent": get_material(f"{spec['faction']}_accent", [c * 0.8 for c in faction["body"]], roughness=0.8),
        "dark": get_material("dark", (0.07, 0.07, 0.07), roughness=0.9),
        "metal": get_material("metal", (0.25, 0.26, 0.27), roughness=0.5, metallic=0.6),
        "team": get_material(TEAM_MATERIAL, palette["team_color_preview"], roughness=0.6),
        "glass": get_material("glass", (0.12, 0.18, 0.22), roughness=0.2),
        "skin": get_material("skin", (0.74, 0.56, 0.44), roughness=0.85),
    }


def _aps_parts(m, parent, prefix, t_w, t_l, t_h, t_y, hull_top):
    """Active protection launchers on the turret corners."""
    for i, (sx, sy) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
        box(f"{prefix}aps_{i}", (0.25, 0.25, 0.18), (sx * t_w * 0.45, t_y + sy * t_l * 0.4, hull_top + t_h + 0.09), m["metal"], parent)


def _cage_parts(m, parent, prefix, t_w, t_l, t_h, t_y, hull_top):
    """Anti-drone cage: a frame of thin bars above the turret."""
    cage_z = hull_top + t_h + 0.55
    for i, sx in enumerate((-1, 1)):
        box(f"{prefix}cage_rail_{i}", (0.05, t_l * 1.3, 0.05), (sx * t_w * 0.6, t_y, cage_z), m["metal"], parent)
    for i, sy in enumerate((-1, 0, 1)):
        box(f"{prefix}cage_bar_{i}", (t_w * 1.2, 0.05, 0.05), (0, t_y + sy * t_l * 0.6, cage_z), m["metal"], parent)
    for i, (sx, sy) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
        box(f"{prefix}cage_post_{i}", (0.05, 0.05, 0.55), (sx * t_w * 0.6, t_y + sy * t_l * 0.6, cage_z - 0.27), m["metal"], parent)


def wheeled(spec, palette):
    """Wheeled vehicle: trucks, light vehicles, launchers."""
    m = _materials(spec, palette)
    length, width, height = spec["length"], spec["width"], spec["height"]
    axles = spec.get("axles", 2)
    wheel_r = height * 0.22
    body_z = wheel_r * 1.2
    body = chamfer_box("body", (width * 0.92, length * 0.68, height * 0.45), (0, length * 0.14, body_z + height * 0.22), m["body"], 0.08)
    # Cab (art pass): a sloped windshield over a short hood, at the front (-Y).
    cab_l = length * 0.28
    y0, z0 = -length / 2, body_z - height * 0.02
    shield_lo = (y0 + cab_l * 0.22, body_z + height * 0.34)
    shield_hi = (y0 + cab_l * 0.5, body_z + height * 0.62)
    cab = prism_x("cab", [(y0, z0), (y0, body_z + height * 0.3), shield_lo, shield_hi,
                          (y0 + cab_l, body_z + height * 0.62), (y0 + cab_l, z0)], width * 0.92, m["body"], parent=body)
    dy, dz = shield_hi[0] - shield_lo[0], shield_hi[1] - shield_lo[1]
    k = 0.05 / (dy * dy + dz * dz) ** 0.5   # 5 cm out from the sloped face
    prism_x("windshield", [shield_lo, shield_hi, (shield_hi[0] - dz * k, shield_hi[1] + dy * k),
                           (shield_lo[0] - dz * k, shield_lo[1] + dy * k)], width * 0.8, m["glass"], parent=cab)
    box("grille", (width * 0.5, 0.05, height * 0.14), (0, y0 - 0.02, body_z + height * 0.14), m["dark"], cab)
    for side, sx in (("l", -1), ("r", 1)):
        box(f"team_door_{side}", (0.04, cab_l * 0.45, height * 0.25), (sx * (width * 0.46 + 0.02), y0 + cab_l * 0.68, body_z + height * 0.3), m["team"], cab)
        box(f"headlight_{side}", (width * 0.14, 0.05, height * 0.07), (sx * width * 0.34, y0 - 0.02, body_z + height * 0.2), m["glass"], cab)
        box(f"mirror_{side}", (0.1, 0.05, 0.22), (sx * (width * 0.5 + 0.08), y0 + cab_l * 0.4, body_z + height * 0.5), m["dark"], cab)
    # Markings (P4-20c): the insignia on the cab roof and doors, the number at the back.
    mk = sf_markings.materials()
    roof = min(width * 0.45, cab_l * 0.4)
    sf_markings.top("insignia_roof", 0, y0 + cab_l * 0.75, body_z + height * 0.62, roof, roof, mk["insignia"], cab)
    door = min(cab_l * 0.4, height * 0.22)
    sf_markings.pair("insignia", width * 0.46 + 0.04, y0 + cab_l * 0.68, body_z + height * 0.3, door, door, mk["insignia"], cab)
    sf_markings.pair("number", width * 0.46, length * 0.36, body_z + height * 0.34, *sf_markings.number_size(min(height * 0.15, 0.4)), mk["number"], body)
    for a in range(axles):
        y = -length * 0.32 + a * (length * 0.68 / max(axles - 1, 1))
        for side, sx in (("l", -1), ("r", 1)):
            tire = cylinder(f"wheel_{side}{a}", wheel_r, width * 0.16, (sx * width * 0.42, y, wheel_r), m["dark"], axis="X", parent=body)
            cylinder(f"hub_{side}{a}", wheel_r * 0.5, width * 0.17, (sx * width * 0.42, y, wheel_r), m["metal"], axis="X", segments=8, parent=tire)
            box(f"fender_{side}{a}", (width * 0.2, wheel_r * 2.3, 0.07), (sx * width * 0.42, y, wheel_r * 2.08), m["accent"], body)
    _extras(spec, m, body, width, length, body_z + height * 0.45)
    cargo = spec.get("cargo")
    if cargo == "armored":
        box("armor_box", (width * 0.9, length * 0.6, height * 0.5), (0, length * 0.16, body_z + height * 0.65), m["accent"], body)
    elif cargo == "crates":
        for i in range(3):
            box(f"crate_{i}", (width * 0.7, length * 0.18, height * 0.3), (0, length * (0.0 + i * 0.2), body_z + height * 0.6), m["metal"], body)
        # A second layer stands above the cab: every supply truck has the same stepped load (P4-20c).
        for i in range(2):
            box(f"crate_top_{i}", (width * 0.6, length * 0.16, height * 0.28), (0, length * (0.1 + i * 0.2), body_z + height * 0.89), m["accent"], body)
        box("cargo_team_tarp", (width * 0.62, length * 0.14, 0.05), (0, length * 0.1, body_z + height * 1.04), m["team"], body)
    elif cargo == "launcher":
        # A short, wide box of launch cells standing almost upright at the back (P4-20c):
        # unlike a rocket truck's pack, which leans over the cab.
        launcher = box("launcher", (width * 1.2, length * 0.36, height * 0.45), (0, length * 0.24, body_z + height * 0.8), m["metal"], body)
        box("launcher_face", (width * 1.1, 0.06, height * 0.36), (0, length * 0.24 - length * 0.18 - 0.03, body_z + height * 0.8), m["dark"], launcher)
        set_origin(launcher, (0, length * 0.42, body_z + height * 0.6))
        launcher.rotation_euler = (-1.15, 0, 0)
    elif cargo == "pods":
        # Two rocket pods on a turntable, raised toward the front.
        table = cylinder("turret", width * 0.3, 0.2, (0, length * 0.2, body_z + height * 0.55), m["metal"], parent=body)
        pods = box("barrel", (width * 0.06, length * 0.4, 0.1), (0, length * 0.2, body_z + height * 0.68), m["metal"], table)
        for i, sx in enumerate((-1, 1)):
            box(f"pod_{i}", (width * 0.42, length * 0.5, height * 0.34), (sx * width * 0.22, length * 0.2, body_z + height * 0.8), m["accent"], pods)
            empty(f"muzzle_{i}", (sx * width * 0.2, length * 0.0, body_z + height * 0.8), parent=pods)
        set_origin(table, (0, length * 0.2, body_z + height * 0.55))
        set_origin(pods, (0, length * 0.38, body_z + height * 0.68))
        pods.rotation_euler = (-0.65, 0, 0)   # raised high, so the rocket trucks read from above (P4-20c)
    elif cargo == "gun":
        # A turret with an autocannon (8x8 fighting vehicles, P3-02a).
        top = body_z + height * 0.45
        t_w, t_l, t_h = width * 0.55, length * 0.26, height * 0.28
        t_y = length * 0.08
        turret = box("turret", (t_w, t_l, t_h), (0, t_y, top + t_h / 2), m["accent"], body)
        for side, sx in (("l", -1), ("r", 1)):
            box(f"team_panel_{side}", (0.05, t_l * 0.6, t_h * 0.55), (sx * (t_w / 2 + 0.03), t_y, top + t_h / 2), m["team"], turret)
        barrel_len = spec.get("barrel_length", length * 0.32)
        barrel_y = t_y - t_l / 2 - barrel_len / 2
        barrel = cylinder("barrel", spec.get("barrel_radius", 0.06), barrel_len, (0, barrel_y, top + t_h * 0.55), m["metal"], axis="Y", parent=turret)
        empty("muzzle_0", (0, barrel_y - barrel_len / 2, top + t_h * 0.55), parent=barrel)
        set_origin(turret, (0, t_y, top))
        set_origin(barrel, (0, barrel_y + barrel_len / 2, top + t_h * 0.55))
    elif cargo == "hmg":
        # Open desert buggy: a roll cage and a heavy machine gun on a ring mount (P3-02a).
        top = body_z + height * 0.45
        for i, (sx, sy) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
            cylinder(f"roll_bar_{i}", 0.05, height * 0.5, (sx * width * 0.38, length * 0.18 * sy, top + height * 0.25), m["metal"], parent=body)
        box("roll_roof", (width * 0.8, length * 0.4, 0.06), (0, 0, top + height * 0.5), m["metal"], body)
        mount = cylinder("turret", width * 0.18, 0.15, (0, length * 0.05, top + height * 0.52), m["metal"], parent=body)
        gun_l = length * 0.3
        gun = box("barrel", (0.12, gun_l, 0.12), (0, length * 0.05 - gun_l / 2, top + height * 0.62), m["dark"], mount)
        empty("muzzle_0", (0, length * 0.05 - gun_l, top + height * 0.62), parent=gun)
        set_origin(mount, (0, length * 0.05, top + height * 0.52))
        set_origin(gun, (0, length * 0.05, top + height * 0.62))
    elif cargo in sf_cargo.BUILDERS:
        dims = {"length": length, "width": width, "height": height, "body_z": body_z, "wheel_r": wheel_r, "top": body_z + height * 0.45}
        sf_cargo.BUILDERS[cargo](spec, m, body, dims)
    if spec.get("amphibious"):   # it swims (P3-26d2)
        sf_cargo2.amphibious_parts(m, body, y0, length / 2, width, wheel_r * 0.7, body_z + height * 0.15)


def infantry(spec, palette):
    """A small squad of soldiers, scaled up for readability, on the shared
    infantry rig with its animations (sf_rig, P2-16). Art pass (2026-11-30):
    tapered trousers and boots, a tapered torso with a team-colored plate
    carrier, pouches and a backpack, a helmet with a brim and goggles,
    sleeves and gloves, and a rifle with a stock, magazine and barrel."""
    m = _materials(spec, palette)
    figures = spec.get("figures", 4)
    s = spec.get("scale", 1.3)
    spacing = 0.9 * s
    cols = 2
    origins = []
    for i in range(figures):
        ox = ((i % cols) - (cols - 1) / 2) * spacing
        oy = ((i // cols) - ((figures - 1) // cols) / 2) * spacing
        origins.append((ox, oy))
    arm = sf_rig.build_rig(origins, s)
    weapon = spec.get("weapon", "rifle")
    for i, (ox, oy) in enumerate(origins):
        def part(obj, bone):
            sf_rig.attach(obj, arm, sf_rig.bone_name(i, bone))
        _soldier(i, ox, oy, s, m, part, spec.get("hero", False))
        if weapon == "launcher" and i % 2 == 0:
            tube = cylinder(f"launcher_{i}", 0.09 * s, 1.1 * s, (ox + 0.2 * s, oy - 0.1 * s, 1.5 * s), m["accent"], axis="Y", segments=10)
            part(tube, "arm_r")
            part(cylinder(f"launcher_cap_{i}", 0.11 * s, 0.12 * s, (ox + 0.2 * s, oy - 0.62 * s, 1.5 * s), m["dark"], axis="Y", segments=10), "arm_r")
        elif weapon == "drone_case" and i % 2 == 0:
            part(chamfer_box(f"case_{i}", (0.5 * s, 0.25 * s, 0.6 * s), (ox, oy + 0.32 * s, 1.2 * s), m["accent"], 0.04 * s), "spine")
        else:
            _rifle(i, ox, oy, s, m, part)
    sf_rig.add_animations(arm, figures)


def _soldier(i, ox, oy, s, m, part, hero=False):
    """One soldier's body parts, each attached to its bone. A hero (P4-10)
    wears a team-colored beret instead of a helmet, shoulder boards and a
    tall radio whip on the pack, so one figure reads apart from a squad."""
    for side, sx in (("l", -1), ("r", 1)):
        x = ox + sx * 0.1 * s
        part(loft(f"leg_{side}_{i}", _rect(x, oy, 0.17 * s, 0.22 * s), 0.12 * s, _rect(x, oy, 0.2 * s, 0.24 * s), 0.88 * s, m["accent"]), "leg_" + side)
        part(chamfer_box(f"boot_{side}_{i}", (0.17 * s, 0.28 * s, 0.14 * s), (x, oy - 0.03 * s, 0.07 * s), m["dark"], 0.03 * s), "leg_" + side)
        part(box(f"sleeve_{side}_{i}", (0.12 * s, 0.32 * s, 0.13 * s), (ox + sx * 0.26 * s, oy - 0.14 * s, 1.27 * s), m["body"]), "arm_" + side)
        part(box(f"glove_{side}_{i}", (0.1 * s, 0.1 * s, 0.1 * s), (ox + sx * 0.26 * s, oy - 0.33 * s, 1.27 * s), m["dark"]), "arm_" + side)
    # Torso: wider at the shoulders than at the belt.
    part(loft(f"torso_{i}", _rect(ox, oy, 0.36 * s, 0.24 * s), 0.86 * s, _rect(ox, oy, 0.46 * s, 0.27 * s), 1.42 * s, m["body"]), "spine")
    part(chamfer_box(f"vest_{i}", (0.46 * s, 0.3 * s, 0.34 * s), (ox, oy, 1.2 * s), m["team"], 0.04 * s), "spine")
    for k, px in enumerate((-0.12, 0.0, 0.12)):
        part(box(f"pouch_{i}_{k}", (0.1 * s, 0.07 * s, 0.11 * s), (ox + px * s, oy - 0.17 * s, 1.05 * s), m["accent"]), "spine")
    part(chamfer_box(f"pack_{i}", (0.34 * s, 0.16 * s, 0.4 * s), (ox, oy + 0.22 * s, 1.18 * s), m["accent"], 0.04 * s), "spine")
    part(cylinder(f"neck_{i}", 0.06 * s, 0.1 * s, (ox, oy, 1.47 * s), m["skin"], segments=6), "head")
    part(sphere(f"head_{i}", 0.12 * s, (ox, oy, 1.6 * s), m["skin"]), "head")
    if hero:
        part(sphere(f"beret_{i}", 0.15 * s, (ox + 0.03 * s, oy + 0.01 * s, 1.7 * s), m["team"], scale=(1.1, 1.05, 0.45)), "head")
        part(box(f"badge_{i}", (0.05 * s, 0.02 * s, 0.05 * s), (ox - 0.06 * s, oy - 0.13 * s, 1.72 * s), m["metal"]), "head")
        for side, sx in (("l", -1), ("r", 1)):
            part(box(f"board_{side}_{i}", (0.14 * s, 0.12 * s, 0.03 * s), (ox + sx * 0.2 * s, oy, 1.43 * s), m["team"]), "spine")
        part(cylinder(f"whip_{i}", 0.012 * s, 0.9 * s, (ox + 0.12 * s, oy + 0.26 * s, 1.75 * s), m["metal"], segments=5), "spine")
        part(box(f"radio_{i}", (0.2 * s, 0.1 * s, 0.22 * s), (ox + 0.08 * s, oy + 0.33 * s, 1.22 * s), m["dark"]), "spine")
        return
    part(sphere(f"helmet_{i}", 0.155 * s, (ox, oy + 0.01 * s, 1.67 * s), m["body"], scale=(1.0, 1.05, 0.7)), "head")
    part(cylinder(f"brim_{i}", 0.165 * s, 0.03 * s, (ox, oy + 0.01 * s, 1.62 * s), m["accent"], segments=12), "head")
    part(box(f"goggles_{i}", (0.2 * s, 0.05 * s, 0.05 * s), (ox, oy - 0.13 * s, 1.67 * s), m["glass"]), "head")


def _rifle(i, ox, oy, s, m, part):
    """A rifle held across the body: stock, receiver, magazine, barrel."""
    x, z = ox + 0.22 * s, 1.15 * s
    part(box(f"rifle_{i}", (0.07 * s, 0.4 * s, 0.1 * s), (x, oy - 0.2 * s, z), m["metal"]), "arm_r")
    part(box(f"stock_{i}", (0.06 * s, 0.2 * s, 0.12 * s), (x, oy + 0.08 * s, z - 0.02 * s), m["dark"]), "arm_r")
    part(box(f"magazine_{i}", (0.05 * s, 0.07 * s, 0.14 * s), (x, oy - 0.22 * s, z - 0.1 * s), m["dark"]), "arm_r")
    part(cylinder(f"muzzle_bar_{i}", 0.02 * s, 0.3 * s, (x, oy - 0.55 * s, z + 0.02 * s), m["dark"], axis="Y", segments=6), "arm_r")


def _rect(x, y, w, d):
    return [(x - w / 2, y - d / 2), (x + w / 2, y - d / 2), (x + w / 2, y + d / 2), (x - w / 2, y + d / 2)]


def building(spec, palette):
    """Generic structure: base slab, main block, team-color band, details."""
    m = _materials(spec, palette)
    w, d, h = spec["width"], spec["depth"], spec["height"]
    style = spec.get("style", "block")
    if style != "block":
        STYLES[style](spec, m, w, d, h)
        return
    base = chamfer_box("base", (w, d, 0.3), (0, 0, 0.15), m["metal"], 0.12)
    arch = sf_buildings.STYLES.get(spec["faction"])   # each faction's own shapes (P4-20)
    if arch is not None:
        main = arch(m, base, w, d, h)
    else:
        main = chamfer_box("main", (w * 0.8, d * 0.7, h), (0, d * 0.05, 0.3 + h / 2), m["body"], 0.15, base)
        _block_details(m, main, w, d, h)
    details = spec.get("details", [])
    if "mast" in details:
        cylinder("mast", 0.12, h * 0.9, (w * 0.25, d * 0.2, 0.3 + h + h * 0.45), m["metal"], parent=main)
        sphere("dish", 0.6, (w * 0.25, d * 0.2, 0.3 + h * 1.9), m["metal"], scale=(1.0, 0.35, 1.0), parent=main)
    if "vents" in details:
        for i in range(3):
            box(f"vent_{i}", (w * 0.12, d * 0.12, 0.4), (-w * 0.25 + i * w * 0.15, d * 0.15, 0.3 + h + 0.2), m["dark"], main)
    if "garage" in details:
        # Wide vehicle doors along the front.
        for i, sx in enumerate((-1, 1)):
            box(f"garage_{i}", (w * 0.28, 0.12, h * 0.7), (sx * w * 0.2, -d * 0.3 - 0.06, 0.3 + h * 0.35), m["dark"], main)
    if "reactor" in details:
        cylinder("reactor_drum", min(w, d) * 0.22, h * 0.6, (w * 0.18, d * 0.1, 0.3 + h + h * 0.3), m["metal"], segments=16, parent=main)
        sphere("reactor_cap", min(w, d) * 0.22, (w * 0.18, d * 0.1, 0.3 + h * 1.6), m["metal"], scale=(1, 1, 0.5), parent=main)
    if "stacks" in details:
        for i, sx in enumerate((-1, 1)):
            cylinder(f"stack_{i}", min(w, d) * 0.12, h * 1.2, (sx * w * 0.22, d * 0.2, 0.3 + h + h * 0.6), m["accent"], segments=12, parent=main)
    if "tanks" in details:
        for i in range(2):
            cylinder(f"fuel_tank_{i}", d * 0.12, w * 0.3, (w * 0.45, -d * 0.2 + i * d * 0.3, d * 0.13 + 0.3), m["metal"], axis="X", parent=base)
    if "pad" in details:
        pad = box("pad", (w * 0.45, d * 0.45, 0.12), (-w * 0.25, -d * 0.25, 0.36), m["dark"], base)
        box("pad_mark", (w * 0.25, w * 0.04, 0.02), (-w * 0.25, -d * 0.25, 0.43), m["team"], pad)
    if "dish" in details:
        sphere("dish_big", min(w, d) * 0.18, (-w * 0.25, d * 0.2, 0.3 + h + 0.6), m["metal"], scale=(1.0, 0.3, 1.0), parent=main)
    if "flag" in details:
        cylinder("flagpole", 0.06, h * 1.4, (-w * 0.42, -d * 0.42, 0.3 + h * 0.7), m["metal"], parent=base)
        box("flag", (0.03, 1.2, 0.7), (-w * 0.42, -d * 0.42 + 0.6, 0.3 + h * 1.25), m["team"], base)
    sf_roles.add(spec, m, base, w, d, h)   # each role's own outline (P4-20b)


def _block_details(m, main, w, d, h):
    """Art pass (2026-11-30): what reads from the RTS camera on a block
    building: corner pillars, window strips, an awning over the door, a
    parapet roof with clutter, and a big team-colored roof panel."""
    front, top = -d * 0.3, 0.3 + h
    box("team_band", (w * 0.82, d * 0.72, h * 0.1), (0, d * 0.05, 0.3 + h * 0.72), m["team"], main)
    box("door", (w * 0.25, 0.1, h * 0.45), (0, front - 0.05, 0.3 + h * 0.225), m["dark"], main)
    box("awning", (w * 0.32, 0.9, 0.08), (0, front - 0.45, 0.3 + h * 0.5), m["accent"], main)
    for i, sx in enumerate((-1, 1)):
        box(f"windows_front_{i}", (w * 0.22, 0.06, h * 0.12), (sx * w * 0.26, front - 0.03, 0.3 + h * 0.5), m["glass"], main)
        box(f"windows_side_{i}", (0.06, d * 0.45, h * 0.12), (sx * (w * 0.4 + 0.03), d * 0.05, 0.3 + h * 0.5), m["glass"], main)
        for j, sy in enumerate((-1, 1)):
            box(f"pillar_{i}{j}", (0.45, 0.45, h * 1.02), (sx * w * 0.4, d * 0.05 + sy * d * 0.35, 0.3 + h * 0.51), m["accent"], main)
    # Parapet around the roof, and the roof itself in the team color.
    for i, sy in enumerate((-1, 1)):
        box(f"parapet_y{i}", (w * 0.8, 0.25, 0.35), (0, d * 0.05 + sy * d * 0.34, top + 0.17), m["accent"], main)
    for i, sx in enumerate((-1, 1)):
        box(f"parapet_x{i}", (0.25, d * 0.7, 0.35), (sx * w * 0.39, d * 0.05, top + 0.17), m["accent"], main)
    box("team_roof", (w * 0.36, d * 0.3, 0.04), (-w * 0.14, d * 0.12, top + 0.02), m["team"], main)
    for i in range(2):
        box(f"ac_unit_{i}", (w * 0.08, d * 0.08, 0.35), (w * 0.2 + i * w * 0.1, -d * 0.12, top + 0.17), m["metal"], main)
    box("roof_hatch", (0.8, 0.8, 0.12), (w * 0.22, d * 0.24, top + 0.06), m["dark"], main)


STYLES = sf_structures.STYLES   # bunker, trench, SAM site, tank obstacles (art pass)


def _extras(spec, m, parent, width, length, top):
    """Optional hull add-ons shared by tracked and wheeled vehicles."""
    extras = spec.get("extras", [])
    if "dozer_blade" in extras:
        box("dozer_blade", (width * 1.05, 0.25, top * 0.55), (0, -length / 2 - 0.3, top * 0.3), m["metal"], parent)
    if "crane" in extras:
        boom = box("crane_boom", (0.3, length * 0.6, 0.3), (width * 0.2, length * 0.05, top + 0.9), m["accent"], parent)
        set_origin(boom, (width * 0.2, length * 0.3, top + 0.6))
        boom.rotation_euler = (-0.35, 0, 0)
        box("crane_base", (0.8, 0.8, 0.6), (width * 0.2, length * 0.3, top + 0.3), m["accent"], parent)
    if "antennas" in extras:
        for i, sx in enumerate((-1, 1)):
            cylinder(f"whip_{i}", 0.03, 2.2, (sx * width * 0.35, length * 0.4, top + 1.1), m["metal"], parent=parent)
    if "rear_door" in extras:
        box("rear_door", (width * 0.5, 0.08, top * 0.5), (0, length / 2 + 0.04, top * 0.6), m["dark"], parent)


def _turret_extras(spec, m, turret, t_w, t_l, t_h, t_y, hull_top):
    """Optional turret add-ons (missile launcher box, sensor sight)."""
    extras = spec.get("turret_extras", [])
    if "missile_box" in extras:
        box("missile_box", (t_w * 0.3, t_l * 0.7, t_h * 0.5), (t_w * 0.5 + t_w * 0.15, t_y, hull_top + t_h * 0.8), m["metal"], turret)
    if "sight" in extras:
        box("sight", (t_w * 0.2, t_l * 0.2, t_h * 0.4), (-t_w * 0.25, t_y - t_l * 0.2, hull_top + t_h + t_h * 0.2), m["glass"], turret)
    if "radar_mast" in extras:   # air defense on tracks (P4-20c): a panel on a mast above the turret
        cylinder("radar_mast", 0.1, 2.2, (0, t_y + t_l * 0.3, hull_top + t_h + 1.1), m["metal"], parent=turret)
        # A drum, not a flat panel: a panel goes edge-on from the side and vanishes.
        cylinder("radar_drum", t_w * 0.4, 0.8, (0, t_y + t_l * 0.3, hull_top + t_h + 2.6), m["accent"], segments=10, parent=turret)
        cylinder("radar_drum_cap", t_w * 0.42, 0.1, (0, t_y + t_l * 0.3, hull_top + t_h + 3.05), m["team"], segments=10, parent=turret)


ARCHETYPES = {
    "tracked": sf_vehicles.tracked,
    "wheeled": wheeled,
    "infantry": infantry,
    "drone": sf_aircraft.drone,
    "building": building,
    "heli": sf_aircraft.heli,
    "jet": sf_aircraft.jet,
    "robots": sf_robots.robots,
}
