# The validated pictures of the feats beside those of the real game, same scale. From the root: python -I espace/ux/cote_a_cote.py /tmp/m157 OUT.jpg
import sys
from PIL import Image
src, out = sys.argv[1], sys.argv[2]
model = "docs/artiste/hauts_faits/"
names = [model + "liste_5.jpg", src + "/3_liste_rendue.png", model + "liste_detail_1.jpg", src + "/2_detail.png", src + "/4_detail_ancien.png", src + "/1_ligne_appuyee.png"]
W, H, GAP = 540, 921, 16
sheet = Image.new("RGB", (len(names) * (W + GAP) - GAP, H), "white")
for i, name in enumerate(names):
    sheet.paste(Image.open(name).convert("RGB").resize((W, H), Image.LANCZOS), (i * (W + GAP), 0))
sheet.save(out, quality=88)
