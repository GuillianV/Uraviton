# Opens cadence.html once here, to see that it answers. The numbers of this machine mean nothing for a phone. 15 s
from pathlib import Path

from playwright.sync_api import sync_playwright

from outils import jeu

with sync_playwright() as playwright:
    browser = playwright.chromium.launch(executable_path="/usr/bin/chromium", args=jeu.BROWSER_ARGUMENTS)
    page = browser.new_page()
    page.on("pageerror", lambda error: print("page :", error))
    page.goto(Path(__file__).with_name("cadence.html").resolve().as_uri())
    page.wait_for_timeout(7000)
    print(page.inner_text("#text"))
    browser.close()
