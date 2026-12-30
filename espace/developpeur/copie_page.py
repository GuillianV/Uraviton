# Exports a copy of the game that the page can watch (sondes/page.gd), and serves it. For navigateur_accueil.py, navigateur_partie.py and chrono_echanges.py.
# LISSAGE=MSAA_4X (or NONE) before the command: the copy smooths its edges that way, see jeu/regles/ecran.gd.
# Side effects: a temporary folder, a local server, both gone at the end.
import contextlib
import functools
import http.server
import json
import os
import shutil
import tempfile
import threading
from collections.abc import Iterator
from pathlib import Path

from outils import jeu as tool

PROBE = Path("espace/developpeur/sondes/page.gd")
CHOICE = "const SMOOTHING := Smoothing."


@contextlib.contextmanager
def serve_copy(*, scale: float, level: dict | None = None, game_dir: Path = tool.GAME_DIR) -> Iterator[str]:
    """scale: without a graphics card, a coarser 3D picture. level: takes the place of the first level. game_dir: another version of the game. Gives the address of the game."""
    with tempfile.TemporaryDirectory() as temporary:
        copy, web = Path(temporary) / "jeu", Path(temporary) / "web"
        web.mkdir()
        shutil.copytree(game_dir, copy)
        shutil.copy(PROBE, copy)
        if level:
            (copy / "niveaux" / "tutoriel.json").write_text(json.dumps(level))
        if smoothing := os.environ.get("LISSAGE"):
            screen = copy / "regles" / "ecran.gd"
            before, after = screen.read_text().split(CHOICE)
            screen.write_text(before + CHOICE + smoothing + "\n" + after.split("\n", 1)[1])
        settings = copy / "project.godot"
        text = settings.read_text()
        assert "[rendering]\n" in text and "[autoload]\n" in text
        settings.write_text(text.replace("[rendering]\n", f"[rendering]\nscaling_3d/scale={scale}\n").replace("[autoload]\n", '[autoload]\nPageWatch="*res://page.gd"\n'))
        code, output = tool.run_godot("--export-release", "Web", str(web / "index.html"), game_dir=copy)
        if code or tool.find_error_lines(output):
            raise SystemExit("l'export a échoué :\n" + output[-3000:])
        server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(tool.QuietHandler, directory=web))
        threading.Thread(target=server.serve_forever, daemon=True).start()
        yield f"http://127.0.0.1:{server.server_port}/index.html"
        server.shutdown()
