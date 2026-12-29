# M060, trial: bakes the light of the still things with Cycles. No picture is laid on the models: one light for each of their points.
# blender -b --python-exit-code 1 -P cuire.py -- FOLDER THREADS     FOLDER comes from sortir.gd; run by espace/artiste/cuisson.py
# Three numbers for each point, 0 to 1: the sun (with shadows), the sky (dark in the hollows), the light sent back by the ground and the leaves.
# Writes objets.npy (points x 3, in the order of base.json), sol.npy (rows x columns x 3, seen from above) and pieds.npy (the same, smaller, for the low plants).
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
PIXELS_PER_M = 8
SUN = np.array([1.0, 0.888, 0.673]) * 0.52  # soleil.tscn, in linear light
SKY = np.array([0.448, 0.638, 1.0]) * 0.42  # ambiance.tres
SOFT_DEG = 2.5  # wider than the real sun: soft edges, that a picture of 8 pixels per metre can hold
LOW = ("herbes_hautes", "fougere", "touffe", "fleurs", "pierres")  # one light for each, that of its place without the low plants; but they give shade
LOW_STEP = 4  # one pixel for the low plants every 4 pixels of the ground
LOW_M = 0.4  # and at this height
DRAWN_IN = 0.4  # the light of a point is taken this far from it towards the middle of its triangles
HIDDEN = 0.05  # a point that sees less sky than this in every copy of a model is inside it
ATLAS = Path(__file__).resolve().parents[3] / "jeu/art/objets/couleurs.png"

data = json.loads((folder / "scene.json").read_text())
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.max_bounces = 3
scene.cycles.diffuse_bounces = 3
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


def make_mesh(name, points, triangles, material, normals=None, uv=None):
    """points in Blender axes; triangles wound as in Godot, so turned over here."""
    triangles = triangles[:, [0, 2, 1]]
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
    if normals is not None:
        mesh.polygons.foreach_set("use_smooth", np.ones(len(triangles), dtype=bool))
        mesh.normals_split_custom_set_from_vertices(normals.astype(np.float32))
    mesh.materials.append(material)
    thing = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(thing)
    return thing


# --- The things, all in two meshes: those that are baked, and the low plants
models = {}
for name, model in data["models"].items():
    raw = (folder / model["file"]).read_bytes()
    n = model["points"]
    floats = np.frombuffer(raw, np.float32, n * 8)
    uv = floats[n * 6:].reshape(n, 2).copy()
    uv[:, 1] = 1.0 - uv[:, 1]
    models[name] = (to_blender(floats[:n * 3].reshape(n, 3)), to_blender(floats[n * 3:n * 6].reshape(n, 3)), uv, np.frombuffer(raw, np.int32, offset=n * 32).reshape(-1, 3))
atlas = make_material("objets", None)
bases = []
piles = {False: [], True: []}
counts = {False: 0, True: 0}
for file, (x, y, z), degrees, size in data["things"]:
    is_low = file.split("/")[1] in LOW
    points, normals, uv, triangles = models[file]
    turn = np.array(Matrix.Rotation(math.radians(degrees), 3, "Z"))
    bases.append(-1 if is_low else counts[False])
    piles[is_low].append((points @ turn.T * size + (x, -z, y), normals @ turn.T, uv, triangles + counts[is_low]))
    counts[is_low] += len(points)
things = {is_low: make_mesh("bas" if is_low else "objets", *(np.concatenate([part[i] for part in pile]) for i in (0, 3)), atlas, *(np.concatenate([part[i] for part in pile]) for i in (1, 2))) for is_low, pile in piles.items()}

# --- The ground, and one small flat triangle for each pixel of its picture, at the height of what the eye sees from above
ground_points, ground_triangles, count = [], [], 0
for i, part in enumerate(data["ground"]):
    raw = (folder / part["file"]).read_bytes()
    points = to_blender(np.frombuffer(raw, np.float32, part["points"] * 3).reshape(-1, 3))
    triangles = np.frombuffer(raw, np.int32, offset=part["points"] * 12).reshape(-1, 3)
    make_mesh(f"sol {i} {part['matter']}", points, triangles, make_material(f"sol {i}", part["colour"]))
    ground_points.append(points)
    ground_triangles.append(triangles + count)
    count += len(points)
tree = BVHTree.FromPolygons(np.concatenate(ground_points).tolist(), np.concatenate(ground_triangles).tolist())
left, top, width_m, length_m = data["zone"]
width, height = int(width_m * PIXELS_PER_M), int(length_m * PIXELS_PER_M)
spots, pixels = [], []
down = Vector((0, 0, -1))
for row in range(height):
    for column in range(width):
        x, y = left + (column + 0.5) / PIXELS_PER_M, -(top + (row + 0.5) / PIXELS_PER_M)
        hit = tree.ray_cast(Vector((x, y, 40.0)), down)[0]
        if hit is not None:
            spots.append((x, y, hit.z + 0.03))
            pixels.append((row, column))
spots = np.array(spots)
pixels = np.array(pixels)


def make_probe(name, points, normals, triangles, material):
    """The same triangles, each apart, drawn in towards its middle and 5 mm out, that no ray sees. A point of a big triangle is often in the one dark place of it."""
    corners = points[triangles]
    middle = corners.mean(axis=1, keepdims=True)
    out = -np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
    out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)
    corners = corners + (middle - corners) * DRAWN_IN + out[:, None] * 0.005
    thing = make_mesh(name, corners.reshape(-1, 3), np.arange(corners.shape[0] * 3).reshape(-1, 3), material, normals[triangles].reshape(-1, 3))
    hide(thing)
    return thing


