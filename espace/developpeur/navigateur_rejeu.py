# Plays the island, « Jouer », the mast and « Recommencer » in a phone browser with real touches, then plays the recording again as outils/rejeu.py does: the same moments must come back.
# On a copy whose first level is short and straight. The recording is what the page receives (« trace »), so a button that the journal misses is a moment that never comes.
# Side effects: disk (DOSSIER, temporary), processes. From the root: python -m espace.developpeur.navigateur_rejeu DOSSIER
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from playwright.sync_api import sync_playwright

from espace.developpeur.copie_page import serve_copy
from espace.developpeur.navigateur_partie import LEVEL
from outils import jeu as tool
from outils.rejeu import build_recording

WIDTH, HEIGHT = 390, 844
WAIT_MS = 60_000
MOMENTS = ("debut", "reussite", "chute", "abandon")
PICTURE_COUNT = 12


def record(url: str) -> list[dict]:
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=tool.BROWSER_ARGUMENTS)
        context = browser.new_context(viewport={"width": WIDTH, "height": HEIGHT}, has_touch=True, is_mobile=True)
        context.add_init_script("window.recus = []; addEventListener('message', e => e.data.uraviton && recus.push(e.data.uraviton))")
        page = context.new_page()
        page.goto(url)
        page.wait_for_function("window.accueil && accueil.is_home && accueil.is_ready", timeout=tool.READY_TIMEOUT_MS)
        cdp = context.new_cdp_session(page)

        def touch(kind: str, *place: float) -> None:
            cdp.send("Input.dispatchTouchEvent", {"type": f"touch{kind}", "touchPoints": [{"x": place[0], "y": place[1]}] if place else []})

        def tap(name: str) -> None:
            x, y = page.evaluate(f"accueil.zones.{name}")
            touch("Start", x * WIDTH, y * HEIGHT)
            page.wait_for_timeout(60)
            touch("End")

        def wait_count(kind: str, number: int) -> None:
            page.wait_for_function(f"recus.filter(e => e.kind === '{kind}').length >= {number}", timeout=WAIT_MS)

        def push() -> None:
            touch("Start", WIDTH / 2, HEIGHT * 0.75)
            for share in (0.6, 0.45):
                touch("Move", WIDTH / 2, HEIGHT * share)
                page.wait_for_timeout(30)
            touch("End")
            page.wait_for_timeout(100)

        tap("jouer")
        page.wait_for_function("accueil.has_sheet && accueil.is_still", timeout=WAIT_MS)
        page.wait_for_timeout(300)
        tap("ilot_jouer")
        wait_count("debut", 1)
        while not page.evaluate("recus.some(e => e.kind === 'reussite')"):
            push()
        page.wait_for_function("accueil.has_sheet", timeout=WAIT_MS)
        page.wait_for_timeout(1500)  # the sheet hears nothing at first
        tap("fin_recommencer")
        wait_count("debut", 2)
        push()
        seen = page.evaluate("recus.filter(e => e.kind === 'trace').length")
        wait_count("trace", seen + 2)  # the last gestures have left
        received = page.evaluate("recus")
        browser.close()
    return received


def replay(recording: dict, folder: Path, *, end_s: float) -> list[tuple[str, float]]:
    """Plays it on a fresh phone memory: what an earlier trial kept here would change the island."""
    with tempfile.TemporaryDirectory() as temporary:
        copy, frames = Path(temporary) / "jeu", Path(temporary) / "images"
        frames.mkdir()
        shutil.copytree(tool.GAME_DIR, copy)
        (copy / "niveaux" / "tutoriel.json").write_text(json.dumps(LEVEL))
        path = folder / "partie.json"
        path.write_text(json.dumps(recording))
        os.environ["XDG_DATA_HOME"] = f"{temporary}/memoire"
        _, output = tool.run_godot("--rendering-method", "gl_compatibility", "--resolution", f"{WIDTH}x{HEIGHT}", "--fixed-fps", str(tool.PHOTO_FPS), "--write-movie", f"{frames}/i.png",
                                   "--quit-after", str(round(end_s * tool.PHOTO_FPS)), "--", f"--rejeu={path}", game_dir=copy, has_screen=True)
        step = end_s / PICTURE_COUNT
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", str(tool.PHOTO_FPS), "-i", f"{frames}/i%08d.png", "-vf", f"fps=1/{step:.3f},scale=195:-1,tile={PICTURE_COUNT // 2}x2:padding=6:color=white",
                        "-frames:v", "1", str(folder / "rejeu.png")], check=True)
    print("\n".join(tool.find_error_lines(output)))
    lines = [json.loads(found) for found in re.findall(r"^JOURNAL (.*)$", output, re.M)]
    return [(line["kind"], line["t"]) for line in lines if line["kind"] in MOMENTS]


def main() -> None:
    folder = Path(sys.argv[1]).resolve()
    folder.mkdir(parents=True, exist_ok=True)
    with serve_copy(scale=0.4, level=LEVEL) as url:
        received = record(url)
    recording = build_recording([line for line in received if line["kind"] == "trace"], start_s=0.0)
    played = [(line["kind"], line["t"]) for line in received if line["kind"] in MOMENTS]
    print("appuis enregistrés :", [(row[0], row[3], row[4]) for row in recording["gestes"] if row[1] == 1])
    replayed = replay(recording, folder, end_s=max(line["t"] for line in received) + 1.0)
    print(f"joué   : {played}\nrejoué : {replayed}")
    if [kind for kind, _ in played] != [kind for kind, _ in replayed]:
        raise SystemExit("la partie rejouée n'est pas la même")


if __name__ == "__main__":
    main()
