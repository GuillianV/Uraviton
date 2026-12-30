#!/bin/sh
# The end cards (M165), both sizes at the same time: python -m outils.pc sh espace/developpeur/sondes/cartes.sh /tmp/m165
d=$(mktemp -d)
draw() {
  w=$1; h=$2; k=$3; o="$4/$((w / k))"; mkdir -p "$o" "$d/$w"
  cp -r jeu "$d/$w/jeu"; mkdir "$d/$w/jeu/sonde"; cp espace/developpeur/sondes/cartes.gd espace/developpeur/sondes/cartes.tscn "$d/$w/jeu/sonde"
  # In the copy only, while the key is not in the game yet.
  grep -q card_unlocked "$d/$w/jeu/textes/textes.json" || sed -i '0,/{/s//{"card_unlocked": "Déverrouillé",/' "$d/$w/jeu/textes/textes.json"
  sed -i "s/\(window_width_override\)=.*/\1=$w/;s/\(window_height_override\)=.*/\1=$h/" "$d/$w/jeu/project.godot"
  godot --headless --path "$d/$w/jeu" --import >/dev/null 2>&1
  XDG_DATA_HOME="$d/$w" timeout 100 xvfb-run -a -s "-screen 0 2000x2000x24" godot --path "$d/$w/jeu" res://sonde/cartes.tscn --rendering-method gl_compatibility --resolution "${w}x$h" --fixed-fps 20 -- "$o" "$k" 2>&1 | grep "^cartes\|SCRIPT\|textes.json"
}
draw 1080 1842 3 "$1" & draw 1864 952 2 "$1" & wait
rm -rf "$d"
