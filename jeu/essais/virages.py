"""How late is the camera in his turns, and does the ball go where his finger asked? His real play, then the same play given again to one or several copies of the game.
python jeu/essais/virages.py                        # his play, and the game as it is
python jeu/essais/virages.py 29bbf20 jeu            # his play, the game of a git version, and the game as it is
vue=1: what he asks is read with the view of the camera that is judged, not with the one he saw. Same gestures, on the screen of the new game
detail=1: every turn, every series of gestures, every bounce. Page: docs/testeur/virages.md
"""
import bisect
import json
import math
import re
import shutil
import statistics
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

GAME = Path(__file__).resolve().parent.parent
SESSION = "d2797d47abe12e31"
PHONE = 360 / 390  # his phone is 360 wide, the Journal writes 390 for all
PROGRAMS = 5
JUMP_MPS = 60.0  # faster than any ball: it was put back
HOLE_S = 0.5
HIT_MPS = 6.0  # a change of speed in 0.2 s that no gesture gives: a wall
LATE_DEG, BACK_DEG, ROLLS_MPS = 60.0, 20.0, 1.5
LED_S = 1.5  # before a gesture is judged with a free ball, the ball is led as he saw it, for the push and the turn already begun
AFTER_S = 0.3  # a push arrives little by little
SAME_DEG, PAUSE_S = 30.0, 0.5  # gestures of one series: near the way of the first on the screen, and no long rest between two
SHORTEST_PX = 20.0
ASIDE_DEG, TURNED_DEG, BOUNCE_S = 60.0, 10.0, 0.5
VIEW_DEG, BACK_MPS = 100.0, 4.0  # the ball comes back toward him, too slowly for a U-turn that he wants
EXAMPLES = [49.9, 53.0, 74.7, 77.7, 89.1, 184.6, 223.9, 243.6]


def gap(a: float, b: float) -> float:
    return math.degrees((a - b + math.pi) % (2 * math.pi) - math.pi)


class Track:
    """Rows of [seconds, x, z, heading, push heading]."""

    def __init__(self, rows: list[list[float]]) -> None:
        self.rows = rows
        self.times = [row[0] for row in rows]

    def at(self, at_s: float) -> list[float]:
        after = min(max(bisect.bisect_right(self.times, at_s), 1), len(self.rows) - 1)
        a, b = self.rows[after - 1], self.rows[after]
        part = min(max((at_s - a[0]) / (b[0] - a[0]), 0.0), 1.0)
        return [at_s, *(a[i] + (b[i] - a[i]) * part for i in (1, 2)), *(a[i] + math.radians(gap(b[i], a[i])) * part for i in (3, 4))]

    def way(self, from_s: float, to_s: float) -> tuple[float, float]:
        """Heading and speed of the ball between two moments."""
        a, b = self.at(from_s), self.at(to_s)
        x, z = b[1] - a[1], b[2] - a[2]
        return math.atan2(-x, -z), math.hypot(x, z) / (to_s - from_s)


def read() -> tuple[list[list[float]], list[list[float]], list[tuple[float, float]]]:
    traces = [line for line in map(json.loads, Path("/avis/traces.jsonl").read_text().splitlines()) if line["session"] == SESSION]
    poses, gestures = (sorted(line[name][at:at + size] for line in traces for at in range(0, len(line[name]), size)) for name, size in (("poses", 11), ("gestes", 7)))
    games, start_s = [], 0.0
    for line in map(json.loads, Path("/avis/parties.jsonl").read_text().splitlines()):
        if line["session"] == SESSION and line["kind"] in ("debut", "reussite", "abandon"):
            if line["kind"] == "debut":
                start_s = line["t"]
            else:
                games.append((start_s, line["t"]))
    return poses, gestures, games


def get_heading(pose: list[float]) -> float:
    x, y, z, w = pose[7:11]
    return math.atan2(2 * (x * z + w * y), 1 - 2 * (x * x + y * y))


def cut(poses: list[list[float]], games: list[tuple[float, float]]) -> list[list[list[float]]]:
    """The play without its holes: a new part after each fall and each new game."""
    parts: list[list[list[float]]] = []
    for start_s, end_s in games:
        inside = [pose for pose in poses if start_s < pose[0] <= end_s]
        parts.append(inside[:1])
        for a, b in zip(inside, inside[1:]):
            if b[0] - a[0] > HOLE_S or math.dist(a[1:4], b[1:4]) / (b[0] - a[0]) > JUMP_MPS:
                parts.append([])
            parts[-1].append(b)
    return [part for part in parts if len(part) > 3]


