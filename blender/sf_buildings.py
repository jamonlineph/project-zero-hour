"""Faction architecture for block buildings (models pass 3, P4-20): each
faction's bases have their own shapes, not only their own colors. Our own
designs, from generic building anatomy:

- America ("us"): an angular modern block with a dark glass curtain wall, a
  parapet roof with a sensor dome and an antenna cluster.
- China ("cn"): heavy concrete with leaning walls, firing-slit
  windows, a blast door under a thick lintel, sandbags at the corners and a
  camouflage net on the roof.
- The Philippines ("ph"): clean, stepped desert blocks, tall narrow windows, a shade
  canopy on slim posts over the entrance and a dome on the upper tier.
- The EU ("eu"): stacked modular units with ribbed sides, a pitched roof and
  a row of solar panels on a flat annex.

Every style puts a team-colored band and roof panel where the camera sees
them, and returns the main block, so the shared details (mast, dish,
stacks, garage doors...) still sit on top of it.
"""

from sf_common import box, chamfer_box, cylinder, loft, prism_x, sphere


def _frustum(name, w0, d0, w1, d1, z0, z1, mat, parent=None, y=0.0):
    return loft(name,
                [(-w0 / 2, y - d0 / 2), (w0 / 2, y - d0 / 2), (w0 / 2, y + d0 / 2), (-w0 / 2, y + d0 / 2)], z0,
                [(-w1 / 2, y - d1 / 2), (w1 / 2, y - d1 / 2), (w1 / 2, y + d1 / 2), (-w1 / 2, y + d1 / 2)], z1,
                mat, parent)


def us_block(m, base, w, d, h):
    main = chamfer_box("main", (w * 0.8, d * 0.7, h), (0, d * 0.05, 0.3 + h / 2), m["body"], 0.15, base)
    front, top = -d * 0.3, 0.3 + h
    box("curtain_wall", (w * 0.62, 0.08, h * 0.62), (0, front - 0.04, 0.3 + h * 0.55), m["glass"], main)
    box("team_band", (w * 0.82, d * 0.72, h * 0.08), (0, d * 0.05, 0.3 + h * 0.92), m["team"], main)
    box("door", (w * 0.2, 0.1, h * 0.3), (0, front - 0.06, 0.3 + h * 0.15), m["dark"], main)
    for i, sx in enumerate((-1, 1)):
        box(f"parapet_x{i}", (0.25, d * 0.7, 0.3), (sx * w * 0.39, d * 0.05, top + 0.15), m["accent"], main)
        box(f"parapet_y{i}", (w * 0.8, 0.25, 0.3), (0, d * 0.05 + sx * d * 0.34, top + 0.15), m["accent"], main)
    box("team_roof", (w * 0.34, d * 0.28, 0.04), (-w * 0.16, d * 0.12, top + 0.02), m["team"], main)
    sphere("sensor_dome", min(w, d) * 0.1, (w * 0.24, d * 0.2, top + 0.2), m["metal"], scale=(1.0, 1.0, 0.8), parent=main)
    for i in range(3):
        cylinder(f"antenna_{i}", 0.04, 1.2 + i * 0.4, (w * 0.3, -d * 0.1 + i * 0.35, top + 0.6 + i * 0.2), m["metal"], segments=6, parent=main)
    return main


def cn_block(m, base, w, d, h):
    main = _frustum("main", w * 0.86, d * 0.76, w * 0.7, d * 0.6, 0.3, 0.3 + h, m["body"], base, y=d * 0.04)
    front, top = -d * 0.34, 0.3 + h
    box("team_band", (w * 0.84, d * 0.74, h * 0.1), (0, d * 0.04, 0.3 + h * 0.12), m["team"], main)
    for i, sx in enumerate((-1, 1)):
        box(f"slit_{i}", (w * 0.2, 0.1, h * 0.06), (sx * w * 0.2, front + d * 0.03, 0.3 + h * 0.62), m["dark"], main)
    box("blast_door", (w * 0.22, 0.12, h * 0.42), (0, front - 0.02, 0.3 + h * 0.21), m["dark"], main)
    box("lintel", (w * 0.32, 0.6, h * 0.12), (0, front - 0.1, 0.3 + h * 0.48), m["accent"], main)
    for i, sx in enumerate((-1, 1)):
        for r in range(2):
            box(f"sandbags_{i}_{r}", (w * 0.18, 0.5, 0.22), (sx * w * 0.36, front - 0.6, 0.41 + r * 0.22), m["accent"], base)
    box("camo_net", (w * 0.62, d * 0.5, 0.12), (0, d * 0.04, top + 0.08), m["accent"], main)
    box("team_roof", (w * 0.24, d * 0.2, 0.04), (w * 0.18, d * 0.12, top + 0.16), m["team"], main)
    for i in range(2):
        cylinder(f"vent_pipe_{i}", 0.12, 0.9, (-w * 0.22 + i * 0.5, d * 0.2, top + 0.45), m["metal"], segments=8, parent=main)
    return main


