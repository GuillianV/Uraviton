# Makes the simpler shapes of the seven heaviest plants, for the distance: NAME_1.glb (middle) and NAME_2.glb (far) in a folder.
# They start from the models of the game, which do not change. Run by « python espace/artiste/vivant.py loin », which joins them with the near one.
# Each part (a pad of leaves, a level of a fir, a flower) keeps its place, its plain colour, how wide it looks from the side, and the light it takes.
# Command line, from the root: blender -b --python-exit-code 1 -P docs/artiste/modeles/loin.py -- FOLDER
import math
import sys
from pathlib import Path

ISLE_SCRIPT = Path("docs/artiste/modeles/ile_objets.py").resolve()
text = ISLE_SCRIPT.read_text(encoding="utf-8")
exec(text[: text.index('\nkk.begin("ile"')])  # bpy, bmesh, Vector, the fern of the user made coarser
import numpy as np

ART_DIR = Path("jeu/art").resolve()
FOLDER = Path(sys.argv[sys.argv.index("--") + 1])
PURPLE_AND_CREAM, GOLD = ((0.5625, 0.738), (0.4375, 0.488)), (0.3125, 0.725)  # places in couleurs.png
HEAD_SIZE = 0.95  # of a far flower: five sides cover more than petals
BRIGHT_EDGE = 0.45  # from behind, petals are dark but their edges are in the sun: one flat colour between the two
INSIDE = np.array([(1, 1, 1), (4, 1, 1), (1, 4, 1), (1, 1, 4), (5, 5, 1), (1, 5, 5), (5, 1, 5)], dtype=float)  # where a triangle is looked at
INSIDE /= INSIDE.sum(axis=1, keepdims=True)


class Part:
    """One closed piece of a near model: its points, their normals, its triangles, its colours."""

    def __init__(self, faces: list, uv, light) -> None:
        self.points = list({vertex for face in faces for vertex in face.verts})
        index = {vertex: i for i, vertex in enumerate(self.points)}
        self.places = np.array([vertex.co for vertex in self.points])
        self.normals = np.array([vertex.normal for vertex in self.points])
        self.triangles = np.array([[index[vertex] for vertex in face.verts] for face in faces])
        self.uvs = np.array([[loop[uv].uv[:] for loop in face.loops] for face in faces])
        self.corner_normals = np.array([[loop[light][:] for loop in face.loops] for face in faces])
        self.low, self.high = self.places.min(axis=0), self.places.max(axis=0)
        self.colour = np.median(self.uvs.reshape(-1, 2), axis=0)
        self.is_plain = np.ptp(self.uvs.reshape(-1, 2), axis=0).max() < 0.002


def read_parts(file: str) -> list[Part]:
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.import_scene.gltf(filepath=str(ART_DIR / f"{file}.glb"))
    obj = next(thing for thing in bpy.context.selected_objects if thing.type == "MESH")
    kept = obj.data.attributes.new("light", "FLOAT_VECTOR", "CORNER")  # the normals of the game, which bmesh forgets
    kept.data.foreach_set("vector", [x for normal in obj.data.corner_normals for x in obj.matrix_world.to_3x3() @ normal.vector])
    mesh = bmesh.new()
    mesh.from_mesh(obj.data)
    mesh.transform(obj.matrix_world)
    bpy.data.objects.remove(obj)
    bmesh.ops.remove_doubles(mesh, verts=mesh.verts, dist=1e-5)
    mesh.normal_update()
    uv, light = mesh.loops.layers.uv.active, mesh.loops.layers.float_vector["light"]
    left, parts = set(mesh.faces), []
    for first in mesh.faces:  # in the order of the file: always the same result
        if first not in left:
            continue
        left.discard(first)
        found = [first]
        for face in found:
            for near in (other for edge in face.edges for other in edge.link_faces if other in left):
                left.discard(near)
                found.append(near)
        parts.append(Part(found, uv, light))
    return parts