def lead(part: list[list[float]]) -> list[list]:
    """For virages.gd, from each place to the next: [seconds, x, y, z, speed at the start, speed at the end, is it a hit].
    Against a wall the speed jumps: a mean of before and after would be a way the ball never had, and the camera would follow it."""
    speeds = [[(b[axis] - a[axis]) / (b[0] - a[0]) for axis in (1, 2, 3)] for a, b in zip(part, part[1:])]
    last = len(speeds) - 1
    jumps = [math.dist(speeds[at - 1], speeds[at + 1]) if 0 < at < last else 0.0 for at in range(last + 1)]
    hits = [jump > HIT_MPS and jump == max(jumps[max(at - 1, 0):at + 2]) for at, jump in enumerate(jumps)]
    places = []
    for at, speed in enumerate(speeds):
        ends = []
        for near in (max(at - 1, 0), min(at + 1, last)):
            ends.append(speeds[near] if hits[at] else speed if hits[near] else [(x + y) / 2 for x, y in zip(speed, speeds[near])])
        places.append([part[at][0], *part[at][1:4], *ends[0], *ends[1], int(hits[at])])
    return [*places, [part[-1][0], *part[-1][1:4], *speeds[last], *speeds[last], 0]]


def prepare(source: str, folder: Path) -> Path:
    """A copy with one physics thread, twice as fast, of a folder « jeu » or of a git version."""
    copy = folder / "jeu"
    if Path(source).is_dir():
        shutil.copytree(source, copy)
    else:
        folder.mkdir(parents=True, exist_ok=True)
        archive = subprocess.run(["git", "-C", str(GAME.parent), "archive", source, "jeu"], capture_output=True, check=True)
        subprocess.run(["tar", "-x", "-C", str(folder)], input=archive.stdout, check=True)
    for name in ("virages.gd", "virages.tscn"):
        shutil.copy(GAME / "essais" / name, copy / "essais" / name)
    (copy / "override.cfg").write_text("[threading]\nworker_pool/max_threads=1\n")
    subprocess.run(["timeout", "300", "godot", "--headless", "--path", str(copy), "--import"], capture_output=True)
    return copy


def play(copy: Path, plays: list[dict]) -> list[Track]:
    """The plays come back in their order, with the seconds of the session."""
    order = sorted(range(len(plays)), key=lambda at: -plays[at]["duree"])
    shares = [order[at::PROGRAMS] for at in range(PROGRAMS)]
    programs = []
    for number, share in enumerate(shares):
        asked, given, log = (copy.parent / f"{number}.{end}" for end in ("json", "out", "log"))
        asked.write_text(json.dumps([plays[at] for at in share]))
        with log.open("w") as text:
            programs.append((subprocess.Popen(["timeout", "550", "godot", "--headless", "--path", str(copy), "--fixed-fps", "60", "res://essais/virages.tscn", "--", str(asked), str(given)], stdout=text, stderr=text), given, log))
    tracks: list[Track] = [None] * len(plays)
    for share, (program, given, log) in zip(shares, programs):
        program.wait()
        text = log.read_text()
        if f"FIN {len(share)}" not in text or "SCRIPT ERROR" in text:
            sys.exit(text[-2000:])
        for at, line in zip(share, given.read_text().splitlines()):
            start_s = plays[at]["debut"]
            tracks[at] = Track([[row[0] + start_s, *row[1:]] for row in json.loads(line)])
    return tracks


def ask(part: list[list[float]], gestures: list[list[float]], start_s: float, free_s: float, end_s: float) -> dict:
    """One play for virages.gd: led from start_s, free from free_s, until end_s."""
    first = max(bisect.bisect_right([pose[0] for pose in part], start_s) - 1, 0)
    places = lead(part)[first:]
    zero = places[0][0]
    return {"debut": zero, "libre": free_s - zero, "duree": end_s - zero, "cap": get_heading(part[first]), "visee": [places[0][4], 0.0, places[0][6]],
            "suite": [[place[0] - zero, *place[1:]] for place in places if place[0] < end_s + 0.3],
            "gestes": [[row[0] - zero, row[5] * PHONE, row[6] * PHONE] for row in gestures if row[1] == 0 and zero < row[0] < end_s]}


