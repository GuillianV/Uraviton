# sh espace/niveaux/banc/preparer_niveau.sh FOLDER : a copy of the game with the bench, to measure jeu/niveaux/tutoriel.tscn. FOLDER must be new.
set -e
D=$1; B=espace/niveaux/banc
mkdir -p $D; cp -r jeu $D/j; mkdir -p $D/j/banc; cp $B/*.gd $D/j/banc/
for n in pilote franchir lancers; do printf '[gd_scene format=3]\n[ext_resource type="Script" path="res://banc/%s.gd" id="1"]\n[node name="R" type="Node3D"]\nscript = ExtResource("1")\n' $n > $D/j/banc/$n.tscn; done
python3 $B/voies_niveau.py $D
python3 $B/adapter_enfermee.py $D/j/essais/enfermee.gd
timeout 110 godot --headless --path $D/j --import > $D/import.log 2>&1
