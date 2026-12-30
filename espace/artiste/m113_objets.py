# Makes the models looked at in M113: espace/artiste/vitrines/m113/*.glb. Nothing goes to the game.
# Same frame, material and colours as docs/artiste/modeles/accueil_objets.py: -y towards the player, z up, the ground at z 0.
# Command line, from the root: blender -b --python-exit-code 1 -P espace/artiste/m113_objets.py [-- quatre]
import sys
from pathlib import Path

text = Path("docs/artiste/modeles/accueil_objets.py").read_text(encoding="utf-8")
exec(text[: text.index("\ndef make_workshop")])  # kk, tint(), close(), bar(), BETWEEN

TARGET_DIR = Path("espace/artiste/vitrines/m113").resolve()
WOOD = BETWEEN + 0.6


def move(parts: list, matrix: Matrix) -> list:
    for part in parts:
        part.data.transform(matrix)
    return parts


def round_step(radius: float, low: float, high: float, light: float, swatch="stone", sides=20) -> bpy.types.Object:
    return tint(kk.cylinder(radius, high - low, sides, loc=(0, 0, (low + high) / 2), swatch=swatch, bevel=0.05), light)


def make_stump(radius: float, top: float) -> list:
    sides, rnd = 18, random.Random(4)
    rings = []
    for z, size in ((-0.15, 1.45), (0.06, 1.3), (0.3, 1.08), (top - 0.08, 1.0), (top, 0.95)):
        ring = []
        for i in range(sides):
            angle = math.tau * i / sides
            root = 1.0 + (0.16 if i % 3 == 0 else -0.05) * max(0.0, 1.0 - z / 0.5)
            reach = radius * size * root * (1.0 + 0.05 * math.sin(i * 2.6))
            ring.append((reach * math.cos(angle), reach * math.sin(angle), z))
        rings.append(ring)
    parts = [tint(make_loft("pied", rings, "wood"), BETWEEN + 0.75)]
    for size, light in ((0.9, 0.35), (0.62, 0.6), (0.54, 0.35), (0.3, 0.6), (0.22, 0.35)):
        parts.append(tint(kk.cylinder(radius * size, 0.05, 18, loc=(0, 0, top + 0.02 * (1 - size)), swatch="wood_light", bevel=0), light))
    return parts


# One
PAGE = Vector((1.5, 2.15))  # one page: across, along
CURVE = [(0.0, 0.1), (0.12, 0.27), (0.32, 0.38), (0.55, 0.39), (0.85, 0.33), (1.2, 0.26), (1.5, 0.22)]


def get_height(across: float) -> float:
    across = abs(across)
    for (a, low), (b, high) in zip(CURVE, CURVE[1:]):
        if across <= b:
            share = (across - a) / (b - a)
            return low + (high - low) * share
    return CURVE[-1][1]


def ink(outline: list, swatch: str, light: float, thick=0.03) -> bpy.types.Object:
    """A flat shape laid on the page: x across, y along."""
    bm = bmesh.new()
    top = [bm.verts.new((x, y, get_height(x) + thick)) for x, y in outline]
    low = [bm.verts.new((x, y, get_height(x) - 0.03)) for x, y in outline]
    bm.faces.new(top)
    for i in range(len(outline)):
        j = (i + 1) % len(outline)
        bm.faces.new((top[j], top[i], low[i], low[j]))
    bmesh.ops.triangulate(bm, faces=bm.faces)
    return tint(kk._make(bm, "encre", swatch, (0, 0, 0), (0, 0, 0), 0, "flat", 40), light)


def line(x0: float, x1: float, y: float, wide: float, swatch: str, light: float) -> bpy.types.Object:
    steps = [x0 + (x1 - x0) * i / 6 for i in range(7)]
    return ink([(x, y - wide / 2) for x in steps] + [(x, y + wide / 2) for x in reversed(steps)], swatch, light)


def disc(x: float, y: float, radius: float, swatch: str, light: float, thick=0.03) -> bpy.types.Object:
    return ink([(x + radius * math.cos(math.tau * i / 20), y + radius * math.sin(math.tau * i / 20)) for i in range(20)], swatch, light, thick)


