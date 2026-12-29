# Plays the real exported game in a phone browser with real touches, at two sizes: hits a wall, opens the panel, slides on it, sends, puts back, starts again.
# Reads what the game says to the page. Side effects: disk (DOSSIER), processes. From the root: python -m espace.developpeur.navigateur_panneau DOSSIER
import functools
import http.server
import json
import sys
import tempfile
import threading
from pathlib import Path

from playwright.sync_api import sync_playwright

from outils.jeu import BROWSER_ARGUMENTS, READY_TIMEOUT_MS, QuietHandler, export_web

SIZES = [(390, 665), (360, 640)]
GAME_WIDTH = 390
BUTTONS_HEIGHT, ROW_HEIGHT = 54, 45


TRACES = "recus.filter(e => e.kind === 'trace' && e.poses.length)"


def get_ball(page) -> list[float]:
    """The first of the two traces waited for may have begun before the last gesture."""
    seen = page.evaluate(f"{TRACES}.length")
    page.wait_for_function(f"{TRACES}.length >= {seen + 2}", timeout=READY_TIMEOUT_MS)
    return page.evaluate(f"{TRACES}.at(-1).poses.slice(-11).slice(1, 4)")


def play(playwright, url: str, folder: Path, width: int, height: int) -> list[str]:
    title, problems = f"{width}x{height}", []
    browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=BROWSER_ARGUMENTS)
    page = browser.new_context(viewport={"width": width, "height": height}, has_touch=True, is_mobile=True).new_page()
    page.on("pageerror", lambda error: problems.append(f"page : {error}"))
    page.on("console", lambda line: print(f"{title} | console, {line.type} : {line.text[:200]} ({line.location.get('url')})"))
    page.on("console", lambda line: problems.append(f"console : {line.text[:200]}") if line.type == "error" else None)
    page.on("response", lambda answer: print(f"{title} | réponse {answer.status} : {answer.url}") if answer.status >= 400 else None)
    page.add_init_script("window.recus = []; addEventListener('message', e => e.data.uraviton && recus.push(e.data.uraviton))")
    page.goto(url)
    page.wait_for_function("window.recus.some(e => e.kind === 'debut')", timeout=READY_TIMEOUT_MS)
    page.wait_for_timeout(1500)
    cdp = page.context.new_cdp_session(page)
    scale = width / GAME_WIDTH
    bottom = height / scale  # in pixels of the game, always 390 wide

    def touch(kind: str, x: float = 0, y: float = 0) -> None:
        cdp.send("Input.dispatchTouchEvent", {"type": f"touch{kind}", "touchPoints": [] if kind == "End" else [{"x": x * scale, "y": y * scale}]})

    def slide(start: tuple[float, float], end: tuple[float, float]) -> None:
        touch("Start", *start)
        for step in range(1, 9):
            touch("Move", *(a + (b - a) * step / 8 for a, b in zip(start, end)))
            page.wait_for_timeout(40)
        touch("End")
        page.wait_for_timeout(600)

    def check(is_true: bool, rule: str) -> None:
        print(f"{title} | {'oui' if is_true else 'NON'} : {rule}")
        if not is_true:
            problems.append(rule)

    def get_sent() -> list[dict]:
        return page.evaluate("recus.filter(e => e.kind === 'reglages').map(e => e.valeurs)")

    before = get_ball(page)
    slide((38, 38), (38, 38))
    page.screenshot(path=folder / f"{title}_ouvert.png")
    first_row = bottom - BUTTONS_HEIGHT - 3 * ROW_HEIGHT + 31
    slide((60, first_row), (120, first_row - 200))  # the finger leaves the panel upwards: it still belongs to it
    slide((300, first_row + 90), (380, first_row + 90))
    page.screenshot(path=folder / f"{title}_change.png")
    check(get_ball(page) == before, "un doigt sur le panneau ne pousse pas la bille")
    slide((270, bottom - 28), (270, bottom - 28))
    slide((70, bottom - 28), (70, bottom - 28))
    page.screenshot(path=folder / f"{title}_remis.png")
    slide((270, bottom - 28), (270, bottom - 28))
    sent = get_sent()
    print(f"{title} | envoyé : {json.dumps(sent)}")
    check(len(sent) == 2, "deux appuis sur « Envoyer », deux envois")
    if len(sent) == 2:
        check(0.03 < sent[0]["push_mps_per_pixel"] < 0.065, "l'accélération envoyée est changée, dans son unité")
        check(sent[0]["wall_bounce"] == 0.95, "le rebond envoyé est au plus haut")
        check(sent[1] == {"push_mps_per_pixel": 0.026, "max_speed_mps": 12, "push_spread_s": 0.15, "turn_strength": 1, "drag_per_s": 0.5, "wall_bounce": 0.7}, "« Remettre » puis « Envoyer » : nos valeurs")
    slide((38, 38), (38, 38))
    for _ in range(3):
        slide((195, 450), (195, 250))
    check(get_ball(page) != before, "un doigt sur le jeu pousse la bille")
    page.screenshot(path=folder / f"{title}_roule.png")
    slide((352, 38), (352, 38))
    after = get_ball(page)
    check(max(abs(a - b) for a, b in zip(after, before)) < 0.01, f"recommencer ramène la bille au départ : {after}")
    check(page.evaluate("recus.filter(e => e.kind === 'abandon' && e.niveau === 0).length") == 1, "un « abandon » avec le niveau")
    browser.close()
    return [f"{title} : {problem}" for problem in problems]


def main() -> None:
    folder = Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as web:
        export_web(Path(web))
        server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(QuietHandler, directory=web))
        threading.Thread(target=server.serve_forever, daemon=True).start()
        with sync_playwright() as playwright:
            problems = [problem for size in SIZES for problem in play(playwright, f"http://127.0.0.1:{server.server_port}/index.html", folder, *size)]
    if problems:
        raise SystemExit("\n".join(problems))


if __name__ == "__main__":
    main()
