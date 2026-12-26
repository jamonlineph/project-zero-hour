"""Building roles (models pass 3b, P4-20b): each kind of building gets its
own outline on top of its faction's architecture (sf_buildings.py), so a
barracks, a factory, a power plant and an airfield can be told apart by
shape alone, in any faction. Our own designs from generic building anatomy:

- barracks: a watchtower on open legs at one corner and a walled training
  yard with hurdles in front;
- factory (vehicle depot, plant, works): a gantry crane straddling the front
  apron, with a trolley and a hook;
- power: a cooling tower (named stack_cooling, so the game puffs steam
  from it), or for a reactor a transformer yard, plus a lattice pylon;
- airfield: a control tower with a wide glass cab, and runway stripes on
  the apron;
- logistics: a tower crane over stacks of shipping containers;
- drones: a catapult rail angled at the sky with a drone on it;
- radar (intel and space buildings): a big radome on a drum;
- hospital: tents with a pitched top;
- remittance (the Philippines' Remittance Office, P3-26e1): a service
  window under an awning, a big sign on two posts and a stack of parcels
  waiting to be sent home, on the front apron.

Everything stays inside the building's base slab. The role comes from the
building id (role_of), so specs need no new field.
"""

import math

from sf_common import box, cylinder, loft, prism_x, set_origin, sphere

ROLES = [
    ("_barracks", "barracks"),
    ("_vehicle_", "factory"),
    ("_power_", "power"),
    ("_microreactor", "reactor"),
    ("_airbase", "airfield"),
    ("_airstrip", "airfield"),
    ("_strike_package", "airfield"),
    ("_logistics_hub", "logistics"),
    ("_drone_", "drones"),
    ("_intel_center", "radar"),
    ("_network_center", "radar"),
    ("_space_ops", "radar"),
    ("_ew_station", "radar"),
    ("_sat_station", "radar"),
    ("_field_hospital", "hospital"),
    ("_remittance_office", "remittance"),
]


def role_of(building_id):
    for key, role in ROLES:
        if key in building_id:
            return role
    return None


def _ring(cx, cy, r, n=16):
    return [(cx + r * math.cos(2 * math.pi * i / n), cy + r * math.sin(2 * math.pi * i / n)) for i in range(n)]


def barracks(m, base, w, d, h):
    x, y = w * 0.4, -d * 0.4
    leg_h = h * 1.6
    for i, (sx, sy) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
        cylinder(f"tower_leg_{i}", 0.11, leg_h, (x + sx * 0.7, y + sy * 0.7, 0.3 + leg_h / 2), m["metal"], segments=6, parent=base)
    top = 0.3 + leg_h
    box("tower_deck", (2.0, 2.0, 0.16), (x, y, top), m["accent"], base)
    box("tower_hut", (1.6, 1.6, 1.0), (x, y, top + 0.58), m["body"], base)
    box("tower_slit", (1.64, 1.64, 0.22), (x, y, top + 0.72), m["dark"], base)
    loft("tower_roof", [(x - 1.15, y - 1.15), (x + 1.15, y - 1.15), (x + 1.15, y + 1.15), (x - 1.15, y + 1.15)], top + 1.08,
         [(x - 0.06, y - 0.06), (x + 0.06, y - 0.06), (x + 0.06, y + 0.06), (x - 0.06, y + 0.06)], top + 1.9, m["team"], base)
    box("yard_wall", (w * 0.5, 0.25, 0.7), (-w * 0.12, -d * 0.47, 0.65), m["accent"], base)
    for i in range(3):
        box(f"hurdle_{i}", (0.08, d * 0.12, 0.5), (-w * 0.3 + i * w * 0.12, -d * 0.4, 0.55), m["metal"], base)


def factory(m, base, w, d, h):
    """A gantry crane that stands well above the roof, so the outline says
    'vehicle works' in every faction."""
    top = 0.3 + h * 1.5
    for i, sx in enumerate((-1, 1)):
        for j, y in enumerate((-d * 0.47, -d * 0.31)):
            box(f"gantry_leg_{i}{j}", (0.4, 0.4, top - 0.3), (sx * w * 0.46, y, 0.3 + (top - 0.3) / 2), m["accent"], base)
        box(f"gantry_rail_{i}", (0.4, d * 0.2, 0.45), (sx * w * 0.46, -d * 0.39, top), m["accent"], base)
    box("gantry_beam", (w * 0.98, 0.6, 0.7), (0, -d * 0.39, top + 0.55), m["team"], base)
    box("gantry_trolley", (1.2, 1.0, 0.6), (w * 0.15, -d * 0.39, top), m["dark"], base)
    cylinder("gantry_cable", 0.05, h * 0.7, (w * 0.15, -d * 0.39, top - h * 0.35 - 0.3), m["metal"], segments=4, parent=base)
    box("gantry_hook", (0.45, 0.45, 0.4), (w * 0.15, -d * 0.39, top - h * 0.7 - 0.4), m["dark"], base)


