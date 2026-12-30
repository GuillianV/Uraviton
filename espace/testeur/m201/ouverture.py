# M201: from opening the link to the island ready, step by step, for published versions, empty then full cache.
# xvfb-run -a -s "-screen 0 1280x1024x24" python3 espace/testeur/m201/ouverture.py RELEASES_DIR OUT_DIR essais=3 [versions=22,24,26] [mbits=20]
# RELEASES_DIR: a copy of /publie/vNNN. The page and the server are the real ones, as a guest, without accounts settings. Side effects: processes, OUT_DIR.
import http.server
import importlib.util
import json
import os
import statistics
import sys
import tempfile
import threading
import time
from pathlib import Path

from playwright.sync_api import sync_playwright

BASE = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(BASE))
from outils import jeu as tool  # noqa: E402

KEY = "cleEssai"
LATENCY_MS = 40
LIMIT_S = 60
# Kept in the page: when the game speaks, and one line of points of each picture, read right after the game drew it.
WATCH = """
if (window === top) { window.marks = []; window.shots = []; window.files = []; }
const { marks, shots, files } = top;
const epoch = () => performance.timeOrigin + performance.now();
addEventListener('message', e => { const d = e.data || {};
  if (d.uraviton && d.uraviton.kind !== 'trace') marks.push(['journal ' + d.uraviton.kind, epoch()]);
  if (d.compte) marks.push(['compte ' + d.compte.type, epoch()]); });
if (window !== top) {
  new PerformanceObserver(list => { for (const e of list.getEntries()) files.push([e.name, performance.timeOrigin + e.startTime, performance.timeOrigin + e.responseEnd]); }).observe({ type: 'resource', buffered: true });
  let gl = null;
  const get = HTMLCanvasElement.prototype.getContext;
  HTMLCanvasElement.prototype.getContext = function (...a) { const c = get.apply(this, a); if (c && c.readPixels && this.id === 'canvas') gl = c; return c; };
  const raf = window.requestAnimationFrame.bind(window);
  window.requestAnimationFrame = work => raf(t => {
    const from = epoch(); work(t);
    if (!gl || gl.isContextLost()) return;
    const w = gl.drawingBufferWidth, h = gl.drawingBufferHeight, points = [];
    const bound = gl.getParameter(gl.READ_FRAMEBUFFER_BINDING), pack = gl.getParameter(gl.PIXEL_PACK_BUFFER_BINDING);
    gl.bindFramebuffer(gl.READ_FRAMEBUFFER, null); gl.bindBuffer(gl.PIXEL_PACK_BUFFER, null);
    const row = new Uint8Array(w * 4);
    gl.readPixels(0, Math.floor(h * 0.4), w, 1, gl.RGBA, gl.UNSIGNED_BYTE, row);
    for (let i = 0; i < 40; i++) { const at = Math.floor((i + 0.5) * w / 40) * 4; points.push(row[at], row[at + 1], row[at + 2]); }
    gl.bindFramebuffer(gl.READ_FRAMEBUFFER, bound); gl.bindBuffer(gl.PIXEL_PACK_BUFFER, pack);
    shots.push([from, epoch(), points]);
  });
}
"""


def make_site(releases: Path, work: Path) -> int:
    spec = importlib.util.spec_from_file_location("site_du_jeu", BASE / "serveur/site/site.py")
    site = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(site)
    os.environ["CLE_DU_LIEN"] = KEY
    (work / "compte").mkdir()
    (work / "avis").mkdir()
    for path in (BASE / "docs/developpeur/page").iterdir():
        if path.suffix != ".md":
            (work / "compte" / path.name).write_bytes(path.read_bytes())
    site.PUBLIC_DIR, site.RELEASES_DIR, site.REVIEWS_DIR, site.PAGES = work / "compte", releases, work / "avis", {"": BASE / "serveur/site/page.html"}
    site.mimetypes.add_type("application/wasm", ".wasm")
    site.mimetypes.add_type("text/javascript", ".js")
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), site.Handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server.server_port


def gap(a: list[int], b: list[int]) -> float:
    return sum(abs(x - y) for x, y in zip(a, b)) / len(a)


