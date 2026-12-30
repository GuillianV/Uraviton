"""True triangles of the living island: level of detail drawn x number of copies (vitrines/triangles.gd). The counter of Godot 4.8 forgets the copies.

python espace/artiste/compter.py                 the thirteen places of a real game (vitrines/poses.json), on the two phones of the user, 20 s
python espace/artiste/compter.py AVANT jeu       the same for several copies of the game
python espace/artiste/compter.py chemins         every 6 m of both paths, on the floor and in the air, at 390x665 or TAILLE=932x516, 1 min 30. SCENE=res://vitrines/ile.tscn: the old island
CASES=0,48,24,16                                 what the count would be with things grouped by squares of that many metres. 0: as in the game
"""

import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
SCREENS = {"pliant": (2451, 1357, 665 * 2451 / 1357), "habituel": (1080, 1842, 390)}  # real pixels, width of the frame of the game
CASES = os.environ.get("CASES", "0")
SCENE = os.environ.get("SCENE", "res://vitrines/vivant.tscn")
SIZE = os.environ.get("TAILLE", "390x665")
REAL_PX = {"932x516": 2451}  # the models far away depend on the real pixels of the phone, not on the size of the picture here
MAIN = range(0, 452, 6)
SERIES = [f"a={','.join(map(str, MAIN[i::3]))}" for i in range(3)]
SERIES += ["chemin=raccourci a=" + ",".join(map(str, range(2, 62, 4))), "haut=6.8 a=" + ",".join(map(str, range(0, 452, 18)))]
NAMES = ["voie sûre 1", "voie sûre 2", "voie sûre 3", "raccourci", "en vol, 6,8 m"]


def count_places(games: list[str]) -> None:
    with tempfile.TemporaryDirectory() as folder:
        runs = []
        for i, game in enumerate(games):
            for screen, numbers in SCREENS.items():
                out = Path(folder, f"{i}{screen}.json")
                command = ["timeout", "110", "xvfb-run", "-a", "godot", "--path", game, "--rendering-method", "gl_compatibility", "-s", HERE / "compter.gd", "--", *map(str, numbers), out, CASES]
                runs.append((game, screen, out, subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)))
        for game, screen, out, run in runs:
            text = run.communicate()[0]
            if not out.exists():
                raise SystemExit(f"échec : {game}, {screen}\n{text[-2000:]}")
            for side, places in json.loads(out.read_text()).items():
                kinds: dict[str, float] = {}
                for _, _, names in places:
                    for name, triangles in names.items():
                        kinds[name] = kinds.get(name, 0) + triangles / len(places)
                total = sum(place[0] for place in places) / len(places)
                print(f"{game} | {screen} | {'groupes du jeu' if side == '0' else f'cases de {side} m'} | {total:.0f} triangles en moyenne, {max(place[0] for place in places):.0f} au plus, "
                      f"{sum(place[1] for place in places) / len(places):.0f} appels")
                print("    " + ", ".join(f"{name} {triangles:.0f}" for name, triangles in sorted(kinds.items(), key=lambda kind: -kind[1])[:12]))


def count_paths() -> None:
    with tempfile.TemporaryDirectory() as folder:
        runs = []
        for i, series in enumerate(SERIES):
            last = f"{series.count(',') * 0.2 + 0.18:.2f}"
            command = [sys.executable, "espace/artiste/regarder.py", f"{folder}/{i}", SCENE, last, *series.split(), f"compte={folder}/{i}.txt", f"pixels={REAL_PX.get(SIZE, 1080)}", *sys.argv[2:]]
            runs.append(subprocess.Popen(command, env=os.environ | {"TAILLES": SIZE}, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL))
        for run in runs:
            run.wait()
        for i, (name, series) in enumerate(zip(NAMES, SERIES)):
            lines = Path(f"{folder}/{i}.txt").read_text().splitlines()
            counts = sorted(((int(line.split(":")[1].split()[0]), line) for line in lines), reverse=True)
            print(f"{SIZE} | {name} | {len(counts)} endroits | {sum(count for count, _ in counts) // len(counts)} triangles en moyenne | " + " ; ".join(line for _, line in counts[:3]))
            if len(counts) != series.count(",") + 1:
                print("À REVOIR : il manque des endroits")


if sys.argv[1:2] == ["chemins"]:
    count_paths()
else:
    count_places(sys.argv[1:] or ["jeu"])
