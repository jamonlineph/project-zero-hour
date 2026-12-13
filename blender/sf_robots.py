"""China's robot squad (P3-26e1): three armed four-legged robots, our own
design from generic legged-robot anatomy: a flat armored body on four
jointed legs, a sensor head with a camera strip at the front (-Y), and a
small gun on a mount on its back.

The squad has a rig of its own ("robot_rig") with the same animation names
as the soldiers' rig (sf_rig.ANIMATIONS), so the game's InfantryAnimator
drives it like any infantry squad:

    r{i}_body        root of robot i (bobs, crouches, falls over)
      r{i}_leg_{j}   leg j (0, 1 front; 2, 3 back), swings fore and aft

Parts are separate low-poly meshes parented to their bone (rigid binding).
Diagonal legs move together, the way a four-legged walker trots. Team color
runs along each robot's back, the part the RTS camera sees. The first
robot's gun carries muzzle_0, where the squad's shots start.
"""

import math

import bpy
from mathutils import Vector

import sf_rig
from sf_common import box, chamfer_box, cylinder, empty

LEGS = ((-1, -1), (1, -1), (-1, 1), (1, 1))   # (side, front/back) per leg


def _bone(i, part):
    return "r%d_%s" % (i, part)


def _dims(s):
    return {"body_l": 0.95 * s, "body_w": 0.42 * s, "body_h": 0.26 * s, "hip_z": 0.62 * s}


