# The clock and the buttons with 4x, FXAA and no smoothing, at three sizes taken in turn in one opening, as a phone that is folded: they must stay as sharp, and the picture must fill the screen.
# Without the 3D picture, the three settings must give the same image, to the last pixel.
# Side effects: disk (DOSSIER: whole pictures; docs/developpeur/lissage: enlarged parts), processes. From the root: python -m espace.developpeur.nettete DOSSIER ile|niveau
import sys
import time
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw
from playwright.sync_api import sync_playwright

from espace.developpeur.copie_page import serve_copy
from outils import jeu as tool

SIZES = [(390, 844), (360, 614), (932, 516)]
SETTINGS = ["MSAA_4X", "FXAA", "NONE"]
DENSITY = 1  # without a graphics card, all the pixels of a phone take minutes
ZOOM = 3
SHOWN = Path("docs/developpeur/lissage")
WAIT_MS = 120_000
PICTURE_MS = 120_000


def show(title: str, images: dict, places: dict[str, list[float]]) -> None:
    """One line for each setting: the title at the top of the island or the clock on the left of the level, then the buttons, whole."""
    width, height = images["FXAA", True].size
    begin = 0 if "recommencer" in places else width // 2 - 180
    boxes = [(begin, 0, begin + 360, 80)]
    for name, (x, y) in places.items():
        long = 350 if name == "jouer" else 110
        left, top = max(0, min(width - long, round(x * width) - long // 2)), max(0, min(height - 80, round(y * height) - 40))
        boxes.append((left, top, left + long, top + 80))
    sheet = Image.new("RGB", (sum((box[2] - box[0]) * ZOOM + 8 for box in boxes), 2 * (80 * ZOOM + 30)), "white")
    for line, (setting, name) in enumerate([("MSAA_4X", "4x"), ("FXAA", "FXAA")]):
        left, top = 0, line * (80 * ZOOM + 30)
        ImageDraw.Draw(sheet).text((6, top + 6), f"{name} - {title}, agrandi {ZOOM} fois", fill="black", font_size=16)
        for box in boxes:
            part = images[setting, True].crop(box)
            sheet.paste(part.resize((part.width * ZOOM, part.height * ZOOM), Image.Resampling.NEAREST), (left, top + 28))
            left += part.width * ZOOM + 8
    sheet.save(SHOWN / f"{title}.png")


def main() -> None:
    folder, scene = Path(sys.argv[1]).resolve(), sys.argv[2]
    folder.mkdir(parents=True, exist_ok=True)
    SHOWN.mkdir(exist_ok=True)
    problems = []

    def check(is_true: bool, rule: str) -> None:
        print(f"{'oui' if is_true else 'NON'} : {rule}", flush=True)
        if not is_true:
            problems.append(rule)

    with serve_copy(scale=1.0) as url, sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=tool.BROWSER_ARGUMENTS)
        context = browser.new_context(viewport={"width": 390, "height": 844}, device_scale_factor=DENSITY, has_touch=True, is_mobile=True)
        context.add_init_script("window.lissage = 'NONE'; window.sans_3d = true")
        page = context.new_page()
        page.on("pageerror", lambda error: problems.append(f"page : {error}"))
        page.goto(url)
        cdp = context.new_cdp_session(page)
        print("page ouverte", flush=True)
        page.wait_for_function("window.accueil && accueil.is_home && accueil.is_ready", timeout=tool.READY_TIMEOUT_MS)

        began_s = time.monotonic()

        def wait(what: str) -> None:
            print(f"{time.monotonic() - began_s:.0f} s : {what}", flush=True)
            page.wait_for_function(what, timeout=WAIT_MS)

        def set_page(name: str, value: object) -> None:
            page.evaluate("([name, value]) => { window[name] = value }", [name, value])

        def wait_pictures(number: int) -> None:
            wait(f"images.length >= {page.evaluate('images.length') + number}")

        def touch(kind: str, *place: float) -> None:
            cdp.send("Input.dispatchTouchEvent", {"type": f"touch{kind}", "touchPoints": [{"x": place[0], "y": place[1]}] if place else []})

        def tap(name: str) -> None:
            x, y = page.evaluate(f"accueil.zones.{name}")
            touch("Start", x * page.viewport_size["width"], y * page.viewport_size["height"])
            page.wait_for_timeout(100)
            touch("End")

        def take(place: str, size: tuple[int, int], buttons: list[str]) -> None:
            page.set_viewport_size({"width": size[0], "height": size[1]})
            page.wait_for_timeout(700)
            title = f"{place}_{size[0]}x{size[1]}"
            images = {}
            for is_3d in (True, False):
                set_page("sans_3d", not is_3d)
                for setting in SETTINGS:
                    set_page("lissage", setting)
                    wait_pictures(3)
                    path = folder / f"{title}_{setting}{'' if is_3d else '_sans_3d'}.png"
                    page.screenshot(path=path, timeout=PICTURE_MS)
                    images[setting, is_3d] = Image.open(path).convert("RGB")
            for setting in ("FXAA", "NONE"):
                box = ImageChops.difference(images["MSAA_4X", False], images[setting, False]).getbbox()
                check(box is None, f"{title}, sans la 3D : {setting} pareil que 4x, chrono et boutons compris ({box})")
            whole = images["FXAA", True]
            check(whole.size == (size[0] * DENSITY, size[1] * DENSITY), f"{title} : l'image fait {whole.size}")
            changed = ImageChops.difference(whole, images["NONE", True]).convert("L").point(lambda level: 255 if level else 0).getbbox()
            check(changed is not None and changed[0] < 40 and changed[2] > whole.width - 40 and changed[3] > whole.height - 40, f"{title} : le FXAA agit jusqu'aux bords {changed}")
            show(title, images, {name: page.evaluate(f"accueil.zones.{name}") for name in buttons})

        try:
            set_page("fige", True)
            if scene == "ile":
                for size in SIZES:
                    take("ile", size, ["jouer", "roue"])
            else:
                set_page("fige", False)
                set_page("sans_3d", True)
                page.set_viewport_size({"width": 390, "height": 844})
                page.wait_for_timeout(1000)
                tap("jouer")
                wait("accueil.has_sheet && accueil.is_still")
                page.wait_for_timeout(500)
                tap("ilot_jouer")
                wait("!accueil.is_home && !accueil.is_loading")
                touch("Start", 195, 600)
                for y in (590, 580):
                    touch("Move", 195, y)
                    page.wait_for_timeout(50)
                touch("End")
                wait("accueil.time_s > 1")
                set_page("fige", True)
                for size in SIZES:
                    take("niveau", size, ["recommencer", "son"])
        except Exception as error:  # the pictures tell the rest
            page.screenshot(path=folder / "echec.png", timeout=PICTURE_MS)
            problems.append(f"{type(error).__name__} : {error} ; {page.evaluate('JSON.stringify(window.accueil)')}")
        finally:
            browser.close()
    if problems:
        raise SystemExit("\n".join(problems))


if __name__ == "__main__":
    main()
