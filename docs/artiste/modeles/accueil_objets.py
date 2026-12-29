# Makes the things of the home island: jeu/art/accueil/*.glb. They share the material and the small picture of objets.py.
# Blender: x to the right, -y towards the player, z up, the ground at z 0. A foot goes under the ground, so nothing floats.
# Command line, from the root: blender -b --python-exit-code 1 -P docs/artiste/modeles/accueil_objets.py -- [picture.png]
import random
import sys
from pathlib import Path

OWN_SCRIPT = Path("docs/artiste/modeles/objets.py").resolve()
text = OWN_SCRIPT.read_text(encoding="utf-8")
exec(text[: text.index('\nkk.begin("objets"')])  # kk, set_group(), make_blade(), take_picture()

TARGET_DIR = Path("jeu/art/accueil").resolve()
ROOF_SLOPE = -0.36
BETWEEN = 10  # added to a light: half this cell, half the one on its left. Between wood and wood_dark: a warm brown (wood alone turns to coral in the sun)


def tint(part: bpy.types.Object, light: float) -> bpy.types.Object:
    """Where in its cell this part takes its plain colour: 0 at the top, 1 at the bottom."""
    return set_group(part, round(light * 100))


def close(parts: list, name: str) -> bpy.types.Object:
    obj = kk.finalize(kk.join(parts, name), "prop", origin=(0, 0, 0))
    mesh = obj.data
    swatches, lights = mesh.attributes[kk.SWATCH_ATTR].data, mesh.attributes[GROUP_ATTR].data
    uv = mesh.uv_layers.active.data
    for face in mesh.polygons:
        cell = kk.PALETTE[kk.NAMES[swatches[face.index].value]]
        between, light = divmod(lights[face.index].value, BETWEEN * 100)
        for corner in face.loop_indices:
            uv[corner].uv = ((cell["col"] + (0.0 if between else 0.5)) / kk.COLS, 1.0 - (cell["row"] + light / 100) / kk.ROWS)
    return obj


def bar(size: tuple, place: tuple, swatch: str, light: float, turn=(0, 0, 0), bevel=0.03) -> bpy.types.Object:
    return tint(kk.box(size, loc=place, rot=turn, swatch=swatch, bevel=bevel), light)


def make_workshop() -> bpy.types.Object:
    """An open shelter: the roof covers the back only, the balls are seen from above."""
    rnd = random.Random(5)
    parts = [bar((3.45, 3.3, 0.3), (-0.11, -0.35, 0.02), "stone", 0.2, bevel=0.06)]
    for x in (-1.6, 1.6):
        parts += [bar((0.24, 0.24, 2.85), (x, -0.05, 1.43), "wood", BETWEEN + 0.95), bar((0.22, 0.22, 2.3), (x, 1.15, 1.15), "wood", BETWEEN + 0.95)]
        parts.append(bar((0.18, 1.75, 0.18), (x, 0.5, 2.58), "wood", BETWEEN + 0.95, (math.degrees(-0.44), 0, 0)))
    parts.append(bar((4.2, 0.18, 0.24), (0, -0.5, 2.93), "wood", BETWEEN + 0.9))
    parts.append(bar((4.05, 1.9, 0.07), (0, 0.43, 2.68), "wood", BETWEEN + 0.98, (math.degrees(ROOF_SLOPE), 0, 0), bevel=0))  # no daylight between the tiles
    for row in range(4):
        for i in range(6):
            y = -0.2 + row * 0.42
            place = ((i - 2.5) * 0.69 + (0.05 if row % 2 else -0.05), y, 3.02 - (y + 0.2) * 0.42 + rnd.uniform(-0.015, 0.015))
            parts.append(bar((0.65, 0.52, 0.11), place, "blue", 0.52 if (i + row) % 3 == 0 else 0.68, (math.degrees(ROOF_SLOPE), 0, rnd.uniform(-1.5, 1.5))))
    for i in range(8):
        parts.append(bar((0.42, 0.08, 1.95), ((i - 3.5) * 0.42, 1.18, 1.05), "wood", BETWEEN + (0.75 if i % 3 == 1 else 0.05), bevel=0.02))
    parts += [bar((3.0, 0.62, 0.5), (0, -0.22 + 0.44, 0.34), "wood", BETWEEN + 0.98), bar((3.0, 0.6, 1.0), (0, 0.8, 0.58), "wood", BETWEEN + 0.92)]
    parts.append(tint(kk.cylinder(0.64, 0.6, 14, loc=(0, -1.3, 0.38), swatch="wood", bevel=0.02), BETWEEN + 0.6))
    parts.append(tint(kk.cylinder(0.76, 0.13, 18, loc=(0, -1.3, 0.69), swatch="stone_light", bevel=0.03), 0.6))
    return close(parts, "atelier")