def get_star(x: float, z: float, size: float, inner=0.5) -> list:
    """Around, against the clock, one point up."""
    points = []
    for i in range(10):
        reach, angle = size * (inner if i % 2 else 1.0), math.pi / 2 + math.tau * i / 10
        points.append((x + reach * math.cos(angle), z + reach * math.sin(angle)))
    return points


def make_book() -> list:
    """Lying flat, its pages empty."""
    book = []
    for side in (-1, 1):
        half = [(0.0, 0.0)] + [(x * side, z) for x, z in CURVE] + [(PAGE.x * side, 0.0)]
        if side > 0:
            half.reverse()
        book.append(tint(kk.extrude(half, PAGE.y, swatch="cream", bevel=0), 0.3))
        book.append(bar((1.66, 2.4, 0.1), (0.83 * side, 0, -0.02), "blue", 0.55, bevel=0.03))
        for k in range(3):  # the edges of the pages
            book.append(bar((1.44, PAGE.y + 0.03, 0.018), (0.76 * side, 0, 0.07 + 0.055 * k), "beige", 0.55, bevel=0))
        for end in (-1, 1):
            book.append(bar((0.34, 0.34, 0.14), (1.52 * side, 1.05 * end, -0.02), "gold", 0.2, bevel=0.03))
    book.append(tint(kk.cylinder(0.14, 2.4, 10, loc=(0, 0, -0.03), rot=(90, 0, 0), swatch="blue", bevel=0.02), 0.7))
    return book


def stand(book: list, name: str) -> bpy.types.Object:
    """With its ribbon, leaning on the stump."""
    strip = [(0.08, -1.0), (0.3, -1.0), (0.3, -1.55), (0.19, -1.42), (0.08, -1.55)]
    book.append(tint(kk.extrude(strip, 0.04, loc=(0, 0, 0.12), rot=(-90, 0, 0), swatch="gold", bevel=0), 0.2))
    move(book, Matrix.Translation((0, 0.0, 1.62)) @ Matrix.Rotation(math.radians(36), 4, "X"))
    parts = make_stump(0.8, 1.05)
    parts.append(bar((1.5, 0.9, 0.5), (0, 0.3, 1.22), "wood", WOOD, (36, 0, 0), 0.04))
    return close(parts + book, name)


def make_one() -> bpy.types.Object:
    book = make_book()
    for row in range(3):
        y = 0.66 - row * 0.64
        book.append(ink(get_star(0.42, y, 0.27), "gold", 0.3, 0.05))
        book.append(line(0.8, [1.36, 1.2, 1.3][row], y, 0.17, "slate", 0.5))
    for i in range(12):  # in slices, to follow the curve of the page
        x0, x1 = -1.38 + 1.26 * i / 12, -1.38 + 1.26 * (i + 1) / 12
        z0, z1 = (-0.62 + 0.46 * math.sin(math.pi * (x + 1.38) / 1.26) for x in (x0, x1))
        book.append(ink([(x0, -0.92), (x1, -0.92), (x1, z1), (x0, z0)], "leaf", 0.3, 0.035))
    book.append(ink([(-1.02, -0.34), (-0.9, -0.34), (-0.9, 0.96), (-1.02, 0.96)], "slate", 0.5, 0.05))
    for i in range(10):
        x0, x1 = -0.9 + 0.72 * i / 10, -0.9 + 0.72 * (i + 1) / 10
        h0, h1 = 0.36 * (1 - i / 10), 0.36 * (1 - (i + 1) / 10)
        shape = [(x0, 0.58 - h0), (x1, 0.58 - h1), (x1, 0.58 + h1), (x0, 0.58 + h0)]
        book.append(ink(shape if h1 > 0.001 else [shape[0], shape[1], shape[3]], "gold", 0.3, 0.045))
    return stand(book, "un")


