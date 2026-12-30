#!/bin/sh
# Makes the ready-made pictures of the menus again, from the drawings of the game. From the root, 10 s each:
# sh espace/developpeur2/images.sh boules      after a change of a ball: the large ones, for the workshop and the detail of a feat
# sh espace/developpeur2/images.sh medailles   after a change of icones_hauts_faits.gd
# sh espace/developpeur2/images.sh boules jeu/art/boules/images 128   those of the end cards (then remove rouge.png, no card shows it)
case "$1" in boules) o=jeu/art/boules/images/grand; s=640 ;; medailles) o=jeu/interface/medailles; s=256 ;; *) echo "boules ou medailles"; exit 1 ;; esac
o="$PWD/${2:-$o}"; s="${3:-$s}"; n="images_$1"; mkdir -p "$o"
d=$(mktemp -d); cp -r jeu "$d/jeu"; cp "espace/developpeur2/$n.gd" "$d/jeu/"
printf '[gd_scene format=3]\n[ext_resource type="Script" path="res://%s.gd" id="1"]\n[node name="Images" type="Node"]\nscript = ExtResource("1")\n' "$n" > "$d/jeu/$n.tscn"
godot --headless --path "$d/jeu" --import >/dev/null 2>&1
XDG_DATA_HOME="$d" timeout 100 xvfb-run -a -s "-screen 0 800x800x24" godot --path "$d/jeu" "res://$n.tscn" --rendering-method gl_compatibility -- "$o" "$s" 2>&1 | grep "SCRIPT ERROR\|res://"
rm -rf "$d"