def read_steps(start: float, marks: list, shots: list, files: list) -> dict:
    """Seconds since the opening. The loading picture is the first one drawn by the game; the island is ready when it has fully gone."""
    first = {}
    for name, at in marks:
        first.setdefault(name, (at - start) / 1000)
    picture = next(i for i, shot in enumerate(shots) if max(shot[2]) > 60)
    still = shots[picture][2]
    ready = next((i for i in range(picture + 1, len(shots) - 1) if gap(shots[i][2], still) > 8 and gap(shots[i + 1][2], shots[i][2]) < 2), None)
    ends = {name.rsplit("/", 1)[-1]: (end - start) / 1000 for name, _, end in files}
    return {"téléchargé": max(ends.get("index.pck", 0), ends.get("index.wasm", 0)), "moteur": first.get("journal pret"), "image de chargement": (shots[picture][1] - start) / 1000,
            "île prête": (shots[ready][1] - start) / 1000 if ready else None, "compte pret": first.get("compte pret"), "compte etat": first.get("compte etat"),
            "pire image": max(b - a for a, b, _ in shots) / 1000, "images": len(shots)}


def open_once(playwright, url: str, profile: Path, *, mbits: float, picture: Path) -> dict:
    context = playwright.chromium.launch_persistent_context(str(profile), executable_path="/usr/bin/chromium", headless=False, args=tool.BROWSER_ARGUMENTS,
                                                            viewport={"width": 360, "height": 614}, has_touch=True, is_mobile=True)
    page = context.pages[0]
    page.add_init_script(WATCH)
    cdp = context.new_cdp_session(page)
    cdp.send("Network.enable")
    received = [0]
    cdp.on("Network.loadingFinished", lambda event: received.__setitem__(0, received[0] + event["encodedDataLength"]))
    cdp.send("Network.emulateNetworkConditions", {"offline": False, "latency": LATENCY_MS, "downloadThroughput": mbits * 125_000, "uploadThroughput": mbits * 125_000})
    page.goto(url, wait_until="commit")
    start = page.evaluate("performance.timeOrigin")
    steps, limit = {}, time.monotonic() + LIMIT_S
    while time.monotonic() < limit:
        page.wait_for_timeout(2000)
        if page.evaluate("!marks.some(m => m[0] === 'journal pret')"):
            continue
        shots, marks, files = json.loads(page.evaluate("JSON.stringify([shots, marks, files])"))
        picture.with_suffix(".json").write_text(json.dumps([start, shots, marks, files]))
        if len(shots) > 5 and any(max(s[2]) > 60 for s in shots):
            steps = read_steps(start, sorted(marks, key=lambda m: m[1]), shots, files)
            if steps["île prête"] and time.time() - start / 1000 > steps["île prête"] + 3:
                break
    steps["visible"] = page.evaluate("document.visibilityState")
    steps["carte"] = page.evaluate("(() => { const g = document.createElement('canvas').getContext('webgl2'), i = g.getExtension('WEBGL_debug_renderer_info'); return g.getParameter(i ? i.UNMASKED_RENDERER_WEBGL : g.RENDERER); })()")
    steps["reçu Mo"] = received[0] / 1e6
    page.screenshot(path=str(picture))
    context.close()
    return steps


def main() -> None:
    releases, out = Path(sys.argv[1]), Path(sys.argv[2])
    options = dict(argument.split("=", 1) for argument in sys.argv[3:])
    versions = [int(v) for v in options.get("versions", "22,24,26").split(",")]
    out.mkdir(parents=True, exist_ok=True)
    found: dict = {}
    with tempfile.TemporaryDirectory() as temporary, sync_playwright() as playwright:
        port = make_site(releases, Path(temporary))
        for number in range(int(options.get("essais", 3))):
            for version in versions[number % len(versions):] + versions[:number % len(versions)]:
                (releases / "derniere.json").write_text(json.dumps({"version": version}))
                with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as profile:
                    for cache in ("vide", "plein"):
                        steps = open_once(playwright, f"http://127.0.0.1:{port}/j/{KEY}/", Path(profile), mbits=float(options.get("mbits", 20)), picture=out / f"v{version}_{cache}_{number + 1}.png")
                        steps["charge"] = os.getloadavg()[0]
                        found.setdefault((version, cache), []).append(steps)
                        print(f"v{version} {cache} {number + 1} : " + ", ".join(f"{k} {v:.2f}" if isinstance(v, float) else f"{k} {v}" for k, v in steps.items()), flush=True)
    (out / "mesures.json").write_text(json.dumps([{"version": v, "cache": c, "essais": s} for (v, c), s in found.items()], ensure_ascii=False, indent=1))
    for (version, cache), tries in sorted(found.items(), key=lambda pair: (pair[0][1] != "vide", pair[0][0])):
        for step in ("téléchargé", "moteur", "image de chargement", "île prête", "reçu Mo"):
            values = [t[step] for t in tries if t.get(step) is not None]
            if values:
                print(f"v{version} | cache {cache} | {step} : {statistics.median(values):.2f} ({min(values):.2f} à {max(values):.2f}), {len(values)} essais")


if __name__ == "__main__":
    main()
