"""Triangles drawn along both paths of the island, on the floor and in the air, at the size of the phone (390x665) or TAILLE=932x516. 5 Godot at the same time.

python espace/artiste/compter.py     BON if no place is over 110 000. SCENE=res://vitrines/vivant.tscn before it: the living island
"""

import os
import subprocess
import sys
import tempfile
from pathlib import Path

SCENE = os.environ.get("SCENE", "res://vitrines/ile.tscn")
SIZE = os.environ.get("TAILLE", "390x665")
MOST = 110_000  # a supposition, kept as a mark: beauty comes first since 29/12
MAIN = range(0, 452, 6)
SERIES = [f"a={','.join(map(str, MAIN[i::3]))}" for i in range(3)]
SERIES += ["chemin=raccourci a=" + ",".join(map(str, range(2, 62, 4))), "haut=6.8 a=" + ",".join(map(str, range(0, 452, 18)))]
NAMES = ["voie sûre 1", "voie sûre 2", "voie sûre 3", "raccourci", "en vol, 6,8 m"]

with tempfile.TemporaryDirectory() as folder:
    runs = []
    for i, series in enumerate(SERIES):
        last = f"{series.count(',') * 0.2 + 0.18:.2f}"
        command = [sys.executable, "espace/artiste/regarder.py", f"{folder}/{i}", SCENE, last, *series.split(), f"compte={folder}/{i}.txt", *sys.argv[1:]]
        runs.append(subprocess.Popen(command, env=os.environ | {"TAILLES": SIZE}, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL))
    for run in runs:
        run.wait()
    highest = 0
    places = 0
    for i, (name, series) in enumerate(zip(NAMES, SERIES)):
        lines = Path(f"{folder}/{i}.txt").read_text().splitlines()
        counts = sorted(((int(line.split(":")[1].split()[0]), line) for line in lines), reverse=True)
        places += len(counts)
        highest = max(highest, counts[0][0])
        print(name, "|", len(counts), "endroits |", " ; ".join(line for _, line in counts[:4]))
        if len(counts) != series.count(",") + 1:
            print("À REVOIR : il manque des endroits")
print(f"{SIZE} : {places} endroits, au plus {highest} triangles : {'BON' if highest <= MOST else 'au-dessus de 110 000'}")