def make_planks() -> bpy.types.Object:
    """The workshop before it is built: six planks in three layers."""
    rnd = random.Random(9)
    parts = []
    for i in range(6):
        layer, side = divmod(i, 2)
        light = rnd.uniform(0.02, 0.3)
        place = (rnd.uniform(-0.06, 0.06), side * 0.38 - 0.19, 0.07 + 0.135 * layer)
        parts.append(bar((2.05 - 0.1 * layer, 0.35, 0.13), place, "wood", BETWEEN + (0.75 if (i + layer) % 2 else light), (0, 0, rnd.uniform(-2, 2))))
    parts += [bar((0.16, 0.85, 0.16), (x, 0, -0.02), "wood_dark", 0.7) for x in (-0.7, 0.7)]
    return close(parts, "planches")


def make_sprout() -> bpy.types.Object:
    """The tree on the first day: a stem, four balls of leaves, freshly dug earth."""
    parts = [tint(kk.lathe([(0.86, -0.1), (0.84, 0.04), (0.6, 0.13), (0.0, 0.16)], 18, swatch="wood", bevel=0, shading="smooth"), BETWEEN + 0.98)]
    for i in range(7):
        angle = 0.5 + i * math.tau / 7
        parts.append(bar((0.2, 0.26, 0.26), (0.9 * math.cos(angle), 0.9 * math.sin(angle), 0.06), "stone_light", 0.25, (0, 0, math.degrees(angle)), 0.045))
    parts.append(tint(kk.cylinder(0.085, 1.1, 8, loc=(0, 0, 0.6), rot=(0, 3, 0), swatch="wood_dark", radius_top=0.055, bevel=0, shading="smooth"), 0.2))
    for i, (x, y, z, radius, swatch, light) in enumerate(((0, 0, 1.4, 0.42, "leaf", 0.3), (0.33, -0.1, 1.13, 0.28, "emerald", 0.3), (-0.31, 0.05, 1.08, 0.31, "emerald", 0.36), (0.05, -0.24, 1.04, 0.24, "leaf", 0.42))):
        ball = kk.sphere(radius, 2, loc=(x, y, z), scale=(1.0, 1.0, 0.92), swatch=swatch, shading="smooth", bevel=0)
        shift = Vector((i * 9.0, 3.0, 1.0))
        for vertex in ball.data.vertices:
            vertex.co *= 1.0 + 0.025 * noise.noise(vertex.co * 5 + shift)
        parts.append(tint(ball, light))
    return close(parts, "pousse")


def make_medal() -> bpy.types.Object:
    """A yellow disc, a cream star. It faces +z of the game (-y here); its middle is at the origin."""
    parts = [tint(kk.cylinder(0.32, 0.12, 20, rot=(90, 0, 0), swatch="gold", bevel=0.025), 0.28)]
    parts.append(tint(kk.cylinder(0.25, 0.14, 20, rot=(90, 0, 0), swatch="gold", bevel=0.01), 0.08))
    star = [(math.sin(i * math.pi / 5) * (0.21 if i % 2 == 0 else 0.095), math.cos(i * math.pi / 5) * (0.21 if i % 2 == 0 else 0.095)) for i in range(10)]
    parts.append(tint(kk.extrude(star, 0.2, swatch="cream", bevel=0), 0.02))
    return close(parts, "medaille")


