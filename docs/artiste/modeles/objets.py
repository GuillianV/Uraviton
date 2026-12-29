# Makes the eight things placed around the path: jeu/art/objets/*.glb, and couleurs.png, the one small picture they all share.
# Trees start from the scripts of the user (/ressources/kaykit/foret_ruines), read there, never copied here.
# Blender: x to the right, -y towards the player, z up, the ground at z 0. A foot goes under the ground, so nothing floats.
# Command line, from the root: blender -b --python-exit-code 1 -P docs/artiste/modeles/objets.py -- [picture.png]
import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

TREES_DIR = Path("/ressources/kaykit/foret_ruines")
TARGET_DIR = Path("jeu/art/objets").resolve()
MAX_TRIANGLES = 5000
CELL_PX = (8, 64)


def read_functions(name: str, end: str) -> str:
    text = (TREES_DIR / name).read_text(encoding="utf-8")
    return text[: text.index(end)]


bpy.ops.wm.read_factory_settings(use_empty=True)
__file__ = str(TREES_DIR / "chene.py")  # their first lines look for kaykit.py from here
exec(read_functions("chene.py", "\nfor o in list(bpy.data.objects):"))  # kk, pine(), pad(), oak(), set_group(), uv_groups()


def finish(parts: list, name: str, light: dict[str, float]) -> bpy.types.Object:
    """Joins, then gives each face one plain colour: light says where in the cell, 0 at the top."""
    obj = kk.finalize(kk.join(parts, name), "prop", origin=(0, 0, 0))
    mesh = obj.data
    swatch_of = mesh.attributes[kk.SWATCH_ATTR]
    uv = mesh.uv_layers.active.data
    for face in mesh.polygons:
        swatch = kk.NAMES[swatch_of.data[face.index].value]
        cell = kk.PALETTE[swatch]
        for corner in face.loop_indices:
            uv[corner].uv = ((cell["col"] + 0.5) / kk.COLS, 1.0 - (cell["row"] + light[swatch]) / kk.ROWS)
    return obj


def make_bush() -> bpy.types.Object:
    """Three pads of the oak, without a trunk, their rims in the ground."""
    rnd = random.Random(31)
    parts, bias = [], {}
    pads = ((0, 0, 0.1, 1.5, 1.75, "leaf", 0.0), (1.35, -0.35, 0.0, 1.05, 1.15, "emerald", -0.1), (-1.25, -0.5, 0.0, 1.15, 1.3, "leaf", -0.12))
    for i, (x, y, z, radius, height, swatch, shade) in enumerate(pads):
        parts.append(set_group(pad(rnd, x, y, z, radius, height, 6, 0.2, swatch, f"touffe{i}"), 10 + i))
        bias[10 + i] = shade
    obj = kk.join(parts, "buisson")
    obj.data.transform(Matrix.Scale(0.62, 4))
    kk.finalize(obj, "organic", origin=(0, 0, 0))
    uv_groups(obj, bias, solid=set(bias))
    return obj


def make_stone(seed: int, size: tuple, place: tuple) -> bpy.types.Object:
    """A lump with a few flat cuts, as a split rock."""
    rnd = random.Random(seed)
    shift = Vector(rnd.uniform(-50, 50) for _ in range(3))
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
    for vertex in bm.verts:
        vertex.co *= 1.0 + 0.3 * noise.noise(vertex.co * 1.1 + shift)
    for _ in range(9):
        normal = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.1, 1))).normalized()
        reach = rnd.uniform(0.66, 0.84)
        for vertex in bm.verts:
            over = vertex.co.dot(normal) - reach
            if over > 0:
                vertex.co -= normal * over
    for vertex in bm.verts:
        vertex.co = Vector((vertex.co.x * size[0], vertex.co.y * size[1], max(vertex.co.z, -0.35) * size[2]))
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(4), verts=bm.verts, edges=bm.edges)
    return kk._make(bm, "pierre", "stone", place, (0, 0, 0), 0, "auto", 30)


def make_rock() -> bpy.types.Object:
    parts = [set_group(make_stone(5, (1.35, 1.1, 1.25), (0, 0, 0.25)), 1), set_group(make_stone(8, (0.75, 0.7, 0.65), (1.35, -0.55, 0.1)), 2)]
    obj = kk.finalize(kk.join(parts, "rocher"), "organic", origin=(0, 0, 0))
    uv_groups(obj, {1: -0.12, 2: -0.2}, t0=0.7, slope=0.3)
    return obj


