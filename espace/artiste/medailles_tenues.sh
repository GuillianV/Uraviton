#!/bin/sh
# Makes the medals of the row under the finger again, after a change of icones_hauts_faits.gd: images.sh of developpeur2, with the other two colours. From the root, 10 s:
# sh espace/artiste/medailles_tenues.sh
o="$PWD/jeu/interface/medailles/tenues"; mkdir -p "$o"
d=$(mktemp -d); mkdir -p "$d/espace"; cp -r jeu "$d/jeu"; cp -r espace/developpeur2 "$d/espace/"
sed -i 's/PICTURE_HALF))/PICTURE_HALF, Style.PAPER, Style.HELD))/' "$d/espace/developpeur2/images_medailles.gd"
(cd "$d" && sh espace/developpeur2/images.sh medailles tenues) && cp "$d"/tenues/*.png "$o/"
rm -rf "$d"
