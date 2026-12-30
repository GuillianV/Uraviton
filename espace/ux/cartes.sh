#!/bin/sh
# The sketch of the end cards (M163), both sizes at the same time: python -m outils.pc sh espace/ux/cartes.sh /tmp/m163
d=$(mktemp -d)
draw() {
  w=$1; h=$2; k=$3; o="$4/$((w / k))"; mkdir -p "$o" "$d/$w"
  cp -r jeu "$d/$w/jeu"; cp -r espace/ux/parcours "$d/$w/jeu/ux"
  sed -i "s/\(window_width_override\)=.*/\1=$w/;s/\(window_height_override\)=.*/\1=$h/" "$d/$w/jeu/project.godot"
  godot --headless --path "$d/$w/jeu" --import >/dev/null 2>&1
  XDG_DATA_HOME="$d/$w" xvfb-run -a -s "-screen 0 2000x2000x24" godot --path "$d/$w/jeu" res://ux/cartes.tscn --rendering-method gl_compatibility --resolution "${w}x$h" --fixed-fps 20 -- "$o" "$k" 2>&1 | grep "«\|\.png\|bille\|SCRIPT"
}
draw 1080 1842 3 "$1" & draw 1864 952 2 "$1" & wait
rm -rf "$d"