def make_cloud(name: str, seed: int, count: int) -> bpy.types.Object:
    """Round lumps on one flat base, a cloud of a toy box. One metre is its size: 1.45 to each side."""
    rnd = random.Random(seed)
    parts = []
    for i in range(count):
        along = (i / (count - 1) - 0.5) * 2
        radius = (1 - 0.55 * abs(along)) * rnd.uniform(0.78, 1.0)
        lump = kk.sphere(1.0, 3, swatch="stone_light", shading="smooth", bevel=0)
        for vertex in lump.data.vertices:
            flat = 0.25 if vertex.co.z < 0 else 1.0
            vertex.co = Vector((vertex.co.x * radius + along * 1.45, vertex.co.y * radius * 0.8 + 0.0, vertex.co.z * radius * 0.62 * flat))
        lump.data.transform(Matrix.Translation((0, rnd.uniform(-0.3, 0.3), 0)))
        parts.append(tint(lump, 0.0))
    return close(parts, name)


def make_posy(name: str, petals: tuple, heads: int, seed: int) -> bpy.types.Object:
    """A low clump of flowers with pointed petals, seen from above."""
    rnd = random.Random(seed)
    parts = []
    for i in range(12):
        parts.append(tint(make_blade(rnd, (rnd.uniform(-0.12, 0.12), rnd.uniform(-0.1, 0.1), 0), i * 2.4, rnd.uniform(0.18, 0.3), 0.26, 0.055, "leaf" if i % 2 else "emerald"), 0.45 if i % 2 else 0.35))
    for i in range(heads):
        reach = 0.33 * math.sqrt((i + 0.4) / heads)
        x, y, tall = reach * math.cos(i * 2.4), reach * 0.85 * math.sin(i * 2.4), 0.42 - 0.35 * reach + rnd.uniform(-0.03, 0.03)
        flower = [((0.045 if k % 2 else 0.125) * math.cos(math.pi * k / 5), (0.045 if k % 2 else 0.125) * math.sin(math.pi * k / 5)) for k in range(10)]
        turn = (-48 + rnd.uniform(-12, 12), 0, 60 * x)
        parts.append(tint(kk.extrude(flower, 0.03, loc=(x, y, tall), rot=turn, swatch=petals[i % len(petals)][0], bevel=0), petals[i % len(petals)][1]))
        parts.append(tint(kk.sphere(0.036, 1, loc=(x, y - 0.012, tall + 0.014), swatch="gold", bevel=0), 0.15))
    return close(parts, name)


kk.begin("accueil", size=1.0)
objects = [
    # The pine of the island without its yellow top, which shows too much from above.
    pine("sapin_vert", 0, seed=11, tiers=[(1.05, 1.55, 1.9), (1.95, 1.4, 1.5), (2.8, 1.3, 1.12), (3.65, 1.5, 0.84)],
         ramp=[("leaf", 0.14), ("leaf", 0.08), ("leaf", 0.02), ("leaf", -0.05)], trunk_h=1.6, trunk_r=0.36, dead_from=3, mush=[], lean=(0.14, 0.06)),
    make_workshop(), make_planks(), make_sprout(), make_medal(), make_cloud("nuage_long", 3, 6), make_cloud("nuage_court", 8, 4),
    make_posy("fleurs_blanches", (("cream", 0.0), ("cream", 0.05), ("gold", 0.02)), 11, 4), make_posy("fleurs_bleues", (("sky", 0.3), ("blue", 0.05)), 8, 6),
]
TARGET_DIR.mkdir(exist_ok=True)
for obj in objects:
    count = kk.report(obj, verbose=False)["tris"]
    for other in bpy.context.view_layer.objects:
        other.select_set(other is obj)
    path = TARGET_DIR / f"{obj.name}.glb"
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", use_selection=True, export_apply=True, export_image_format="NONE")
    print("OBJET", obj.name, count, "triangles", [round(size, 2) for size in obj.dimensions], path.stat().st_size, "octets")
    if count > MAX_TRIANGLES:
        raise SystemExit(f"{obj.name} : trop de triangles")
if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1:
    take_picture(objects, sys.argv[sys.argv.index("--") + 1])
