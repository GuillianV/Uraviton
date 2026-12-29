#!/bin/sh
# Pictures from the camera of the game, really in 390x665 (« outils.jeu photo --taille » only changes the window, not the picture).
# sh espace/niveaux/banc/photos_telephone.sh OUT_FOLDER   -> main1.png to main6.png (safe way), yellow.png (shortcut), 6 places each
set -e
root=$PWD; mkdir -p "$1"; out=$(realpath "$1"); copy=$(mktemp -d); trap 'rm -rf "$copy"' EXIT
cp -r jeu "$copy/jeu"
sed -i "s/window_height_override=.*/window_height_override=665/" "$copy/jeu/project.godot"
cd "$copy"
one() {
	PYTHONPATH=$root python -m outils.jeu photo "$out/$1.png" --scene res://parcours/photo.tscn --taille 390x665 --instants 0.5,1.5,2.5,3.5,4.5,5.5 -- niveau=res://niveaux/tutoriel.json a="$2" $3
}
one main1 6,30,48,66,80,92 & one main2 104,116,130,150,166,178 & one main3 186,196,206,214,222,234 & one main4 244,250,257,264,272,290 & wait
one main5 304,326,348,360,384,390 & one main6 396,402,409,418,428,436 & one yellow 2,9,15,20,34,46 chemin=raccourci & wait