# Two
def make_leaf(long: float, wide: float, light: float) -> bpy.types.Object:
    """Along +x from the origin, folded in the middle, thick enough for a toy. Its front is -y."""
    bm = bmesh.new()
    shape = [(0.0, 0.05), (0.22, 0.36), (0.5, 0.5), (0.78, 0.34), (1.0, 0.0)]
    middle = [bm.verts.new((x * long, -0.13 * math.sin(math.pi * min(x + 0.1, 1)) - 0.03, 0)) for x, _ in shape]
    back = [bm.verts.new((x * long, 0.06, 0)) for x, _ in shape[:-1]] + [middle[-1]]
    for side in (-1, 1):
        rim = [bm.verts.new((x * long, 0.0, side * z * wide)) for x, z in shape[:-1]] + [middle[-1]]
        for i in range(len(shape) - 1):
            for a in (middle, back):
                face = [a[i], a[i + 1], rim[i + 1], rim[i]]
                bm.faces.new(list(dict.fromkeys(face)))
        bm.faces.new((middle[0], rim[0], back[0]))
    return tint(kk._make(bm, "feuille", "gold", (0, 0, 0), (0, 0, 0), 0, "auto", 25), light)


def make_laurel(radius: float, count=8, long=0.74, wide=0.36, dark=0.0) -> list:
    """Two golden branches, upright, open at the top."""
    parts = []
    for side in (-1, 1):
        points = []
        for i in range(15):
            angle = math.radians(-90 + side * (4 + 146 * i / 14))
            points.append(Vector((radius * math.cos(angle), 0, radius * math.sin(angle))))
        for a, b in zip(points, points[1:]):
            way = b - a
            stem = kk.cylinder(0.06, way.length + 0.03, 6, swatch="gold", bevel=0)
            stem.data.transform(Matrix.Translation((a + b) / 2) @ way.to_track_quat("Z", "Y").to_matrix().to_4x4())
            parts.append(tint(stem, 0.45))
        for i in range(count):
            along = 14 + 134 * i / (count - 1)
            angle = math.radians(-90 + side * along)
            size = 1.0 - 0.28 * i / count
            for turn, light in ((side * 38, 0.1), (-side * 34, 0.26)):
                leaf = make_leaf(long * size, wide * size, light + dark)
                heading = angle + math.radians(side * 90 - turn)
                leaf.data.transform(Matrix.Translation((radius * math.cos(angle), -0.02 * (i % 2), radius * math.sin(angle))) @ Matrix.Rotation(-heading, 4, "Y"))
                parts.append(leaf)
        end = points[-1]
        leaf = make_leaf(long * 0.55 / 0.74, wide * 0.3 / 0.36, 0.12 + dark)
        leaf.data.transform(Matrix.Translation(end) @ Matrix.Rotation(-math.radians(-90 + side * 150 + side * 90), 4, "Y"))
        parts.append(leaf)
    return parts


def make_two(name="deux") -> bpy.types.Object:
    radius = 1.12
    parts = make_laurel(radius)
    # A knot of ribbon at the foot.
    for side in (-1, 1):
        loop = [(0, 0), (0.28, 0.24), (0.56, 0.22), (0.6, 0.0), (0.52, -0.16), (0.26, -0.14)]
        tail = [(0.02, -0.05), (0.2, -0.05), (0.5, -0.5), (0.36, -0.46), (0.26, -0.58)]
        for shape, light in ((loop, 0.5), (tail, 0.7)):
            shape = [(x * side, z) for x, z in shape]
            parts.append(tint(kk.extrude(shape, 0.16, loc=(0, -0.2, -radius), swatch="blue", bevel=0.03), light))
    parts.append(bar((0.26, 0.26, 0.28), (0, -0.24, -radius), "blue", 0.4, bevel=0.05))
    move(parts, Matrix.Translation((0, 0.0, 2.12)) @ Matrix.Rotation(math.radians(-18), 4, "X"))
    parts += [round_step(1.3, -0.2, 0.26, 0.45), round_step(0.95, 0.2, 0.56, 0.2)]
    parts.append(bar((0.5, 0.34, 0.6), (0, -0.28, 0.62), "stone", 0.35, (-18, 0, 0), 0.05))
    return close(parts, name)


