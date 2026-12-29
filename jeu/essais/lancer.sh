#!/bin/sh
# Many games at once in 6 programs. From the root: sh jeu/essais/lancer.sh FOLDER GAMES_PER_PROGRAM FIRST_SEED [joueur=bon duree=72 trace=1 ...]
# Everything after the first seed goes to robot.gd: see its first lines.
folder=$1; games=$2; first=$3; shift 3
mkdir -p "$folder"
# A copy with one physics thread: the same games, twice as fast.
copy=$(mktemp -d); trap 'rm -rf "$copy"' EXIT
cp -r "$(dirname "$0")/.." "$copy/jeu"
printf '[threading]\nworker_pool/max_threads=1\n' > "$copy/jeu/override.cfg"
for part in 0 1 2 3 4 5; do
	seed=$((first + part * games))
	timeout 300 godot --headless --path "$copy/jeu" --fixed-fps 60 res://essais/robot.tscn -- graine=$seed parties=$games sortie="$folder/$seed.jsonl" "$@" > "$folder/$seed.log" 2>&1 &
done
wait
