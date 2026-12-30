# All the players of hasard.gd, at both stages, their games shared between three sizes of screen. A table, then the alerts. About a minute when the computer is quiet.
# From the root: python jeu/essais/hasard.py [programmes=4] [parties=96] [joueur ...]     Side effects: processes, a folder of its own for user://, removed.
import json
import os
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

GAME = Path(__file__).resolve().parents[1]
SIZES = ["360x614", "390x844", "932x516"]
PLAYERS = ["hasard", "haut", "vise", "touche", "appuis", "bas", "milieu", "tremble"]
LONG = {"tremble": 4}  # its games are that much longer: that much fewer


def play(job: tuple) -> tuple:
    player, stage, size, seed, count, data = job
    done = subprocess.run(["godot", "--headless", "--path", str(GAME), "--fixed-fps", "60", "res://essais/hasard.tscn", "--", f"taille={size}", f"etape={stage}", f"joueur={player}", f"parties={count}", f"graine={seed}"],
                          capture_output=True, text=True, timeout=600, env={**os.environ, "XDG_DATA_HOME": data})
    lines = (done.stdout + done.stderr).splitlines()
    told = [line for line in lines if line.startswith("{")]
    assert told and not any("SCRIPT ERROR" in line for line in lines), "\n".join(lines[-10:])
    return player, stage, json.loads(told[-1]), [f"{player}, étape {stage}, {size} : {line}" for line in lines if line.startswith("ALERTE")]


def main() -> None:
    options = dict(word.split("=") for word in sys.argv[1:] if "=" in word)
    players = [word for word in sys.argv[1:] if "=" not in word] or PLAYERS
    total = int(options.get("parties", 96))
    with tempfile.TemporaryDirectory() as data:
        jobs = [(player, stage, size, 1 + 1000 * i, total // LONG.get(player, 1) // len(SIZES), data) for player in players for stage in (0, 1) for i, size in enumerate(SIZES)]
        with ThreadPoolExecutor(int(options.get("programmes", 4))) as pool:
            found = list(pool.map(play, jobs))
    print("joueur | étape | parties | arrivés | gestes : milieu, 9 sur 10, pire | secondes : pareil | en un geste | ouvertures | alertes | sans « Jouer », s")
    for player in players:
        for stage in (0, 1):
            lots = [told for name, at, told, _ in found if (name, at) == (player, stage)]
            gestures, times = (sorted(value for told in lots for value in told[key]) for key in ("tous_gestes", "tous_s"))
            parts = [f"{kept[len(kept) // 2]:.0f}, {kept[-(-len(kept) * 9 // 10) - 1]:.0f}, {kept[-1]:.0f}" if kept else "-" for kept in (gestures, times)]
            print(" | ".join(str(part) for part in (player, stage, sum(told["parties"] for told in lots), len(gestures), *parts, gestures.count(1), *(round(sum(told[key] for told in lots), 1) for key in ("ouvertures", "alertes", "sans_jouer_s")))))
    print("\n".join(line for *_, lines in found for line in lines) or "aucune alerte")


if __name__ == "__main__":
    main()
