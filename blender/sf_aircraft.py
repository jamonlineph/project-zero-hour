"""Aircraft for the art pass (2026-11-30): helicopters, tiltrotors and jets,
built from generic aircraft anatomy (our own designs, no reference to any
game's models). Before this they used the drone generator, so helicopters
looked like quadcopters.

Archetype "heli" (spec "kind": "attack", "transport" or "tiltrotor") and
archetype "jet" (spec "stealth": swept, flat shape; "canopy": false for an
unmanned wingman). Sizes come from the spec's "size" (roughly the old drone
size). Models face -Y and sit on z = 0 (skids or wheels); the game lifts
them to their flying height. Rotor hubs are named rotor_main, rotor_tail,
rotor_l and rotor_r, so the view can spin them.
"""

import bmesh
from mathutils import Vector

import sf_markings  # noqa: E402  (marking plates, P4-20c)
from sf_common import _object_from_bmesh, box, chamfer_box, cylinder, empty, loft, prism_x, set_origin, sphere


def plate(name, outline, thickness, z, material, parent=None):
    """A flat part (wing, stabilizer) from an outline of (x, y) points,
    `thickness` meters thick, centered on height z."""
    bm = bmesh.new()
    low = [bm.verts.new((x, y, z - thickness / 2)) for x, y in outline]
    high = [bm.verts.new((x, y, z + thickness / 2)) for x, y in outline]
    bm.faces.new(low)
    bm.faces.new(list(reversed(high)))
    n = len(outline)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((low[i], low[j], high[j], high[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    return _object_from_bmesh(name, bm, material, parent)


def _rotor(name, m, parent, center, radius, blades=4, along="Z"):
    """A rotor hub with flat blades; spins about its own axis in the view."""
    hub = cylinder(name, radius * 0.08, radius * 0.06, center, m["metal"], axis=along, segments=8, parent=parent)
    cx, cy, cz = center
    for i in range(blades // 2):
        if along == "Z":
            size = (radius * 2, radius * 0.07, 0.04) if i == 0 else (radius * 0.07, radius * 2, 0.04)
        else:   # a tail rotor turning about X
            size = (0.04, radius * 2, radius * 0.12) if i == 0 else (0.04, radius * 0.12, radius * 2)
        box(f"{name}_blade_{i}", size, (cx, cy, cz), m["dark"], hub)
    set_origin(hub, center)   # spins in place about its own center
    return hub


def heli(spec, palette):
    """Attack or transport helicopter, or a tiltrotor."""
    from sf_generators import _materials  # late import: sf_generators imports this module
    m = _materials(spec, palette)
    size = spec.get("size", 5.0)
    kind = spec.get("kind", "attack")
    transport = kind in ("transport", "tiltrotor")
    length = size * (1.25 if transport else 1.45)
    width = size * (0.34 if transport else 0.2)
    h = size * (0.42 if transport else 0.34)
    y0 = -length / 2
    lift = size * 0.1   # skids or wheels under the fuselage
    if transport:
        profile = [(y0, lift + h * 0.25), (y0 + length * 0.06, lift + h * 0.75), (y0 + length * 0.18, lift + h),
                   (y0 + length * 0.72, lift + h), (y0 + length * 0.8, lift + h * 0.55), (y0 + length * 0.8, lift),
                   (y0 + length * 0.08, lift)]
    else:
        profile = [(y0, lift + h * 0.3), (y0 + length * 0.05, lift + h * 0.55), (y0 + length * 0.3, lift + h * 0.82),
                   (y0 + length * 0.52, lift + h), (y0 + length * 0.66, lift + h * 0.78), (y0 + length * 0.7, lift + h * 0.35),
                   (y0 + length * 0.55, lift), (y0 + length * 0.12, lift + h * 0.08)]
    body = prism_x("body", profile, width, m["body"])
    # Cockpit glass along the front slope.
    g0, g1 = profile[1], profile[2]
    prism_x("canopy", [g0, g1, (g1[0] + 0.05, g1[1] + 0.08), (g0[0] + 0.05, g0[1] + 0.08)], width * 0.78, m["glass"], parent=body)
    tail_z = lift + h * (0.8 if transport else 0.55)
    tail_start = y0 + length * (0.7 if transport else 0.62)
    tail_len = length * 0.5
    cylinder("tail_boom", h * (0.16 if transport else 0.12), tail_len, (0, tail_start + tail_len / 2, tail_z), m["body"], axis="Y", segments=8, parent=body)
    tail_y = tail_start + tail_len
    prism_x("tail_fin", [(tail_y - length * 0.12, tail_z), (tail_y - length * 0.02, tail_z + h * 0.75),
                         (tail_y + length * 0.03, tail_z + h * 0.75), (tail_y, tail_z)], 0.08, m["accent"], parent=body)
    box("stabilizer", (width * 1.6, length * 0.06, 0.05), (0, tail_y - length * 0.06, tail_z), m["accent"], body)
    # Team color: big panels on the fuselage sides and the engine deck.
    for side, sx in (("l", -1), ("r", 1)):
        box(f"team_panel_{side}", (0.04, length * 0.24, h * 0.32), (sx * (width / 2 + 0.02), y0 + length * 0.42, lift + h * 0.5), m["team"], body)
        cylinder(f"skid_{side}", 0.05, length * 0.6, (sx * width * 0.62, y0 + length * 0.4, 0.05), m["metal"], axis="Y", segments=6, parent=body)
        for k, ky in enumerate((0.25, 0.55)):
            box(f"strut_{side}{k}", (0.06, 0.06, lift + 0.05), (sx * width * 0.56, y0 + length * ky, (lift + 0.05) / 2), m["metal"], body)
    # Markings (P4-20c): the insignia behind the team panel, the number on the fin.
    mk = sf_markings.materials()
    ins = min(h * 0.42, length * 0.1)
    sf_markings.pair("insignia", width / 2, y0 + length * 0.6, lift + h * 0.5, ins, ins, mk["insignia"], body)
    sf_markings.pair("number", 0.04, tail_y - length * 0.034, tail_z + h * 0.3, *sf_markings.number_size(min(h * 0.2, length * 0.04)), mk["number"], body)
    deck_y = y0 + length * (0.45 if transport else 0.5)
    chamfer_box("engine", (width * 0.8, length * 0.26, h * 0.22), (0, deck_y, lift + h + h * 0.1), m["accent"], 0.05, body)
    box("team_roof", (width * 0.6, length * 0.16, 0.03), (0, deck_y + length * 0.04, lift + h + h * 0.22), m["team"], body)
    if kind == "tiltrotor":
        _tiltrotor_wing(m, body, size, width, deck_y, lift + h)
    else:
        mast_top = lift + h + h * 0.38
        cylinder("rotor_mast", 0.08, h * 0.2, (0, deck_y - length * 0.04, mast_top - h * 0.1), m["metal"], segments=6, parent=body)
        _rotor("rotor_main", m, body, (0, deck_y - length * 0.04, mast_top), size * (0.85 if transport else 0.75))
        _rotor("rotor_tail", m, body, (0.1, tail_y - length * 0.02, tail_z + h * 0.45), size * 0.14, along="X")
    if transport:
        for i in range(3):   # cabin windows
            for side, sx in (("l", -1), ("r", 1)):
                box(f"window_{side}{i}", (0.04, length * 0.06, h * 0.14), (sx * (width / 2 + 0.02), y0 + length * (0.24 + i * 0.1), lift + h * 0.72), m["glass"], body)
        box("ramp", (width * 0.7, 0.06, h * 0.5), (0, y0 + length * 0.8 + 0.03, lift + h * 0.3), m["dark"], body)
        return
    # Attack: stub wings with weapon pods, and a chin gun.
    wing_y, wing_z = y0 + length * 0.45, lift + h * 0.45
    box("stub_wings", (width * 3.0, length * 0.14, 0.06), (0, wing_y, wing_z), m["accent"], body)
    for side, sx in (("l", -1), ("r", 1)):
        pod = cylinder(f"pod_{side}", size * 0.06, length * 0.2, (sx * width * 1.25, wing_y, wing_z - size * 0.07), m["metal"], axis="Y", segments=8, parent=body)
        empty(f"muzzle_{0 if side == 'l' else 1}", (sx * width * 1.25, wing_y - length * 0.1, wing_z - size * 0.07), parent=pod)
    cylinder("chin_gun", 0.05, length * 0.12, (0, y0 + length * 0.04, lift + h * 0.05), m["dark"], axis="Y", segments=6, parent=body)


def _tiltrotor_wing(m, body, size, width, deck_y, top):
    """A high wing with an engine nacelle and a rotor at each tip."""
    span = size * 1.5
    box("wing", (span, size * 0.22, 0.1), (0, deck_y, top + 0.1), m["accent"], body)
    for side, sx in (("l", -1), ("r", 1)):
        x = sx * span / 2
        cylinder(f"nacelle_{side}", size * 0.08, size * 0.42, (x, deck_y, top + size * 0.2), m["body"], segments=8, parent=body)
        _rotor(f"rotor_{side}", m, body, (x, deck_y, top + size * 0.44), size * 0.42, blades=4)


def jet(spec, palette):
    """Fighter or strike jet; with "canopy": false, an unmanned wingman; with
    "prop": true, a close-support turboprop (P3-26e1): long straight wings,
    one tail fin, a propeller on the nose and rocket pods under the wings."""
    from sf_generators import _materials
    m = _materials(spec, palette)
    size = spec.get("size", 7.0)
    stealth = spec.get("stealth", False)
    prop = spec.get("prop", False)
    length = size * 1.5
    width = size * 0.16
    h = size * 0.12
    y0 = -length / 2
    lift = size * 0.08
    body = prism_x("body", [(y0, lift + h * 0.45), (y0 + length * 0.18, lift + h * 0.85), (y0 + length * 0.85, lift + h),
                            (length / 2, lift + h * 0.8), (length / 2, lift + h * 0.2), (y0 + length * 0.25, lift)],
                   width, m["body"])
    if spec.get("canopy", True):
        prism_x("canopy", [(y0 + length * 0.14, lift + h * 0.8), (y0 + length * 0.22, lift + h * 1.35),
                           (y0 + length * 0.34, lift + h * 1.3), (y0 + length * 0.4, lift + h * 0.95)], width * 0.55, m["glass"], parent=body)
    mk = sf_markings.materials()
    sweep = 0.62 if stealth else (0.06 if prop else 0.5)
    root_front, root_back = y0 + length * 0.42, y0 + length * 0.85
    if prop:   # straight wings, set further forward
        root_front, root_back = y0 + length * 0.3, y0 + length * 0.5
    tip_x = size * (0.62 if stealth else (0.95 if prop else 0.7))
    tip_front = root_front + tip_x * sweep * 1.2
    for side, sx in (("l", -1), ("r", 1)):
        outline = [(sx * width * 0.45, root_front), (sx * tip_x, tip_front), (sx * tip_x, tip_front + length * 0.08), (sx * width * 0.45, root_back)]
        if sx > 0:
            outline.reverse()
        plate(f"wing_{side}", outline, 0.08, lift + h * 0.5, m["accent"], body)
        # The insignia on top of each wing, a third of the way out (P4-20c).
        root_x = width * 0.45
        ins_x = root_x + (tip_x - root_x) * 0.35
        lead = root_front + (tip_front - root_front) * 0.35
        trail = root_back + (tip_front + length * 0.08 - root_back) * 0.35
        ins = min((trail - lead) * 0.6, (tip_x - root_x) * 0.3)
        sf_markings.top(f"insignia_wing_{side}", sx * ins_x, (lead + trail) / 2, lift + h * 0.5 + 0.04, ins, ins, mk["insignia"], body)
        # Team color on the top of each wing, the part the camera sees most.
        box(f"team_wing_{side}", (tip_x * 0.35, length * 0.1, 0.02), (sx * tip_x * 0.6, tip_front + length * 0.02, lift + h * 0.5 + 0.05), m["team"], body)
        tail = [(sx * width * 0.45, length / 2 - length * 0.16), (sx * size * 0.32, length / 2 - length * 0.02),
                (sx * size * 0.32, length / 2 + length * 0.02), (sx * width * 0.45, length / 2)]
        if sx > 0:
            tail.reverse()
        plate(f"stabilizer_{side}", tail, 0.06, lift + h * 0.5, m["accent"], body)
        fin_x = 0.0 if prop else sx * width * (0.55 if stealth else 0.35)
        if not prop or sx < 0:   # a turboprop has one fin, on the middle line
            prism_x(f"fin_{side}", [(length / 2 - length * 0.2, lift + h), (length / 2 - length * 0.06, lift + h + size * 0.28),
                                    (length / 2 - length * 0.01, lift + h + size * 0.28), (length / 2, lift + h)], 0.06, m["accent"], x=fin_x, parent=body)
        sf_markings.side(f"number_{side}", sx, abs(fin_x) + 0.03, length / 2 - length * 0.072, lift + h + size * 0.12,
                         *sf_markings.number_size(min(size * 0.09, length * 0.05)), mk["number"], body)
        if prop:   # a rocket pod under each wing instead of intakes and nozzles
            pod_x = sx * tip_x * 0.45
            cylinder(f"wing_pod_{side}", h * 0.22, length * 0.16, (pod_x, (root_front + root_back) / 2, lift + h * 0.2), m["metal"], axis="Y", segments=8, parent=body)
            continue
        box(f"intake_{side}", (width * 0.35, length * 0.18, h * 0.6), (sx * width * 0.6, y0 + length * 0.4, lift + h * 0.45), m["dark"], body)
        if not stealth:
            cylinder(f"nozzle_{side}", h * 0.32, length * 0.06, (sx * width * 0.22, length / 2 + length * 0.02, lift + h * 0.5), m["dark"], axis="Y", segments=8, parent=body)
    if prop:   # the propeller: a spinner and four blades across the nose
        nose = (0, y0 - 0.05, lift + h * 0.5)
        sphere("spinner", h * 0.3, nose, m["metal"], scale=(1.0, 1.6, 1.0), parent=body)
        for i, (bx, bz) in enumerate(((1, 0), (0, 1), (-1, 0), (0, -1))):
            box(f"prop_blade_{i}", (0.12 + abs(bx) * size * 0.28, 0.04, 0.12 + abs(bz) * size * 0.28),
                (bx * size * 0.15, y0 - 0.15, lift + h * 0.5 + bz * size * 0.15), m["dark"], body)
    if stealth:
        box("nozzle_slot", (width * 0.8, length * 0.04, h * 0.25), (0, length / 2 + length * 0.01, lift + h * 0.55), m["dark"], body)
    empty("muzzle_0", (0, y0 - 0.1, lift + h * 0.45), parent=body)
    for i, sy in enumerate((0.3, 0.75)):   # landing gear, so it sits on the ground when parked
        box(f"gear_{i}", (0.08, 0.08, lift), (0, y0 + length * sy, lift / 2), m["metal"], body)


def drone(spec, palette):
    """Small drones (art pass): a quadcopter with a shaped body, motors on
    angled arms, landing legs and a camera ball; or with "wing", a
    fixed-wing recon drone with a slender body, V-tail and pusher prop.
    Hover height is handled in Godot."""
    from sf_generators import _materials
    m = _materials(spec, palette)
    size = spec.get("size", 1.2)
    if spec.get("wing"):
        length = size * 0.9
        body = prism_x("body", [(-length / 2, size * 0.1), (-length * 0.38, size * 0.17), (length * 0.3, size * 0.16),
                                (length / 2, size * 0.12), (length / 2, size * 0.07), (-length * 0.4, size * 0.04)],
                       size * 0.14, m["body"])
        plate("wing", [(-size * 0.72, -length * 0.02), (size * 0.72, -length * 0.02), (size * 0.72, length * 0.1), (-size * 0.72, length * 0.1)],
              0.03, size * 0.16, m["accent"], body)
        for side, sx in (("l", -1), ("r", 1)):
            fin = [(0, length * 0.36), (sx * size * 0.2, length * 0.44), (sx * size * 0.2, length * 0.5), (0, length * 0.48)]
            if sx > 0:
                fin.reverse()
            tail = plate(f"tail_{side}", fin, 0.025, size * 0.15, m["accent"], body)
            tail.rotation_euler = (0.0, sx * 0.6, 0.0)   # a V-tail
        box("team_plate", (size * 0.1, length * 0.3, 0.02), (0, 0, size * 0.18), m["team"], body)
        hub_y = length / 2 + 0.03   # pusher prop: a hub on the tail, blades facing backwards
        prop = cylinder("prop_hub", size * 0.025, 0.04, (0, hub_y, size * 0.1), m["metal"], axis="Y", segments=6, parent=body)
        box("prop_blades", (size * 0.26, 0.02, size * 0.03), (0, hub_y, size * 0.1), m["dark"], prop)
        sphere("camera_pod", size * 0.06, (0, -length * 0.3, size * 0.03), m["glass"], parent=body)
        return
    body = loft("body", [(-size * 0.17, -size * 0.25), (size * 0.17, -size * 0.25), (size * 0.17, size * 0.25), (-size * 0.17, size * 0.25)], size * 0.05,
                [(-size * 0.12, -size * 0.18), (size * 0.12, -size * 0.18), (size * 0.12, size * 0.2), (-size * 0.12, size * 0.2)], size * 0.17,
                m["body"])
    box("team_plate", (size * 0.2, size * 0.26, 0.02), (0, 0, size * 0.175), m["team"], body)
    for i, (sx, sy) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
        arm = box(f"arm_{i}", (size * 0.05, size * 0.4, size * 0.04), (sx * size * 0.2, sy * size * 0.2, size * 0.12), m["dark"], body)
        arm.rotation_euler = (0.0, 0.0, sx * sy * 0.785)
        mx, my = sx * size * 0.38, sy * size * 0.38
        cylinder(f"motor_{i}", size * 0.05, size * 0.07, (mx, my, size * 0.15), m["metal"], segments=8, parent=body)
        _rotor(f"rotor_{i}_hub", m, body, (mx, my, size * 0.2), size * 0.16, blades=2)
        if size >= 1.0:   # swarm drones come by the dozen: keep them light
            box(f"leg_{i}", (0.02, 0.02, size * 0.08), (sx * size * 0.12, sy * size * 0.16, size * 0.02), m["dark"], body)
    if size >= 1.0:
        sphere("camera_pod", size * 0.07, (0, -size * 0.24, size * 0.04), m["glass"], parent=body)