def make_foot(x: float) -> bpy.types.Object:
    return kk.lathe([(0.2, -0.5), (0.36, -0.2), (0.4, 0.0), (0.4, 0.22), (0.28, 0.36)], 8, loc=(x, 0, 0), swatch="stone_light", bevel=0.04, name="pied")


def make_pennant() -> bpy.types.Object:
    parts = [
        make_foot(0),
        kk.cylinder(0.1, 3.7, 8, loc=(0, 0, 1.95), swatch="cream", bevel=0.02, name="mat"),
        kk.sphere(0.2, 2, loc=(0, 0, 3.85), swatch="blue", name="boule"),
        kk.extrude([(0.05, 3.6), (1.95, 2.95), (0.05, 2.3)], 0.12, swatch="yellow", bevel=0.03, name="toile"),
        kk.extrude([(0.03, 3.68), (0.42, 3.55), (0.42, 2.35), (0.03, 2.22)], 0.18, swatch="blue", bevel=0.03, name="bande"),
    ]
    return finish(parts, "fanion", {"stone_light": 0.2, "cream": 0.12, "blue": 0.45, "yellow": 0.36})


def arrow_points(grow: float) -> list[tuple[float, float]]:
    """An arrow to the right, 3 m long, its middle at x 0, z 2.1. grow pushes its outline out."""
    slope = grow * 1.45
    half = [(-1.5 - grow, 0.42 + grow), (0.2 - grow, 0.42 + grow), (0.2 - grow, 1.05 + slope), (1.5 + slope, 0.0)]
    return [(x, 2.1 + z) for x, z in half] + [(x, 2.1 - z) for x, z in reversed(half[:-1])]


def make_arrow() -> bpy.types.Object:
    """The same on both sides: turned by half, it points to the left."""
    parts = [
        make_foot(-0.75), make_foot(0.55),
        *(kk.cylinder(0.12, 2.0, 8, loc=(x, 0, 1.0), swatch="cream", bevel=0.02, name="poteau") for x in (-0.75, 0.55)),
        kk.extrude(arrow_points(0.17), 0.24, swatch="blue", bevel=0.05, name="fond"),
        kk.extrude(arrow_points(0.0), 0.4, swatch="yellow", bevel=0.05, name="fleche"),
    ]
    return finish(parts, "fleche", {"stone_light": 0.2, "cream": 0.12, "blue": 0.62, "yellow": 0.42})


def make_bend() -> bpy.types.Object:
    """A panel of three chevrons, high enough to be read over a wall of 0.8 m, to repeat along the outside of a bend. Turned by half, it points to the left."""
    parts = [make_foot(-1.2), make_foot(1.2)]
    parts += [kk.cylinder(0.12, 1.5, 8, loc=(x, 0, 0.75), swatch="cream", bevel=0.02, name="poteau") for x in (-1.2, 1.2)]
    parts.append(kk.box((3.6, 0.24, 1.3), loc=(0, 0, 1.85), swatch="blue", bevel=0.08, name="fond"))
    for x in (-1.12, 0.0, 1.12):
        chevron = [(-0.42, 0.46), (0.0, 0.46), (0.42, 0.0), (0.0, -0.46), (-0.42, -0.46), (0.0, 0.0)]
        parts.append(kk.extrude([(x + px, 1.85 + pz) for px, pz in chevron], 0.36, swatch="yellow", bevel=0.03, name="chevron"))
    return finish(parts, "virage", {"stone_light": 0.2, "cream": 0.12, "blue": 0.62, "yellow": 0.42})


def make_striped_bar(width: float, z: float) -> bpy.types.Object:
    """A thick bar cut by slanted planes: one colour for each slice."""
    bar = kk.box((width, 0.3, 0.52), loc=(0, 0, z), swatch="yellow", bevel=0.07, name="barre")
    bm = bmesh.new()
    bm.from_mesh(bar.data)
    normal, stripe = Vector((1, 0, -1)).normalized(), 0.36
    count = math.ceil(width / stripe / 2) + 1
    for i in range(-count, count + 1):
        bmesh.ops.bisect_plane(bm, geom=[*bm.verts, *bm.edges, *bm.faces], plane_co=Vector((0, 0, z)) + normal * i * stripe, plane_no=normal)
    bm.to_mesh(bar.data)
    bm.free()
    return kk.paint(bar, "iron", where=lambda centre, _normal: math.floor((centre - Vector((0, 0, z))).dot(normal) / stripe) % 2 == 0) or bar


