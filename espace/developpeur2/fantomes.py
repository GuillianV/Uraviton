# How far a distant ball would be from its true place, from the recorded plays: drawn late between two messages, or guessed ahead.
# python espace/developpeur2/fantomes.py (reads /avis/traces.jsonl, 2 s)
import json
import math
from pathlib import Path

FIRST_VERSION = 12
JUMP_M = 5.0  # as in jeu/journal/journal.gd: the ball was put back
MOVING_MPS = 3.0


def read_runs() -> list[list[tuple[float, ...]]]:
    """Unbroken rows of poses (t, x, y, z), 0.1 s apart or so."""
    runs, previous = [], None
    for text in open("/avis/traces.jsonl"):
        line = json.loads(text)
        if line["version"] < FIRST_VERSION or not line.get("poses"):
            continue
        for i in range(0, len(line["poses"]), 11):
            pose = (*line["poses"][i:i + 4], line["session"])
            if previous is None or pose[4] != previous[4] or not 0.08 < pose[0] - previous[0] < 0.14 or math.dist(pose[1:4], previous[1:4]) > JUMP_M:
                runs.append([])
            runs[-1].append(pose[:4])
            previous = pose
    return [run for run in runs if len(run) > 12]


def show(name: str, values: list[float]) -> None:
    values.sort()
    pick = lambda part: values[int(part * (len(values) - 1))]
    print(f"{name:52} {len(values):6} {pick(.5):6.2f} {pick(.95):6.2f} {values[-1]:6.2f}")


def measure() -> None:
    runs = read_runs()
    speeds = [math.dist(a[1:4], b[1:4]) / (b[0] - a[0]) for run in runs for a, b in zip(run, run[1:])]
    print(f"{'':52} {'n':>6} {'median':>6} {'p95':>6} {'max':>6}")
    show("speed while moving, m/s", [speed for speed in speeds if speed > MOVING_MPS])
    for step in (2, 4):  # messages every 0.2 and 0.4 s, straight line between them, checked at the middle
        gaps = []
        for run in runs:
            for i in range(0, len(run) - step, step):
                a, m, b = run[i], run[i + step // 2], run[i + step]
                if math.dist(a[1:4], b[1:4]) < MOVING_MPS * (b[0] - a[0]):
                    continue
                ratio = (m[0] - a[0]) / (b[0] - a[0])
                gaps.append(math.dist(m[1:4], [p + (q - p) * ratio for p, q in zip(a[1:4], b[1:4])]))
        show(f"drawn late, one message each {step / 10} s: gap, m", gaps)
    for ahead in (1, 2, 3):  # last known speed kept
        gaps = []
        for run in runs:
            for i in range(1, len(run) - ahead):
                a, b, c = run[i - 1], run[i], run[i + ahead]
                if math.dist(a[1:4], b[1:4]) < MOVING_MPS * (b[0] - a[0]):
                    continue
                ratio = (c[0] - b[0]) / (b[0] - a[0])
                gaps.append(math.dist(c[1:4], [q + (q - p) * ratio for p, q in zip(a[1:4], b[1:4])]))
        show(f"guessed {ahead / 10} s ahead: gap, m", gaps)


if __name__ == "__main__":
    print(Path(__file__).name)
    measure()
