#!/bin/sh
# After a change of a ball (jeu/art/boules/), makes the pictures of the end cards again. From the root: sh espace/developpeur/sondes/images_uravis.sh   (20 s; writes jeu/art/boules/images/*.png)
d=$(mktemp -d); o="$PWD/jeu/art/boules/images"; mkdir -p "$o"
cp -r jeu "$d/jeu"; cp espace/developpeur/sondes/images_uravis.gd "$d/jeu/"
printf '[gd_scene format=3]\n[ext_resource type="Script" path="res://images_uravis.gd" id="1"]\n[node name="Images" type="Control"]\nscript = ExtResource("1")\n' > "$d/jeu/images_uravis.tscn"
godot --headless --path "$d/jeu" --import >/dev/null 2>&1
XDG_DATA_HOME="$d" timeout 60 xvfb-run -a -s "-screen 0 1000x1000x24" godot --path "$d/jeu" res://images_uravis.tscn --rendering-method gl_compatibility -- "$o" 2>&1 | grep "SCRIPT ERROR\|res://"
rm -rf "$d"