def _build_rig(origins, s):
    data = bpy.data.armatures.new("robot_rig")
    arm = bpy.data.objects.new("robot_rig", data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    d = _dims(s)
    for i, (ox, oy) in enumerate(origins):
        body = data.edit_bones.new(_bone(i, "body"))
        body.head = Vector((ox, oy, d["hip_z"]))
        body.tail = Vector((ox, oy, d["hip_z"] + 0.3 * s))
        for j, (sx, sy) in enumerate(LEGS):
            leg = data.edit_bones.new(_bone(i, "leg_%d" % j))
            hx, hy = ox + sx * d["body_w"] * 0.55, oy + sy * d["body_l"] * 0.38
            leg.head = Vector((hx, hy, d["hip_z"]))
            leg.tail = Vector((hx, hy, 0.05 * s))
            leg.use_connect = False
            leg.parent = body
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def _robot(i, ox, oy, s, m, arm):
    d = _dims(s)
    body_l, body_w, body_h, hip_z = d["body_l"], d["body_w"], d["body_h"], d["hip_z"]
    body = chamfer_box(f"robot_{i}_body", (body_w, body_l, body_h), (ox, oy, hip_z + body_h / 2), m["body"], 0.04 * s)
    box(f"robot_{i}_team_back", (body_w * 0.5, body_l * 0.7, 0.03 * s), (ox, oy + body_l * 0.05, hip_z + body_h + 0.015 * s), m["team"], body)
    # Sensor head with a dark visor and a camera strip.
    head_y = oy - body_l / 2 - 0.1 * s
    head = chamfer_box(f"robot_{i}_head", (body_w * 0.7, 0.26 * s, 0.18 * s), (ox, head_y, hip_z + body_h * 0.65), m["accent"], 0.03 * s, body)
    box(f"robot_{i}_visor", (body_w * 0.6, 0.03 * s, 0.07 * s), (ox, head_y - 0.13 * s, hip_z + body_h * 0.7), m["glass"], head)
    # A small gun on a mount on its back, and an antenna.
    mount_z = hip_z + body_h + 0.08 * s
    box(f"robot_{i}_gun_mount", (0.14 * s, 0.18 * s, 0.14 * s), (ox, oy + body_l * 0.05, mount_z), m["metal"], body)
    gun_l = 0.55 * s
    gun = box(f"robot_{i}_gun", (0.06 * s, gun_l, 0.06 * s), (ox, oy + body_l * 0.05 - gun_l / 2, mount_z + 0.07 * s), m["dark"], body)
    if i == 0:
        empty("muzzle_0", (ox, oy + body_l * 0.05 - gun_l, mount_z + 0.07 * s), parent=gun)
    cylinder(f"robot_{i}_antenna", 0.012 * s, 0.4 * s, (ox + body_w * 0.3, oy + body_l * 0.4, hip_z + body_h + 0.2 * s), m["metal"], segments=4, parent=body)
    sf_rig.attach(body, arm, _bone(i, "body"))
    # Four legs: the upper part leans back from the hip, the lower part forward to the foot.
    knee_z = hip_z * 0.5
    for j, (sx, sy) in enumerate(LEGS):
        hx, hy = ox + sx * body_w * 0.55, oy + sy * body_l * 0.38
        thigh = box(f"robot_{i}_thigh_{j}", (0.08 * s, 0.1 * s, hip_z - knee_z), (hx, hy + 0.06 * s, (hip_z + knee_z) / 2), m["accent"])
        box(f"robot_{i}_shin_{j}", (0.07 * s, 0.08 * s, knee_z), (hx, hy - 0.04 * s, knee_z / 2), m["metal"], thigh)
        cylinder(f"robot_{i}_knee_{j}", 0.06 * s, 0.1 * s, (hx, hy + 0.01 * s, knee_z), m["dark"], axis="X", segments=8, parent=thigh)
        box(f"robot_{i}_foot_{j}", (0.1 * s, 0.14 * s, 0.04 * s), (hx, hy - 0.05 * s, 0.02 * s), m["dark"], thigh)
        sf_rig.attach(thigh, arm, _bone(i, "leg_%d" % j))


# --- Poses ------------------------------------------------------------------
# {part: (rot_x, rot_y, rot_z, lift)} in degrees and meters, as in sf_rig:
# "body" or "leg_N". A positive X rotation tips a part forward (-Y); lift
# moves the body along its bone, which points up.

def _trot(t, phase, swing, bob):
    w = sf_rig._wave(t, phase)
    p = {"body": (0, 0, 0, bob * abs(w))}
    for j in range(4):
        diagonal = 1 if j in (0, 3) else -1
        p["leg_%d" % j] = (swing * w * diagonal, 0, 0, 0)
    return p


def _crouch(dip, pitch=0.0):
    p = {"body": (pitch, 0, 0, -dip)}
    for j, (_, sy) in enumerate(LEGS):
        p["leg_%d" % j] = (-sy * dip * 120, 0, 0, 0)   # legs spread fore and aft as it drops
    return p


def pose_idle(t, phase):
    return {"body": (1.0 * sf_rig._wave(t, phase), 0, 0, 0.01 * sf_rig._wave(t, phase + 0.25))}


def pose_aim(t, phase):
    return _crouch(0.06, 3 + 0.6 * sf_rig._wave(t, phase))


def pose_fire(t, phase):
    kick = math.exp(-t * 10.0) * 5.0   # recoil right after the shot, then settle
    return _crouch(0.06, 3 - kick)


def pose_prone(t, phase):
    return _crouch(0.25, 0.5 * sf_rig._wave(t, phase))


def pose_death_1(t, phase):
    """Rolls over onto its side."""
    k = sf_rig._ease(min(1.0, t / 0.7))
    p = {"body": (0, 0, 85 * k, -0.35 * k)}
    for j in range(4):
        p["leg_%d" % j] = (25 * k * (1 if j % 2 else -1), 0, 0, 0)
    return p


def pose_death_2(t, phase):
    """Its legs give way and it drops nose first."""
    k = sf_rig._ease(min(1.0, t / 0.8))
    p = _crouch(0.42 * k, 28 * k)
    return p


def pose_enter_building(t, phase):
    p = _trot(t * 2.0, phase, 22, 0.0)
    p["body"] = (6 * min(1.0, t * 3), 0, 0, -0.08 * min(1.0, t * 3))
    return p


POSES = {
    "idle": pose_idle,
    "walk": lambda t, phase: _trot(t, phase, 22, 0.03),
    "run": lambda t, phase: _trot(t, phase, 34, 0.05),
    "aim": pose_aim, "fire": pose_fire, "prone": pose_prone,
    "death_1": pose_death_1, "death_2": pose_death_2, "enter_building": pose_enter_building,
}


def _add_animations(arm, robots):
    bpy.context.scene.render.fps = sf_rig.FPS
    arm.animation_data_create()
    parts = ["body"] + ["leg_%d" % j for j in range(4)]
    for name, (seconds, loops) in sf_rig.ANIMATIONS.items():
        action = bpy.data.actions.new(name)
        action.use_fake_user = True
        arm.animation_data.action = action
        frames = max(2, int(round(seconds * sf_rig.FPS)))
        samples = 12 if loops else 10
        for k in range(samples + 1):
            t = k / samples
            frame = 1 + round(t * frames)
            for i in range(robots):
                pose = POSES[name](t, (i * 0.37) % 1.0)
                for part in parts:
                    pb = arm.pose.bones[_bone(i, part)]
                    pb.rotation_mode = "XYZ"
                    rx, ry, rz, lift = pose.get(part, (0, 0, 0, 0))
                    pb.rotation_euler = (math.radians(rx), math.radians(ry), math.radians(rz))
                    pb.location = (0.0, lift, 0.0)
                    pb.keyframe_insert("rotation_euler", frame=frame)
                    pb.keyframe_insert("location", frame=frame)
        track = arm.animation_data.nla_tracks.new()
        track.name = name
        track.strips.new(name, 1, action)
        arm.animation_data.action = None
    for pb in arm.pose.bones:   # rest pose for icons and the export's default
        pb.rotation_euler = (0.0, 0.0, 0.0)
        pb.location = (0.0, 0.0, 0.0)


def robots(spec, palette):
    """A squad of `figures` legged robots in a loose wedge (default 3)."""
    from sf_generators import _materials
    m = _materials(spec, palette)
    s = spec.get("scale", 1.0)
    n = spec.get("figures", 3)
    spots = [(0.0, -0.7), (-1.0, 0.6), (1.0, 0.6), (0.0, 1.6)]
    origins = [(spots[i % len(spots)][0] * s, spots[i % len(spots)][1] * s) for i in range(n)]
    arm = _build_rig(origins, s)
    for i, (ox, oy) in enumerate(origins):
        _robot(i, ox, oy, s, m, arm)
    _add_animations(arm, n)
