# Compares two copies of the game on the same moment of the user's play: his gestures, from the recorded place, speed and camera.
# python espace/developpeur/sondes/recul.py SESSION START_S DURATION_S AVANT/jeu APRES/jeu      (copies: recul.gd and recul.tscn are put in their tests/)
import json
import math
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

TRACES = Path("/avis/traces.jsonl")
CHOSEN = {"push_mps_per_pixel": 0.0126, "push_spread_s": 0.305, "turn_strength": 1.552, "max_speed_mps": 16.0, "drag_per_s": 0.694, "wall_bounce": 0.395}


def read(session: str) -> tuple[list[list[float]], list[list[float]]]:
    traces = [line for line in map(json.loads, TRACES.read_text().splitlines()) if line["session"] == session]
    return tuple(sorted(line[name][at:at + size] for line in traces for at in range(0, len(line[name]), size)) for name, size in (("poses", 11), ("gestes", 7)))


def get_heading(pose: list[float]) -> float:
    x, y, z, w = pose[7:11]
    return math.atan2(2 * (x * z + w * y), 1 - 2 * (x * x + y * y))


def main() -> None:
    session, start_s, duration_s, *games = sys.argv[1], float(sys.argv[2]), float(sys.argv[3]), *sys.argv[4:]
    poses, gestures = read(session)
    first = next(index for index, pose in enumerate(poses) if pose[0] >= start_s)
    pose, after = poses[first], poses[first + 1]
    gap_s = after[0] - pose[0]
    pulled_s = max((row[0] for row in gestures if row[1] == 0 and row[0] <= pose[0] and row[6] > abs(row[5])), default=0.0)
    play = {"depuis_tiree": pose[0] - pulled_s, "debut": pose[0], "duree": duration_s, "place": pose[1:4], "cap": get_heading(pose), "reglages": CHOSEN,
            "vitesse": [(after[1] - pose[1]) / gap_s, (after[3] - pose[3]) / gap_s],
            "gestes": [[row[0] - pose[0], row[5], row[6]] for row in gestures if row[1] == 0 and pose[0] < row[0] < pose[0] + duration_s]}
    results = []
    with tempfile.NamedTemporaryFile("w", suffix=".json") as file:
        json.dump(play, file)
        file.flush()
        for game in games:
            for name in ("recul.gd", "recul.tscn"):
                shutil.copy(Path(__file__).parent / name, Path(game) / "tests" / name)
            run = subprocess.run(["timeout", "60", "godot", "--headless", "--path", game, "--fixed-fps", "60", "res://tests/recul.tscn", "--", file.name], capture_output=True, text=True)
            results.append([line.split()[1:] for line in run.stdout.splitlines() if line.startswith("RECUL")])
            if not results[-1]:
                sys.exit(run.stdout + run.stderr)
    print("        doigt      | " + " | ".join(f"{'x':>6} {'z':>6} {'avant':>6} {'droite':>6} {'cap':>5}" for _ in results))
    for lines in zip(*results):
        moment_s = float(lines[0][0]) - pose[0]
        slides = [row for row in play["gestes"] if moment_s - 0.1 <= row[0] < moment_s]
        print(f"{lines[0][0]:>7} {sum(row[1] for row in slides):5.0f} {sum(row[2] for row in slides):5.0f} | " + " | ".join("{:>6} {:>6} {:>6} {:>6} {:>5}".format(*line[1:]) for line in lines))


if __name__ == "__main__":
    main()
