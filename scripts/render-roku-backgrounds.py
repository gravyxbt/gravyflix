"""Create Gravyflix's three original fallback textures with Blender 5.3.

Run blender --background --factory-startup --python-exit-code 1 --python scripts/render-roku-backgrounds.py.
The editable scene and candidate PNGs go to dist/roku-art for inspection.
"""

from math import sin
from pathlib import Path

import bpy
from mathutils import Quaternion, Vector

if not bpy.app.background:
    raise RuntimeError("Run in background mode to preserve the open Blender project.")
bpy.ops.wm.read_factory_settings(use_empty=True)
s = bpy.context.scene
s.render.engine = "CYCLES"
s.cycles.samples = 38
s.cycles.use_denoising = True
s.cycles.max_bounces = 4
s.cycles.diffuse_bounces = 1
s.cycles.glossy_bounces = 3
s.render.image_settings.file_format = "PNG"
s.render.image_settings.color_mode = "RGB"
s.render.image_settings.color_depth = "8"
s.render.resolution_percentage = 100
s.render.threads_mode = "FIXED"
s.render.threads = 5
s.render.use_stamp = False
s.render.film_transparent = False
s.view_settings.view_transform = "AgX"
s.view_settings.look = "AgX - Medium High Contrast"
s.view_settings.exposure = 0
out = Path(__file__).resolve().parents[1] / "dist" / "roku-art"
out.mkdir(parents=True, exist_ok=True)
world = bpy.data.worlds.new("Midnight")
s.world = world
world.node_tree.nodes["Background"].inputs[0].default_value = (0.009, 0.0095, 0.016, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.65
unit = 0.09


def lacquer(name, base, metal, rough, coat=0):
    mat = bpy.data.materials.new(name)
    shader = mat.node_tree.nodes.get("Principled BSDF")
    for field, value in [
        ("Base Color", (*base, 1)),
        ("Metallic", metal),
        ("Roughness", rough),
        ("Coat Weight", coat),
        ("Coat Roughness", 0.17),
    ]:
        shader.inputs[field].default_value = value
    return mat


film = lacquer("Oxblood acetate", (0.24, 0.01, 0.014), 0.42, 0.32, 0.3)
rim = lacquer("Cut edge", (0.47, 0.048, 0.024), 0.57, 0.25, 0.28)
frame = lacquer("Emulsion", (0.049, 0.008, 0.013), 0.35, 0.29, 0.55)
stripe = lacquer("Sound track", (0.67, 0.12, 0.05), 0.65, 0.22, 0.14)


def loop(name, ctrl, span, turn):
    # A uniform arclength sweep preserves the perforation pitch around each bend.
    pts = [Vector(p) for p in ctrl]
    rail = [pts[0]]
    dist = [0]
    for i in range(len(pts) - 1):
        a, b, c, d = [pts[max(0, min(k, len(pts) - 1))] for k in [i - 1, i, i + 1, i + 2]]
        for n in range(1, 121):
            t = n / 120
            pos = 0.5 * (
                2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (-a + 3 * b - 3 * c + d) * t * t * t
            )
            dist.append(dist[-1] + (pos - rail[-1]).length)
            rail.append(pos)
    verts = []
    faces = []
    mats = []
    current = 1
    holes = int(dist[-1] / (span * 0.14))
    lines = [-0.5, -0.485, -0.46, -0.398, -0.37, -0.358, -0.35, 0.35, 0.358, 0.37, 0.398, 0.46, 0.485, 0.5]
    for j in range(holes * 2 + 1):
        pos = dist[-1] * j / (holes * 2)
        while current + 1 < len(rail) and dist[current] < pos:
            current += 1
        t = (pos - dist[current - 1]) / (dist[current] - dist[current - 1])
        center = rail[current - 1].lerp(rail[current], t)
        tangent = (rail[current] - rail[current - 1]).normalized()
        up = tangent.cross(Vector((0, -1, 0))).normalized()
        direction = Quaternion(tangent, turn(pos / dist[-1])) @ up
        for value in lines:
            verts.append(tuple((center + direction * value * span) * unit))
        count = len(lines)
        if j == 0:
            continue
        for k in range(count - 1):
            if k in (2, 10) and j % 2:
                continue
            sides = k in (0, 12)
            idx = (j - 1) * count + k
            faces.append((idx, idx + 1, idx + 1 + count, idx + count))
            if k == 6 and j % 10 != 0:
                material = 2
            elif k == 4:
                material = 3
            elif sides:
                material = 1
            else:
                material = 0
            mats.append(material)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    for mat in [film, rim, frame, stripe]:
        mesh.materials.append(mat)
    for face, idx in zip(mesh.polygons, mats):
        face.material_index = idx
        face.use_smooth = True
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    s.collection.objects.link(obj)
    mod = obj.modifiers.new("Acetate thickness", "SOLIDIFY")
    mod.thickness = 0.013 * unit
    mod = obj.modifiers.new("Soft highlights", "BEVEL")
    mod.width = 0.005 * unit
    mod.segments = 2
    mod.angle_limit = 0.48
    return obj


loop(
    "Film original",
    [
        (-9, 3, -1),
        (-4, 2, -1.6),
        (-1, 1, -0.72),
        (1.9, -0.7, 0.97),
        (3.47, -0.45, 1.1),
        (3.9, 0.88, 0.28),
        (2.98, 2, -0.48),
        (1.4, 1.9, -0.78),
        (0.44, 0.98, -1.18),
        (1.84, -1.6, -1.44),
        (5, -2, -0.5),
        (8, -2, 1.4),
    ],
    1.57,
    lambda t: 0.68 * sin(t * 7.6 - 2.9) + 0.32,
)
loop(
    "Distant loop",
    [(-8, 5, 4), (-3, 4.3, 2), (-1.2, 5, 1.1), (1.6, 5, 0.37), (4.5, 4.5, 1.0), (6, 3, 2.6), (7, 2, 6)],
    1.28,
    lambda t: 0.94 * sin(t * 4) - 0.44,
)
loop(
    "Foreground",
    [(-8, -4, -0.5), (-2.8, -4.6, -2.8), (0.8, -4.3, -2.55), (3.7, -3.9, -1.5), (6, -2.8, 1.25), (8, -2, 2)],
    1.34,
    lambda t: 1.1 - 0.27 * sin(t * 4),
)


def orient(obj, focus):
    obj.rotation_euler = (Vector(focus) * unit - obj.location).to_track_quat("-Z", "Y").to_euler()


def light(name, pos, focus, size, power, color, width):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = power * unit * unit
    data.color = color
    data.shape = "RECTANGLE"
    data.size = size * unit
    data.size_y = width * unit
    obj = bpy.data.objects.new(name, data)
    s.collection.objects.link(obj)
    obj.location = Vector(pos) * unit
    orient(obj, focus)


light("Ember", (3.1, 0.8, 4), (2, 0, 0), 4, 520, (1, 0.285, 0.112), 0.45)
light("Projector", (1.2, -0.85, 3.8), (2, -1, 0), 2.3, 350, (1, 0.9, 0.85), 0.52)
light("Front", (3, -5, 2), (2, -1, 0), 0.4, 135, (1, 0.25, 0.15), 3)
light("Kicker", (5.5, 1, 0.1), (1, 1, 0.5), 2, 385, (1, 0.03, 0.02), 3)
light("Cold edge", (-2, -2, 2.7), (0, 0, 0), 2, 210, (0.34, 0.5, 0.98), 0.38)
light("Lower edge", (2, -1, -3), (1, 1.5, 0.5), 2.6, 155, (1, 0.14, 0.08), 0.27)
cam = bpy.data.cameras.new("Camera")
camera = bpy.data.objects.new("Camera", cam)
s.collection.objects.link(camera)
s.camera = camera
cam.lens = 56
cam.clip_start = 0.005
cam.dof.use_dof = True


def render(name, size, pos, target, fstop, exposure):
    camera.location = Vector(pos) * unit
    orient(camera, target)
    cam.dof.focus_distance = (Vector((2, -0.65, 0.8)) * unit - camera.location).length
    cam.dof.aperture_fstop = fstop
    s.view_settings.exposure = exposure
    s.render.resolution_x, s.render.resolution_y = size
    s.render.filepath = str(out / (name + ".png"))
    bpy.ops.render.render(write_still=True)


profiles = {
    "hero": ("hero-fallback", (960, 432), (0, -14, 1.8), (0, 0, 0.04), 1.18, -0.06),
    "card": ("card-fallback", (208, 118), (2.4, -10, 1.1), (1.66, 0, 0.1), 3.0, -0.58),
    "wall": ("atmosphere", (640, 360), (-4, -13, 5), (-1.08, 0.5, 0.4), 0.8, -3.55),
}
for settings in profiles.values():
    render(*settings)

# The editable scene travels with the channel. Keep later renders beside
# that copy even when it is opened on a different machine.
s.render.filepath = "//atmosphere.png"
bpy.ops.wm.save_as_mainfile(filepath=str(out / "Gravyflix-film.blend"), relative_remap=False)
