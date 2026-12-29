# Plays again, as outils.rejeu does, a session that menu.py recorded, and says if the replay goes through the same menus: the games must begin and end at the same moments.
# python jeu/essais/relire_menu.py DOSSIER/relire.jsonl IMAGES [jeu=jeu] [hauteur=665]     hauteur: the height that the game is forced to; without it, what outils.rejeu gets
# Side effects: disk (IMAGES, one picture each second, and its own memory of the game), a process.
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
from outils.rejeu import build_recording

FPS = 30


def main() -> None:
    source, target = Path(sys.argv[1]), Path(sys.argv[2]).resolve()
    values = dict(argument.split("=") for argument in sys.argv[3:])
    lines = [json.loads(line) for line in source.read_text().splitlines()]
    traces = [{**line, **{name: json.loads(line[name]) if isinstance(line[name], str) else line[name] for name in ("poses", "gestes")}} for line in lines if line["kind"] == "trace"]
    shutil.rmtree(target, ignore_errors=True)
    game, frames = target / "jeu", target / "images"
    shutil.copytree(Path(values.get("jeu", ROOT / "jeu")), game)
    frames.mkdir()
    if "hauteur" in values:
        (game / "override.cfg").write_text(f"[display]\nwindow/size/window_height_override={values['hauteur']}\n")
    (target / "partie.json").write_text(json.dumps(build_recording(traces, start_s=0)))
    size, end_s = f"{traces[0]['largeur']:.0f}x{traces[0]['hauteur']:.0f}", max(line["t"] for line in lines)
    done = subprocess.run(["xvfb-run", "-a", "-s", "-screen 0 800x900x24", "godot", "--path", str(game), "--rendering-method", "gl_compatibility", "--resolution", size, "--fixed-fps", str(FPS), "--write-movie", str(frames / "i.png"),
                           "--quit-after", str(round(end_s * FPS)), "--", f"--rejeu={target / 'partie.json'}"], capture_output=True, text=True, timeout=110, env={**os.environ, "XDG_DATA_HOME": str(target / "memoire")})
    shutil.rmtree(game)
    for index, path in enumerate(sorted(frames.glob("*.png"))):
        if index % FPS:
            path.unlink()
    again = [json.loads(line.removeprefix("JOURNAL ")) for line in done.stdout.splitlines() if line.startswith("JOURNAL ")]
    for name, told in (("joué", lines), ("relu", again)):
        print(f"{target.name} {name} :", ", ".join(f"{line['kind']} {line['t']:.1f}" for line in told if line["kind"] in ("debut", "reussite", "abandon", "chute")) or "rien : resté sur l'île")
    print(f"{target.name} appuis notés : {sum(trace['gestes'][i + 1] == 1 for trace in traces for i in range(0, len(trace['gestes']), 7))}")


if __name__ == "__main__":
    main()