def ph_block(m, base, w, d, h):
    lower = h * 0.62
    main = chamfer_box("main", (w * 0.84, d * 0.72, lower), (0, d * 0.04, 0.3 + lower / 2), m["body"], 0.1, base)
    upper = chamfer_box("upper_tier", (w * 0.56, d * 0.48, h * 0.38), (w * 0.08, d * 0.1, 0.3 + lower + h * 0.19), m["body"], 0.1, main)
    front, top = -d * 0.32, 0.3 + lower
    for i in range(4):
        box(f"window_{i}", (w * 0.06, 0.06, lower * 0.6), (-w * 0.3 + i * w * 0.2, front - 0.03, 0.3 + lower * 0.5), m["glass"], main)
    box("team_band", (w * 0.86, d * 0.74, 0.2), (0, d * 0.04, top - 0.15), m["team"], main)   # its top stays inside the roof
    canopy = box("canopy", (w * 0.5, 2.2, 0.12), (0, front - 1.1, 0.3 + lower * 0.8), m["accent"], main)
    for i, sx in enumerate((-1, 1)):
        cylinder(f"canopy_post_{i}", 0.08, lower * 0.8, (sx * w * 0.22, front - 2.0, 0.3 + lower * 0.4), m["metal"], segments=6, parent=canopy)
    sphere("dome", min(w, d) * 0.16, (w * 0.08, d * 0.1, 0.3 + h), m["accent"], scale=(1.0, 1.0, 0.65), parent=upper)
    box("team_roof", (w * 0.22, d * 0.2, 0.04), (-w * 0.28, d * 0.1, top + 0.02), m["team"], main)
    return main


def eu_block(m, base, w, d, h):
    low = h * 0.55
    main = box("main", (w * 0.78, d * 0.62, low), (-w * 0.04, d * 0.08, 0.3 + low / 2), m["body"], base)
    module = box("module_upper", (w * 0.6, d * 0.52, h * 0.38), (-w * 0.1, d * 0.1, 0.3 + low + h * 0.19), m["body"], main)
    for i in range(5):
        box(f"rib_{i}", (0.08, d * 0.64, low * 0.9), (-w * 0.42 + i * w * 0.19, d * 0.08, 0.3 + low * 0.47), m["accent"], main)
    top = 0.3 + low + h * 0.38
    d2 = d * 0.52
    prism_x("roof", [(d * 0.1 - d2 / 2 - 0.2, top), (d * 0.1 + d2 / 2 + 0.2, top), (d * 0.1, top + h * 0.3)], w * 0.66,
            m["team"], x=-w * 0.1, parent=module)
    front = -d * 0.23
    box("door", (w * 0.2, 0.1, low * 0.6), (-w * 0.04, front - 0.06, 0.3 + low * 0.3), m["dark"], main)
    box("window_band", (w * 0.5, 0.06, h * 0.08), (-w * 0.1, -d * 0.16 - 0.03, 0.3 + low + h * 0.2), m["glass"], module)
    annex = box("annex", (w * 0.3, d * 0.36, low * 0.5), (w * 0.34, -d * 0.12, 0.3 + low * 0.25), m["accent"], base)
    for i in range(2):
        panel = box(f"solar_{i}", (w * 0.26, d * 0.14, 0.06), (w * 0.34, -d * 0.22 + i * d * 0.17, 0.3 + low * 0.5 + 0.25), m["glass"], annex)
        panel.rotation_euler = (0.35, 0, 0)
    box("team_band", (w * 0.8, d * 0.64, 0.16), (-w * 0.04, d * 0.08, 0.3 + low - 0.13), m["team"], main)   # a rim, not a lid
    return main


STYLES = {"us": us_block, "cn": cn_block, "ph": ph_block, "eu": eu_block}
