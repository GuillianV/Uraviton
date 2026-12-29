# Makes jeu/art/arrivee.glb: two checked banners on posts, and a big cup on its base. The scene arrivee.tscn puts them in place.
# Blender: x to the right, y away from the player, z up. Every part has its origin where the game moves it from.
# Command line, from the root: blender -b --python-exit-code 1 -P docs/artiste/modeles/arrivee.py -- [picture.png]
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, "/ressources/kaykit")
import kaykit as kk  # noqa: E402

TARGET = Path("jeu/art/arrivee.glb").resolve()
SQUARE_M = 0.6
SQUARES = (3, 6)  # across, down
CLOTH_LEFT, CLOTH_TOP, CLOTH_THICK = 0.22, 5.5, 0.08
MAX_TRIANGLES = 5000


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


def make_ring(radius: float, thick: float, loc: tuple, scale: tuple, swatch: str, name: str) -> bpy.types.Object:
    """A thick ring in the plane x z, for the handles."""
    around, section = 12, 6
    bm = bmesh.new()
    rows = []
    for i in range(around):
        turn = 2 * math.pi * i / around
        rows.append([])
        for j in range(section):
            tilt = 2 * math.pi * (j + 0.5) / section
            reach = radius + thick * math.cos(tilt)
            rows[i].append(bm.verts.new((reach * math.cos(turn) * scale[0], thick * math.sin(tilt) * scale[1], reach * math.sin(turn) * scale[2])))
    for i in range(around):
        for j in range(section):
            after_i, after_j = (i + 1) % around, (j + 1) % section
            bm.faces.new((rows[i][j], rows[after_i][j], rows[after_i][after_j], rows[i][after_j]))
    return kk._make(bm, name, swatch, loc, (0, 0, 0), 0, "smooth", 180)


def make_post() -> bpy.types.Object:
    base = kk.lathe([(0.3, -1.1), (0.55, -0.75), (0.62, 0.0), (0.62, 0.35), (0.45, 0.55)], 8, swatch="stone_light", bevel=0.05, name="pied")
    band = kk.cylinder(0.68, 0.24, 8, loc=(0, 0, 0.1), swatch="blue", bevel=0.05, name="bague")
    pole = kk.cylinder(0.16, 5.6, 8, loc=(0, 0, 3.2), swatch="yellow", bevel=0.03, name="mat")
    arm = kk.box((2.15, 0.22, 0.22), loc=(0.98, 0, CLOTH_TOP + 0.06), swatch="yellow", bevel=0.04, name="bras")
    knob = kk.sphere(0.3, 2, loc=(0, 0, 6.1), swatch="yellow", name="boule")
    return kk.finalize(kk.join([base, band, pole, arm, knob], "Mat"), "prop", origin=(0, 0, 0))


def make_cloth() -> bpy.types.Object:
    """Fine enough for the shader of the game to wave it. Two faces, closed on the sides."""
    across, down = SQUARES[0] * 2, SQUARES[1] * 2
    step = SQUARE_M / 2
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    size = Vector((across * step, CLOTH_THICK, down * step))
    middle = Vector((CLOTH_LEFT + size.x / 2, 0, CLOTH_TOP - size.z / 2))
    for vertex in bm.verts:
        vertex.co = Vector(vertex.co[i] * size[i] for i in range(3)) + middle
    for axis, count, start in ((0, across, CLOTH_LEFT), (2, down, CLOTH_TOP - size.z)):
        normal = Vector((axis == 0, 0, axis == 2))
        for cut in range(1, count):
            bmesh.ops.bisect_plane(bm, geom=[*bm.verts, *bm.edges, *bm.faces], plane_co=normal * (start + cut * step), plane_no=normal)
    cloth = kk._make(bm, "Toile", "cream", (0, 0, 0), (0, 0, 0), 0, "smooth", 40)

    def is_dark(centre: Vector, _normal: Vector) -> bool:
        column = min(int((centre.x - CLOTH_LEFT) / SQUARE_M), SQUARES[0] - 1)
        row = min(int((CLOTH_TOP - centre.z) / SQUARE_M), SQUARES[1] - 1)
        return (column + row) % 2 == 0

    kk.paint(cloth, "iron", where=is_dark)
    kk.finalize(cloth, "prop", origin=(0, 0, 0))
    plain_uv(cloth, {"cream": 0.12, "iron": 0.12})
    return cloth


