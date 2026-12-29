# Makes the nine things of the island: jeu/art/ile/*.glb. They share the material and the small picture of objets.py.
# Trees, dead wood, ferns and ruins start from the scripts of the user, read at build time, never copied here, and made coarser.
# Command line, from the root: blender -b --python-exit-code 1 -P docs/artiste/modeles/ile_objets.py -- [picture.png]
import random
import sys
from pathlib import Path

OWN_SCRIPT = Path("docs/artiste/modeles/objets.py").resolve()
text = OWN_SCRIPT.read_text(encoding="utf-8")
exec(text[: text.index('\nkk.begin("objets"')])  # finish(), make_blade(), take_picture(), read_functions()
__file__ = str(TREES_DIR / "arbres_v2.py")

trees = read_functions("arbres_v2.py", '\nG = ("leaf"')
# Same shapes, fewer points: two teeth for each lobe, trunks of 14 sides, roots and branches of 5 or 6.
for fine, coarse in (("U = lobes * 8", "U = lobes * 4"), ("U = 44", "U = 14"), ("/ 0.08)", "/ 0.3)"), ("max(10, int", "max(5, int"),
                     ("steps = 10", "steps = 5"), ("n = 9", "n = 4"), ("k = 5  #", "k = 2  #"), ("segs=10", "segs=6"), ("segs=6, cap", "segs=5, cap"), ("length=(1.6, 2.6)", "length=(1.0, 1.4)"), ("length=(1.3, 2.0)", "length=(0.9, 1.2)")):
    if fine not in trees:
        raise SystemExit(f"arbres_v2.py a changé : {fine}")
    trees = trees.replace(fine, coarse)
exec(trees)
BODY = ((0.72, 0.14), (0.54, 0.36), (0.36, 0.59), (0.17, 0.83))
PAD_PROF = ((0.97, 0.26), (0.84, 0.56), (0.55, 0.82), (0.22, 0.96))
WALL_RES = (0.3, 0.45, 0.25)
STONES = ("stone",)  # white is for the edges of the path


def crack_set(*_args, **_options) -> list:
    return []  # with stones this coarse, a crack is a big dark tooth



TARGET_DIR = Path("jeu/art/ile").resolve()
MOSS_LIGHT = {"wood_dark": 0.05, "wood": 0.8, "beige": 0.12, "wood_light": 0.3, "leaf": 0.35, "emerald": 0.25, "leaf_bright": 0.35, "olive": 0.3, "dirt": 0.5}


def thin_out(obj: bpy.types.Object, triangles: int) -> bpy.types.Object:
    """Fewer triangles, before the colours are laid: a face keeps the one it had."""
    mesh = obj.data
    now = sum(len(face.vertices) - 2 for face in mesh.polygons)
    change = obj.modifiers.new("moins", "DECIMATE")
    change.ratio = min(1.0, triangles / now)
    with bpy.context.temp_override(object=obj, active_object=obj):
        bpy.ops.object.modifier_apply(modifier=change.name)
    return obj


def make_mossy_rock() -> bpy.types.Object:
    """Two split blocks, their feet dark, moss on top only."""
    parts = [make_stone(17, (1.5, 1.2, 1.5), (0, 0, 0.3)), make_stone(29, (0.8, 0.75, 0.7), (1.5, -0.6, 0.12))]
    obj = kk.join(parts, "rocher_mousse")
    mesh = bmesh.new()
    mesh.from_mesh(obj.data)
    bmesh.ops.triangulate(mesh, faces=mesh.faces)
    long_edges = [edge for edge in mesh.edges if edge.calc_length() > 0.45]
    bmesh.ops.subdivide_edges(mesh, edges=long_edges, cuts=1)
    bmesh.ops.triangulate(mesh, faces=mesh.faces)
    mesh.to_mesh(obj.data)
    shift = Vector((13.0, 4.0, 8.0))

    def moss(centre: Vector, normal: Vector) -> str | None:
        return "leaf" if normal.z > 0.45 and fbm(centre * 0.9, shift, 1.0, 2) + 0.6 * normal.z > 0.42 else None

    colorize(obj, moss)
    kk.finalize(obj, "organic", origin=(0, 0, 0))
    uv_groups(set_group(obj, 1), {1: -0.12}, t0=0.7, slope=0.3)
    return obj


def make_ruin(obj: bpy.types.Object, triangles: int) -> bpy.types.Object:
    thin_out(obj, triangles)
    swatches = obj.data.attributes[kk.SWATCH_ATTR].data
    for face in swatches:
        if kk.NAMES[face.value] in ("stone_light", "stone_dark"):
            face.value = kk.PALETTE["stone"]["index"]
    with bpy.context.temp_override(object=obj, active_object=obj, selected_objects=[obj], selected_editable_objects=[obj]):
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
    return kk.finalize(obj, "architecture", origin=(0, 0, 0))


