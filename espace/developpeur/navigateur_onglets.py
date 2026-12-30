# The game open in two tabs of one browser: a time made in each, both must still be there in a third one.
# Side effects: disk (temporary), processes. From the root: python -m outils.pc python -m espace.developpeur.navigateur_onglets
from playwright.sync_api import Page, sync_playwright

from espace.developpeur.copie_page import serve_copy
from outils import jeu as tool

READY = "window.accueil?.is_ready && !accueil.is_loading"
KEEP_MS = 2000  # for the browser to keep what the game wrote


def main() -> None:
    with serve_copy(scale=0.3) as url, sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=tool.BROWSER_ARGUMENTS)
        context = browser.new_context(viewport={"width": 360, "height": 614}, has_touch=True, is_mobile=True)
        errors: list[str] = []

        def open_tab() -> Page:
            page = context.new_page()
            page.on("pageerror", lambda error: errors.append(str(error)))
            page.goto(url)
            page.wait_for_function(READY, timeout=tool.READY_TIMEOUT_MS)
            return page

        def finish(page: Page, time_s: float) -> None:
            page.evaluate("document.dispatchEvent(new Event('visibilitychange'))")  # without a screen, no tab is ever hidden
            page.wait_for_timeout(KEEP_MS)
            page.evaluate(f"window.temps_fini = {time_s}")
            page.wait_for_timeout(KEEP_MS)

        first, second = open_tab(), open_tab()
        finish(first, 50.5)
        finish(second, 45.5)
        times = open_tab().evaluate("accueil.times")
        browser.close()
    is_kept = times == [45.5, 50.5]
    print("oui" if is_kept else "NON", ": les temps des deux onglets sont gardés", times, errors)
    if not is_kept or errors:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