def find_turns(part: list[list[float]], track: Track, rolls_mps: float = ROLLS_MPS) -> list[list[float]]:
    """[start, seconds to come back, widest gap]; the seconds are None when the part ends first."""
    turns, now = [], None
    for a, b in zip(part, part[1:]):
        way = math.atan2(a[1] - b[1], a[3] - b[3])
        if math.hypot(b[1] - a[1], b[3] - a[3]) / (b[0] - a[0]) < rolls_mps:
            continue
        late = abs(gap(way, track.at(b[0])[3]))
        if now is None and late > LATE_DEG:
            now = [b[0], None, late]
        elif now:
            now[2] = max(now[2], late)
            if late < BACK_DEG:
                turns.append([now[0], b[0] - now[0], now[2]])
                now = None
    return turns + ([now] if now else [])


def find_series(part: list[list[float]], gestures: list[list[float]]) -> list[list[dict]]:
    """Gestures in one way, from the finger down to the finger up. The first one says what he asks."""
    down, slides = {}, []
    for at_s, kind, finger, _x, _y, dx, dy in gestures:
        if not part[0][0] < at_s < part[-1][0]:
            continue
        if kind == 1:
            down[finger] = {"down": at_s, "x": 0.0, "y": 0.0}
        elif kind == 0 and finger in down:
            down[finger]["x"] += dx
            down[finger]["y"] += dy
        elif kind == 2 and finger in down:
            slide = down.pop(finger)
            if math.hypot(slide["x"], slide["y"]) > SHORTEST_PX:
                slides.append({**slide, "up": at_s, "way": math.atan2(-slide["x"], -slide["y"])})
    series: list[list[dict]] = []
    for slide in sorted(slides, key=lambda slide: slide["down"]):
        if series and abs(gap(slide["way"], series[-1][0]["way"])) < SAME_DEG and slide["down"] - series[-1][-1]["up"] < PAUSE_S:
            series[-1].append(slide)
        else:
            series.append([slide])
    return series


def get_kind(slides: list[dict]) -> str:
    aside = abs(math.degrees(slides[0]["way"]))
    return "vers l'avant" if aside < 45 else "de côté" if aside < 135 else "vers soi"


def judge(slides: list[dict], gestures: list[list[float]], track: Track, seen: Track) -> dict:
    """Degrees between what he asked when the finger came down, with what he saw then, and the way of the ball, then the way of the push."""
    asked = seen.at(slides[0]["down"])[3] + slides[0]["way"]
    end_s = slides[-1]["up"] + AFTER_S
    way, _speed = track.way(end_s - 0.1, end_s)
    x = z = 0.0
    for at_s, kind, _finger, _x, _y, dx, dy in gestures:
        if kind == 0 and slides[0]["down"] <= at_s <= slides[-1]["up"]:
            turned = track.at(at_s)[4] - seen.at(slides[0]["down"])[3]
            x += dx * math.cos(turned) + dy * math.sin(turned)
            z += dy * math.cos(turned) - dx * math.sin(turned)
    whole = [sum(slide[axis] for slide in slides) for axis in ("x", "y")]
    return {"at": slides[0]["down"], "many": len(slides), "kind": get_kind(slides), "way": way, "ball": abs(gap(way, asked)), "push": abs(gap(math.atan2(-x, -z), math.atan2(-whole[0], -whole[1])))}