def get_side_area(places: np.ndarray, triangles: np.ndarray) -> float:
    """What it hides, on average, seen from four sides."""
    areas = []
    for angle in np.arange(4) * math.pi / 4:
        flat = np.stack([places[:, 0] * math.cos(angle) + places[:, 1] * math.sin(angle), places[:, 2]], axis=1)
        low, size = flat.min(axis=0), np.ptp(flat, axis=0)
        grid = np.stack(np.meshgrid(*(low[i] + size[i] * (np.arange(48) + 0.5) / 48 for i in (0, 1))), axis=-1).reshape(-1, 1, 2)
        a, b, c = (flat[triangles[:, i]][None] for i in range(3))
        turn = [(q[..., 0] - p[..., 0]) * (grid[..., 1] - p[..., 1]) - (q[..., 1] - p[..., 1]) * (grid[..., 0] - p[..., 0]) for p, q in ((a, b), (b, c), (c, a))]
        inside = ((turn[0] >= 0) & (turn[1] >= 0) & (turn[2] >= 0)) | ((turn[0] <= 0) & (turn[1] <= 0) & (turn[2] <= 0))
        areas.append(inside.any(axis=1).mean() * size.prod())
    return float(np.mean(areas))


def get_light(sources: list[Part], places: np.ndarray, triangles: np.ndarray, spread: float) -> np.ndarray:
    """A normal for each corner, so that each triangle takes the light of the near surface it stands for. Triangles that meet share their normals, except at a point or a sharp edge."""
    near = np.concatenate([part.places[part.triangles] for part in sources])
    seen = np.concatenate([part.corner_normals for part in sources])
    area = np.repeat(np.linalg.norm(np.cross(near[:, 1] - near[:, 0], near[:, 2] - near[:, 0]), axis=1), len(INSIDE))
    spots = np.einsum("sc,tcx->tsx", INSIDE, near).reshape(-1, 3)
    lights = np.einsum("sc,tcx->tsx", INSIDE, seen).reshape(-1, 3)
    lights /= np.maximum(np.linalg.norm(lights, axis=1, keepdims=True), 1e-9)
    faces = np.cross(places[triangles[:, 1]] - places[triangles[:, 0]], places[triangles[:, 2]] - places[triangles[:, 0]])
    sizes = np.linalg.norm(faces, axis=1)
    faces = faces / np.maximum(sizes, 1e-9)[:, None]
    # corners that share a normal: same point, faces that look the same way
    owner, groups = np.zeros(triangles.shape, dtype=int), []
    for t, triangle in enumerate(triangles):
        for c, point in enumerate(triangle):
            for g, (place, face) in enumerate(groups):
                if place == point and face @ faces[t] > 0.75:
                    owner[t, c] = g
                    break
            else:
                owner[t, c] = len(groups)
                groups.append((point, faces[t]))
    rows, wanted = np.zeros((len(triangles) * len(INSIDE), len(groups))), []
    for t, triangle in enumerate(triangles):
        for s, share in enumerate(INSIDE):
            spot = share @ places[triangle]
            gap = ((spots - spot) ** 2).sum(axis=1)
            weight = area * np.exp(-(gap - gap.min()) / spread**2) * np.clip(lights @ faces[t], 0.0, 0.3)
            light = weight @ lights
            strength = math.sqrt(sizes[t])
            wanted.append((light / np.linalg.norm(light) if np.linalg.norm(light) > 1e-9 else faces[t]) * strength)
            for c in range(3):
                rows[t * len(INSIDE) + s, owner[t, c]] += share[c] * strength
    hold = 0.15 * math.sqrt(sizes.mean())  # keeps a corner near what its faces see
    first = np.array([face for _, face in groups])
    found = np.linalg.lstsq(np.concatenate([rows, hold * np.eye(len(groups))]), np.concatenate([np.array(wanted), hold * first]), rcond=None)[0]
    return (found / np.maximum(np.linalg.norm(found, axis=1, keepdims=True), 1e-9))[owner]


