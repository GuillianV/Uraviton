# Makes jeu/art/arrivee.glb: one tall pole, and the flag that slides along it. The scene arrivee.tscn moves the flag.
# Blender: x to the right, y away from the player, z up. The foot of the pole is the origin; the flag has its origin on the axis of the pole, at its middle height.
# Command line, from the root: blender -b --python-exit-code 1 -P docs/artiste/modeles/arrivee.py -- [picture.png]
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, "/ressources/kaykit")
import kaykit as kk  # noqa: E402

TARGET = Path("jeu/art/arrivee.glb").resolve()
POLE_RADIUS_M = 0.25  # what the ball will touch: nothing is wider near the ground
POLE_TOP_M = 7.6
FLAG_LONG_M, FLAG_HIGH_M, FLAG_THICK_M = 3.0, 2.1, 0.09
FLAG_COLUMNS = 12
SHOWN_AT_M = 6.3
MAX_TRIANGLES = 1200


def plain_uv(obj: bpy.types.Object, light: dict[str, float]) -> None:
    """One plain colour for each face, like the layers of the trees: light says where in the cell, 0 at the top."""
    mesh = obj.data
    swatch_of = mesh.attributes[kk.SWATCH_ATTR]
    uv = mesh.uv_layers.active.data
    for face in mesh.polygons:
        name = kk.NAMES[swatch_of.data[face.index].value]
        cell = kk.PALETTE[name]
        for corner in face.loop_indices:
            uv[corner].uv = ((cell["col"] + 0.4) / kk.COLS, 1.0 - (cell["row"] + light[name]) / kk.ROWS)


def make_pole() -> bpy.types.Object:
    parts = [
        kk.cylinder(POLE_RADIUS_M, POLE_TOP_M + 1.0, 12, loc=(0, 0, POLE_TOP_M / 2 - 0.5), swatch="cream", bevel=0.03, name="mat"),
        kk.cylinder(0.36, 0.22, 12, loc=(0, 0, POLE_TOP_M), swatch="blue", bevel=0.05, name="bague"),
        kk.sphere(0.45, 2, loc=(0, 0, POLE_TOP_M + 0.45), swatch="yellow", name="boule"),
    ]
    pole = kk.finalize(kk.join(parts, "Mat"), "prop", origin=(0, 0, 0))
    plain_uv(pole, {"cream": 0.2, "blue": 0.6, "yellow": 0.5})
    return pole


def make_flag() -> bpy.types.Object:
    """A pennant with a blunt tip, cut in columns so that the shader of the game can wave it, and a star on both faces."""
    bm = bmesh.new()
    rows = []
    for i in range(FLAG_COLUMNS + 1):
        share = i / FLAG_COLUMNS
        half = FLAG_HIGH_M / 2 * (1 - 0.86 * share)
        x = share * FLAG_LONG_M
        rows.append([bm.verts.new((x, y, z)) for y, z in ((-FLAG_THICK_M / 2, -half), (-FLAG_THICK_M / 2, half), (FLAG_THICK_M / 2, half), (FLAG_THICK_M / 2, -half))])
    for a, b in zip(rows, rows[1:]):
        for k in range(4):
            bm.faces.new((a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k]))
    bm.faces.new(rows[0])
    bm.faces.new(rows[-1][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    cloth = kk._make(bm, "toile", "yellow", (0, 0, 0), (0, 0, 0), 0, "smooth", 40)
    points = []
    for i in range(10):
        reach = 0.56 if i % 2 == 0 else 0.26
        turn = math.pi / 2 + i * math.pi / 5
        points.append((reach * math.cos(turn), reach * math.sin(turn)))
    star = kk.extrude(points, FLAG_THICK_M + 0.06, loc=(1.0, 0, 0), swatch="blue", bevel=0, name="etoile")
    ring = [kk.cylinder(0.33, 0.2, 12, loc=(0, 0, z), swatch="blue", bevel=0.04, name="anneau") for z in (-0.88, 0.88)]
    flag = kk.finalize(kk.join([cloth, star, *ring], "Drapeau"), "prop", origin=(0, 0, 0))
    plain_uv(flag, {"yellow": 0.45, "blue": 0.6})
    return flag


def take_picture(target: str) -> None:
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 16
    scene.render.resolution_x, scene.render.resolution_y = 300, 480
    scene.view_settings.view_transform = "Standard"
    scene.world = bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.35, 0.5, 0.75, 1)
    sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN"))
    sun.data.energy = 3
    sun.rotation_euler = (math.radians(40), 0, math.radians(-35))
    camera = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    camera.location = (3, -15, 6)
    camera.rotation_euler = (Vector((0.8, 0, 4.0)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    for thing in (sun, camera):
        scene.collection.objects.link(thing)
    scene.camera = camera
    scene.render.filepath = target
    bpy.ops.render.render(write_still=True)


bpy.ops.wm.read_factory_settings(use_empty=True)
kk.begin("arrivee", size=3.0)
parts = [make_pole(), make_flag()]
total = sum(kk.report(part, "large_prop")["tris"] for part in parts)
print("TRIANGLES", total)
if total > MAX_TRIANGLES:
    raise SystemExit("trop de triangles")
for thing in bpy.context.view_layer.objects:
    thing.select_set(thing in parts)
bpy.ops.export_scene.gltf(filepath=str(TARGET), export_format="GLB", use_selection=True, export_apply=True)
if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1:
    parts[1].location.z = SHOWN_AT_M
    take_picture(sys.argv[sys.argv.index("--") + 1])
