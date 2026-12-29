# What max_push_mps takes from the push of the user's gestures: the whole of it, and the part that goes sideways to the ball or to the screen.
# The recorded fingers, ball and camera, with the present values of conduite.tres. Walls and the changes they would make to the play do not count.
# python espace/developpeur/sondes/plafond.py SESSION
import cmath
import math
import sys
from bisect import bisect_right
from pathlib import Path

from recul import get_heading, read

SETTINGS = dict(line.split(" = ") for line in Path("jeu/bille/conduite.tres").read_text().splitlines() if " = " in line)
PUSH, MOST, DIRECT, SPREAD_S = (float(SETTINGS[name]) for name in ("push_mps_per_pixel", "max_push_mps", "push_direct_part", "push_spread_s"))
STEP_S = 1 / 120
SLOW_MPS = 1.0  # under this the ball has no side


def read_slides(gestures: list[list[float]]) -> list[tuple[float, int, complex]]:
    """Time, number of the gesture, travel: counted from the places of each finger, as bille.gd does."""
    places, numbers, slides, count = {}, {}, [], 0
    for t, kind, finger, x, y, *_ in sorted(gestures, key=lambda row: row[0]):
        if kind == 1:
            count += 1
            places[finger], numbers[finger] = complex(x, y), count
        elif kind == 2:
            places.pop(finger, None)
        elif finger in places:
            slides.append((t, numbers[finger], complex(x, y) - places[finger]))
            places[finger] = complex(x, y)
    return slides


def main() -> None:
    poses, gestures = read(sys.argv[1])
    times = [pose[0] for pose in poses]
    totals = {side: [0.0, 0.0] for side in ("toute la poussée", "de côté pour la bille", "de côté sur l'écran")}  # asked, lost
    by_gesture = {}  # number: whole asked and lost, sideways to the ball asked and lost
    coming, now_s = 0j, 0.0
    for t, number, travel in read_slides(gestures):
        coming *= math.exp(-max(round((t - now_s) / STEP_S), 0) * STEP_S / SPREAD_S)
        now_s = t
        at = min(max(bisect_right(times, t) - 1, 0), len(poses) - 2)
        before, after = poses[at], poses[at + 1]
        turn = cmath.exp(-1j * get_heading(before))  # x to the right, y towards the player, as in the plane x z of the game
        push = travel * turn * PUSH
        wanted = coming + push
        given = wanted * min(1.0, MOST / abs(wanted)) - coming if wanted else 0j
        lost = push - given
        coming += given * (1 - DIRECT)
        speed = complex(after[1] - before[1], after[3] - before[3]) / (after[0] - before[0])
        ways = {"toute la poussée": push / abs(push) if push else 0j, "de côté sur l'écran": turn}
        if SLOW_MPS < abs(speed) < 50:
            ways["de côté pour la bille"] = speed / abs(speed) * 1j
        found = by_gesture.setdefault(number, [0.0] * 4)
        for name, way in ways.items():
            asked = (push * way.conjugate()).real
            taken = (lost * way.conjugate()).real * (1 if asked >= 0 else -1)
            totals[name][0] += abs(asked)
            totals[name][1] += taken
            if name != "de côté sur l'écran":
                first = 0 if name == "toute la poussée" else 2
                found[first] += abs(asked)
                found[first + 1] += taken
    for name, (asked, lost) in totals.items():
        print(f"{name} : {asked:.0f} m/s demandés, {lost:.1f} enlevés, soit {100 * lost / asked:.1f} %")
    for name, first, rows in (("tous les gestes", 0, list(by_gesture.values())), ("gestes surtout de côté pour la bille", 2, [row for row in by_gesture.values() if row[2] > row[0] * math.sqrt(0.5)])):
        cuts = [100 * row[first + 1] / row[first] for row in rows if row[first] and row[first + 1] > 0.01 * row[first]]
        print(f"{name} : {len(rows)}, dont {len(cuts)} coupés de plus de 1 %" + (f", de {sum(cuts) / len(cuts):.0f} % en moyenne, {max(cuts):.0f} % au plus" if cuts else ""))


if __name__ == "__main__":
    main()
