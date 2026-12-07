"""Render black silhouettes of game models at true scale (P4-20c).

Run by tools/silhouette_sheet.py, which stitches the frames into a sheet:

    blender -b --factory-startup -P blender/render_silhouettes.py -- OUT_DIR SIZE METERS ID=PATH ...

Each model is imported from its .glb (what the game shows), drawn flat black
on a transparent background (Cycles on the CPU, one black material), and seen from the game
camera's pitch (55 degrees), mostly from the left side. Every frame covers the
same METERS of ground, so sizes compare too.
"""

import math
import os
import sys

import bpy
from mathutils import Vector

PITCH_DEG = 55.0      ## RtsCamera.pitch_degrees
AZIMUTH_DEG = -60.0   ## mostly side-on: raised parts don't hide behind the hull


def _clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def _setup(size):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"   # runs without a GPU, unlike Workbench and EEVEE
    scene.cycles.device = "CPU"
    scene.cycles.samples = 4
    scene.cycles.use_denoising = False
    scene.render.resolution_x = size
    scene.render.resolution_y = size
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    black = bpy.data.materials.new("SilhouetteBlack")
    black.use_nodes = True
    nodes = black.node_tree.nodes
    nodes.clear()
    emit = nodes.new("ShaderNodeEmission")
    emit.inputs["Color"].default_value = (0.0, 0.0, 0.0, 1.0)
    out = nodes.new("ShaderNodeOutputMaterial")
    black.node_tree.links.new(emit.outputs["Emission"], out.inputs["Surface"])
    scene.view_layers[0].material_override = black


def _bounds():
    pts = []
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH":
            pts.extend(obj.matrix_world @ Vector(c) for c in obj.bound_box)
    if not pts:
        return Vector((0, 0, 0))
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return (lo + hi) * 0.5


def _camera(meters):
    data = bpy.data.cameras.new("SilCam")
    data.type = "ORTHO"
    data.ortho_scale = meters
    cam = bpy.data.objects.new("SilCam", data)
    bpy.context.scene.collection.objects.link(cam)
    bpy.context.scene.camera = cam
    az = math.radians(AZIMUTH_DEG)
    el = math.radians(PITCH_DEG)
    direction = Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))
    center = _bounds()
    cam.location = center + direction * 100.0
    cam.rotation_euler = (-direction).to_track_quat("-Z", "Y").to_euler()
    data.clip_end = 400.0


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    out_dir, size, meters = argv[0], int(argv[1]), float(argv[2])
    os.makedirs(out_dir, exist_ok=True)
    for item in argv[3:]:
        asset_id, path = item.split("=", 1)
        _clear()
        _setup(size)
        bpy.ops.import_scene.gltf(filepath=path)
        _camera(meters)
        bpy.context.scene.render.filepath = os.path.join(out_dir, asset_id + ".png")
        bpy.ops.render.render(write_still=True)
        print("[silhouettes] %s" % asset_id)


if __name__ == "__main__":
    main()
