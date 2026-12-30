#!/bin/sh
# The sketch of the accounts and the friends (M171, M175, M177, M178, M182), both sizes at the same time: python -m outils.pc sh espace/ux/amis.sh /tmp/m171
d=$(mktemp -d)
draw() {
  w=$1; h=$2; k=$3; o="$4/$((w / k))"; mkdir -p "$o" "$d/$w"
  cp -r jeu "$d/$w/jeu"; cp -r espace/ux/parcours "$d/$w/jeu/ux"
  sed -i "s/\(window_width_override\)=.*/\1=$w/;s/\(window_height_override\)=.*/\1=$h/" "$d/$w/jeu/project.godot"
  # The flowers that stand where the friends go: the artist will move them.
  sed -i 's/ \["accueil\/fleurs_bleues", 2.6, 1.0, [^]]*\],//;s/ \["accueil\/fleurs_blanches", 3.3, 1.7, [^]]*\],//' "$d/$w/jeu/art/accueil/ile_accueil.gd"
  # M182: more air between two names, 16 instead of 6. To do in the game too.
  sed -i 's/^const GAP := 6.0/const GAP := 16.0/' "$d/$w/jeu/interface/noms_lieux.gd"
  godot --headless --path "$d/$w/jeu" --import >/dev/null 2>&1
  XDG_DATA_HOME="$d/$w" xvfb-run -a -s "-screen 0 2000x2000x24" timeout 150 godot --path "$d/$w/jeu" res://ux/amis.tscn --rendering-method gl_compatibility --resolution "${w}x$h" --fixed-fps 20 -- "$o" "$k" 2>&1 | grep --line-buffered "\.png\|écran\|carte\|amis à\|libre\|connexion\|ERROR"
}
draw 1080 1842 3 "$1" & draw 1864 952 2 "$1" & wait
rm -rf "$d"
