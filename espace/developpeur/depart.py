# What the first seconds of the level cost, in a phone browser: the longest picture of the 5 s after the loading screen, the time behind that screen, and what the graphics card meets
# for the first time once the player plays: programs (shaders) never drawn before, textures never drawn before, programs built. These counts do not depend on the machine; the times do.
# Three pages at once, on one export: « image » (the 3D is drawn), « processeur » (only the interface is: what is left is the work of the processor), « visite » (the ball is put at places
# all along the way, hits, and reaches the mast: what is met for the first time there is counted). retard: how long the graphics card is behind the game, read with a fence at each picture.
# Side effects: disk (DOSSIER, temporary), processes. From the root: python -m espace.developpeur.depart DOSSIER [niveau=res://niveaux/x.json] [echelle=0.1] [parties=image,processeur,visite] JEU...
import json
import statistics
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from playwright.sync_api import Page, sync_playwright

from espace.developpeur.copie_page import serve_copy
from outils import jeu as tool

SIZE = (360, 614)  # his phone
WAIT_MS = 60_000
FIRST_MS = 5000
PLACES = 14
PARTS = ("image", "processeur", "visite")
HOOK = """(() => {
  const gl = WebGL2RenderingContext.prototype, seen = window.gpu = {firsts: [], links: [], sends: [], late: []};
  let context = null; const waits = [], on = {}; let mask = true;
  const drawn = new WeakSet(), units = new Map(); let program = null, unit = 0;
  const wrap = (name, before) => { const old = gl[name]; gl[name] = function (...a) { before.apply(this, a); return old.apply(this, a) } };
  const names = new WeakMap(), sources = new WeakMap();
  wrap('shaderSource', (shader, text) => sources.set(shader, text));
  wrap('attachShader', (p, shader) => names.set(p, (names.get(p) || '') + sources.get(shader)));
  wrap('linkProgram', p => seen.links.push(performance.now()));
  wrap('useProgram', p => { program = p });
  wrap('activeTexture', u => { unit = u });
  wrap('bindTexture', (target, t) => units.set(unit + ':' + target, t));
  wrap('enable', c => { on[c] = 1 }); wrap('disable', c => { on[c] = 0 }); wrap('depthMask', m => { mask = m });
  const states = new WeakMap();
  const look = kind => function () {
    const now = performance.now(); context = this;
    if (program) { const state = [on[3042] || 0, on[2884] || 0, on[2929] || 0, mask].join(); let known = states.get(program); if (!known) states.set(program, known = new Set()); if (!known.has(state)) { if (known.size) seen.firsts.push([now, 'état', state]); known.add(state) } }
    if (program && !drawn.has(program)) { drawn.add(program); seen.firsts.push([now, 'programme', (names.get(program) || '').match(/m_\\w+/g)?.filter((x, i, all) => all.indexOf(x) === i).slice(0, 6).join(' ') || '']) }
    for (const t of units.values()) if (t && !drawn.has(t)) { drawn.add(t); seen.firsts.push([now, 'texture', '']) }
  };
  for (const name of ['drawArrays', 'drawElements', 'drawArraysInstanced', 'drawElementsInstanced']) wrap(name, look(name));
  const size = a => a.find(x => x && x.byteLength)?.byteLength || (typeof a[1] === 'number' ? a[1] : 0);
  wrap('bufferData', (...a) => seen.sends.push([performance.now(), size(a)]));
  window.pas = []; (function see() {
    const now = performance.now(); pas.push(now);
    if (context) {
      while (waits.length && context.getSyncParameter(waits[0][1], context.SYNC_STATUS) === context.SIGNALED) { const [at, sync] = waits.shift(); context.deleteSync(sync); seen.late.push([at, now - at]) }
      if (waits.length < 60) { waits.push([now, context.fenceSync(context.SYNC_GPU_COMMANDS_COMPLETE, 0)]) }
    }
    requestAnimationFrame(see);
  })();
})()"""


