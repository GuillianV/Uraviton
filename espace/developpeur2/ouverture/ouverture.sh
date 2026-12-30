#!/bin/sh
# The four pictures of the island for docs/developpeur/page, as PNG: python -m outils.pc sh espace/developpeur2/ouverture/ouverture.sh /tmp/ouverture
# The tall one serves the screens narrower than 390 x 665, the wide one the others: the game frames the island the same way.
draw() {
  o="$3/$5_$4"; d=$(mktemp -d); mkdir -p "$o"
  cp -r jeu "$d/jeu"; cp -r espace/developpeur2/ouverture "$d/jeu/ouverture"
  sed -i "s/\(window_width_override\)=.*/\1=$1/;s/\(window_height_override\)=.*/\1=$2/" "$d/jeu/project.godot"
  godot --headless --path "$d/jeu" --import >/dev/null 2>&1
  XDG_DATA_HOME="$d" xvfb-run -a -s "-screen 0 3000x3000x24" timeout 150 godot --path "$d/jeu" res://ouverture/ouverture.tscn --rendering-method gl_compatibility --resolution "$1x$2" --fixed-fps 20 -- "$o" "$5" 2>&1 | grep "ERROR"
  rm -rf "$d"
}
for island in ile atelier; do draw 1080 2400 "$1" haute $island & draw 2400 1080 "$1" large $island & done; wait
