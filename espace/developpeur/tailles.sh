#!/bin/sh
# Pictures of the main scene at the real phone sizes, side by side: sh espace/developpeur/tailles.sh OUT.png [instant]
# "photo --taille" only changes the window, not the picture, so each size runs in its own copy of the game.
set -e
root=$PWD; out=$(realpath "$1"); instant=${2:-1}
folder=$(mktemp -d); trap 'rm -rf "$folder"' EXIT
godot --headless --path jeu --import >/dev/null 2>&1
one() {
	mkdir "$folder/$1"; cp -r jeu "$folder/$1/jeu"; cd "$folder/$1"
	sed -i "s/window_width_override=.*/window_width_override=${1%x*}/; s/window_height_override=.*/window_height_override=${1#*x}/" jeu/project.godot
	PYTHONPATH=$root python -m outils.jeu photo "$folder/$1.png" --instants "$instant" --taille "$1"
}
one 390x700 & one 390x760 & one 390x844 & wait
one 360x640 & one 430x932 & wait
python - "$folder" "$out" <<'P'
import sys
from PIL import Image
images = [Image.open(f"{sys.argv[1]}/{size}.png").convert("RGB") for size in ("360x640", "390x700", "390x760", "390x844", "430x932")]
sheet = Image.new("RGB", (sum(i.width + 8 for i in images), max(i.height for i in images)), "magenta")
left = 0
for image in images:
    sheet.paste(image, (left, 0))
    left += image.width + 8
    print(image.size)
sheet.save(sys.argv[2])
P