def power(m, base, w, d, h):
    cx, cy = -w * 0.28, -d * 0.24
    r = min(w, d) * 0.2
    tower_h = h * 1.6
    tower = loft("stack_cooling", _ring(cx, cy, r), 0.3, _ring(cx, cy, r * 0.68), 0.3 + tower_h * 0.65, m["body"], base)
    loft("cooling_lip", _ring(cx, cy, r * 0.68), 0.3 + tower_h * 0.65, _ring(cx, cy, r * 0.8), 0.3 + tower_h, m["body"], tower)
    cylinder("cooling_mouth", r * 0.74, 0.06, (cx, cy, 0.3 + tower_h + 0.02), m["dark"], segments=16, parent=tower)
    _pylon(m, base, w * 0.42, -d * 0.42, h * 1.4)


def reactor(m, base, w, d, h):
    for i in range(3):
        box(f"transformer_{i}", (0.8, 0.6, 0.9), (-w * 0.32 + i * 1.0, -d * 0.42, 0.75), m["metal"], base)
        cylinder(f"insulator_{i}", 0.06, 0.5, (-w * 0.32 + i * 1.0, -d * 0.42, 1.45), m["accent"], segments=6, parent=base)
    _pylon(m, base, w * 0.42, -d * 0.42, h * 1.5)


def _pylon(m, base, x, y, height):
    """A lattice power pylon: four tapering legs, crossarms and cross bracing."""
    loft("pylon", [(x - 0.5, y - 0.5), (x + 0.5, y - 0.5), (x + 0.5, y + 0.5), (x - 0.5, y + 0.5)], 0.3,
         [(x - 0.12, y - 0.12), (x + 0.12, y - 0.12), (x + 0.12, y + 0.12), (x - 0.12, y + 0.12)], 0.3 + height, m["metal"], base)
    for k, z in enumerate((0.75, 0.95)):
        box(f"pylon_arm_{k}", (1.8 - k * 0.5, 0.12, 0.12), (x, y, 0.3 + height * z), m["metal"], base)


def airfield(m, base, w, d, h):
    x, y = w * 0.38, d * 0.32
    shaft_h = h * 2.2
    box("tower_shaft", (1.1, 1.1, shaft_h), (x, y, 0.3 + shaft_h / 2), m["body"], base)
    top = 0.3 + shaft_h
    loft("tower_cab", [(x - 1.0, y - 1.0), (x + 1.0, y - 1.0), (x + 1.0, y + 1.0), (x - 1.0, y + 1.0)], top,
         [(x - 1.25, y - 1.25), (x + 1.25, y - 1.25), (x + 1.25, y + 1.25), (x - 1.25, y + 1.25)], top + 1.1, m["glass"], base)
    box("tower_cap", (2.7, 2.7, 0.2), (x, y, top + 1.2), m["team"], base)
    cylinder("tower_beacon", 0.15, 0.6, (x, y, top + 1.6), m["accent"], segments=8, parent=base)
    for i in range(5):
        box(f"runway_stripe_{i}", (w * 0.1, 0.35, 0.03), (-w * 0.4 + i * w * 0.2, -d * 0.44, 0.31), m["accent"], base)
    box("windsock_pole", (0.08, 0.08, 2.4), (-w * 0.46, d * 0.42, 1.5), m["metal"], base)
    prism_x("windsock", [(d * 0.42 - 0.18, 2.5), (d * 0.42 + 0.18, 2.5), (d * 0.42, 2.2)], 1.0, m["team"], x=-w * 0.46 + 0.5, parent=base)


def logistics(m, base, w, d, h):
    for i in range(2):
        for k in range(2):
            mat = m["team"] if (i + k) % 2 == 0 else m["accent"]
            box(f"container_{i}{k}", (1.0, 2.4, 1.0), (-w * 0.45, -d * 0.25 + i * 2.6, 0.8 + k * 1.02), mat, base)
    x, y = -w * 0.42, d * 0.38
    mast_h = h * 1.9
    loft("crane_mast", [(x - 0.4, y - 0.4), (x + 0.4, y - 0.4), (x + 0.4, y + 0.4), (x - 0.4, y + 0.4)], 0.3,
         [(x - 0.3, y - 0.3), (x + 0.3, y - 0.3), (x + 0.3, y + 0.3), (x - 0.3, y + 0.3)], 0.3 + mast_h, m["accent"], base)
    top = 0.3 + mast_h
    box("crane_jib", (w * 0.55, 0.4, 0.4), (x + w * 0.27, y, top), m["team"], base)
    box("crane_counter_jib", (2.0, 0.4, 0.4), (x - 1.0, y, top), m["accent"], base)
    box("crane_weight", (0.9, 0.8, 0.8), (x - 1.6, y, top - 0.4), m["dark"], base)
    box("crane_cab", (0.8, 0.8, 0.7), (x + 0.6, y, top - 0.55), m["glass"], base)
    cylinder("crane_cable", 0.04, h * 0.8, (x + w * 0.42, y, top - h * 0.4 - 0.2), m["metal"], segments=4, parent=base)


