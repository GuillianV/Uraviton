"""python voies_niveau.py FOLDER : the pilot's ways on jeu/niveaux/tutoriel.json: x, z, speed wanted on the way there (m/s). Also the jumps, for franchir.gd and pilote.gd."""
import json, sys
FAST = 16
before = [[0, 10, 0], [0, -18, FAST], [3, -24, 7], [18, -25, FAST], [23, -30, 7], [24, -78, FAST], [24, -93, 9], [21, -98, 7], [13, -98, 7], [9.5, -89, 7],
    [9.5, -59, FAST], [8, -54, 7], [4, -51, 6], [-1, -51, 6], [-5, -57, 6], [-5, -71, 7], [-5, -85, 8], [-5, -111, FAST]]
safe = [[-5, -129, 9], [-8, -136, 8], [-21, -149, FAST], [-23, -154, 7], [-18, -158, 7], [10, -158, FAST], [14.5, -164, 7]]
short = [[-4, -117, 9], [12.5, -163, FAST], [14.5, -168, 9]]
after = [[14.5, -204, FAST], [14.5, -242, FAST], [14.5, -253.8, FAST]]
for name, way in (("sur", before + safe + after), ("court", before + short + after)):
    json.dump(way, open(f"{sys.argv[1]}/pilote_{name}.json", "w"))
# name:x:z_foot:floor before the kicker:z_landing:z_lip. The yellow one is aslant: franchir.gd launches straight north, so it is not in its list
open(f"{sys.argv[1]}/sauts.txt", "w").write("petit:-5:-101:0:-108.67:-106.67,final:14.5:-228.63:2:-237.8:-234.3")
