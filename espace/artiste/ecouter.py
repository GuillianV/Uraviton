# Measures the sounds as a phone browser really plays them: loudness and peak of each step of vitrines/sons.tscn.
# Side effects: processes (godot, chromium), a temporary copy of the game. Command line, from the root: python espace/artiste/ecouter.py
import functools
import http.server
import os
import re
import shutil
import tempfile
import threading
from pathlib import Path

from playwright.sync_api import sync_playwright

from outils import jeu

LISTEN = """
window.steps = []; window.context = null;
const connect = AudioNode.prototype.connect;
AudioNode.prototype.connect = function (target, ...rest) {
  if (target instanceof AudioDestinationNode && !this.isEar) {
    window.context = this.context;
    if (!window.ear) {
      window.ear = this.context.createAnalyser(); window.ear.fftSize = 2048; window.ear.isEar = true;
      const data = new Float32Array(2048);
      setInterval(() => { window.ear.getFloatTimeDomainData(data); let sum = 0, peak = 0;
        for (const v of data) { sum += v * v; peak = Math.max(peak, Math.abs(v)); }
        const step = window.steps.at(-1); if (step) { step.loud.push(Math.sqrt(sum / data.length)); step.peak = Math.max(step.peak, peak); } }, 25);
    }
    connect.call(this, window.ear);
  }
  return connect.call(this, target, ...rest);
};
const log = console.log;
console.log = (...parts) => { const said = parts.join(' '); if (said.includes('ETAPE ')) window.steps.push({name: said.split('ETAPE ')[1].trim(), loud: [], peak: 0}); log(...parts); };
"""

with tempfile.TemporaryDirectory() as folder:
    game_dir = Path(folder) / "jeu"
    shutil.copytree("jeu", game_dir)
    shutil.copytree("espace/artiste/vitrines", game_dir / "vitrines")
    project = game_dir / "project.godot"
    project.write_text(re.sub(r'run/main_scene=".*"', 'run/main_scene="res://vitrines/sons.tscn"', project.read_text()))
    os.chdir(folder)
    jeu.run_godot("--import")
    web = Path(folder) / "web"
    web.mkdir()
    jeu.export_web(web)
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(jeu.QuietHandler, directory=str(web)))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=jeu.BROWSER_ARGUMENTS)
        page = browser.new_page(viewport={"width": 390, "height": 665})
        page.on("pageerror", lambda error: print("page :", error))
        page.on("console", lambda line: print("console :", line.text[:300]) if line.type == "error" else None)
        page.add_init_script(LISTEN)
        page.goto(f"http://127.0.0.1:{server.server_port}/index.html")
        page.wait_for_function("window.steps.some(s => s.name === 'fin')", timeout=jeu.READY_TIMEOUT_MS)
        print("audio :", page.evaluate("window.context && window.context.state"))
        for step in page.evaluate("window.steps")[:-1]:
            loud = step["loud"][8:] or [0]  # without the change from the last step
            print(f"{step['name']:24} force moyenne {sum(loud) / len(loud):.3f}, la plus faible {min(loud):.3f}, crête {step['peak']:.2f}")
        browser.close()
    server.shutdown()
