# M064: bakes the light of the ground only, finer than the trial of M060 (cuisson/cuire.py), with Cycles.
# blender -b --python-exit-code 1 -P cuire_sol.py -- FOLDER THREADS     FOLDER comes from cuisson/sortir.gd; run by espace/artiste/vivant.py
# Writes sol.npy (sun, sky, light sent back; seen from above), pieds.npy (the same, coarse, for the low plants) and teinte.json.
# The saw teeth of M060 came from the walls: seen from above their sunny top hid the foot of their shadow, one square pixel after the other.
# Here a wall has no pixel: the light of the ground beside it goes on under it.
import json
import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

folder = Path(sys.argv[sys.argv.index("--") + 1])
threads = int(sys.argv[sys.argv.index("--") + 2])
PIXELS_PER_M = 10  # the whole island in one picture, under the 4096 pixels of a phone
SUN = np.array([1.0, 0.888, 0.673]) * 0.52  # soleil.tscn, in linear light
SKY = np.array([0.448, 0.638, 1.0]) * 0.42  # ambiance.tres
SOFT_DEG = 3.0
WALLS = ("quartz", "granit")
LOW = ("fougere", "fleurs", "pierres")  # they take the light of their place, without their own shade
LOW_STEP = 6
LOW_M = 0.4
LOWEST_M = -3.5  # under it, only the sea and the bottom of the holes, that keep their own light
ATLAS = Path(__file__).resolve().parents[3] / "jeu/art/objets/couleurs.png"

data = json.loads((folder / "scene.json").read_text())
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.max_bounces = scene.cycles.diffuse_bounces = 2
scene.render.threads_mode = "FIXED"
scene.render.threads = threads


def to_blender(points):
    return np.stack([points[:, 0], -points[:, 2], points[:, 1]], axis=1)


def make_material(name, colour):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    nodes = material.node_tree.nodes
    nodes.clear()
    diffuse = nodes.new("ShaderNodeBsdfDiffuse")
    if colour is None:
        picture = nodes.new("ShaderNodeTexImage")
        picture.image = bpy.data.images.load(str(ATLAS))
        material.node_tree.links.new(picture.outputs[0], diffuse.inputs[0])
    else:
        diffuse.inputs[0].default_value = (*colour, 1.0)
    material.node_tree.links.new(diffuse.outputs[0], nodes.new("ShaderNodeOutputMaterial").inputs[0])
    return material


def make_mesh(name, points, triangles, material, uv=None):
    triangles = triangles[:, [0, 2, 1]]  # wound as in Godot: turned over
    mesh = bpy.data.meshes.new(name)
    mesh.vertices.add(len(points))
    mesh.vertices.foreach_set("co", points.astype(np.float32).ravel())
    mesh.loops.add(len(triangles) * 3)
    mesh.loops.foreach_set("vertex_index", triangles.astype(np.int32).ravel())
    mesh.polygons.add(len(triangles))
    mesh.polygons.foreach_set("loop_start", np.arange(0, len(triangles) * 3, 3, dtype=np.int32))
    mesh.update(calc_edges=True)
    if uv is not None:
        mesh.uv_layers.new(name="UV").data.foreach_set("uv", uv[triangles.ravel()].astype(np.float32).ravel())
    mesh.materials.append(material)
    thing = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(thing)
    return thing


models = {}
for name, model in data["models"].items():
    raw = (folder / model["file"]).read_bytes()
    n = model["points"]
    floats = np.frombuffer(raw, np.float32, n * 8)
    uv = floats[n * 6:].reshape(n, 2).copy()
    uv[:, 1] = 1.0 - uv[:, 1]
    models[name] = (to_blender(floats[:n * 3].reshape(n, 3)), uv, np.frombuffer(raw, np.int32, offset=n * 32).reshape(-1, 3))
piles, counts = {False: [], True: []}, {False: 0, True: 0}
for file, (x, y, z), degrees, size in data["things"]:
    is_low = file.split("/")[-1] in LOW
    points, uv, triangles = models[file]
    turn = np.array(Matrix.Rotation(math.radians(degrees), 3, "Z"))
    piles[is_low].append((points @ turn.T * size + (x, -z, y), triangles + counts[is_low], uv))
    counts[is_low] += len(points)
atlas = make_material("objets", None)
things = {is_low: make_mesh("bas" if is_low else "objets", *(np.concatenate([part[i] for part in pile]) for i in (0, 1)), atlas, np.concatenate([part[2] for part in pile])) for is_low, pile in piles.items()}

ground_points, ground_triangles, is_wall, count = [], [], [], 0
for i, part in enumerate(data["ground"]):
    raw = (folder / part["file"]).read_bytes()
    points = to_blender(np.frombuffer(raw, np.float32, part["points"] * 3).reshape(-1, 3))
    triangles = np.frombuffer(raw, np.int32, offset=part["points"] * 12).reshape(-1, 3)
    make_mesh(f"sol {i} {part['matter']}", points, triangles, make_material(f"sol {i}", part["colour"]))
    ground_points.append(points)
    ground_triangles.append(triangles + count)
    is_wall += [part["matter"] in WALLS] * len(triangles)
    count += len(points)
