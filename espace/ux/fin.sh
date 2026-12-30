#!/bin/sh
# A scene of espace/ux/parcours in 360x614, x3: fin (the end of a game with each feat, by default) or livre (the list and the detail). From the root: python -m outils.pc sh espace/ux/fin.sh /tmp/m156 [livre]
d=$(mktemp -d); mkdir -p "$1"
cp -r jeu "$d/jeu"; cp -r espace/ux/parcours "$d/jeu/ux"
sed -i 's/\(window_width_override\)=.*/\1=1080/;s/\(window_height_override\)=.*/\1=1842/' "$d/jeu/project.godot"
godot --headless --path "$d/jeu" --import >/dev/null 2>&1
XDG_DATA_HOME="$d" xvfb-run -a -s "-screen 0 2000x2000x24" godot --path "$d/jeu" "res://ux/${2:-fin}.tscn" --rendering-method gl_compatibility --resolution 1080x1842 --fixed-fps 20 -- "$1" 2>&1
rm -rf "$d"