def make_base() -> bpy.types.Object:
    parts = [
        kk.lathe([(0.9, -1.6), (1.9, -0.9), (2.2, 0.0), (2.2, 0.45), (2.08, 0.57)], 12, swatch="stone_light", bevel=0.06, name="bas"),
        kk.cylinder(2.27, 0.28, 12, loc=(0, 0, 0.1), swatch="blue", bevel=0.05, name="bague"),
        kk.cylinder(1.5, 0.6, 12, loc=(0, 0, 0.8), swatch="stone_light", bevel=0.1, name="haut"),
    ]
    return kk.finalize(kk.join(parts, "Socle"), "prop", origin=(0, 0, 0))


def make_cup() -> bpy.types.Object:
    outside = [(0.85, 0.0), (0.85, 0.22), (0.62, 0.38), (0.3, 0.55), (0.24, 0.8), (0.4, 0.92), (0.4, 1.06), (0.28, 1.16),
               (0.75, 1.4), (1.1, 1.8), (1.27, 2.35), (1.32, 2.85), (1.48, 2.95), (1.48, 3.12), (1.36, 3.2)]
    inside = [(1.2, 3.1), (1.1, 2.6), (0.8, 2.05), (0.0, 1.9)]
    body = kk.lathe(outside + inside, 12, swatch="yellow", cap_top=False, name="corps")
    kk.paint(body, "gold", where=lambda centre, normal: centre.z > 1.8 and normal.xy.dot(centre.xy) < 0 or (normal.z > 0.9 and centre.xy.length < 0.8 and centre.z > 1.5))
    kk.paint(body, "blue", where=lambda centre, _normal: centre.z < 0.23)
    handles = [make_ring(0.52, 0.15, (side * 1.42, 0, 2.2), (0.85, 1.0, 1.15), "yellow", "anse") for side in (-1, 1)]
    points = []
    for i in range(10):
        reach = 0.56 if i % 2 == 0 else 0.27
        turn = math.pi / 2 + i * math.pi / 5
        points.append((reach * math.cos(turn), reach * math.sin(turn)))
    star = kk.extrude(points, 0.3, loc=(0, -1.2, 2.25), rot=(-10, 0, 0), swatch="cream", bevel=0.04, name="etoile")
    return kk.finalize(kk.join([body, *handles, star], "Coupe"), "prop", origin=(0, 0, 0))


def take_picture(target: str) -> None:
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.render.resolution_x = scene.render.resolution_y = 640
    scene.view_settings.view_transform = "Standard"
    scene.world = bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.35, 0.5, 0.75, 1)
    sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN"))
    sun.data.energy = 3
    sun.rotation_euler = (math.radians(40), 0, math.radians(-35))
    camera = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    camera.location = (3, -17, 6)
    camera.rotation_euler = (Vector((0, 0, 2.3)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    for thing in (sun, camera):
        scene.collection.objects.link(thing)
    scene.camera = camera
    scene.render.filepath = target
    bpy.ops.render.render(write_still=True)


bpy.ops.wm.read_factory_settings(use_empty=True)
kk.begin("arrivee", size=3.0)
parts = [make_post(), make_cloth(), make_base(), make_cup()]
total = 0
for part in parts:
    count = kk.report(part, "large_prop")["tris"]
    total += count * (2 if part.name in ("Mat", "Toile") else 1)  # the game shows two banners
print("TRIANGLES", total)
if total > MAX_TRIANGLES:
    raise SystemExit("trop de triangles")
for thing in bpy.context.view_layer.objects:
    thing.select_set(thing in parts)
bpy.ops.export_scene.gltf(filepath=str(TARGET), export_format="GLB", use_selection=True, export_apply=True)
if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1:
    parts[3].location.z = 1.1
    for part, copy_x in ((parts[0], -4.5), (parts[1], -4.5)):
        other = part.copy()
        bpy.context.scene.collection.objects.link(other)
        part.location.x = 4.5
        other.matrix_world = Matrix.Translation((copy_x, 0, 0)) @ Matrix.Rotation(math.pi, 4, "Z")
    take_picture(sys.argv[sys.argv.index("--") + 1])
