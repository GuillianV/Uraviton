# The longest picture when the ball touches the mast, in a browser, with 0, 3 and 6 new feats, a new page and an empty memory each time; what the graphics card builds then; and one picture of the cards.
# Times are those of a processor that draws, not of a phone; the programs built and the calls do not depend on the machine.
# Side effects: disk (DOSSIER, temporary), processes. From the root: python -m espace.developpeur.arrivee DOSSIER [trace=1] [parties=NOM,NOM] JEU...     (80 s for each JEU, a folder « jeu »; parties: one thing alone, named in sondes/arrivee_page.gd; trace=1: what the browser did, to read in Perfetto)
import json
import shutil
import statistics
import sys
import tempfile
from pathlib import Path

from playwright.sync_api import sync_playwright

from espace.developpeur import copie_page
from outils import jeu as tool

SIZE = (932, 476)
HOOK = """(() => {
  const gl = WebGL2RenderingContext.prototype; window.gl_calls = [];
  for (const name of ['compileShader', 'linkProgram', 'getProgramParameter', 'getShaderParameter', 'getUniformLocation', 'getUniformBlockIndex', 'texImage2D', 'texStorage2D', 'renderbufferStorageMultisample', 'drawElements', 'drawElementsInstanced', 'drawArrays', 'readPixels', 'getBufferSubData', 'bufferData', 'checkFramebufferStatus']) {
    const old = gl[name]; gl[name] = function (...a) { const t = performance.now(); const back = old.apply(this, a); gl_calls.push([t, name, performance.now() - t, name == 'texImage2D' ? a.slice(1, 5).join(' ') : '']); return back } }
  window.pas = []; (function see() { pas.push(performance.now()); requestAnimationFrame(see) })();
})()"""

TRACE = ["gpu", "gpu.angle", "viz", "blink.user_timing", "toplevel", "devtools.timeline", "v8", "disabled-by-default-gpu.service"] if "trace=1" in sys.argv else []


def play(url: str, count: int, folder: Path, name: str, part: str = "") -> None:
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=tool.BROWSER_ARGUMENTS)
        page = browser.new_context(viewport={"width": SIZE[0], "height": SIZE[1]}, has_touch=True, is_mobile=True).new_page()
        page.add_init_script(HOOK)
        page.on("console", lambda line: print("    console :", line.text[:300]) if line.type == "error" else None)

        def wait(what: str) -> None:
            page.wait_for_function(what, timeout=60_000)

        def tap(zone: str) -> None:
            x, y = page.evaluate(f"accueil.zones.{zone}")
            page.touchscreen.tap(x * SIZE[0], y * SIZE[1])

        page.goto(url)
        wait("window.accueil && accueil.is_home && accueil.is_ready")
        tap("jouer")
        wait("accueil.has_sheet && accueil.is_still")
        page.wait_for_timeout(500)
        tap("ilot_jouer")
        wait("images.some(image => image[3])")
        wait("!accueil.is_home && !accueil.is_loading")
        if TRACE:
            browser.start_tracing(page=page, path=folder / f"{name}_{part or count}_trace.json", categories=TRACE)
        page.evaluate(f"window.partie = '{part}'; window.faits = {count}")
        wait("window.arrivee")
        page.wait_for_timeout(1000 if TRACE else 3500)
        if TRACE:
            browser.stop_tracing()
        found = page.evaluate("({avant, arrivee, images: images.map(i => i[0]), calls: gl_calls})")
        page.screenshot(path=folder / f"{name}_{part or count}.png")
        browser.close()
    before, (_, work_ms) = found["avant"], found["arrivee"]
    times = found["images"]
    gaps = [(b - a, a - before) for a, b in zip(times, times[1:])]
    calm = [gap for gap, at in gaps if -1500 <= at < -100]
    after = sorted(((gap, at) for gap, at in gaps if gap + at > 0 and at < 3000), reverse=True)
    calls: dict[str, list[float]] = {}
    for at, kind, lasted, _ in found["calls"]:
        if before <= at < before + 3000:
            calls.setdefault(kind, []).append(lasted)
    print(f"{name}, {part or f'{count} hauts faits'} : pire image {after[0][0]:.0f} ms (à {after[0][1]:.0f} ms), puis {after[1][0]:.0f}, {after[2][0]:.0f} ; médiane avant {statistics.median(calm):.0f}, pire avant {max(calm):.0f} ; _end() {work_ms:.1f} ms")
    print("    " + " ; ".join(f"{kind} {len(all_ms)} fois {sum(all_ms):.0f} ms" for kind, all_ms in sorted(calls.items(), key=lambda row: -sum(row[1]))[:7]) + f" ; programmes construits {len(calls.get('linkProgram', []))}", flush=True)
    (folder / f"{name}_{part or count}.json").write_text(json.dumps(found))


def main() -> None:
    folder = Path(sys.argv[1]).resolve()
    folder.mkdir(parents=True, exist_ok=True)
    parts = [argument.removeprefix("parties=").split(",") for argument in sys.argv[2:] if argument.startswith("parties=")]
    for game in [argument for argument in sys.argv[2:] if "=" not in argument]:
        name = Path(game).resolve().parent.name
        with tempfile.TemporaryDirectory() as temporary:
            copy = Path(temporary) / "jeu"
            shutil.copytree(game, copy)
            shutil.copy("espace/developpeur/sondes/arrivee_page.gd", copy)
            settings = copy / "project.godot"
            settings.write_text(settings.read_text().replace("[autoload]\n", '[autoload]\nFinishWatch="*res://arrivee_page.gd"\n'))
            with copie_page.serve_copy(scale=0.1, game_dir=copy) as url:
                for part in parts[0] if parts else []:
                    play(url, 0, folder, name, part)
                for count in (0, 3, 6) if not parts else ():
                    play(url, count, folder, name)


if __name__ == "__main__":
    main()