class Shape:
    """What is written: points with a normal and a colour each."""

    def __init__(self) -> None:
        self.places, self.normals, self.uvs, self.triangles = [], [], [], []

    def add(self, places, normals, uvs, triangles) -> None:
        start = len(self.places)
        self.places += [tuple(map(float, place)) for place in places]
        self.normals += [tuple(map(float, normal)) for normal in normals]
        self.uvs += [tuple(map(float, uv)) for uv in uvs]
        self.triangles += [tuple(start + int(i) for i in triangle) for triangle in triangles]

    def add_like(self, part: Part, places: np.ndarray, triangles: np.ndarray, uvs=None) -> None:
        """As wide as the part seen from the side, never out of its box."""
        middle = part.places.mean(axis=0)
        size = math.sqrt(get_side_area(part.places, part.triangles) / max(get_side_area(places, triangles), 1e-6))
        places = np.clip(middle + (places - middle) * min(size, 1.25), part.low, part.high)
        self.add_lit([part], places, triangles, uvs if uvs is not None else [part.colour] * len(places))

    def add_lit(self, sources: list[Part], places: np.ndarray, triangles: np.ndarray, uvs) -> None:
        """Lit as the near parts are, where these triangles stand."""
        places, triangles = np.asarray(places, dtype=float), np.asarray(triangles)
        spread = 0.05 * max(np.ptp(part.places, axis=0).max() for part in sources)
        light = get_light(sources, places, triangles, spread)
        corners = {}
        for t, triangle in enumerate(triangles):
            for c, point in enumerate(triangle):
                corners.setdefault((int(point), *np.round(light[t, c], 4)), len(corners))
        keys = list(corners)
        self.add([places[key[0]] for key in keys], [key[1:] for key in keys], [uvs[key[0]] for key in keys],
                 [[corners[(int(point), *np.round(light[t, c], 4))] for c, point in enumerate(triangle)] for t, triangle in enumerate(triangles)])

    def add_both_sides(self, places, normal, uv, triangles) -> None:
        self.add(places, [normal] * len(places), [uv] * len(places), triangles)
        self.add(places, [normal] * len(places), [uv] * len(places), [triangle[::-1] for triangle in triangles])

    def save(self, name: str) -> None:
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.places, [], self.triangles)
        layer = mesh.uv_layers.new(name="UVMap")
        for loop in mesh.loops:
            layer.data[loop.index].uv = self.uvs[loop.vertex_index]
        mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
        mesh.normals_split_custom_set_from_vertices(self.normals)
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        bpy.context.view_layer.update()
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.ops.export_scene.gltf(filepath=str(FOLDER / f"{name}.glb"), export_format="GLB", use_selection=True, export_materials="NONE")
        print("LOIN", name, len(self.triangles), "triangles")


def add_thinned(shape: Shape, part: Part, share: float) -> None:
    """Blender takes points away where they are seen least: the lobes of the edge stay."""
    mesh = bpy.data.meshes.new("part")
    mesh.from_pydata(part.places.tolist(), [], part.triangles.tolist())
    layer = mesh.uv_layers.new(name="UVMap")
    layer.data.foreach_set("uv", part.uvs.ravel())
    obj = bpy.data.objects.new("part", mesh)
    bpy.context.scene.collection.objects.link(obj)
    change = obj.modifiers.new("moins", "DECIMATE")
    change.ratio = share
    change.use_collapse_triangulate = True
    done = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    corners = np.array([loop.vertex_index for loop in done.loops])
    places = np.array([vertex.co for vertex in done.vertices])
    uvs = np.array([done.uv_layers.active.data[i].uv[:] for i in range(len(corners))])
    if part.is_plain:
        shape.add_like(part, places, corners.reshape(-1, 3))
    else:  # bark: a colour for each corner
        shape.add_like(part, places[corners], np.arange(len(corners)).reshape(-1, 3), uvs)
    bpy.data.objects.remove(obj)


