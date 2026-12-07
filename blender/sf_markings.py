"""Marking plates on vehicles and aircraft (models pass 3c, P4-20c).

Each plate is a single quad, a couple of centimeters off the surface, with
UVs over the whole texture. The game finds them by name and paints them
(game/src/view/markings.gd): "insignia_*" plates with the owner's faction
insignia, "number_*" plates with the unit's own two-digit number. In
Blender they keep a plain off-white material and are hidden in the icons.

Where they go:
- tracked: on the turret sides, the number forward and the insignia back
  (on the skirts when there is no turret)
- wheeled: the insignia on the cab roof and doors, the number at the back
  of the body
- helicopters: the insignia on the fuselage behind the team panel, the
  number on the tail fin
- jets: the insignia on top of each wing, the number on the fins
Drones and infantry carry none: too small to read.

Texture orientation: a top plate reads with its top toward the front (-Y);
a side plate reads left to right as seen from that side.
"""

import bmesh
import bpy

from sf_common import get_material

LIFT = 0.025   ## meters off the surface: no z-fighting
NUMBER_ASPECT = 2.0   ## the number cells are twice as wide as tall


def materials():
    return {
        "insignia": get_material("insignia", (0.92, 0.91, 0.86), roughness=0.7),
        "number": get_material("unit_number", (0.92, 0.91, 0.86), roughness=0.7),
    }


def _quad(name, corners, uvs, material, parent):
    bm = bmesh.new()
    verts = [bm.verts.new(c) for c in corners]
    face = bm.faces.new(verts)
    layer = bm.loops.layers.uv.new("UVMap")
    for loop, uv in zip(face.loops, uvs):
        loop[layer].uv = uv
    bm.normal_update()
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(material)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    if parent is not None:
        obj.parent = parent
    return obj


def top(name, x, y, z, w, h, material, parent):
    """A plate facing up, `w` across (x) and `h` along (y); its top edge
    toward the front."""
    z += LIFT
    x0, x1, y0, y1 = x - w / 2, x + w / 2, y - h / 2, y + h / 2
    # Counter-clockwise from above, so the face points up. Blender's UV v=1
    # is the image's top: the front edge (y0).
    corners = [(x1, y1, z), (x0, y1, z), (x0, y0, z), (x1, y0, z)]
    uvs = [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]
    return _quad(name, corners, uvs, material, parent)


def side(name, sx, x, y, z, w, h, material, parent):
    """A plate on the left (sx = -1) or right (sx = 1) face at |x|, `w` along
    the vehicle and `h` tall, reading left to right from that side."""
    x = sx * (abs(x) + LIFT)
    y0, y1, z0, z1 = y - w / 2, y + w / 2, z - h / 2, z + h / 2
    if sx < 0:
        # Seen from -X the front (-Y) is on the right: u runs toward -Y.
        corners = [(x, y1, z0), (x, y0, z0), (x, y0, z1), (x, y1, z1)]
    else:
        corners = [(x, y0, z0), (x, y1, z0), (x, y1, z1), (x, y0, z1)]
    uvs = [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]
    return _quad(name, corners, uvs, material, parent)


def pair(prefix, x, y, z, w, h, material, parent):
    """The same plate on both sides: <prefix>_l and <prefix>_r."""
    return [side(f"{prefix}_{s}", sx, x, y, z, w, h, material, parent) for s, sx in (("l", -1), ("r", 1))]


def number_size(height):
    return height * NUMBER_ASPECT, height


def hide_for_icons():
    """The build icons show the bare model: the plates only make sense with
    their textures, in the game."""
    for obj in bpy.context.scene.objects:
        if obj.name.startswith(("insignia_", "number_")):
            obj.hide_render = True