def find_bounces(part: list[list[float]], series: list[list[dict]], seen: Track) -> list[tuple[str, float, float, float, float]]:
    """What must not turn the camera, in his real play: [name, start, end, way of the ball before, and after]. A bounce that throws the ball aside from what he asks, and a slow roll toward him."""
    slides = sorted((slide["down"], seen.at(group[0]["down"])[3] + slide["way"]) for group in series for slide in group)
    found, slow = [], []
    for at, place in enumerate(lead(part)[:-1]):
        a, b = part[at], part[at + 1]
        way, speed_mps = seen.way(a[0], b[0])
        if place[10] and at + 2 < len(part):
            before, after = (math.atan2(-place[i], -place[i + 2]) for i in (4, 7))
            asked = [heading for down_s, heading in slides if a[0] - BOUNCE_S < down_s < b[0]]
            if asked and abs(gap(before, after)) > 45 and abs(gap(after, asked[-1])) > ASIDE_DEG:
                end_s = b[0]
                for c, d in zip(part[at + 1:], part[at + 2:]):
                    if d[0] - b[0] > BOUNCE_S or abs(gap(seen.way(c[0], d[0])[0], asked[-1])) < ASIDE_DEG:
                        break
                    end_s = d[0]
                found.append(("rebond", a[0], end_s, before, after))
        if speed_mps > ROLLS_MPS and abs(gap(way, seen.at(a[0])[3])) > VIEW_DEG:
            slow.append((a[0], b[0], way, speed_mps))
            if b is not part[-1]:
                continue
        if slow and max(row[3] for row in slow) < BACK_MPS:
            found.append(("petit recul", slow[0][0], slow[-1][1], seen.at(slow[0][0])[3], slow[-1][2]))
        slow = []
    return found


def get_turned(track: Track, start_s: float, end_s: float, before: float, after: float) -> float:
    """Degrees that the camera turned toward the new way, past the way of before: a turn already begun is not the fault of the bounce."""
    rows = [track.at(start_s), *(row for row in track.rows if start_s < row[0] < end_s), track.at(end_s)]
    turned = []
    for side in (1.0, -1.0):
        if abs(gap(after, before)) > VIEW_DEG or side * gap(after, before) > 0:  # nearly straight back: both sides lead there
            first, *others = (max(side * gap(row[3], before), 0.0) for row in rows)
            turned.append(max(others) - first)
    return max(turned)


def get_jerk(track: Track, times: list[float]) -> tuple[float, float]:
    """The highest speed of the camera, and the highest change of it."""
    headings = [track.at(at_s)[3] for at_s in times]
    speeds = [gap(b, a) / (t - s) for a, b, s, t in zip(headings, headings[1:], times, times[1:])]
    return max(map(abs, speeds)), max(abs(b - a) / ((t - s) / 2) for a, b, s, t in zip(speeds, speeds[1:], times, times[2:]))


def tell(values: list[float]) -> str:
    values = sorted(values)
    return f"{statistics.median(values):.0f}° / {values[len(values) * 9 // 10]:.0f}°" if values else "-"


def use_comma(text: str) -> str:
    return re.sub(r"(\d)\.(\d)", r"\1,\2", text)