def add_dome(shape: Shape, part: Part, sides: int, rings: tuple, turn: float) -> None:
    """Rings round a pad or a level of a fir, each at a height (0 to 1) of its box, then a point on top. rings: from the bottom."""
    low, tall = part.low[2], part.high[2] - part.low[2]
    axis = part.places[:, :2].mean(axis=0)
    away = part.places[:, :2] - axis
    angle, far = np.arctan2(away[:, 1], away[:, 0]), np.linalg.norm(away, axis=1)
    places = []
    for height in rings:
        for i in range(sides):
            at = turn + 2 * math.pi * i / sides
            weight = np.exp(-(((part.places[:, 2] - low) / tall - height) / 0.16) ** 2) * np.exp(3.0 * (np.cos(angle - at) - 1.0)) * far**2  # the outside counts
            reach = (weight * far).sum() / weight.sum() if weight.sum() > 1e-9 else 0.0
            places.append((axis[0] + reach * math.cos(at), axis[1] + reach * math.sin(at), low + tall * height))
    top = part.places[part.places[:, 2].argmax()]
    places.append(top)
    triangles = [(0, i + 1, i) for i in range(1, sides - 1)]
    for ring in range(len(rings) - 1):
        for i in range(sides):
            a, b = ring * sides + i, ring * sides + (i + 1) % sides
            triangles += [(a, b, b + sides), (a, b + sides, a + sides)]
    last = (len(rings) - 1) * sides
    triangles += [(last + i, last + (i + 1) % sides, len(places) - 1) for i in range(sides)]
    shape.add_like(part, np.array(places), np.array(triangles))


def add_post(shape: Shape, part: Part, sides: int, top: float) -> None:
    """The trunk, from its wide foot to what the leaves hide. Halfway up tells how wide it is there: branches do not count."""
    places, normals, triangles = [], [], []
    ways = [np.array([math.cos(2 * math.pi * i / sides), math.sin(2 * math.pi * i / sides), 0.0]) for i in range(sides)]
    for height, look_at in ((0.0, 0.08), (0.28 * top, 0.35 * top), (top, 0.5 * top)):
        near = part.places[np.abs(part.places[:, 2] - look_at) < 0.12 * top]
        middle = (near.min(axis=0) + near.max(axis=0)) / 2
        wide = np.percentile(np.linalg.norm(near[:, :2] - middle[:2], axis=1), 70 if height == 0 else 40) * 1.1
        places += [[*(middle[:2] + way[:2] * wide), height] for way in ways]
        normals += ways
    for ring in range(0, 2 * sides, sides):
        for i in range(sides):
            a, b = ring + i, ring + (i + 1) % sides
            triangles += [(a, b, b + sides), (a, b + sides, a + sides)]
    low = part.uvs.reshape(-1, 2)[part.places[part.triangles.ravel()][:, 2] < top]
    shape.add(places, normals, [np.median(low, axis=0)] * len(places), triangles)


def add_limbs(shape: Shape, woods: list[Part], leaves: list[Part], sides: int, trunk_top: float) -> None:
    """One straight branch towards each pad of leaves, to where the wood of the near model goes farthest out: sky shows between them."""
    points = np.concatenate([part.places for part in woods])
    colour = np.median(np.concatenate([part.uvs.reshape(-1, 2) for part in woods]), axis=0)
    foot = np.array([0.0, 0.0, 0.55 * trunk_top])
    foot[:2] = points[np.abs(points[:, 2] - foot[2]) < 0.12 * trunk_top][:, :2].mean(axis=0)
    out = points[:, :2] - foot[:2]
    far, tips = np.linalg.norm(out, axis=1), []
    for pad in leaves:
        towards = pad.places.mean(axis=0)[:2] - foot[:2]
        if np.linalg.norm(towards) < 0.15 * trunk_top:
            continue
        there = (points[:, 2] > foot[2]) & (out @ towards > 0.8 * far * np.linalg.norm(towards))
        if not there.any():
            continue
        tip = points[there][far[there].argsort()[-3:]].mean(axis=0)
        if any(np.linalg.norm(tip - other) < 0.15 * trunk_top for other in tips) or np.linalg.norm(tip[:2] - foot[:2]) < 0.2 * trunk_top:
            continue
        tips.append(tip)
        way = tip - foot
        along = np.clip((points - foot) @ way / (way @ way), 0.0, 1.0)
        off = np.linalg.norm(points - foot - along[:, None] * way, axis=1)
        middle = (along > 0.45) & (along < 0.85) & (off < 0.3)
        wide = np.median(off[middle]) if middle.sum() > 2 else 0.1
        across = np.cross(way, (0, 0, 1.0)) if np.linalg.norm(way[:2]) > 0.1 else np.array([1.0, 0, 0])
        across /= np.linalg.norm(across)
        other = np.cross(way, across) / np.linalg.norm(way)
        ways = [across * math.cos(2 * math.pi * i / sides) + other * math.sin(2 * math.pi * i / sides) for i in range(sides)]
        places = [foot + side * wide * 1.5 for side in ways] + [tip + side * wide * 0.8 for side in ways]
        triangles = [triangle for i in range(sides) for triangle in ((i, (i + 1) % sides, (i + 1) % sides + sides), (i, (i + 1) % sides + sides, i + sides))]
        shape.add_lit(woods, places, triangles, [colour] * len(places))


