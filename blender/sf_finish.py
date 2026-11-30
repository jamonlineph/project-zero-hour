"""Finishing pass for generated models (art pass, 2026-11-30), between
building a model and exporting it:

1. bevel(): a small chamfer on every part big enough to show it, so edges
   catch the light instead of reading as plastic boxes.
2. bake_shading(): ambient occlusion baked by Cycles into the "shade" color
   attribute (crevices, wheel wells, turret rings get darker), times a
   gentle darkening toward the ground. Godot multiplies it into the albedo
   (game/src/view/model_look.gd).
3. render_look(): for the build icons only (after export), the shared
   textures from game/assets/textures mapped onto every surface from all
   sides, like the game does; plus icon_lights(): key, fill and rim lights.

Textures aren't embedded in the .glb files: the game maps the same shared
images by material name, which keeps every model small.
"""

import math
import os

import bpy

SHADE = "shade"   # the vertex color attribute the bake writes
TEXTURES = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "game", "assets", "textures")


def _meshes():
    return [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.name.startswith("shadow_catcher")]


def bevel(min_size=0.25):
    """Bevel modifier on parts at least `min_size` meters in every
    direction (applied on export)."""
    for obj in _meshes():
        dims = obj.dimensions
        smallest = min(dims.x, dims.y, dims.z)
        if smallest < min_size or len(obj.data.polygons) > 200:
            continue
        mod = obj.modifiers.new("finish_bevel", "BEVEL")
        mod.width = min(0.06, smallest * 0.08)
        mod.segments = 1
        mod.limit_method = "ANGLE"
        mod.angle_limit = math.radians(40)


def bake_shading(samples=24):
    """Cycles ambient occlusion into a per-corner color attribute, times a
    height gradient: the lowest parts get up to 30% darker."""
    meshes = _meshes()
    if not meshes:
        return
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    if scene.world is None:
        scene.world = bpy.data.worlds.new("BakeWorld")
    scene.world.light_settings.distance = 1.2   # local occlusion only: crevices, not whole walls
    for obj in meshes:
        attr = obj.data.color_attributes.get(SHADE) or obj.data.color_attributes.new(SHADE, "BYTE_COLOR", "CORNER")
        obj.data.color_attributes.active_color = attr
    bpy.ops.object.select_all(action="DESELECT")
    for obj in meshes:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    try:
        bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
    except RuntimeError as err:   # a bake failure shouldn't stop the build
        print("[sf_finish] AO bake skipped: %s" % err)
    top = max(max((obj.matrix_world @ v.co).z for v in obj.data.vertices) for obj in meshes) or 1.0
    for obj in meshes:
        attr = obj.data.color_attributes[SHADE]
        loops = obj.data.loops
        verts = obj.data.vertices
        for i, loop in enumerate(loops):
            z = (obj.matrix_world @ verts[loop.vertex_index].co).z
            grime = 0.7 + 0.3 * min(1.0, max(0.0, z / top))
            c = attr.data[i].color[0]
            if c < 0.2:
                c = 0.85   # a corner buried inside another part: nobody sees it, don't let it darken the face
            ao = 0.55 + 0.45 * c   # keep the darkest crevices readable
            v = ao * grime
            attr.data[i].color = (v, v, v, 1.0)


# --- Icons ---------------------------------------------------------------

def _texture_for(mat_name, building):
    """Which shared texture a material gets, and whether the material's own
    color tints it (the same rules as model_look.gd)."""
    faction = mat_name.split("_")[0]
    if mat_name.endswith("_body") or mat_name.endswith("_accent"):
        if building:
            return "concrete", True
        return "camo_" + faction, mat_name.endswith("_accent")
    if mat_name == "metal":
        return "metal", True
    if mat_name == "dark":
        return "rubber", True
    return None, True


def _wall_tint(linear):
    """Buildings: the paint color halfway to light concrete, worked out in
    sRGB like model_look.gd (ModelLook.wall_tint), returned linear."""
    light = (0.93, 0.91, 0.86)
    out = []
    for i in range(3):
        srgb = max(linear[i], 0.0) ** (1 / 2.2)
        mixed = srgb + (light[i] - srgb) * 0.55
        out.append(mixed ** 2.2)
    return (out[0], out[1], out[2], 1.0)


def render_look(building):
    """Rebuild each material for the icon render: shared texture, box
    projected, times the baked shading."""
    for mat in bpy.data.materials:
        name = mat.name
        if not mat.use_nodes or name.startswith("shadow_catcher"):
            continue
        tex_name, tinted = _texture_for(name, building)
        nodes, links = mat.node_tree.nodes, mat.node_tree.links
        bsdf = nodes.get("Principled BSDF")
        if bsdf is None:
            continue
        base = tuple(bsdf.inputs["Base Color"].default_value)
        shade = nodes.new("ShaderNodeVertexColor")
        shade.layer_name = SHADE
        mix = nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        links.new(shade.outputs["Color"], mix.inputs["B"])
        if tex_name is not None and os.path.exists(os.path.join(TEXTURES, tex_name + ".png")):
            coords = nodes.new("ShaderNodeTexCoord")
            mapping = nodes.new("ShaderNodeMapping")
            mapping.inputs["Scale"].default_value = (0.25, 0.25, 0.25)   # one tile per 4 m, as in the game
            tex = nodes.new("ShaderNodeTexImage")
            tex.image = bpy.data.images.load(os.path.join(TEXTURES, tex_name + ".png"), check_existing=True)
            tex.projection = "BOX"
            tex.projection_blend = 0.25
            links.new(coords.outputs["Object"], mapping.inputs["Vector"])
            links.new(mapping.outputs["Vector"], tex.inputs["Vector"])
            if tinted:
                tint = nodes.new("ShaderNodeMix")
                tint.data_type = "RGBA"
                tint.blend_type = "MULTIPLY"
                tint.inputs["Factor"].default_value = 1.0
                links.new(tex.outputs["Color"], tint.inputs["A"])
                # The camo accent is the camo, darker; the others take the material's color.
                if name.endswith("_accent") and not building:
                    tint.inputs["B"].default_value = (0.75, 0.75, 0.75, 1)   # the camo, darker
                elif building and tex_name == "concrete":
                    tint.inputs["B"].default_value = _wall_tint(base)
                else:
                    tint.inputs["B"].default_value = (base[0] * 1.25, base[1] * 1.25, base[2] * 1.25, 1)
                links.new(tint.outputs["Result"], mix.inputs["A"])
            else:
                links.new(tex.outputs["Color"], mix.inputs["A"])
        else:
            mix.inputs["A"].default_value = base
        links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])


def icon_lights():
    """Key light from the top left (matching the game's sun), a cool fill
    and a rim light from behind."""
    def light(name, kind, energy, rot, color, size=None):
        data = bpy.data.lights.new(name, type=kind)
        data.energy = energy
        data.color = color
        if size is not None and kind == "SUN":
            data.angle = size
        obj = bpy.data.objects.new(name, data)
        obj.rotation_euler = tuple(math.radians(a) for a in rot)
        bpy.context.scene.collection.objects.link(obj)
    light("KeyLight", "SUN", 4.2, (48, 0, -40), (1.0, 0.95, 0.86), math.radians(6))
    light("FillLight", "SUN", 1.1, (60, 0, 140), (0.75, 0.85, 1.0), math.radians(20))
    light("RimLight", "SUN", 1.0, (75, 0, 180), (1.0, 1.0, 1.0), math.radians(10))
