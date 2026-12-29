# Puts real plays and robot games side by side, with the same measures taken from the same kind of lines (traces.jsonl).
# python jeu/essais/comparer.py "utilisateur=d679cb8968b9aaa1:2.9-75.5" "habitué=/tmp/r"
# Each column is a session, with the seconds to keep, or a folder of lancer.sh ... trace=1
from bisect import bisect
import json
import math
import sys
from pathlib import Path

TRACES = Path("/avis/traces.jsonl")
LONG_S = 0.5
FALL_JUMP_MPS = 45.0  # faster than any ball (35 at most): it is the return to the start


def rows(values: list[float], size: int) -> list[list[float]]:
    return [values[start:start + size] for start in range(0, len(values), size)]


def load_games(source: str) -> list[tuple[list, list]]:
    """Each game: its poses and its gesture rows, in order."""
    folder = Path(source)
    if folder.is_dir():
        lines = [json.loads(line) for path in sorted(folder.glob("*.jsonl")) for line in path.open() if '"trace"' in line]
        first_s, last_s = 0.0, math.inf
    else:
        session, _, window = source.partition(":")
        lines = [line for line in map(json.loads, TRACES.open()) if line["session"] == session]
        first_s, last_s = map(float, window.split("-")) if window else (0.0, math.inf)
    games: dict[str, tuple[list, list]] = {}
    for line in lines:
        poses, moves = games.setdefault(line["session"], ([], []))
        poses += [row for row in rows(line["poses"], 11) if first_s <= row[0] <= last_s]
        moves += [row for row in rows(line["gestes"], 7) if first_s <= row[0] <= last_s]
    for poses, moves in games.values():
        poses.sort(key=lambda row: row[0])
        moves.sort(key=lambda row: row[0])
    return list(games.values())


def split_swipes(moves: list) -> list[list]:
    swipes = []
    for row in moves:
        if row[1] == 1:
            swipes.append([row])
        elif swipes:
            swipes[-1].append(row)
    return [swipe for swipe in swipes if any(row[1] == 0 for row in swipe)]


def get_heading(pose: list) -> float:
    x, y, z, w = pose[7:11]
    return math.atan2(2 * (x * z + w * y), 1 - 2 * (x * x + y * y))


def count_turned(poses: list, spans: list[tuple[float, float]]) -> int:
    """Swipes during which the camera turned by more than 60 degrees."""
    times = [pose[0] for pose in poses]
    turned = 0
    for span in spans:
        before, after = (get_heading(poses[min(bisect(times, at_s), len(poses) - 1)]) for at_s in span)
        turned += abs(math.remainder(after - before, math.tau)) > math.pi / 3
    return turned


def is_on_plank(pose: list) -> bool:
    return 11.4 < pose[1] < 14.6 and -12 < pose[3] < 0


def share(values: list[float], part: float) -> float:
    values = sorted(values)
    return values[min(int(len(values) * part), len(values) - 1)] if values else math.nan


def measure(games: list[tuple[list, list]]) -> dict[str, str]:
    speeds, plank_speeds, lengths, durations, pauses, falls, seconds, crossings = [], [], [], [], [], 0, 0.0, 0
    down_s = plank_down_s = plank_s = 0.0
    plank_falls = turned = 0
    for poses, moves in games:
        swipes = split_swipes(moves)
        seconds += poses[-1][0] - poses[0][0]
        spans = [(swipe[0][0], swipe[-1][0]) for swipe in swipes]
        turned += count_turned(poses, spans)
        durations += [end - start for start, end in spans]
        lengths += [sum(math.hypot(row[5], row[6]) for row in swipe if row[1] == 0) for swipe in swipes]
        pauses += [after[0] - before[1] for before, after in zip(spans, spans[1:])]
        down_s += sum(end - start for start, end in spans)
        entered_z = None
        was_near_s = -9.0
        for old, new in zip(poses, poses[1:]):
            step = math.dist(old[1:4], new[1:4])
            if step > FALL_JUMP_MPS * max(new[0] - old[0], 0.05):
                falls += 1
                plank_falls += old[0] - was_near_s < 1.5
                entered_z = None
                continue
            speed = math.hypot(new[1] - old[1], new[3] - old[3]) / max(new[0] - old[0], 0.01)
            speeds.append(speed)
            if is_on_plank(new):
                was_near_s = new[0]
                plank_speeds.append(speed)
                plank_s += new[0] - old[0]
                plank_down_s += (new[0] - old[0]) * any(start <= new[0] <= end for start, end in spans)
                if not is_on_plank(old):
                    entered_z = old[3]
            elif is_on_plank(old) and entered_z is not None:
                crossings += abs(new[3] - entered_z) > 10
                entered_z = None
    count = max(len(durations), 1)

    def three(values: list[float], digits: int) -> str:
        return " / ".join(f"{share(values, part):.{digits}f}" for part in (0.25, 0.5, 0.75))

    return {
        "parties, minutes jouées": f"{len(games)}, {seconds / 60:.1f}",
        "vitesse moyenne (m/s)": f"{sum(speeds) / len(speeds):.1f}",
        "vitesse, quarts (m/s)": three(speeds, 1),
        "temps au-dessus de 10 m/s": f"{100 * sum(v > 10 for v in speeds) / len(speeds):.0f} %",
        "temps au-dessus de 16 m/s": f"{100 * sum(v > 16 for v in speeds) / len(speeds):.0f} %",
        "vitesse la plus haute (m/s)": f"{share(speeds, 0.995):.1f}",
        "temps sous 2 m/s": f"{100 * sum(v < 2 for v in speeds) / len(speeds):.0f} %",
        "gestes par seconde": f"{len(durations) / seconds:.2f}",
        "longueur d'un geste, quarts (px)": three(lengths, 0),
        "geste long, 9 sur 10 sont plus courts (px)": f"{share(lengths, 0.9):.0f}",
        "durée d'un geste, quarts (s)": three(durations, 2),
        "gestes de plus de 0,5 s": f"{100 * sum(d > LONG_S for d in durations) / count:.0f} %",
        "pause entre deux gestes, quarts (s)": three(pauses, 2),
        "temps doigt posé": f"{100 * down_s / seconds:.0f} %",
        "gestes où la caméra tourne de plus de 60°, par minute": f"{60 * turned / seconds:.1f}",
        "planche : traversées par minute": f"{60 * crossings / seconds:.1f}",
        "planche : vitesse moyenne (m/s)": f"{sum(plank_speeds) / max(len(plank_speeds), 1):.1f}",
        "planche : temps doigt posé": f"{100 * plank_down_s / max(plank_s, 0.01):.0f} %",
        "planche : chutes / traversées": f"{plank_falls} / {crossings}",
        "chutes par minute, partout": f"{60 * falls / seconds:.2f}",
    }


def main() -> None:
    columns = [(name, measure(load_games(source))) for name, _, source in (argument.partition("=") for argument in sys.argv[1:])]
    print("| Mesure | " + " | ".join(name for name, _ in columns) + " |")
    print("|---" * (len(columns) + 1) + "|")
    for label in columns[0][1]:
        print(f"| {label} | " + " | ".join(values[label] for _, values in columns) + " |")


main()
