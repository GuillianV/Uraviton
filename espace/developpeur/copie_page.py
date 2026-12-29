# Exports a copy of the game that the page can watch (sondes/page.gd), and serves it. For navigateur_accueil.py and navigateur_partie.py.
# Side effects: a temporary folder, a local server, both gone at the end.
import contextlib
import functools
import http.server
import json
import shutil
import tempfile
import threading
from collections.abc import Iterator
from pathlib import Path

from outils import jeu as tool

PROBE = Path("espace/developpeur/sondes/page.gd")


@contextlib.contextmanager
def serve_copy(*, scale: float, level: dict | None = None) -> Iterator[str]:
    """scale: without a graphics card, a coarser 3D picture. level: takes the place of the first level. Gives the address of the game."""
    with tempfile.TemporaryDirectory() as temporary:
        copy, web = Path(temporary) / "jeu", Path(temporary) / "web"
        web.mkdir()
        shutil.copytree(tool.GAME_DIR, copy)
        shutil.copy(PROBE, copy)
        if level:
            (copy / "niveaux" / "tutoriel.json").write_text(json.dumps(level))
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