def main() -> None:
    poses, gestures, games = read()
    detail = "detail=1" in sys.argv
    parts = cut(poses, games)
    seen = [Track([[pose[0], pose[1], pose[3], get_heading(pose), get_heading(pose)] for pose in part]) for part in parts]
    series = [find_series(part, gestures) for part in parts]
    asked = [(number, slides) for number, groups in enumerate(series) for group in groups for slides in ([[slide] for slide in group] + [group] * (len(group) > 1)) if slides[-1]["up"] + AFTER_S < parts[number][-1][0]]
    is_series = [len(slides) > 1 for _number, slides in asked]
    plays = [ask(part, gestures, part[0][0], 1e9, part[-1][0]) for part in parts]
    plays += [ask(parts[number], gestures, slides[0]["down"] - LED_S, slides[0]["down"], slides[-1]["up"] + AFTER_S + 0.02) for number, slides in asked]
    columns = {"vraie partie": (seen, [seen[number] for number, _slides in asked])}
    sources = [word for word in sys.argv[1:] if "=" not in word] or [str(GAME)]
    with tempfile.TemporaryDirectory() as folder:
        with ThreadPoolExecutor() as pool:
            copies = list(pool.map(prepare, sources, [Path(folder) / str(number) for number in range(len(sources))]))
        for source, copy in zip(sources, copies):
            tracks = play(copy, plays)
            name = "jeu actuel" if Path(source).resolve() == GAME else source
            columns[name] = (tracks[:len(parts)], tracks[len(parts):])

    rows: dict[str, list[str]] = {}
    bounces = [(number, *bounce) for number, part in enumerate(parts) for bounce in find_bounces(part, series[number], seen[number])]
    real_ways = None
    for name, (led, free) in columns.items():
        is_real = name == "vraie partie"
        cells = {}
        turns = [turn for part, track in zip(parts, led) for turn in find_turns(part, track)]
        done = [turn[1] for turn in turns if turn[1] is not None]
        cells["1. virages à plus de 60° (finis)"] = f"{len(turns)} ({len(done)})"
        cells["temps pour revenir à moins de 20° : milieu, plus long"] = f"{statistics.median(done):.2f} s, {max(done):.2f} s"
        for example in EXAMPLES:
            near = [turn for turn in turns if abs(turn[0] - example) < 0.3]
            cells[f"virage à {example} s : temps, plus grand écart"] = f"{near[0][1]:.2f} s, {near[0][2]:.0f}°" if near and near[0][1] else f"pas fini, {near[0][2]:.0f}°" if near else "-"
        judged = [judge(slides, gestures, track, track if "vue=1" in sys.argv else seen[number]) for (number, slides), track in zip(asked, free)]
        for many, word in ((False, "geste"), (True, "série")):
            for kind in ("vers l'avant", "de côté", "vers soi"):
                some = [one for one, is_many in zip(judged, is_series) if is_many == many and one["kind"] == kind]
                cells[f"2. {word} {kind} ({len(some)}) : trajet de la bille, milieu / 9 sur 10"] = tell([one["ball"] for one in some])
                cells[f"{word} {kind} : poussée reçue"] = "pas noté" if is_real else tell([one["push"] for one in some])
        turned = [(kind, start_s, end_s, get_turned(led[number], start_s, end_s, before, after)) for number, kind, start_s, end_s, before, after in bounces]
        for kind, words in (("rebond", "rebonds"), ("petit recul", "petits reculs")):
            some = [one[3] for one in turned if one[0] == kind]
            cells[f"3. {words} qui tournent la caméra de plus de {TURNED_DEG:.0f}°"] = f"{sum(one > TURNED_DEG for one in some)} sur {len(some)}"
        jerks = [get_jerk(track, [pose[0] for pose in part]) for part, track in zip(parts, led)]
        cells["4. plus forte vitesse de la caméra, par 0,1 s"] = f"{max(jerk[0] for jerk in jerks):.0f}°/s"
        cells["plus fort changement de vitesse, par 0,1 s"] = f"{max(jerk[1] for jerk in jerks):.0f}°/s²"
        steps = [get_jerk(track, track.times) for track in led]
        cells["les deux, à chaque pas du jeu"] = "pas noté" if is_real else f"{max(step[0] for step in steps):.0f}°/s, {max(step[1] for step in steps):.0f}°/s²"
        real_ways = real_ways or [one["way"] for one in judged]
        off = [abs(gap(track.at(pose[0])[3], get_heading(pose))) for part, track in zip(parts, led) for pose in part]
        cells["contrôle : caméra, écart avec sa partie"] = tell(off)
        cells["contrôle : trajet, écart avec sa partie"] = tell([abs(gap(one["way"], way)) for one, way in zip(judged, real_ways)])
        for row, cell in cells.items():
            rows.setdefault(row, []).append(cell)
        if detail:
            print(f"== {name}")
            for turn in turns:
                print(f"virage {turn[0]:.2f} s, revenu en {turn[1] or math.nan:.2f} s, {turn[2]:.0f}° au plus")
            for one in judged:
                if one["many"] > 1:
                    print(f"série {one['at']:.2f} s, {one['many']} gestes {one['kind']}, bille à {one['ball']:.0f}°, poussée à {one['push']:.0f}°")
            for kind, start_s, end_s, turned_deg in turned:
                print(f"{kind} {start_s:.2f} à {end_s:.2f} s, caméra tournée de {turned_deg:.0f}° vers sa nouvelle direction")
    loose = [turn for part in cut(poses, [(games[0][0], math.inf)]) for turn in find_turns(part, Track([[pose[0], pose[1], pose[3], get_heading(pose), get_heading(pose)] for pose in part]), 0.3)]
    print("| |", " | ".join(columns), "|\n|---|" + "---|" * len(columns))
    for row, cells in rows.items():
        print(use_comma(f"| {row} | {' | '.join(cells)} |"))
    print(use_comma(f"\nToute la session, arrivées comprises, dès 0,3 m/s : {len(loose)} virages, milieu {statistics.median(turn[1] for turn in loose if turn[1]):.2f} s, dont pas finis à"), use_comma(" ; ".join(f"{turn[0]:.1f}" for turn in loose if turn[1] is None)), "s")


if __name__ == "__main__":
    main()