def make_tall_grass() -> bpy.types.Object:
    """Bent blades, dark at the foot, pale at the tip."""
    rnd = random.Random(44)
    parts = []
    for i in range(34):
        reach = 0.75 * math.sqrt((i + 0.5) / 34)
        angle = i * 2.4
        foot = (reach * math.cos(angle), 0.8 * reach * math.sin(angle), 0)
        blade = make_blade(rnd, foot, angle + rnd.uniform(-0.6, 0.6), rnd.uniform(0.85, 1.35) * (1.0 - 0.35 * reach), rnd.uniform(0.2, 0.55), 0.06, ("leaf_bright", "leaf", "leaf_bright", "olive")[i % 4])
        middle = max(vertex.co.z for vertex in blade.data.vertices) * 0.4
        parts.append(kk.paint(blade, "emerald", where=lambda centre, normal: centre.z < middle) or blade)
    return finish(parts, "herbes_hautes", MOSS_LIGHT)


def make_fern() -> bpy.types.Object:
    """Cut fronds, drawn on both sides."""
    obj = make_coarse_fern("fougere", 5, n=9)
    mesh = bmesh.new()
    mesh.from_mesh(obj.data)
    copy = bmesh.ops.duplicate(mesh, geom=mesh.verts[:] + mesh.edges[:] + mesh.faces[:])
    bmesh.ops.reverse_faces(mesh, faces=[item for item in copy["geom"] if isinstance(item, bmesh.types.BMFace)])
    mesh.to_mesh(obj.data)
    return finish([obj], "fougere", MOSS_LIGHT)


def read_coarser(start: str, end: str, changes: tuple) -> str:
    source = read_functions("foret_sol.py", end)
    source = source[source.index(start):]
    for fine, coarse in changes:
        if fine not in source:
            raise SystemExit(f"foret_sol.py a changé : {fine}")
        source = source.replace(fine, coarse)
    return source


exec(read_coarser("def fern(", "\ndef tall_grass(", (("def fern(", "def make_coarse_fern("), ("K = 34", "K = 12"))))
exec(read_coarser("def hollow_stump(", "\ndef fallen_log(", (("nz = 20", "nz = 7"), ("ni = 7", "ni = 3"))))
exec(read_coarser("def fallen_log(", "\n# ---- low vegetation", (("nx = 34", "nx = 12"), ("segs=10", "segs=6"), ("range(8)", "range(5)"), ("s / 8", "s / 5"), ("ln / 7", "ln / 4"), ("rnd.randint(2, 4)", "2"), ('_branch{i}", "wood")', '_branch{i}", "wood_dark")'), ('_twig{i}", "wood")', '_twig{i}", "wood_dark")'))))


kk.begin("ile", size=3.0)
objects = [
    pine_v2("sapin_touffu", 107, make_tiers(107, 5, 1.4, 7.0, 2.3, 0.8), [("leaf", 0.0), ("leaf", -0.04), ("leaf", -0.1), ("olive", 0.12), ("olive", -0.02)], 2.0, 0.42, 3, (-0.14, 0.1)),
    oak_v2("chene_large", 722, crown_r=2.2, crown_z=3.1, n_side=6, top_R=2.2, trunk_r=0.55, trunk_h=3.2, n_top=2, pad_scale=1.1,
           colors=[("leaf", 0.04, 1), ("emerald", -0.04, 2), ("emerald", 0.06, 1)]),
    make_mossy_rock(),
    finish([hollow_stump("souche_creuse", 61, R=0.7, H=1.1, segs=18)], "souche_creuse", MOSS_LIGHT),
    finish([fallen_log("tronc_couche", 62, L=4.4, R=0.42, segs=12)], "tronc_couche", MOSS_LIGHT),
    make_tall_grass(),
    make_fern(),
    make_ruin(wall_var("ruine_mur", 2409, 2.6, 0.75, 0.3, fallen=2, ml=0.1), 1800),
    make_ruin(column_var("ruine_colonne", 2107, stand_h=2.4, flutes=10, ml=0.2, fallen=("top", 1.1, (2.0, -1.1), 125)), 2000),
]
TARGET_DIR.mkdir(exist_ok=True)
for obj in objects:
    count = kk.report(obj, verbose=False)["tris"]
    for other in bpy.context.view_layer.objects:
        other.select_set(other is obj)
    path = TARGET_DIR / f"{obj.name}.glb"
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", use_selection=True, export_apply=True, export_image_format="NONE")
    print("OBJET", obj.name, count, "triangles", [round(size, 1) for size in obj.dimensions], path.stat().st_size, "octets")
    if count > MAX_TRIANGLES:
        raise SystemExit(f"{obj.name} : trop de triangles")
if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1:
    take_picture(objects, sys.argv[sys.argv.index("--") + 1])
