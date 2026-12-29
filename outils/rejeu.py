# Shows a play of the user again, from the gestures and positions recorded on the phone. Side effects: processes (godot, ffmpeg, git), disk under /tmp.
# Command line: python -m outils.rejeu liste | voir SESSION SORTIE.png [--de 12 --a 20] [--pas 0.5]      also writes SORTIE.mp4
import argparse
import json
import subprocess
import tempfile
from collections import Counter
from pathlib import Path

from outils import config
from outils.jeu import PHOTO_FPS, find_error_lines, run_godot

POSE_SIZE, GESTURE_SIZE = 11, 7
MAX_SHOWN_S = 30
COLUMN_COUNT = 6
MOMENTS = {"moment_bien": "BIEN", "moment_penible": "PÉNIBLE"}


def load_lines(name: str) -> list[dict[str, object]]:
    path = config.REVIEWS_DIR / name
    return [json.loads(line) for line in path.read_text().splitlines()] if path.exists() else []


def split_rows(values: list[float], size: int) -> list[list[float]]:
    return [values[start:start + size] for start in range(0, len(values), size)]


def build_recording(traces: list[dict[str, object]], *, start_s: float) -> dict[str, object]:
    """One play: every pose and gesture in order. Pure."""
    rows = {name: sorted((row for trace in traces for row in split_rows(trace[name], size)), key=lambda row: row[0])
            for name, size in (("poses", POSE_SIZE), ("gestes", GESTURE_SIZE))}
    return rows | {"de": start_s}


def describe_session(session: str, *, events: list[dict[str, object]], traces: list[dict[str, object]], opinions: list[dict[str, object]]) -> str:
    """Pure."""
    counts = Counter(event["kind"] for event in events)
    end_s = max((line["t"] for line in traces if "t" in line), default=0)
    lines = [f"{session} v{(events or traces)[0]['version']:03d} : {end_s:.0f} s de jeu, " + (", ".join(f"{counts[kind]} {kind}" for kind in ("debut", "chute", "reussite", "abandon") if counts[kind]) or "aucun événement")]
    lines += [f"  à {event['t']:.0f} s : {MOMENTS.get(event['kind'], 'chute')}" + (f" (niveau {event['niveau']:.0f})" if "niveau" in event else "") for event in events if event["kind"] in (*MOMENTS, "chute")]
    lines += [f"  avis : {opinion['opinion'].upper()} {', '.join(opinion['reasons'])}" + (f" « {opinion['words']} »" if opinion.get("words") else "")
              + (f"\n  RÉGLAGES CHOISIS : {json.dumps(opinion['settings'])}" if opinion.get("settings") else "") for opinion in opinions]
    return "\n".join(lines)


def show_sessions() -> None:
    files = {name: load_lines(f"{name}.jsonl") for name in ("parties", "traces", "avis")}
    sessions = dict.fromkeys(line["session"] for line in files["parties"] + files["traces"])
    for session in sessions:
        events, traces, opinions = ([line for line in files[name] if line["session"] == session] for name in ("parties", "traces", "avis"))
        print(describe_session(session, events=events, traces=traces, opinions=opinions))
    if not sessions:
        print("personne n'a encore joué")


def find_commit(version: int) -> str:
    from outils.missions import load_entries

    found = [entry.get("commit") for entry in load_entries() if entry["kind"] == "publication" and entry["version"] == version]
    if not found or not found[-1]:
        raise SystemExit(f"v{version:03d} : code de cette version introuvable")
    return str(found[-1])


def show_play(*, session: str, target: Path, start_s: float, end_s: float, step_s: float) -> None:
    from PIL import Image

    traces = [line for line in load_lines("traces.jsonl") if line["session"] == session]
    if not traces:
        raise SystemExit("aucun enregistrement pour cette session : voir « liste »")
    end_s = min(end_s, start_s + MAX_SHOWN_S)
    size = f"{traces[0]['largeur']:.0f}x{traces[0]['hauteur']:.0f}"
    with tempfile.TemporaryDirectory() as folder:
        code, recording, frames_dir = Path(folder) / "code", Path(folder) / "partie.json", Path(folder) / "images"
        frames_dir.mkdir()
        recording.write_text(json.dumps(build_recording(traces, start_s=start_s)))
        subprocess.run(["git", "worktree", "add", "--quiet", "--detach", str(code), find_commit(traces[0]["version"])], check=True)
        try:
            run_godot("--import", game_dir=code / "jeu")
            _, output = run_godot("--rendering-method", "gl_compatibility", "--resolution", size, "--fixed-fps", str(PHOTO_FPS), "--write-movie", f"{frames_dir}/i.png",
                                  "--quit-after", str(round(end_s * PHOTO_FPS) + 1), "--", f"--rejeu={recording}", game_dir=code / "jeu", has_screen=True)
        finally:
            subprocess.run(["git", "worktree", "remove", "--force", str(code)], check=False)
        first, frames = round(start_s * PHOTO_FPS), sorted(frames_dir.glob("i*.png"))
        shown = frames[first:]
        if not shown:
            raise SystemExit("aucune image :\n" + output[-2000:])
        images = [Image.open(path) for path in shown[::max(round(step_s * PHOTO_FPS), 1)]]
        width, height = images[0].width // 2, images[0].height // 2
        sheet = Image.new("RGB", (COLUMN_COUNT * (width + 6), -(-len(images) // COLUMN_COUNT) * (height + 6)), "white")
        for index, image in enumerate(images):
            sheet.paste(image.resize((width, height)), ((index % COLUMN_COUNT) * (width + 6), (index // COLUMN_COUNT) * (height + 6)))
        sheet.save(target)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", str(PHOTO_FPS), "-start_number", str(int(shown[0].stem.lstrip("i"))), "-i", f"{frames_dir}/i%08d.png",
                        "-vf", "pad=ceil(iw/2)*2:ceil(ih/2)*2", "-pix_fmt", "yuv420p", str(target.with_suffix(".mp4"))], check=True)
    print("\n".join([f"{target} : une image toutes les {step_s} s, de {start_s} à {end_s} s, à lire de gauche à droite. Trait blanc : le doigt. Vidéo : {target.with_suffix('.mp4')}",
                     *find_error_lines(output)]))


def main() -> None:
    parser = argparse.ArgumentParser(prog="python -m outils.rejeu")
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("liste")
    command = commands.add_parser("voir")
    command.add_argument("session")
    command.add_argument("sortie", type=Path)
    command.add_argument("--de", type=float, default=0.0)
    command.add_argument("--a", type=float, default=12.0)
    command.add_argument("--pas", type=float, default=0.5)
    args = parser.parse_args()
    if args.command == "liste":
        show_sessions()
    else:
        show_play(session=args.session, target=args.sortie.resolve(), start_s=args.de, end_s=args.a, step_s=args.pas)


if __name__ == "__main__":
    main()