def make_tree(file: str, level: int, middle: float, far: tuple | float, trunk_top: float, has_limbs: bool = False) -> None:
    """Leaves are the parts of one plain colour; the largest other one is the trunk. Roots and stubs are only seen from near. middle: how much is kept of the leaves in the middle model. far: the rings of a pad, or for firs, which need their points, how much is kept."""
    parts = read_parts(file)
    leaves = [part for part in parts if part.is_plain and len(part.triangles) > 100]
    wood = max((part for part in parts if part not in leaves), key=lambda part: len(part.triangles), default=None)
    shape = Shape()
    for i, part in enumerate(leaves):
        if level == 1 or isinstance(far, float):
            add_thinned(shape, part, middle if level == 1 else far)
        else:
            add_dome(shape, part, 6, far, i * 1.1)
    if wood:
        add_post(shape, wood, 7 if level == 1 else 5, trunk_top)
        if has_limbs:
            woods = [part for part in parts if not part.is_plain and part.high[2] > trunk_top]
            add_limbs(shape, woods, leaves, 5 if level == 1 else 3, trunk_top)
    shape.save(f"{Path(file).name}_{level}")


def make_flowers_far(level: int) -> None:
    shape = Shape()
    parts = read_parts("objets/fleurs")
    hearts, heads = [], []
    for part in parts:
        if np.abs(part.colour - GOLD).max() < 0.02:
            if level == 1:
                add_dome(shape, part, 4, (0.45,), 0.4)
            else:
                hearts.append(part)
            continue
        if min(np.abs(part.colour - colour).max() for colour in PURPLE_AND_CREAM) < 0.02:
            heads.append((part, add_head(shape, part, level)))
            continue
        foot, tip = part.places[part.places[:, 2].argmin()], part.places[part.places[:, 2].argmax()]
        is_stem = part.high[2] > 0.62
        way = tip - foot
        side = np.cross(way, (0, 0, 1.0))
        side /= max(np.linalg.norm(side), 1e-6)
        normal = Vector(np.cross(side, way) * np.sign(np.cross(side, way)[2] or 1.0)).normalized()
        wide = np.ptp(part.places @ side) * (0.5 if level == 1 or is_stem else 0.9)
        middle = foot + way * 0.5
        around = part.places[np.abs(part.places[:, 2] - middle[2]).argsort()[:3]].mean(axis=0)
        middle = around if level == 1 else middle
        if level == 1:
            shape.add_both_sides([foot - side * wide * 0.7, foot + side * wide * 0.7, middle + side * wide, middle - side * wide, tip], normal, part.colour, [(0, 1, 2), (0, 2, 3), (3, 2, 4)])
        else:
            shape.add_both_sides([foot - side * wide, foot + side * wide, tip], normal, part.colour, [(0, 1, 2)])
    for heart in hearts:  # a yellow triangle just over the petals
        head, normal = min(heads, key=lambda pair: np.linalg.norm(pair[0].places.mean(axis=0) - heart.places.mean(axis=0)))
        across = np.linalg.svd(np.outer(normal, normal))[0][:, 1]
        other = np.cross(normal, across)
        reach = 0.5 * np.ptp(heart.places, axis=0).max() * 1.3
        middle = head.places.mean(axis=0) + normal * 0.03
        turns = [2 * math.pi * i / 3 for i in range(3)]
        shape.add_lit([heart], [middle + reach * (math.cos(a) * across + math.sin(a) * other) for a in turns], [(0, 1, 2)], [heart.colour] * 3)
    shape.save(f"fleurs_{level}")


