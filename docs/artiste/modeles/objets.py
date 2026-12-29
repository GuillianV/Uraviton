# Makes the ten things placed around the path: jeu/art/objets/*.glb, and couleurs.png, the one small picture they all share.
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


def make_stone(seed: int, size: tuple, place: tuple, detail=3) -> bpy.types.Object:
    """A lump with a few flat cuts, as a split rock."""
    rnd = random.Random(seed)
    shift = Vector(rnd.uniform(-50, 50) for _ in range(3))
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=detail, radius=1.0)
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


def make_loft(name: str, rings: list, swatch: str, shading="auto") -> bpy.types.Object:
    """One closed skin through rings of as many points, from the first to the last."""
    bm = bmesh.new()
    loops = [[bm.verts.new(point) for point in ring] for ring in rings]
    for low, high in zip(loops, loops[1:]):
        for i in range(len(low)):
            j = (i + 1) % len(low)
            bm.faces.new((low[i], low[j], high[j], high[i]))
    bm.faces.new(list(reversed(loops[0])))
    bm.faces.new(loops[-1])
    return kk._make(bm, name, swatch, (0, 0, 0), (0, 0, 0), 0, shading, 40)


def make_log(rnd: random.Random, start: tuple, end: tuple, radius: float, broken=False) -> bpy.types.Object:
    """A trunk without branches, its sawn ends pale. broken: its far end is torn, with blunt teeth."""
    sides = 9
    start, end = Vector(start), Vector(end)
    way = (end - start).normalized()
    across = way.orthogonal().normalized()
    other = way.cross(across)
    long = (end - start).length
    rings = []
    places = [(0.0, 0.8), (0.05, 1.0), (long * 0.35, rnd.uniform(0.9, 1.05)), (long * 0.7, rnd.uniform(0.9, 1.05)), (long - 0.05, 1.0), (long, 0.8)]
    swell = [rnd.uniform(0.92, 1.08) for _ in range(sides)]
    for k, (at, size) in enumerate(places):
        ring = []
        for i in range(sides):
            angle = 2 * math.pi * i / sides
            tooth = (0.09 if i % 3 == 0 else -0.05) * rnd.uniform(0.6, 1.2) if broken and k >= 4 else 0.0
            ring.append(start + way * (at + tooth) + (across * math.cos(angle) + other * math.sin(angle)) * radius * size * swell[i])
        rings.append(ring)
    if broken:
        rings.append([end - way * 0.18 + (point - end) * 0.35 for point in rings[-1]])
    log = make_loft("rondin", rings, "wood_dark")  # old wood: in the sun, bark turns coral, near the red of the ball, and gold turns the orange of a building site
    torn = long - 0.3 if broken else long - 0.03
    kk.paint(log, "beige", where=lambda centre, normal: (normal.dot(way) < -0.7 and (centre - start).dot(way) < 0.03) or (normal.dot(way) > 0.3 and (centre - start).dot(way) > torn))
    return log


WOOD_LIGHT = {"wood_dark": 0.05, "wood": 0.62, "beige": 0.12, "wood_light": 0.3, "leaf": 0.3}


def make_stump() -> bpy.types.Object:
    """Roots in the same skin as the trunk, a slanted cut with two rings."""
    rnd = random.Random(7)
    sides = 20
    shape = [(1.02, -0.45, 1.0), (0.86, -0.05, 1.0), (0.66, 0.22, 0.6), (0.57, 0.55, 0.2), (0.56, 0.95, 0.05), (0.5, 1.02, 0.0), (0.33, 1.02, 0.0), (0.27, 1.02, 0.0), (0.12, 1.02, 0.0)]
    bark = [(1.07 if i % 2 else 0.95) * rnd.uniform(0.97, 1.03) for i in range(sides)]
    rings = []
    for radius, z, roots in shape:
        ring = []
        for i in range(sides):
            angle = 2 * math.pi * i / sides
            reach = radius * (1.0 + 0.32 * roots * math.cos(5 * angle + 0.4)) * (bark[i] if z < 1.0 else 1.0)
            x, y = reach * math.cos(angle), reach * math.sin(angle)
            ring.append((x, y, z + (0.16 * y if z > 0.9 else 0.0)))
        rings.append(ring)
    stump = make_loft("souche", rings, "wood")
    kk.paint(stump, "beige", where=lambda centre, normal: normal.z > 0.8 and centre.z > 0.85)
    kk.paint(stump, "wood_light", where=lambda centre, normal: normal.z > 0.8 and centre.z > 0.85 and 0.27 < math.hypot(centre.x, centre.y) < 0.33)
    return finish([stump], "souche", WOOD_LIGHT)


def make_fence() -> bpy.types.Object:
    """3.2 m from end to end along x: repeat it every 3.2 m."""
    rnd = random.Random(3)
    parts = [make_log(rnd, (x, 0, -0.6), (x + lean, 0, 1.62), 0.17) for x, lean in ((-1.2, -0.04), (1.2, 0.05))]
    parts += [make_log(rnd, (-1.6, -0.16, 1.22), (1.6, -0.2, 1.3), 0.12), make_log(rnd, (-1.6, -0.2, 0.62), (1.6, -0.16, 0.55), 0.12)]
    return finish(parts, "cloture", WOOD_LIGHT)