def play_once(page: Page, url: str, folder: Path, name: str, part: str) -> dict:
    cdp = page.context.new_cdp_session(page)
    width, height = SIZE

    def wait(what: str) -> None:
        page.wait_for_function(what, timeout=WAIT_MS)

    def touch(kind: str, *place: float) -> None:
        cdp.send("Input.dispatchTouchEvent", {"type": f"touch{kind}", "touchPoints": [{"x": place[0], "y": place[1]}] if place else []})

    def tap(zone: str) -> None:
        x, y = page.evaluate(f"accueil.zones.{zone}")
        touch("Start", x * width, y * height)
        page.wait_for_timeout(60)
        touch("End")

    page.goto(url)
    wait("window.accueil && accueil.is_home && accueil.is_ready")
    tap("jouer")
    wait("accueil.has_sheet && accueil.is_still")
    page.wait_for_timeout(500)
    tapped_ms = page.evaluate("performance.now()")
    tap("ilot_jouer")
    wait("images.some(image => image[3])")  # the screen may leave between two looks
    wait("!accueil.is_home && !accueil.is_loading")
    opened_ms = page.evaluate("images.findLast(image => image[3])[0]")  # the last picture where the screen takes the fingers
    if part == "visite":
        for i in range(PLACES):
            page.evaluate(f"visite = {i / PLACES}; choc = {'true' if i == 2 else 'false'}")
            count = page.evaluate("images.length")
            wait(f"images.length > {count + 2}")
        page.evaluate("window.au_mat = true")
        wait("accueil.has_sheet")
        page.wait_for_timeout(1500)
    while part != "visite" and page.evaluate("performance.now()") < opened_ms + FIRST_MS:
        touch("Start", width / 2, height * 0.8)
        for step in range(1, 4):
            touch("Move", width / 2, height * (0.8 - 0.1 * step))
            page.wait_for_timeout(30)
        touch("End")
        page.wait_for_timeout(200)
    found = page.evaluate("({gpu, images})")
    if part != "processeur":
        page.screenshot(path=folder / f"{name}_{part}.png")
    firsts, times = found["gpu"]["firsts"], [image[0] for image in found["images"]]
    end_ms = 1e12 if part == "visite" else opened_ms + FIRST_MS
    result = {}
    if part != "visite":
        gaps = [b - a for a, b in zip(times, times[1:]) if opened_ms <= a < end_ms]
        result = {"chargement": opened_ms - tapped_ms, "pire image des 5 s": max(gaps), "2e pire": sorted(gaps)[-2], "image médiane": statistics.median(gaps), "nombre d'images": len(gaps)}
        late = [wait_ms for at, wait_ms in found["gpu"]["late"] if opened_ms - 100 <= at < opened_ms + 1000]
        result["retard de la carte quand l'écran part"] = max(late, default=0)
    if part != "processeur":
        for moment, from_ms, to_ms in [("derrière l'écran", tapped_ms, opened_ms), ("écran parti", opened_ms, end_ms)]:
            for kind in ["programme", "état", "texture"]:
                result[f"{kind}s neufs, {moment}"] = sum(from_ms <= row[0] < to_ms and row[1] == kind for row in firsts)
            result[f"programmes construits, {moment}"] = sum(from_ms <= at < to_ms for at in found["gpu"]["links"])
        for row in firsts:
            if row[0] >= opened_ms:
                print(f"    {name}, {part} : neuf {(row[0] - opened_ms) / 1000:.2f} s après l'écran : {row[1]} {row[2]}")
    (folder / f"{name}_{part}.json").write_text(json.dumps({"ouvert": opened_ms, "touche": tapped_ms, "images": found["images"], **found["gpu"]}))
    return result


def open_part(url: str, folder: Path, name: str, part: str) -> dict:
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=tool.BROWSER_ARGUMENTS)
        page = browser.new_context(viewport={"width": SIZE[0], "height": SIZE[1]}, has_touch=True, is_mobile=True).new_page()
        page.add_init_script(HOOK)
        page.add_init_script(f"window.sans_3d = {'true' if part == 'processeur' else 'false'}")
        page.on("console", lambda line: print("    console :", line.text[:200]) if line.type == "error" else None)
        try:
            return play_once(page, url, folder, name, part)
        finally:
            browser.close()


def main() -> None:
    folder = Path(sys.argv[1]).resolve()
    folder.mkdir(parents=True, exist_ok=True)
    options = dict(argument.split("=") for argument in sys.argv[2:] if "=" in argument)
    level = json.loads(Path(options["niveau"].replace("res://", "jeu/")).read_text()) if "niveau" in options else None
    for game in [argument for argument in sys.argv[2:] if "=" not in argument]:
        began_s = time.monotonic()
        name = Path(game).resolve().parent.name
        with serve_copy(scale=float(options.get("echelle", 0.1)), level=level, game_dir=Path(game)) as url, ThreadPoolExecutor() as pool:
            print(f"{game} : export {time.monotonic() - began_s:.0f} s", flush=True)
            parts = {part: pool.submit(open_part, url, folder, name, part) for part in options.get("parties", ",".join(PARTS)).split(",")}
            for part, waited in parts.items():
                print(f"{game}, {part} : " + " ; ".join(f"{what} {value:.0f}" for what, value in waited.result().items()), flush=True)
        print(f"{game} : {time.monotonic() - began_s:.0f} s en tout", flush=True)


if __name__ == "__main__":
    main()
