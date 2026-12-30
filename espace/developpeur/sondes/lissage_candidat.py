"""The cheaper smoothing (espace/developpeur/banc/fxaa.gdshader) against 4x, 2x and nothing, with the tool of the testeur, at the same places and with the same counts.
From the root: python espace/developpeur/sondes/lissage_candidat.py sortie=/tmp/lissage sans=video ecran=habituel
Same words as jeu/essais/lissage.py. « preuve » is always left out."""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path[:0] = [str(ROOT), str(ROOT / "jeu/essais")]
import lissage  # noqa: E402
from espace.developpeur.banc import replace_once  # noqa: E402

BENCH = ROOT / "espace/developpeur/banc"
NEW = {"fxaa": {"titre": "FXAA", "fenetre": {"msaa_3d": 0}, "points": lissage.CENTRE, "fxaa": True}}
open_plain_game = lissage.open_game


def open_game(folder: Path, given: str | None) -> Path:
    game = open_plain_game(folder, given)
    for name in ("fxaa.gd", "fxaa.gdshader"):
        (game / "essais" / name).write_bytes((BENCH / name).read_bytes())
    script = game / "essais/lissage.gd"
    replace_once(script, "var _drawn_s := 0.0\n", 'var _drawn_s := 0.0\nvar _fxaa: CanvasLayer = load("res://essais/fxaa.gd").new()\n')
    replace_once(script, "\tadd_child(_camera)\n", "\tadd_child(_camera)\n\tadd_child(_fxaa)\n")
    replace_once(script, "\t\tfor i in setting.points.size():\n", '\t\tfor sheet in _fxaa.get_children():\n\t\t\tRenderingServer.canvas_item_set_visible(sheet.get_canvas_item(), "fxaa" in setting)  # a layer shown again is drawn one picture too late\n\t\tfor i in setting.points.size():\n')
    lissage.run_godot("--import", game_dir=game)
    return game


if __name__ == "__main__":
    words = sys.argv[1:]
    lissage.SETTINGS |= NEW
    without = next((word for word in words if word.startswith("sans=")), "sans=")
    sys.argv[1:] = [word for word in words if word != without] + [f"{without},preuve"]
    if not any(word.startswith("sortie=") for word in words):
        raise SystemExit("sortie=DOSSIER manque : sinon les planches du testeur seraient écrasées")
    lissage.open_game = open_game
    lissage.main()
