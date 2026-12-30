#!/bin/sh
# The island with the friends and the tab « Amis » without one, 360x614: python -m outils.pc sh espace/developpeur/sondes/amis.sh /tmp/m199
d=$(mktemp -d); mkdir -p "$1"
cp -r jeu "$d/jeu"; mkdir "$d/jeu/sonde"; cp espace/developpeur/sondes/amis.gd espace/developpeur/sondes/amis.tscn "$d/jeu/sonde"
sed -i "s/\(window_width_override\)=.*/\1=1080/;s/\(window_height_override\)=.*/\1=1842/" "$d/jeu/project.godot"
godot --headless --path "$d/jeu" --import >/dev/null 2>&1
XDG_DATA_HOME="$d" timeout 100 xvfb-run -a -s "-screen 0 2000x2000x24" godot --path "$d/jeu" res://sonde/amis.tscn --rendering-method gl_compatibility --resolution 1080x1842 --fixed-fps 20 -- "$1" 3 2>&1 | grep "ERROR\|SCRIPT"
rm -rf "$d"
