# Makes the book of the feats on the home island: jeu/art/accueil/livre.glb. A golden laurel in relief on the left page; the right one stays white, always.
# Same frame, material and colours as accueil_objets.py: -y towards the player, z up, the ground at z 0.
# Command line, from the root: blender -b --python-exit-code 1 -P docs/artiste/modeles/livre.py
from pathlib import Path

text = Path("docs/artiste/modeles/accueil_objets.py").read_text(encoding="utf-8")
exec(text[: text.index("\ndef make_workshop")])  # kk, tint(), close(), bar(), BETWEEN, TARGET_DIR

WOOD = BETWEEN + 0.6
PAGE = Vector((1.5, 2.15))  # one page: across, along
CURVE = [(0.0, 0.1), (0.12, 0.27), (0.32, 0.38), (0.55, 0.39), (0.85, 0.33), (1.2, 0.26), (1.5, 0.22)]  # of a page: across, height


def move(parts: list, matrix: Matrix) -> list:
    for part in parts:
        part.data.transform(matrix)
    return parts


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


def get_height(across: float) -> float:
    across = abs(across)
    for (a, low), (b, high) in zip(CURVE, CURVE[1:]):
        if across <= b:
            share = (across - a) / (b - a)
            return low + (high - low) * share
    return CURVE[-1][1]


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


def make_crowned_book() -> list:
    book = make_book()
    laurel = make_laurel(1.12, 6, 0.86, 0.5, 0.2)
    for part in laurel:
        for vertex in part.data.vertices:
            x, y, z = vertex.co
            x = -0.77 + 0.385 * x
            vertex.co = (x, -0.05 + 0.44 * z, get_height(x) + 0.07 - 0.85 * y)  # taller than wide: the page is seen leaning
    return book + laurel


kk.begin("livre", size=1.0)
obj = stand(make_crowned_book(), "livre")
count = kk.report(obj, verbose=False)["tris"]
for other in bpy.context.view_layer.objects:
    other.select_set(other is obj)
bpy.ops.export_scene.gltf(filepath=str(TARGET_DIR / "livre.glb"), export_format="GLB", use_selection=True, export_apply=True, export_image_format="NONE")
print("OBJET", obj.name, count, "triangles", [round(size, 2) for size in obj.dimensions])
if count > MAX_TRIANGLES:
    raise SystemExit("livre : trop de triangles")