def make_broken_fence() -> bpy.types.Object:
    """The end of a fence, before a hole on the side of x+: a leaning post, a torn rail, another one hanging."""
    rnd = random.Random(4)
    parts = [make_log(rnd, (-1.2, 0, -0.6), (-1.24, 0, 1.62), 0.17), make_log(rnd, (0.75, 0, -0.6), (1.3, 0.05, 1.5), 0.17)]
    parts += [make_log(rnd, (-1.6, -0.18, 1.24), (2.0, -0.18, 1.32), 0.12, broken=True), make_log(rnd, (-1.6, -0.18, 0.66), (1.9, -0.3, -0.25), 0.12, broken=True)]
    return finish(parts, "cloture_cassee", WOOD_LIGHT)


def make_blade(rnd: random.Random, foot: tuple, angle: float, tall: float, lean: float, wide: float, swatch: str) -> bpy.types.Object:
    out, side = Vector((math.cos(angle), math.sin(angle), 0)), Vector((-math.sin(angle), math.cos(angle), 0))
    rings = []
    for part, size in ((0.0, 0.7), (0.5, 1.0), (1.0, 0.12)):
        middle = Vector(foot) + out * lean * part * part + Vector((0, 0, tall * part - 0.12))
        rings.append([middle + side * wide * size, middle - side * wide * size, middle - out * wide * 0.5 * size])
    return make_loft("brin", rings, swatch, "smooth")


def make_tuft() -> bpy.types.Object:
    rnd = random.Random(12)
    parts = []
    for i in range(15):
        near = i % 3 / 2
        foot = (rnd.uniform(-0.3, 0.3), rnd.uniform(-0.2, 0.2), 0)
        parts.append(make_blade(rnd, foot, i * 2.4, rnd.uniform(0.6, 0.8) + 0.35 * (1 - near), 0.15 + 0.4 * near, 0.09, ("leaf", "emerald", "leaf_bright")[i % 3]))
    return finish(parts, "touffe", {"leaf": 0.42, "emerald": 0.3, "leaf_bright": 0.3})


def make_flowers() -> bpy.types.Object:
    """Big enough to be read from 20 m on a phone: seven heads, two colours."""
    rnd = random.Random(21)
    parts = [make_blade(rnd, (rnd.uniform(-0.5, 0.5), rnd.uniform(-0.25, 0.25), 0), i * 2.4, rnd.uniform(0.4, 0.6), 0.35, 0.1, "leaf" if i % 2 else "emerald") for i in range(9)]
    petals = []
    for i in range(20):
        reach = 0.13 if i % 4 == 0 else 0.27
        petals.append((reach * math.cos(math.pi * i / 10), reach * math.sin(math.pi * i / 10)))
    for i, (x, y, tall) in enumerate(((0, 0.15, 1.05), (-0.5, 0.05, 0.85), (0.48, 0.1, 0.9), (-0.24, -0.22, 0.68), (0.26, -0.25, 0.62), (-0.75, -0.15, 0.55), (0.78, -0.12, 0.6))):
        parts.append(make_blade(rnd, (x * 0.7, y * 0.7, 0), math.atan2(y, x), tall + 0.12, 0.3 * math.hypot(x, y), 0.05, "emerald"))
        turn = (-48 + rnd.uniform(-10, 10), 0, rnd.uniform(-25, 25))  # the head looks up and towards the player
        parts.append(kk.extrude(petals, 0.07, loc=(x, y, tall), rot=turn, swatch="cream" if i in (1, 4, 6) else "purple", bevel=0, name="petales"))
        parts.append(kk.sphere(0.1, 1, loc=(x, y - 0.03, tall + 0.03), swatch="gold", name="coeur"))
    return finish(parts, "fleurs", {"leaf": 0.42, "emerald": 0.3, "cream": 0.05, "purple": 0.05, "gold": 0.1})


def make_pebbles() -> bpy.types.Object:
    places = ((3, (0.62, 0.5, 0.5), (0, 0, 0.1)), (6, (0.42, 0.38, 0.36), (0.8, -0.22, 0.05)), (9, (0.33, 0.3, 0.26), (-0.72, -0.25, 0.04)))
    obj = kk.finalize(kk.join([set_group(make_stone(*stone, detail=2), i + 1) for i, stone in enumerate(places)], "pierres"), "organic", origin=(0, 0, 0))
    uv_groups(obj, {1: -0.12, 2: -0.24, 3: -0.3}, t0=0.7, slope=0.3)
    return obj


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
        obj.location = ((i % 5 - 2) * 4.9, -(i // 5) * 7.0, 0)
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
    make_bush(), make_rock(), make_stump(), make_fence(), make_broken_fence(), make_flowers(), make_tuft(), make_pebbles(),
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
