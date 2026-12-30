"""How often does the heading of the push jump under his finger? Every gesture of his session (virages.py), given again to v9 and to the game as it is.
python espace/developpeur/sondes/sauts_poussee.py        # 1 min 15 s ; detail=1: also the jumps in the first pixels
Only the copies are changed: there, the ball notes the heading that it really used at each push.
« mené »: the ball follows his real places. « libre »: it is free from the start of the gesture until 1 s after its end.
"""
import json
import math
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

GAME = Path(__file__).resolve().parents[3] / "jeu"
sys.path.insert(0, str(GAME / "essais"))
import virages as v

JUMP_DEG = 30.0
STRAIGHT_DEG = 35.0  # SAME_WAY_DEG of camera.gd
NEAR_PX = 20.0  # SMALLEST_GESTURE_PX of camera.gd


def replace(path: Path, old: str, new: str) -> None:
    text = path.read_text()
    assert text.count(old) == 1, old
    path.write_text(text.replace(old, new))


def note_pushes(copy: Path) -> None:
    ball = copy / "bille/bille.gd"
    if "_held_travel" in ball.read_text():  # M093: the first pixels can wait for the way of the gesture
        replace(ball, "\tvar travel := Vector3.ZERO\n", "\tnoted = [0.0, 0.0, 0.0]\n\tvar travel := Vector3.ZERO\n")
        line, name = "\t\ttravel = Vector3(_held_travel.x", "_held_travel"
    else:
        line, name = "\tvar travel := Vector3(_waiting_travel.x", "_waiting_travel"
    replace(ball, line, line[:len(line) - len(line.lstrip("\t"))] + f"noted = [snappedf(camera.get_push_heading(), 1e-6), {name}.x, {name}.y]\n" + line)
    replace(ball, "var _waiting_travel := Vector2.ZERO\n", "var noted := [0.0, 0.0, 0.0]\nvar _waiting_travel := Vector2.ZERO\n")
    end = "snappedf(_camera.get_push_heading(), 1e-8)"
    replace(copy / "essais/virages.gd", end + "]", end + ", _ball.noted[0], _ball.noted[1], _ball.noted[2], snappedf(_ball.linear_velocity.x, 0.001), snappedf(_ball.linear_velocity.z, 0.001)]")


def read_slides(parts: list) -> list[dict]:
    lines = [line for line in map(json.loads, Path("/avis/traces.jsonl").read_text().splitlines()) if line["session"] == v.SESSION]
    rows = sorted((line["gestes"][at:at + 7] for line in lines for at in range(0, len(line["gestes"]), 7)), key=lambda row: row[0])
    slides, now = [], None
    for at_s, kind, _finger, _x, _y, dx, dy in rows:  # he never has two fingers down in this session
        if kind == 1:
            now = {"down": at_s, "moves": []}
        elif now and kind == 0 and (dx or dy):
            now["moves"].append((at_s, dx * v.PHONE, dy * v.PHONE))
        elif now and kind == 2:
            slides.append({**now, "up": at_s})
            now = None
    return [{**slide, "part": number} for slide in slides for number, part in enumerate(parts) if part[0][0] < slide["down"] and slide["up"] < part[-1][0] and len(slide["moves"]) > 1]


def length(moves: list) -> float:
    return sum(math.hypot(dx, dy) for _at_s, dx, dy in moves)


def way(moves: list) -> float:
    """Of the first pixels of these moves, on the screen."""
    some = []
    for move in moves:
        some.append(move)
        if length(some) >= NEAR_PX:
            break
    return math.atan2(sum(move[1] for move in some), -sum(move[2] for move in some))


def find_jumps(slides: list[dict], rows_of: list[list], zeros: list[float]) -> list[dict]:
    jumps, held = [], []
    for slide, rows, zero in zip(slides, rows_of, zeros):
        moves, used = slide["moves"], []
        for at_s, _dx, _dy in moves:
            tick = math.ceil((at_s - zero) * 120 - 1e-6)
            used.append(next(row for row in rows[tick:tick + 12] if row[6] or row[7]))
        held.append(max(row[0] - at_s for row, (at_s, _dx, _dy) in zip(used, moves)))
        for at in range(1, len(moves)):
            jump = v.gap(used[at][5], used[at - 1][5])
            if abs(jump) > JUMP_DEG:
                after = way(moves[at:])
                bent = max(abs(v.gap(after, way(moves[:at][::-1]))), abs(v.gap(after, way(moves))))
                then = [min(rows, key=lambda row: abs(row[0] - moves[at][0] - later)) for later in (0.0, 0.5, 1.0)]
                jumps.append({"at": moves[at][0], "jump": jump, "bent": bent, "before": length(moves[:at]), "after": length(moves[at:]), "ball": [f"{math.degrees(math.atan2(-row[8], -row[9])):.0f}° {math.hypot(row[8], row[9]):.0f} m/s" for row in then]})
    late = sorted(one for one in held if one > 0.02)
    print(f"-- gestes retenus plus de 0,02 s : {len(late)} sur {len(held)}" + (f", milieu {late[len(late) // 2] * 1000:.0f} ms, plus long {late[-1] * 1000:.0f} ms" if late else ""))
    return jumps


def main() -> None:
    poses, gestures, games = v.read()
    parts = v.cut(poses, games)
    slides = read_slides(parts)
    plays = [v.ask(part, gestures, part[0][0], 1e9, part[-1][0]) for part in parts]
    plays += [v.ask(parts[slide["part"]], gestures, slide["down"] - v.LED_S, slide["down"], min(slide["up"] + 1.0, parts[slide["part"]][-1][0])) for slide in slides]
    zeros = [play["debut"] for play in plays]
    print(len(slides), "gestes")
    with tempfile.TemporaryDirectory() as folder:
        with ThreadPoolExecutor() as pool:
            copies = list(pool.map(v.prepare, ("29bbf20", str(GAME)), [Path(folder) / name for name in ("v9", "maintenant")]))
        for name, copy in zip(("v9", "maintenant"), copies):
            note_pushes(copy)
            rows = [track.rows for track in v.play(copy, plays)]
            led = [slide["part"] for slide in slides]
            for mode, places in (("mené", led), ("libre", range(len(parts), len(plays)))):
                jumps = find_jumps(slides, [rows[at] for at in places], [zeros[at] for at in places])
                straight = [jump for jump in jumps if jump["bent"] <= STRAIGHT_DEG]
                late = [jump for jump in straight if min(jump["before"], jump["after"]) >= NEAR_PX]
                print(f"== {name}, {mode} : {len(jumps)} sauts, doigt qui tourne {len(jumps) - len(straight)}, doigt droit {len(straight)}, dont en plein geste {len(late)}")
                if "detail=1" in sys.argv:
                    late = straight
                for jump in sorted(late, key=lambda jump: -abs(jump["jump"])):
                    print(f"   {jump['at']:.2f} s, saut {jump['jump']:+.0f}°, {jump['before']:.0f} px avant, {jump['after']:.0f} px après ; bille à 0, 0,5 et 1 s : {', '.join(jump['ball'])}")


if __name__ == "__main__":
    main()