def make_barrier() -> bpy.types.Object:
    parts = [make_foot(-1.35), make_foot(1.35)]
    parts += [kk.box((0.3, 0.42, 1.45), loc=(x, 0, 0.72), swatch="cream", bevel=0.05, name="poteau") for x in (-1.35, 1.35)]
    parts.append(make_striped_bar(3.6, 1.05))
    return finish(parts, "barriere", {"stone_light": 0.2, "cream": 0.12, "iron": 0.1, "yellow": 0.42})


def save_colours() -> None:
    """The cells of the palette, redrawn: eight pixels wide are enough for a gradient."""
    wide, tall = kk.COLS * CELL_PX[0], kk.ROWS * CELL_PX[1]
    pixels = [0.0, 0.0, 0.0, 1.0] * (wide * tall)
    for cell in kk.PALETTE.values():
        top, mid, bottom = ([int(cell[key][i : i + 2], 16) / 255 for i in (1, 3, 5)] for key in ("top", "mid", "bottom"))
        for row in range(CELL_PX[1]):
            t = 2 * (row + 0.5) / CELL_PX[1]
            colour = [a + (b - a) * (t % 1.0) for a, b in (zip(top, mid) if t < 1 else zip(mid, bottom))]
            y = tall - 1 - (cell["row"] * CELL_PX[1] + row)
            for x in range(cell["col"] * CELL_PX[0], (cell["col"] + 1) * CELL_PX[0]):
                pixels[(y * wide + x) * 4 : (y * wide + x) * 4 + 3] = colour
    picture = bpy.data.images.new("couleurs", wide, tall)
    picture.pixels = pixels
    picture.filepath_raw = str(TARGET_DIR / "couleurs.png")
    picture.file_format = "PNG"
    picture.save()


def take_picture(objects: list, target: str) -> None:
    scene = bpy.context.scene
    for i, obj in enumerate(objects):
        obj.location = ((i % 4 - 1.5) * 5.6, -(i // 4) * 7.0, 0)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.render.resolution_x, scene.render.resolution_y = 1100, 760
    scene.view_settings.view_transform = "Standard"
    scene.world = bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.35, 0.5, 0.75, 1)
    sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN"))
    sun.data.energy = 3
    sun.rotation_euler = (math.radians(40), 0, math.radians(-35))
    camera = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    camera.location = (0, -30, 13)
    camera.rotation_euler = (Vector((0, -3, 1.6)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.lens = 42
    for thing in (sun, camera):
        scene.collection.objects.link(thing)
    scene.camera = camera
    scene.render.filepath = target
    bpy.ops.render.render(write_still=True)


kk.begin("objets", size=3.0)
objects = [
    pine("sapin", 0, seed=11, tiers=[(1.05, 1.55, 1.9), (1.95, 1.4, 1.5), (2.8, 1.3, 1.12), (3.65, 1.5, 0.84)],
         ramp=[("leaf", 0.0), ("leaf", -0.08), ("leaf", -0.3), ("olive", 0.08)], trunk_h=1.6, trunk_r=0.36, dead_from=3, mush=[], lean=(0.14, 0.06)),
    oak("chene", 0, 0, seed=1166, scale=0.8, crown_z=2.3, trunk_h=2.4, crown_r=1.45, n_side=6, n_top=2, top_R=2.0, trunk_r=0.5, tone=0.04,
        colors=[("leaf", 0.0, 2), ("leaf", -0.06, 1), ("emerald", -0.04, 2), ("emerald", 0.06, 1)]),
    make_bush(), make_rock(), make_pennant(), make_arrow(), make_bend(), make_barrier(),
]
TARGET_DIR.mkdir(exist_ok=True)
save_colours()
for obj in objects:
    count = kk.report(obj, verbose=False)["tris"]
    for other in bpy.context.view_layer.objects:
        other.select_set(other is obj)
    path = TARGET_DIR / f"{obj.name}.glb"
    # The game gives the material (objets.tres): no picture in the file.
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", use_selection=True, export_apply=True, export_image_format="NONE")
    print("OBJET", obj.name, count, "triangles", [round(size, 1) for size in obj.dimensions], path.stat().st_size, "octets")
    if count > MAX_TRIANGLES:
        raise SystemExit(f"{obj.name} : trop de triangles")
if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1:
    take_picture(objects, sys.argv[sys.argv.index("--") + 1])