tree = BVHTree.FromPolygons(np.concatenate(ground_points).tolist(), np.concatenate(ground_triangles).tolist())
left, top, width_m, length_m = data["zone"]
width, height = int(width_m * PIXELS_PER_M), int(length_m * PIXELS_PER_M)
spots, pixels = [], []
down = Vector((0, 0, -1))
for row in range(height):
    for column in range(width):
        x, y = left + (column + 0.5) / PIXELS_PER_M, -(top + (row + 0.5) / PIXELS_PER_M)
        hit, _, number, _ = tree.ray_cast(Vector((x, y, 40.0)), down)
        if hit is not None and hit.z > LOWEST_M and not is_wall[number]:
            spots.append((x, y, hit.z + 0.03))
            pixels.append((row, column))
spots, pixels = np.array(spots), np.array(pixels)


def make_plates(name, at, r):
    """One flat triangle for each place, that no ray sees."""
    corners = np.stack([at + (-r, -r, 0), at + (r, -r, 0), at + (0, r, 0)], axis=1).reshape(-1, 3)
    thing = make_mesh(name, corners, np.arange(len(corners)).reshape(-1, 3)[:, [0, 2, 1]], make_material(name, (0.8, 0.8, 0.8)))
    for ray in ("diffuse", "glossy", "transmission", "volume_scatter", "shadow"):
        setattr(thing, f"visible_{ray}", False)
    return thing


chosen = (pixels % LOW_STEP == LOW_STEP // 2).all(axis=1)
plates = make_plates("pixels", spots, 0.45 / PIXELS_PER_M)
feet = make_plates("pieds", spots[chosen] + (0, 0, LOW_M), 0.45 * LOW_STEP / PIXELS_PER_M)
print(f"CUIT {len(data['things'])} objets, {len(spots)} pixels de sol", flush=True)

lamp = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
lamp.data.angle = math.radians(SOFT_DEG)
sx, sy, sz = data["sun"]
lamp.rotation_euler = Vector((sx, -sz, sy)).to_track_quat("-Z", "Y").to_euler()
scene.collection.objects.link(lamp)
world = scene.world = bpy.data.worlds.new("ciel")
world.use_nodes = True
air = world.node_tree.nodes["Background"].inputs


def light(sun, sky):
    lamp.data.color = sun / max(sun.max(), 1e-6)
    lamp.data.energy = math.pi * sun.max()
    air[0].default_value = (*sky, 1.0)


def bake(thing, kind, samples):
    mesh = thing.data
    if "cuisson" not in mesh.color_attributes:
        mesh.color_attributes.new("cuisson", "FLOAT_COLOR", "CORNER")
        mesh.color_attributes.active_color_index = 0
    bpy.ops.object.select_all(action="DESELECT")
    thing.select_set(True)
    bpy.context.view_layer.objects.active = thing
    scene.cycles.samples = samples
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={kind}, target="VERTEX_COLORS")
    colours = np.empty(len(mesh.loops) * 4, np.float32)
    mesh.color_attributes["cuisson"].data.foreach_get("color", colours)
    return colours.reshape(-1, 3, 4)[:, :, :3].mean(axis=1)


def fill(picture, known):
    """What was not baked takes the mean of its neighbours, step by step, 1.5 m far at most."""
    for _ in range(int(1.5 * PIXELS_PER_M)):
        total, seen = np.zeros_like(picture), np.zeros(known.shape)
        for way in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            near = np.roll(known, way, (0, 1))
            total += np.roll(picture, way, (0, 1)) * near[..., None]
            seen += near
        new = ~known & (seen > 0)
        picture[new] = total[new] / seen[new, None]
        known = known | new
    return picture


ONE, NONE = np.ones(3), np.zeros(3)
tint = {}
for name, thing, at, size in (("sol", plates, pixels, (height, width)), ("pieds", feet, pixels[chosen] // LOW_STEP, (height // LOW_STEP, width // LOW_STEP))):
    things[True].hide_render = name == "pieds"
    light(ONE, NONE)
    sun = bake(thing, "DIRECT", 16)[:, 0] / -sy  # only the shadow, the game does the rest
    light(NONE, ONE)
    sky = bake(thing, "DIRECT", 32)[:, 0]
    light(SUN, SKY)
    back = bake(thing, "INDIRECT", 24)
    tint[name] = (back.mean(axis=0) / back.mean()).tolist()
    picture, known = np.ones((*size, 3)), np.zeros(size, dtype=bool)
    picture[:, :, 2] = 0.0
    picture[at[:, 0], at[:, 1]] = np.stack([sun, sky, back.mean(axis=1)], axis=1)
    known[at[:, 0], at[:, 1]] = True
    np.save(folder / f"{name}.npy", fill(picture, known))
    print(f"CUIT {name} : soleil {sun.mean():.2f}, ciel {sky.mean():.2f}, renvoi {back.mean(axis=0).round(3)}", flush=True)
(folder / "teinte.json").write_text(json.dumps(tint))
