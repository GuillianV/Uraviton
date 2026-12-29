"""Does the user's big flight still pass? His real gestures, from a real place, speed and camera just before the yellow ramp,
with several settings of the ball. A phone of 360 gives 360/390 of what the Journal wrote, since version 7.
python jeu/essais/grand_vol.py [push camera_aim]     # the settings to judge, those of conduite.tres if not given. One program for each flight
seuls=2,5: only these flights.
"""
import cmath
import json
import math
import re
import statistics
import subprocess
import sys
import tempfile
from pathlib import Path

GAME = Path(__file__).resolve().parent.parent
TRACES = Path("/avis/traces.jsonl")
PHONE = 360 / 390
# session, when the flight began (relire.tscn), version, metres, what the game took from a gesture then
FLIGHTS = [("8ec68dcbe5ebbe95", 18.46, "v6", 59.2, 1.0), ("2b0cbd8e7975c99f", 29.02, "v6", 51.9, 1.0), ("2b0cbd8e7975c99f", 52.2, "v6", 69.2, 1.0),
    ("fdb364f1ffd8ae3e", 33.11, "v7", 18.4, PHONE), ("2f29eed9cc123380", 33.99, "v8", 32.9, PHONE), ("2f29eed9cc123380", 87.09, "v8", 20.6, PHONE)]
BEFORE_S = 0.7
AFTER_S = 4.0
FASTER = [0.96, 0.98, 1.0, 1.02, 1.04]
TURNED_DEG = [-2.0, -1.0, 0.0, 1.0, 2.0]


def read(session: str) -> tuple[list[list[float]], list[list[float]]]:
    traces = [line for line in map(json.loads, TRACES.read_text().splitlines()) if line["session"] == session]
    return tuple(sorted(line[name][at:at + size] for line in traces for at in range(0, len(line[name]), size)) for name, size in (("poses", 11), ("gestes", 7)))


def get_heading(pose: list[float]) -> float:
    x, y, z, w = pose[7:11]
    return math.atan2(2 * (x * z + w * y), 1 - 2 * (x * x + y * y))


def main() -> None:
    only = [int(at) for word in sys.argv[1:] if word.startswith("seuls=") for at in word[6:].split(",")] or range(len(FLIGHTS))
    values = [float(word) for word in sys.argv[1:] if "=" not in word]
    names = ("push_mps_per_pixel", "camera_aim_mps_per_pixel")
    sent = (GAME / "bille/conduite.tres").read_text()  # always given: the plays share one ball, so the settings of the play before would stay
    new = dict(zip(names, values or [float(re.search(rf"^{name} = (.+)$", sent, re.M)[1]) for name in names]))
    old = {"push_mps_per_pixel": 0.01386, "camera_aim_mps_per_pixel": 0.07}
    plays = []
    for session, start_s, version, metres, scale in [FLIGHTS[at] for at in only]:
        poses, gestures = read(session)
        first = next(index for index, pose in enumerate(poses) if pose[0] >= start_s - BEFORE_S)
        pose, after = poses[first], poses[first + 1]
        gap_s = after[0] - pose[0]
        speed = [(after[axis] - pose[axis]) / gap_s for axis in (1, 2, 3)]
        pulled_s = max((row[0] for row in gestures if row[1] == 0 and row[0] <= pose[0] and row[6] > abs(row[5])), default=0.0)
        for name, settings, share in (("comme ce jour-là", old, scale), ("v8", old, PHONE), ("nouvelle", new, PHONE)):
            for faster in FASTER:
                for turned in TURNED_DEG:
                    way = complex(speed[0], speed[2]) * faster * cmath.exp(1j * math.radians(turned))
                    plays.append({"place": pose[1:4], "cap": get_heading(pose), "depuis_tiree": pose[0] - pulled_s, "duree": BEFORE_S + AFTER_S, "avant": start_s - pose[0],
                        "vitesse": [way.real, speed[1], way.imag], "nom": name, "vrai": f"{version} {session[:4]} à {start_s:5.2f} s, {metres:4.1f} m", "reglages": settings,
                        "gestes": [[row[0] - pose[0], row[5] * share, row[6] * share] for row in gestures if row[1] == 0 and pose[0] - 0.6 < row[0] < pose[0] + BEFORE_S + AFTER_S]})
    many = len(FASTER) * len(TURNED_DEG)
    size = many * 3
    with tempfile.TemporaryDirectory() as folder:
        programs = []
        for at in range(0, len(plays), size):
            part = Path(folder) / f"{at}.json"
            part.write_text(json.dumps(plays[at:at + size]))
            log = (Path(folder) / f"{at}.log").open("w")
            programs.append((subprocess.Popen(["timeout", "100", "godot", "--headless", "--path", str(GAME), "--fixed-fps", "60", "res://essais/grand_vol.tscn", "--", str(part)], stdout=log, stderr=log), log.name))
        results = []
        for program, log in programs:
            program.wait()
            text = Path(log).read_text()
            found = [json.loads(line[4:]) for line in text.splitlines() if line.startswith("VOL ")]
            if len(found) != size or "SCRIPT ERROR" in text:
                sys.exit(text[-2000:])
            results += found
    print(f"{many} reprises par case : vols au milieu et au plus long (m), hauteur au milieu, vols de plus de 40 m, chutes")
    print("vrai vol                     | comme ce jour-là           | v8, téléphone de 360       | nouvelle, téléphone de 360")
    for at in range(0, len(plays), size):
        cells = []
        for start in range(at, at + size, many):
            flights = [flight for flight in results[start:start + many] if flight]
            far = [flight["metres"] for flight in flights] or [0.0]
            cells.append(f"{statistics.median(far):3.0f} {max(far):3.0f} ; {statistics.median([flight['haut'] for flight in flights] or [0.0]):3.1f} ; {sum(m > 40 for m in far):2} ; {sum(flight['tombe'] for flight in flights):2}    ")
        print(f"{plays[at]['vrai']:28} | " + " | ".join(cells))


if __name__ == "__main__":
    main()
