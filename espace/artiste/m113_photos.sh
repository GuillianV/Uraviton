#!/bin/sh
# Takes the pictures of M113, four at a time: m113_photos.sh FOLDER model...
folder=$1; shift
for model in "$@"; do for view in ile pres; do echo "$model $view"; done; done |
	TAILLES=1080x1842 xargs -P 4 -L 1 sh -c 'timeout 280 python espace/artiste/regarder.py "$0/$1_$2" res://vitrines/m113.tscn 0.9 objet=$1 vue=$2 > "$0/$1_$2.log" 2>&1' "$folder"
