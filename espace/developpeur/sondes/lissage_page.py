"""What each smoothing really does in an exported page: the greys on the edges of the test card, the samples really given, and the calls of WebGL for one drawing.
From the root: python espace/developpeur/sondes/lissage_page.py DOSSIER     (1 min; one picture per way in DOSSIER)"""
import functools
import http.server
import re
import shutil
import sys
import tempfile
import threading
from collections import Counter
from pathlib import Path

import numpy as np
from PIL import Image
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT))
from outils import jeu as tool  # noqa: E402

WATCH = """window.calls = []; window.given = [];
const kind = WebGL2RenderingContext.prototype;
const wrap = (name, tell) => { const old = kind[name]; kind[name] = function (...given) { const back = old.apply(this, given); tell(this, given); return back; }; };
wrap('blitFramebuffer', (gl, a) => calls.push('blit ' + (a[8] & gl.COLOR_BUFFER_BIT ? 'couleur ' : '') + (a[8] & gl.DEPTH_BUFFER_BIT ? 'profondeur ' : '') + a[2] + 'x' + a[3]));
for (const name of ['drawArrays', 'drawElements', 'drawArraysInstanced', 'drawElementsInstanced']) wrap(name, () => calls.push('dessin'));
wrap('renderbufferStorageMultisample', (gl, a) => given.push('demande ' + a[1] + ', donne ' + gl.getRenderbufferParameter(gl.RENDERBUFFER, gl.RENDERBUFFER_SAMPLES) + ', format 0x' + a[2].toString(16) + ' ' + a[3] + 'x' + a[4]));"""


def main() -> None:
    folder = Path(sys.argv[1])
    with tempfile.TemporaryDirectory() as temporary:
        copy, web = Path(temporary) / "jeu", Path(temporary) / "web"
        web.mkdir()
        shutil.copytree(tool.GAME_DIR, copy)
        shutil.copy(ROOT / "espace/developpeur/sondes/lissage_page.gd", copy)
        for name in ("fxaa.gd", "fxaa.gdshader"):
            shutil.copy(ROOT / "espace/developpeur/banc" / name, copy)
        (copy / "lissage_page.tscn").write_text('[gd_scene format=3]\n[ext_resource type="Script" path="res://lissage_page.gd" id="1"]\n[node name="Mire" type="Node3D"]\nscript = ExtResource("1")\n')
        settings = copy / "project.godot"
        text, count = re.subn(r'run/main_scene=".*"', 'run/main_scene="res://lissage_page.tscn"', settings.read_text())
        assert count == 1
        settings.write_text(text)
        code, output = tool.run_godot("--export-release", "Web", str(web / "index.html"), game_dir=copy)
        if code or tool.find_error_lines(output):
            raise SystemExit("l'export a échoué :\n" + output[-3000:])
        server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(tool.QuietHandler, directory=str(web)))
        threading.Thread(target=server.serve_forever, daemon=True).start()
        with sync_playwright() as playwright:
            browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=tool.BROWSER_ARGUMENTS)
            page = browser.new_context(viewport={"width": 360, "height": 666}, device_scale_factor=1).new_page()
            page.on("console", lambda line: print("console :", line.text[:300]) if line.type in ("error", "warning") else None)
            page.add_init_script(WATCH)
            page.goto(f"http://127.0.0.1:{server.server_port}/index.html")
            for way in ("sans", "2x", "4x", "fxaa"):
                while page.evaluate("window.done") != way:
                    page.wait_for_timeout(200)
                page.wait_for_timeout(300)
                path = folder / f"page_{way}.png"
                page.screenshot(path=str(path))
                levels, counts = np.unique(np.asarray(Image.open(path).convert("RGB"))[200:460, :, 0], return_counts=True)
                print(f"{way:5} {len(levels)} niveaux : " + ", ".join(f"{a} ({b})" for a, b in zip(levels[:12], counts[:12])))
                print("      pour 3 dessins :", dict(Counter(page.evaluate("window.told"))))
                print("      surfaces :", sorted(set(page.evaluate("window.given.splice(0)"))))
                page.evaluate("window.done = ''")
            print("permis :", page.evaluate("[...document.createElement('canvas').getContext('webgl2').getInternalformatParameter(36161, 32856, 32937)]"))
            browser.close()
        server.shutdown()


if __name__ == "__main__":
    main()
