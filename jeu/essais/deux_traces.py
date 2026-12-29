"""Compares two versions of the game.
python jeu/essais/deux_traces.py triangles BEFORE.txt AFTER.txt   # files of triangles.tscn: what changed in the solid ground, and where
python jeu/essais/deux_traces.py gestes BEFORE.bin AFTER.bin      # files of memes_gestes.tscn: when and where the ball leaves its old way
A gap that starts from nothing and grows proves little: play BEFORE again with decale=0.000001 and compare."""
import math
import struct
import sys
from collections import Counter

STEPS_PER_S = 120


def read_triangles(path):
    found = Counter()
    for line in open(path):
        words = line.split()
        corners = [tuple(map(float, words[i:i + 3])) for i in (1, 4, 7)]
        first = corners.index(min(corners))
        found[tuple(corners[first:] + corners[:first])] += 1
    return found


def read_way(path):
    data = open(path, "rb").read()
    values = struct.unpack(f"<{len(data) // 4}f", data)
    return [values[i:i + 3] for i in range(0, len(values) - 2, 3)]


kind, before, after = sys.argv[1:4]
if kind == "triangles":
    old, new = read_triangles(before), read_triangles(after)
    print("triangles", old.total(), new.total(), "; les memes :", (old & new).total())
    for name, only in (("avant seulement", old - new), ("apres seulement", new - old)):
        corners = [corner for triangle in only.elements() for corner in triangle]
        if corners:
            print(name, only.total(), *(f"{axis} de {min(c[i] for c in corners):.1f} a {max(c[i] for c in corners):.1f}" for i, axis in ((0, "x"), (2, "z"))))
else:
    old, new = read_way(before), read_way(after)
    gaps = [math.dist(a, b) for a, b in zip(old, new)]
    for limit in (0, 0.001, 0.01, 0.1, 1):
        step = next((i for i, gap in enumerate(gaps) if gap > limit), None)
        print(f"ecart > {limit} m :", "jamais" if step is None else f"{step / STEPS_PER_S:.2f} s, " + " ".join(f"{v:.1f}" for v in old[step]))