# Three
def get_shield(size: float, low=0.0) -> list:
    """Around, from the top middle: x, z."""
    right = [(0.0, 1.32), (0.45, 1.2), (0.85, 1.14), (1.22, 1.28), (1.27, 0.7), (1.22, 0.1), (1.02, -0.5), (0.65, -1.02), (0.0, -1.5)]
    outline = right + [(-x, z) for x, z in reversed(right[1:-1])]
    return [(x * size, z * size + low) for x, z in reversed(outline)]


def make_facets(x: float, z: float, size: float) -> list:
    """The ten facets of a star in relief, one side light and one side dark."""
    points, parts = get_star(x, z, size), []
    for side in (0, 1):
        bm = bmesh.new()
        for i in range(side, 10, 2):
            a, b = points[i], points[(i + 1) % 10]
            bm.faces.new([bm.verts.new(v) for v in ((x, -0.44, z), (a[0], -0.24, a[1]), (b[0], -0.24, b[1]))])
        parts.append(tint(kk._make(bm, "facette", "gold", (0, 0, 0), (0, 0, 0), 0, "flat", 40), 0.5 if side else 0.1))
    return parts


def make_three() -> bpy.types.Object:
    shield = [tint(kk.extrude(get_shield(1.0), 0.26, swatch="gold", bevel=0.05), 0.2), tint(kk.extrude(get_shield(0.84), 0.36, swatch="blue", bevel=0.03), 0.6)]
    half = [(0.0, 1.32), (0.45, 1.2), (0.85, 1.14), (1.22, 1.28), (1.27, 0.7), (1.22, 0.1), (1.02, -0.5), (0.65, -1.02), (0.0, -1.5)]
    shield.append(tint(kk.extrude([(x * 0.84, z * 0.84) for x, z in reversed(half)], 0.38, swatch="blue", bevel=0), 0.3))
    star = kk.extrude(list(get_star(0.0, 0.04, 0.72)), 0.62, swatch="gold", bevel=0)
    for vertex in star.data.vertices:
        if vertex.co.y < 0:  # its front swells to the middle
            vertex.co.y = -0.24
    shield.append(tint(star, 0.12))
    shield += make_facets(0.0, 0.04, 0.72)
    move(shield, Matrix.Translation((0, -0.1, 1.86)) @ Matrix.Scale(1.12, 4) @ Matrix.Rotation(math.radians(-20), 4, "X"))
    parts = [round_step(1.25, -0.2, 0.26, 0.45), round_step(0.9, 0.2, 0.5, 0.2)]
    parts.append(bar((0.2, 0.2, 2.2), (0, 0.7, 1.1), "wood", WOOD, (22, 0, 0)))
    return close(parts + shield, "trois")


# Four: the book of one, with the laurel of two on the left and one drawing for each line on the right
SMALL = 0.8  # the drawings, around the middle of their line: air between them


def lay(outline: list, swatch: str, light: float, thick=0.05) -> bpy.types.Object:
    """Like ink, cut in thin slices so that a wide shape follows the page."""
    bm = bmesh.new()
    top, low = ([bm.verts.new((x, y, z)) for x, y in outline] for z in (thick, -0.03))
    bm.faces.new(top)
    for i in range(len(outline)):
        j = (i + 1) % len(outline)
        bm.faces.new((top[j], top[i], low[i], low[j]))
    bmesh.ops.triangulate(bm, faces=bm.faces)
    left, right = min(x for x, _ in outline), max(x for x, _ in outline)
    for i in range(1, math.ceil((right - left) / 0.09)):
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(left + 0.09 * i, 0, 0), plane_no=(1, 0, 0))
    for vertex in bm.verts:
        vertex.co.z += get_height(vertex.co.x)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    return tint(kk._make(bm, "encre", swatch, (0, 0, 0), (0, 0, 0), 0, "flat", 40), light)


def get_round(x: float, y: float, radius: float) -> list:
    return [(x + radius * math.cos(math.tau * i / 16), y + radius * math.sin(math.tau * i / 16)) for i in range(16)]