def drones(m, base, w, d, h):
    """A catapult rail angled at the sky with a fixed-wing drone on it, on
    the front apron; its high end clears the roof."""
    angle = math.radians(40)
    length = 6.5
    y = -d * 0.39
    at = (w * 0.1, y, 1.3 + length / 2 * math.sin(angle))
    x0, x1 = at[0] - length / 2, at[0] + length / 2
    rail = box("launch_rail", (length, 0.6, 0.3), at, m["metal"], base)
    # The drone sits on the rail's upper half; it's built flat and tilts with it.
    dx, dz = at[0] + length * 0.18, at[2] + 0.4
    box("launch_drone_body", (1.9, 0.38, 0.38), (dx, y, dz), m["accent"], rail)
    box("launch_drone_wing", (0.5, 2.8, 0.1), (dx + 0.1, y, dz + 0.1), m["team"], rail)
    box("launch_drone_tail", (0.35, 1.1, 0.08), (dx - 0.8, y, dz + 0.05), m["team"], rail)
    box("launch_drone_fin", (0.35, 0.08, 0.5), (dx - 0.8, y, dz + 0.3), m["team"], rail)
    set_origin(rail, at)   # tilt about its own middle, not the building's
    rail.rotation_euler = (0, -angle, 0)
    hi = (at[0] + (length / 2 - 0.6) * math.cos(angle), at[2] + (length / 2 - 0.6) * math.sin(angle))
    lo = (at[0] - (length / 2 - 0.6) * math.cos(angle), at[2] - (length / 2 - 0.6) * math.sin(angle))
    for i, (sx, sz) in enumerate((hi, lo)):
        box(f"launch_stand_{i}", (0.35, 0.9, sz - 0.4), (sx, y, 0.3 + (sz - 0.4) / 2), m["accent"], base)
    box("launch_cart", (1.6, 1.0, 0.5), (x0 - 0.4, y, 0.55), m["team"], base)
    del x1


def radar(m, base, w, d, h):
    """A big radome on a drum, standing clear of the roof."""
    cx, cy = -w * 0.3, -d * 0.3
    r = min(w, d) * 0.24
    cylinder("radome_drum", r * 0.75, h * 0.9, (cx, cy, 0.3 + h * 0.45), m["accent"], segments=12, parent=base)
    sphere("radome", r, (cx, cy, 0.3 + h * 0.9 + r * 0.6), m["metal"], parent=base)


def hospital(m, base, w, d, h):
    for i in range(2):
        y = -d * 0.36 + i * d * 0.22
        prism_x(f"tent_{i}", [(y - 0.9, 0.3), (y + 0.9, 0.3), (y, 1.9)], w * 0.32, m["accent"], x=-w * 0.28, parent=base)


def remittance(m, base, w, d, h):
    """A service window, a sign on posts and a stack of parcels in front."""
    y = -d * 0.4
    kiosk = box("service_kiosk", (w * 0.26, 1.2, 2.2), (-w * 0.24, y, 1.4), m["accent"], base)
    box("service_window", (w * 0.18, 0.06, 0.7), (-w * 0.24, y - 0.62, 1.6), m["glass"], kiosk)
    box("service_awning", (w * 0.3, 0.9, 0.08), (-w * 0.24, y - 0.9, 2.3), m["team"], kiosk)
    for i, sx in enumerate((-1, 1)):
        box(f"sign_post_{i}", (0.15, 0.15, h + 1.2), (w * 0.08 + sx * w * 0.12, y, 0.3 + (h + 1.2) / 2), m["metal"], base)
    box("sign_board", (w * 0.32, 0.15, 1.1), (w * 0.08, y, 0.3 + h + 0.9), m["team"], base)
    # Parcels of different sizes on a pallet, two layers high.
    box("parcel_pallet", (w * 0.22, 1.6, 0.15), (w * 0.34, y + 0.2, 0.38), m["dark"], base)
    sizes = ((0.9, 0.7, 0.6), (0.7, 0.8, 0.6), (0.8, 0.6, 0.5), (0.6, 0.6, 0.45))
    for i, (bw, bd, bh) in enumerate(sizes):
        x = w * 0.34 + (-0.5 if i % 2 == 0 else 0.5) * w * 0.09
        z = 0.45 + (0 if i < 2 else 0.6) + bh / 2
        box(f"parcel_{i}", (bw, bd, bh), (x, y + 0.2 + (0.3 if i in (1, 2) else -0.3), z), m["body"] if i % 2 else m["accent"], base)


ROLE_SHAPES = {
    "barracks": barracks,
    "factory": factory,
    "power": power,
    "reactor": reactor,
    "airfield": airfield,
    "logistics": logistics,
    "drones": drones,
    "radar": radar,
    "hospital": hospital,
    "remittance": remittance,
}


def add(spec, m, base, w, d, h):
    """Adds the building's role shape, if it has one, to its base slab."""
    shape = ROLE_SHAPES.get(role_of(spec["id"]))
    if shape is not None:
        shape(m, base, w, d, h)