def hide(thing):
    for ray in ("diffuse", "glossy", "transmission", "volume_scatter", "shadow"):
        setattr(thing, f"visible_{ray}", False)


def make_plates(name, at, r):
    """One flat triangle for each place, that no ray sees."""
    corners = np.stack([at + (-r, -r, 0), at + (r, -r, 0), at + (0, r, 0)], axis=1).reshape(-1, 3)
    thing = make_mesh(name, corners, np.arange(len(corners)).reshape(-1, 3)[:, [0, 2, 1]], make_material(name, (0.8, 0.8, 0.8)))
    hide(thing)
    return thing


still = [np.concatenate([part[i] for part in piles[False]]) for i in range(4)]
probe = make_probe("objets mesure", still[0], still[1], still[3], make_material("mesure", (0.8, 0.8, 0.8)))
chosen = (pixels % LOW_STEP == LOW_STEP // 2).all(axis=1)
plates = make_plates("pixels", spots, 0.45 / PIXELS_PER_M)
feet = make_plates("pieds", spots[chosen] + (0, 0, LOW_M), 0.45 * LOW_STEP / PIXELS_PER_M)
print(f"CUIT {len(data['things'])} objets, {counts[False]} points, {len(spots)} pixels de sol", flush=True)

# --- Lights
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
    air[1].default_value = 1.0


def bake(thing, kind, samples):
    """The light on each point, without the colour of the thing."""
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
    numbers = np.empty(len(mesh.loops), np.int32)
    mesh.loops.foreach_get("vertex_index", numbers)
    total = np.zeros((len(mesh.vertices), 3))
    total[numbers] = colours.reshape(-1, 4)[:, :3]
    return total


def gather(lights):
    """From the corners of the probe to the points of the things: the brightest triangle round the point. A mean with the face below made the edges of the leaves dark."""
    best = np.full((counts[False], 3), -1.0)
    np.maximum.at(best, still[3].ravel(), lights)
    best[best < 0] = np.nan  # points used only by the simpler shapes
    return best


ONE, NONE = np.ones(3), np.zeros(3)
results = {}
for name, thing in (("objets", probe), ("sol", plates), ("pieds", feet)):
    is_ground = name != "objets"
    things[True].hide_render = name == "pieds"
    light(ONE, NONE)
    sun = bake(thing, "DIRECT", 16 if is_ground else 48)[:, 0]
    light(NONE, ONE)
    sky = bake(thing, "DIRECT", 32 if is_ground else 128)[:, 0]
    light(SUN, SKY)
    back = bake(thing, "INDIRECT", 32 if is_ground else 128)
    if is_ground:
        sun = sun / -sy  # flat pixels: only the shadow, the game does the rest
    results[name] = (sun, sky, back)
    print(f"CUIT {name} : soleil {np.nanmean(sun):.2f}, ciel {np.nanmean(sky):.2f}, renvoi {np.nanmean(back, axis=0).round(3)}", flush=True)

sun, sky, back = results["objets"]
out = gather(np.stack([sun, sky, back.mean(axis=1)], axis=1))
missing = np.isnan(out[:, 0])
if missing.any():  # the nearest point that has a light
    from mathutils.kdtree import KDTree
    lit = np.flatnonzero(~missing)
    near = KDTree(len(lit))
    for i in lit:
        near.insert(still[0][i], i)
    near.balance()
    for i in np.flatnonzero(missing):
        out[i] = out[near.find(still[0][i])[1]]


def fill_hidden(lights, copies, triangles):
    """The points inside a model are black, and that black would spread over the big triangles that come out of it: they take the light of their neighbours."""
    known = lights[copies, 1].max(axis=0) >= HIDDEN
    edges = np.concatenate([triangles[:, pair] for pair in ([0, 1], [1, 2], [2, 0], [1, 0], [2, 1], [0, 2])])
    while True:
        useful = edges[~known[edges[:, 0]] & known[edges[:, 1]]]
        if not len(useful):
            return
        seen = np.bincount(useful[:, 0], minlength=len(known))
        for copy in copies:
            total = np.zeros((len(known), 3))
            np.add.at(total, useful[:, 0], lights[copy][useful[:, 1]])
            lights[copy[seen > 0]] = total[seen > 0] / seen[seen > 0, None]
        known |= seen > 0


for file, (points, _, _, triangles) in models.items():
    copies = [np.arange(base, base + len(points)) for base, thing in zip(bases, data["things"]) if base >= 0 and thing[0] == file]
    if copies:
        fill_hidden(out, np.array(copies), triangles)
np.save(folder / "objets.npy", out)


def save_picture(name, at, size):
    sun, sky, back = (part.reshape(-1, 3, *part.shape[1:]).mean(axis=1) for part in results[name])
    picture = np.ones((*size, 3))
    picture[:, :, 2] = 0.0
    picture[at[:, 0], at[:, 1]] = np.stack([sun, sky, back.mean(axis=1)], axis=1)
    np.save(folder / f"{name}.npy", picture)


save_picture("sol", pixels, (height, width))
save_picture("pieds", pixels[chosen] // LOW_STEP, (height // LOW_STEP, width // LOW_STEP))
tint = {name: (np.nanmean(back, axis=0) / np.nanmean(back)).tolist() for name, (_, _, back) in results.items()}
(folder / "base.json").write_text(json.dumps({"bases": bases, "tint": tint, "points": counts[False]}))
bpy.ops.wm.save_as_mainfile(filepath=str(folder / "passage.blend"))
