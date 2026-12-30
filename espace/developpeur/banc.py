# Builds the page that measures what costs time on a phone, from the present game: docs/developpeur/banc.md. The game itself does not change.
# Side effects: disk (espace/developpeur/banc/export, out of the shared base), processes. From the root: python -m espace.developpeur.banc
import json
import shutil
import tempfile
from pathlib import Path

from outils import jeu as tool
from outils.rejeu import build_recording, load_lines

BENCH = Path("espace/developpeur/banc")
EXPORT = BENCH / "export"
SESSION = "4250011b51c28c83"  # his play of version 12 on the 360 x 614 phone, without a fall
FROM_S, COUNTED_S, MARGIN_S = 13.0, 6.5, 2.0  # its first bends, where his phone showed 46 pictures per second; COUNTED_S is that of banc.gd


def cut_play() -> dict[str, object]:
    traces = [line for line in load_lines("traces.jsonl") if line["session"] == SESSION]
    poses = [pose for pose in build_recording(traces, start_s=0)["poses"] if FROM_S - MARGIN_S <= pose[0] <= FROM_S + COUNTED_S + MARGIN_S]
    if not poses:
        raise SystemExit(f"la partie {SESSION} n'est plus dans /avis/traces.jsonl")
    return {"from_s": FROM_S, "poses": poses}


def replace_once(path: Path, old: str, new: str) -> None:
    text = path.read_text()
    if text.count(old) != 1:
        raise SystemExit(f"{path.name} a changé : « {old} » n'y est plus une seule fois")
    path.write_text(text.replace(old, new))


def main() -> None:
    with tempfile.TemporaryDirectory() as temporary:
        copy = Path(temporary) / "jeu"
        shutil.copytree(tool.GAME_DIR, copy)
        for name in ("banc.gd", "banc.tscn", "compte.gd", "mesure.js"):
            shutil.copy(BENCH / name, copy)
        (copy / "trajet.json").write_text(json.dumps(cut_play()))
        replace_once(copy / "project.godot", 'run/main_scene="res://accueil/accueil.tscn"', 'run/main_scene="res://banc.tscn"')
        replace_once(copy / "export_presets.cfg", 'include_filter="*.json, *.bin"', 'include_filter="*.json, *.bin, *.js"')
        shutil.rmtree(EXPORT, ignore_errors=True)
        EXPORT.mkdir()
        code, output = tool.run_godot("--export-release", "Web", str((EXPORT / "index.html").resolve()), game_dir=copy)
    if code or tool.find_error_lines(output):
        raise SystemExit("l'export a échoué :\n" + output[-3000:])
    print(f"{EXPORT.resolve()} : {sum(path.stat().st_size for path in EXPORT.iterdir()) / 1e6:.0f} Mo")


if __name__ == "__main__":
    main()
