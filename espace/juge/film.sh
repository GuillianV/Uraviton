#!/bin/sh
# Images of the robot while it rolls, really in 390x665, one every half second.
# sh espace/juge/film.sh OUT.png FIRST_S LAST_S [robot arguments, for example passe=raccourci]
root=$PWD; out=$(realpath "$1"); first=$2; last=$3; shift 3
copy=$(mktemp -d); trap 'rm -rf "$copy"' EXIT
cp -r jeu "$copy/jeu"; sed -i "s/window_height_override=.*/window_height_override=665/" "$copy/jeu/project.godot"; cd "$copy"
times=$(python -c "print(','.join(str($first+i*0.5) for i in range(int(($last-$first)*2)+1)))")
PYTHONPATH=$root python -m outils.jeu photo "$out" --scene res://essais/robot.tscn --taille 390x665 --instants "$times" -- graine=1 parties=1 duree=60 joueur=habitue niveau=res://niveaux/tutoriel.json "$@"
