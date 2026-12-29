#!/bin/sh
# sh espace/juge/annonce.sh OUT_FOLDER : 8 games per player and road with traces, then min/middle/max of the times and speeds
out=$1; mkdir -p "$out"
for who in debutant habitue; do for road in principal raccourci; do
	pass=""; [ $road = raccourci ] && pass="passe=raccourci"
	timeout 280 godot --headless --path jeu --fixed-fps 60 res://essais/robot.tscn -- graine=1 parties=8 duree=180 joueur=$who niveau=res://niveaux/tutoriel.json $pass trace=1 sortie="$out/${who}_$road.jsonl" > "$out/${who}_$road.log" 2>&1 &
done; done; wait
python espace/juge/annonce.py "$out"