def add_head(shape: Shape, part: Part, level: int) -> np.ndarray:
    """Flat petals, seen from both sides. Answers which way they look."""
    middle = (part.places.min(axis=0) + part.places.max(axis=0)) / 2
    middle = part.places.mean(axis=0)
    _, _, axes = np.linalg.svd(part.places - middle)
    normal = axes[2] * np.sign(axes[2][2])  # the head looks up
    across, other = axes[0], np.cross(normal, axes[0])
    flat = np.stack([(part.places - middle) @ across, (part.places - middle) @ other], axis=1)
    far = np.linalg.norm(flat, axis=1)
    if level == 1:
        near_top = (part.places - middle) @ normal > 0
        order = np.argsort(np.arctan2(flat[near_top][:, 1], flat[near_top][:, 0]))
        star = flat[near_top][order]
        size = np.linalg.norm(star, axis=1)
        dips = [i for i in range(len(star)) if size[i] < 0.6 * size.max()]
        outline = []  # each petal: its dip, then its two shoulders
        for k, dip in enumerate(dips):
            following = dips[(k + 1) % len(dips)] + (len(star) if k == len(dips) - 1 else 0)
            tips = [i % len(star) for i in range(dip + 1, following)]
            outline += [star[dip], star[tips[0]], star[tips[-1]]]
        outline = np.array(outline)
        triangles = [(i, i + 1, i + 2) for i in range(0, len(outline), 3)] + [(i, i + 2, (i + 3) % len(outline)) for i in range(0, len(outline), 3)]
        triangles += [(0, i, i + 3) for i in range(3, len(outline) - 3, 3)]
    else:
        reach = far.max() * HEAD_SIZE
        outline = np.array([(reach * math.cos(2 * math.pi * i / 5), reach * math.sin(2 * math.pi * i / 5)) for i in range(5)])
        triangles = [(0, 1, 2), (0, 2, 3), (0, 3, 4)]
    places = middle + outline[:, :1] * across + outline[:, 1:] * other
    places = np.clip(places, part.low, part.high)
    shape.add_lit([part], places, triangles, [part.colour] * len(places))
    under = -normal + (0, 0, BRIGHT_EDGE)
    shape.add(places, [under / np.linalg.norm(under)] * len(places), [part.colour] * len(places), [triangle[::-1] for triangle in triangles])
    return normal


def make_fern_far(level: int) -> None:
    """The same fronds, drawn with four or three pieces along each instead of twelve. The teeth of the edge become its mean."""
    source = read_coarser("def fern(", "\ndef tall_grass(", (("def fern(", "def make_far_fern("), ("K = 34", "K = %d" % (4 if level == 1 else 3)), ("(1.0 if k % 2 else 0.22)", "%s" % (0.74 if level == 1 else 0.6))))
    names = dict(globals())
    exec(source, names)
    obj = finish([names["make_far_fern"]("fougere", 5, n=9)], "fougere", MOSS_LIGHT)
    mesh = bmesh.new()
    mesh.from_mesh(obj.data)
    bmesh.ops.triangulate(mesh, faces=mesh.faces)
    mesh.normal_update()
    uv = mesh.loops.layers.uv.active
    shape = Shape()
    fronds = read_parts("ile/fougere")
    near = np.concatenate([part.places for part in fronds])
    low, high = near.min(axis=0), near.max(axis=0)
    for face in mesh.faces:
        if face.calc_area() < 1e-6:
            continue
        places = np.clip([corner.co[:] for corner in face.verts], low, high)
        colour = face.loops[0][uv].uv[:]
        for side in ((0, 1, 2), (2, 1, 0)):
            shape.add_lit(fronds, places, [side], [colour] * 3)
    bpy.data.objects.remove(obj)
    shape.save(f"fougere_{level}")


if __name__ == "__main__":
    FOLDER.mkdir(parents=True, exist_ok=True)
    for level in (1, 2):
        make_tree("objets/chene", level, 0.28, (0.1, 0.5, 0.86), 2.0, True)
        make_tree("ile/chene_large", level, 0.2, (0.1, 0.5, 0.86), 3.0, True)
        make_tree("objets/sapin", level, 0.34, 0.15, 1.2)
        make_tree("ile/sapin_touffu", level, 0.28, 0.06, 1.6)
        make_tree("objets/buisson", level, 0.28, (0.1, 0.5, 0.86), 0.0)
        make_flowers_far(level)
        make_fern_far(level)