def draw(shapes: list, x: float, y: float) -> list:
    return [lay([(x + SMALL * a, y + SMALL * b) for a, b in outline], *look) for outline, *look in shapes]


def mirror(half: list) -> list:
    return half + [(-x, y) for x, y in reversed(half[:-1])]


WATCH = [
    ([(-0.06, 0.16), (0.06, 0.16), (0.06, 0.25), (0.12, 0.25), (0.12, 0.33), (-0.12, 0.33), (-0.12, 0.25), (-0.06, 0.25)], "blue", 0.75),
    (get_round(0, -0.04, 0.27), "blue", 0.55),
    (get_round(0, -0.04, 0.185), "cream", 0.2, 0.065),
    ([(-0.05, -0.05), (0.01, -0.09), (0.11, 0.055), (0.05, 0.095)], "blue", 0.75, 0.08),
]
BELL = [
    (get_round(0, -0.2, 0.085), "gold", 0.85),
    (get_round(0, 0.26, 0.06), "gold", 0.85),
    (mirror([(0.27, -0.17), (0.2, -0.07), (0.185, 0.08), (0.12, 0.2), (0.0, 0.25)]), "gold", 0.5, 0.065),
]
PIN = [
    (mirror([(0.1, -0.46), (0.165, -0.34), (0.195, -0.2), (0.175, -0.07), (0.105, 0.05), (0.085, 0.11), (0.135, 0.18), (0.15, 0.26), (0.11, 0.34), (0.0, 0.38)]), "blue", 0.75),
    ([(-0.107, 0.045), (0.107, 0.045), (0.09, 0.12), (-0.09, 0.12)], "gold", 0.3, 0.065),
]
TICK = [  # two full strokes: one hollow outline would be filled
    ([(-0.25, 0.01), (-0.07, -0.24), (0.01, -0.13), (-0.16, 0.1)], "leaf", 0.75),
    ([(-0.07, -0.24), (0.02, -0.21), (0.26, 0.2), (0.16, 0.27), (-0.1, -0.15)], "leaf", 0.75),
]


def make_crowned_book() -> list:
    book = make_book()
    laurel = make_laurel(1.12, 6, 0.86, 0.5, 0.2)
    for part in laurel:
        for vertex in part.data.vertices:
            x, y, z = vertex.co
            x = -0.77 + 0.385 * x
            vertex.co = (x, -0.05 + 0.44 * z, get_height(x) + 0.07 - 0.85 * y)  # taller than wide: the page is seen leaning
    return book + laurel


def make_four() -> bpy.types.Object:
    book = make_crowned_book()
    for row, shapes in enumerate((WATCH, BELL, PIN)):
        y = 0.66 - row * 0.64
        book += draw(shapes, 0.36, y)
        book.append(line(0.64, [1.0, 0.88, 0.95][row], y, 0.17, "slate", 0.5))
        book += draw(TICK, 1.25, y)
    return stand(book, "quatre")


# The one the user chose: its right page stays empty here, vitrines/m113/page.gd prints the last feats on it
def make_chosen() -> bpy.types.Object:
    return stand(make_crowned_book(), "livre")


MAKERS = {"un": make_one, "deux": make_two, "trois": make_three, "quatre": make_four, "livre": make_chosen}
kk.begin("m113", size=1.0)
TARGET_DIR.mkdir(exist_ok=True)
for name in sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else MAKERS:
    obj = MAKERS[name]()
    count = kk.report(obj, verbose=False)["tris"]
    for other in bpy.context.view_layer.objects:
        other.select_set(other is obj)
    bpy.ops.export_scene.gltf(filepath=str(TARGET_DIR / f"{obj.name}.glb"), export_format="GLB", use_selection=True, export_apply=True, export_image_format="NONE")
    print("OBJET", obj.name, count, "triangles", [round(size, 2) for size in obj.dimensions])
    if count > MAX_TRIANGLES:
        raise SystemExit(f"{obj.name} : trop de triangles")
