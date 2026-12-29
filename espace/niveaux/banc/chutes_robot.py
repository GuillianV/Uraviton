"""Where the tester's robot falls on a level: python3 chutes_robot.py PATH.json RUN_DIR [PATH.json RUN_DIR ...]
Counts games, not falls: a robot stuck in a loop would hide the rest. A fall is placed where the ball left the ground."""
import collections
import glob
import json
import statistics
import sys

BAND_M = 5
LOOP_FALLS = 12
LINE_FROM_END_M = 16.0  # floor after the finish line, in tutoriel.json
# The passages of docs/niveaux/tutoriel.md where the ball can leave the floor: x from, x to, z from, z to
PASSAGES = {
    "6 edge of the void": (-12, 16, -58.5, -44),
    "7 quay and plank": (-12, 5, -90, -58.5),
    "7 small gap": (-12, 5, -108.7, -90),
    "7 landing, up to the choice": (-12, 5, -120, -108.7),
    "8 yellow jump": (-1, 10, -147, -120),
    "9 top": (5, 24, -208.5, -176),
    "10 big gap": (5, 24, -240, -208.5),
}


def passage_of(x, z):
    for name, (x0, x1, z0, z1) in PASSAGES.items():
        if x0 <= x <= x1 and z0 <= z < z1:
            return name
    return "elsewhere"


def load(folder):
    games = collections.defaultdict(list)
    for name in sorted(glob.glob(folder + "/*.jsonl")):
        for line in open(name):
            row = json.loads(line)
            games[row["graine"]].append(row)
    return games


def measure(path):
    total, out = 0.0, []
    for i, p in enumerate(path):
        if i:
            total += ((p[0] - path[i - 1][0]) ** 2 + (p[2] - path[i - 1][2]) ** 2) ** 0.5
        out.append(total)
    return out


def place_of(x, z, path, metres):
    return min(zip(path, metres), key=lambda c: (c[0][0] - x) ** 2 + (c[0][2] - z) ** 2)[1]


def report(path_file, folder):
    path = json.load(open(path_file))
    metres = measure(path)
    line_m = metres[-1] - LINE_FROM_END_M
    games = load(folder)
    ends, times, falls, looping = 0, [], [], []
    bands = collections.defaultdict(lambda: collections.defaultdict(list))
    passages = collections.defaultdict(list)
    for seed, rows in games.items():
        lost = [r for r in rows if r["quoi_arrive"] == "chute"]
        falls.append(len(lost))
        if len(lost) > LOOP_FALLS:
            looping.append((seed, len(lost)))
        for r in lost:
            passages[passage_of(r["bx"], r["bz"])].append(seed)
            bands[int(place_of(r["bx"], r["bz"], path, metres) // BAND_M) * BAND_M][seed].append(r["bv"])
        last = [r for r in rows if r["quoi_arrive"] == "partie"][-1]
        if place_of(last["x"], last["z"], path, metres) >= line_m - 1:
            ends += 1
            times.append(last["duree"])
    print(f"{folder}: {ends} of {len(games)} games end past the line, median {statistics.median(times or [0]):.0f} s "
          f"(up to 8 s too long: the robot keeps going after the line)")
    print(f"  falls per game, median {statistics.median(falls)} ; no fall {falls.count(0)} ; looping (seed, falls) {looping}")
    for name in [*PASSAGES, "elsewhere"]:
        print(f"  {name}: {len(set(passages[name]))} games, {len(passages[name])} falls")
    print("  metres : games that fall there / falls / median speed when leaving the ground")
    for band in sorted(bands):
        speeds = [v for s in bands[band].values() for v in s]
        if len(bands[band]) > 1 or len(speeds) > 2:
            print(f"  {band:4d}-{band + BAND_M:<4d}: {len(bands[band]):3d} / {len(speeds):3d} / {statistics.median(speeds):.1f} {'#' * len(bands[band])}")


for i in range(1, len(sys.argv) - 1, 2):
    report(sys.argv[i], sys.argv[i + 1])
