# sh espace/niveaux/banc/preparer.sh FOLDER : a copy of the game with the draft course in it, from the root of the base
set -e
D=$1; B=espace/niveaux/banc
mkdir -p $D
[ -d $D/j ] || { cp -r jeu $D/j; timeout 110 godot --headless --path $D/j --import > $D/import.log 2>&1; }
mkdir -p $D/j/banc; cp $B/*.gd $D/j/banc/
sed -e 's#res://regles/partie.gd#res://banc/monde.gd#' jeu/principal.tscn > $D/j/banc/monde.tscn
for n in saut arret pilote franchir photos; do printf '[gd_scene format=3]\n[ext_resource type="Script" path="res://banc/%s.gd" id="1"]\n[node name="R" type="Node3D"]\nscript = ExtResource("1")\n' $n > $D/j/banc/$n.tscn; done
python3 $B/parcours.py $D && cp $D/essai.json $D/j/essai.json
python3 $B/adapter_enfermee.py $D/j/essais/enfermee.gd
