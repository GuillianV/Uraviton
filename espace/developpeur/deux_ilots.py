# A copy of the game with two islets on the home island, to try them. In the game there is only one.
# The second one is drawn with plain shapes; it opens the same level under another name. The tree is moved aside to make room for its bridge.
# From the root: python -m espace.developpeur.deux_ilots DOSSIER makes the copy there; navigateur_accueil.py plays it.
import shutil
import sys
from pathlib import Path

from outils import jeu as tool

CHANGES = {
    "accueil/reperes.gd": [
        ('ISLETS: Array[String] = ["ilot"]', 'ISLETS: Array[String] = ["ilot", "ilot2"]'),
        ('"arbre": Vector2(2.4, -2.5), "ilot": Vector2(-1.0, -9.2),', '"arbre": Vector2(3.1, -0.9), "ilot": Vector2(-2.0, -9.2), "ilot2": Vector2(0.6, -12.4),'),
        ('"arbre": Vector2(2.85, -3.9), "ilot": Vector2(-1.4, -12.4),', '"arbre": Vector2(3.4, -2.9), "ilot": Vector2(-1.4, -12.4), "ilot2": Vector2(1.0, -15.6),'),
        ('\t"ilot": [AABB', '\t"ilot2": [AABB(Vector3(-2.2, -0.9, -1.8), Vector3(4.4, 5.3, 3.6)), AABB(Vector3(-2.2, -0.9, -1.8), Vector3(4.4, 5.3, 3.6))],\n\t"ilot": [AABB'),
        ('\t$Ilot1.position = _on(at.ilot, ISLET_M)\n', '\t$Ilot1.position = _on(at.ilot, ISLET_M)\n\t$Ilot2.position = _on(at.ilot2, ISLET_M)\n'),
        ('"ilot": $Ilot1}', '"ilot": $Ilot1, "ilot2": $Ilot2}'),
    ],
    "accueil/reperes.tscn": [('[node name="Chemin"', '[node name="Ilot2" type="Marker3D" parent="."]\n\n[node name="Chemin"')],
    "accueil/accueil.gd": [
        ('GameLoader.FIRST_LEVEL}}', 'GameLoader.FIRST_LEVEL}, "ilot2": {"number": 2, "name": "La falaise", "path": GameLoader.FIRST_LEVEL}}'),
        ('["ilot", "atelier", "arbre"]', '["ilot", "ilot2", "atelier", "arbre"]'),
        ('{"ilot": $FeuilleNiveau, ', '{"ilot": $FeuilleNiveau, "ilot2": $FeuilleNiveau, '),
        ('\t_places = HomePlaces.find_in(_island)\n', '\t_places = HomePlaces.find_in(_island)\n\tmemory.touch_place("ilot2")  # it has no name to write\n\t_draw_second()\n'),
        ('\n# --- The finger\n', '''
func _draw_second() -> void:
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color("7fb23f")
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("b98a56")
	var land := MeshInstance3D.new()
	land.mesh = CylinderMesh.new()
	land.mesh.top_radius = 1.0
	land.mesh.bottom_radius = 0.7
	land.mesh.height = 2.0
	land.material_override = grass
	land.scale = Vector3(2.2, 1.0, 1.8)
	land.position = _places.get_marker("ilot2").position + Vector3.DOWN
	add_child(land)
	var mast: Node3D = load("res://art/arrivee.tscn").instantiate()
	mast.scale = Vector3.ONE * HomePlaces.MAST_SIZE
	mast.position = _places.get_marker("ilot2").position + Vector3(-0.5, 0.0, -0.85)
	add_child(mast)
	for solid: Vector3 in HomePlaces.ISLET_ROUNDS.slice(1):
		var rock := MeshInstance3D.new()
		rock.mesh = SphereMesh.new()
		rock.scale = Vector3.ONE * (solid.z - 0.55) * 1.6
		rock.position = _places.get_marker("ilot2").position + Vector3(solid.x, 0.0, solid.y)
		add_child(rock)
	var road: Curve3D = _places.roads.ilot2
	for i in int(road.get_baked_length() / 0.3):
		var at := road.sample_baked(i * 0.3)
		if at.z < HomePlaces.STAGES[_places.stage].north_m + 0.5 and at.z > _places.get_marker("ilot2").position.z + 1.6:
			var plank := MeshInstance3D.new()
			plank.mesh = BoxMesh.new()
			plank.mesh.size = Vector3(HomePlaces.BRIDGE_WIDTH_M, 0.1, 0.24)
			plank.material_override = wood
			plank.position = at + Vector3.DOWN * 0.05
			add_child(plank)


# --- The finger
'''),
    ],
}


def make_two_islets(copy: Path) -> Path:
    """Side effects: disk."""
    shutil.copytree(tool.GAME_DIR, copy)
    for name, changes in CHANGES.items():
        text = (copy / name).read_text()
        for before, after in changes:
            assert text.count(before) == 1, (name, before)
            text = text.replace(before, after)
        (copy / name).write_text(text)
    return copy


if __name__ == "__main__":
    make_two_islets(Path(sys.argv[1]))
