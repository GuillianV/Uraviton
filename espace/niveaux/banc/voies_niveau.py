"""python voies_niveau.py FOLDER : the pilot's ways on jeu/niveaux/tutoriel.json: x, z, speed wanted on the way there (m/s)."""
import json, sys
FAST = 16
before = [[0, 10, 0], [0, -18, FAST], [3, -24, 7], [18, -25, FAST], [23, -30, 7], [24, -78, FAST], [24, -93, 9], [21, -98, 7], [13, -98, 7], [9.5, -89, 7],
    [9.5, -59, FAST], [8, -54, 7], [4, -51, 6], [-1, -51, 6], [-5, -57, 6], [-5, -71, 7], [-5, -85, 8], [-5, -107, FAST]]
safe = [[-5, -115, 8], [-9, -121, 7], [-25, -121.5, FAST], [-29.5, -127, 7], [-29.5, -141, 9], [-26, -146, 7], [-9, -146.6, FAST], [-5, -152, 7]]
short = [[-5, -141, FAST], [-5, -152, 9]]
after = [[-5, -190, FAST], [-5, -228, FAST], [-5, -240.8, FAST]]
for name, way in (("sur", before + safe + after), ("court", before + short + after)):
    json.dump(way, open(f"{sys.argv[1]}/pilote_{name}.json", "w"))
open(f"{sys.argv[1]}/sauts.txt", "w").write("petit:-5:-97:0:-105.17:-102.67,jaune:-5:-128.5:0:-138.62:-132.62,final:-5:-214.63:2:-224.8:-220.3")
