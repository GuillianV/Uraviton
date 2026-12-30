# M202: from opening the link to the island ready for good, full cache: a guest and players already signed in who come back. Real page, real server, real game; false Google and false Supabase.
# xvfb-run -a -s "-screen 0 1280x1024x24" python3 -u espace/testeur/m202/connecte.py RELEASES_DIR OUT_DIR essais=3 [cas=...] [photo=1]
# RELEASES_DIR: a copy of /publie/v026, in v026. photo: one picture just after the last news of the page, not for measures. Side effects: processes, OUT_DIR.
# The phones are made ready together, once; each measure then starts from a copy of one, one at a time.
import asyncio
import base64
import importlib.util
import copy
import json
import os
import shutil
import statistics
import sys
import tempfile
import time
import types
from pathlib import Path

from playwright.async_api import async_playwright

BASE = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(BASE))


def read_module(name: str, path: Path, *, without: str = "") -> types.ModuleType:
    module = importlib.util.module_from_spec(importlib.util.spec_from_loader(name, None, origin=str(path)))
    module.__file__ = str(path)
    exec(compile(path.read_text().replace(without, "") if without else path.read_text(), str(path), "exec"), module.__dict__)
    return module


m201 = read_module("m201", BASE / "espace/testeur/m201/ouverture.py")
account = read_module("compte", BASE / "espace/developpeur2/compte/essai.py", without="\nasyncio.run(main())")  # it runs itself when read
VERSION, KEY, DAY = 26, m201.KEY, "2026-12-29"
AFTER_S, LIMIT_S = 4, 30  # AFTER_S: how long the island must stay
SAME, OTHER = 3, 8  # gap between two lines of points
# Phone, seconds that each answer of Supabase takes (a guess), whether another phone has won one more feat since.
CASES = {
    "invite": ("invite", .2, False),
    "connecte": ("premier", .2, False),  # the first account of this phone, which knows all that the phone knows
    "second_compte": ("second", .2, False),  # the second account of this phone: the page gives it its own file (keepPlayer, garde.js)
    "en_retard": ("premier", .2, True),
    "en_retard_lent": ("premier", 1.0, True),
}
ONLINE = "Object.defineProperty(Navigator.prototype, 'onLine', { get: () => true });"
WAYS = """
{ const inGame = window !== top; top.ways ??= [];
  addEventListener('message', e => { if (e.data?.compte) top.ways.push([(inGame ? 'page -> jeu ' : 'jeu -> page ') + e.data.compte.type, performance.timeOrigin + performance.now()]); }, true); }
"""


class Route:
    """What Supabase.answer of essai.py asks of Playwright. Its own routes would switch the cache of the browser off."""

    def __init__(self, cdp, event: dict) -> None:
        asked = event["request"]
        self.cdp, self.id = cdp, event["requestId"]
        self.request = types.SimpleNamespace(url=asked["url"], method=asked["method"], post_data=asked.get("postData"), headers={name.lower(): value for name, value in asked["headers"].items()})

    async def fulfill(self, *, status: int = 200, headers: dict | None = None, content_type: str = "text/plain", body: str = "") -> None:
        heads = [{"name": name, "value": value} for name, value in ((headers or {}) | {"Content-Type": content_type}).items()]
        await self.cdp.send("Fetch.fulfillRequest", {"requestId": self.id, "responseCode": status, "responseHeaders": heads, "body": base64.b64encode(body.encode()).decode()})


async def open_browser(playwright, profile: str, supabase, calls: list, *, mbits: float):
    context = await playwright.chromium.launch_persistent_context(profile, executable_path="/usr/bin/chromium", headless=False, args=m201.tool.BROWSER_ARGUMENTS,
                                                                  viewport={"width": 360, "height": 614}, has_touch=True, is_mobile=True)
    page = context.pages[0]
    await page.add_init_script(ONLINE + m201.WATCH + WAYS)
    cdp = await context.new_cdp_session(page)

    async def answer(event: dict) -> None:
        route = Route(cdp, event)
        if route.request.url.startswith(account.SUPABASE):
            began = time.time()
            await supabase.answer(route)
            if route.request.method != "OPTIONS":
                calls.append([route.request.url.removeprefix(account.SUPABASE)[:60], began, time.time()])
        else:
            await route.fulfill(content_type="text/javascript", body=account.FALSE_GOOGLE)

    cdp.on("Fetch.requestPaused", lambda event: asyncio.ensure_future(answer(event)))
    await cdp.send("Fetch.enable", {"patterns": [{"urlPattern": account.SUPABASE + "/*"}, {"urlPattern": "https://accounts.google.com/*"}]})
    await cdp.send("Network.enable")
    await cdp.send("Network.emulateNetworkConditions", {"offline": False, "latency": m201.LATENCY_MS, "downloadThroughput": mbits * 125_000, "uploadThroughput": mbits * 125_000})
    return context, page, cdp


def find_screens(start: float, shots: list) -> list[tuple[float, float | None]]:
    """When the loading picture comes, and when it has fully gone. The line of points is under its title, so it is the same each time."""
    first = next((i for i, shot in enumerate(shots) if max(shot[2]) > 60), None)
    if first is None:
        return []
    still, screens, came, i = shots[first][2], [], shots[first][1], first
    while i < len(shots) - 1:
        i += 1
        away = m201.gap(shots[i][2], still)
        if came is not None and i < len(shots) - 1 and away > OTHER and m201.gap(shots[i + 1][2], shots[i][2]) < 2:
            screens.append(((came - start) / 1000, (shots[i][1] - start) / 1000))
            came = None
        elif came is None and away < SAME:
            came = shots[i][1]
    return screens + ([((came - start) / 1000, None)] if came is not None else [])


async def open_link(page, port: int, *, photo: Path | None = None) -> dict:
    """Until the island has stayed AFTER_S without the loading screen."""
    await page.goto(f"http://127.0.0.1:{port}/j/{KEY}/", wait_until="commit")
    start = await page.evaluate("performance.timeOrigin")
    if photo:
        await page.wait_for_function("ways.some(way => way[0] === 'page -> jeu progression')", timeout=LIMIT_S * 1000)
        await page.wait_for_timeout(250)
        await page.screenshot(path=str(photo), timeout=10_000)
    limit = time.monotonic() + LIMIT_S
    while True:
        await page.wait_for_timeout(1000)
        if not await page.evaluate("marks.some(mark => mark[0] === 'journal pret')"):
            continue
        shots, marks, files, ways = json.loads(await page.evaluate("JSON.stringify([shots, marks, files, ways])"))
        screens = find_screens(start, shots)
        if screens and screens[-1][1] and time.time() - start / 1000 > screens[-1][1] + AFTER_S:
            break
        if time.monotonic() > limit:
            raise TimeoutError(f"the island never stayed: {screens}")
    steps = m201.read_steps(start, sorted(marks, key=lambda mark: mark[1]), shots, files)
    still = next(shot[2] for shot in shots if max(shot[2]) > 60)
    seconds = lambda at: round((at - start) / 1000, 2)
    return {"début": start, "écrans": screens, "prête pour de bon": screens[-1][1], "moteur": steps["moteur"], "messages": [[name, seconds(at)] for name, at in sorted(ways, key=lambda way: way[1])],
            "images longues": [[seconds(a), round((b - a) / 1000, 2)] for a, b, _ in shots if b - a > 100], "écart avec le chargement": [[seconds(b), round(m201.gap(points, still))] for _, b, points in shots]}


async def sign_in(phone, name: str, pseudo: str) -> None:
    await phone.go()
    await phone.page.wait_for_selector("#faux-google")
    await phone.page.evaluate("name => { window.name = name; }", name)
    await phone.sign_in()
    await phone.choose_name(pseudo)
    await phone.page.wait_for_function("localStorage['uraviton.choix'] === '\"google\"'")


async def make_phone(playwright, port: int, kind: str, profile: Path):
    """A phone that has already played this version: full cache, a finished level, and the account that knows it. Gives its Supabase."""
    supabase = account.Supabase()
    context, page, _ = await open_browser(playwright, str(profile), supabase, [], mbits=1000)
    phone = account.Phone(kind, "debout", context, f"http://127.0.0.1:{port}")
    phone.page, phone.supabase = page, supabase
    page.set_default_timeout(20_000)
    await phone.write_memory()
    if kind == "invite":
        await page.evaluate("localStorage['uraviton.choix'] = '\"invite\"'")
    else:
        await sign_in(phone, "un", "Bilou")
    if kind == "second":
        await page.evaluate("for (const name of ['choix', 'joueur', 'memoire', 'session']) localStorage.removeItem('uraviton.' + name)")
        user = get_user("deux")
        supabase.times[user] = [{"level": 1, "course": 1, "time_cs": 1532, "ball": "rouge", "day": DAY}]
        supabase.feats[user] = [{"feat": "arrivee", "level": 1, "day": DAY}]
        await sign_in(phone, "deux", "Second")
    await open_link(page, port)  # fills the cache, and brings the phone and the account together
    await page.evaluate("""() => { const kept = JSON.parse(localStorage['uraviton.session'] ?? 'null');
        if (kept) localStorage['uraviton.session'] = JSON.stringify({ ...kept, expires_at: Math.floor(Date.now() / 1000) - 60 }); }""")  # they come back more than one hour later
    await context.close()
    if kind != "invite":
        user = get_user("deux" if kind == "second" else "un")
        assert [line["time_cs"] for line in supabase.times[user]] == [1532] and [line["feat"] for line in supabase.feats[user]] == ["arrivee"], (supabase.times, supabase.feats)
    print("téléphone prêt :", kind, flush=True)
    return supabase


def get_user(name: str) -> str:
    return str(account.uuid.uuid5(account.uuid.NAMESPACE_DNS, name))


async def try_once(playwright, port: int, case: str, phones: Path, supabase, out: Path, *, has_photo: bool) -> dict:
    kind, waits_s, is_late = CASES[case]
    supabase, calls = copy.deepcopy(supabase), []
    supabase.waits_s = waits_s
    if is_late:
        supabase.feats[get_user("un")].append({"feat": "minute", "level": 1, "day": DAY})
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as profile:
        shutil.copytree(phones / kind, profile, dirs_exist_ok=True, symlinks=True, ignore=shutil.ignore_patterns("Singleton*"))
        context, page, cdp = await open_browser(playwright, profile, supabase, calls, mbits=20)
        received = [0]
        cdp.on("Network.loadingFinished", lambda event: received.__setitem__(0, received[0] + event["encodedDataLength"]))
        steps = await open_link(page, port, photo=out / f"{case}_nouvelles.png" if has_photo else None)
        steps |= {"reçu Mo": round(received[0] / 1e6, 2), "mémoire": await page.evaluate("localStorage['uraviton.memoire'] ?? null"), "visible": await page.evaluate("document.visibilityState"),
                  "appels": [[name, round(a - steps["début"] / 1000, 2), round(b - steps["début"] / 1000, 2)] for name, a, b in calls], "charge": os.getloadavg()[0]}
        await page.screenshot(path=str(out / f"{case}_fin.png"), timeout=10_000)
        await context.close()
    return steps


async def main() -> None:
    releases, out = Path(sys.argv[1]), Path(sys.argv[2])
    options = dict(argument.split("=", 1) for argument in sys.argv[3:])
    cases = options["cas"].split(",") if "cas" in options else list(CASES)
    out.mkdir(parents=True, exist_ok=True)
    found: dict[str, list[dict]] = {}
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temporary:
        work, phones = Path(temporary) / "site", Path(temporary) / "telephones"
        work.mkdir()
        port = m201.make_site(releases, work)
        (work / "compte/reglages.json").write_text(json.dumps({"supabase": account.SUPABASE, "cle": "sb_publishable_faux", "google": account.GOOGLE_ID}))
        (releases / "derniere.json").write_text(json.dumps({"version": VERSION}))
        async with async_playwright() as playwright:
            kinds = list(dict.fromkeys(CASES[case][0] for case in cases))
            supabases = dict(zip(kinds, await asyncio.gather(*(make_phone(playwright, port, kind, phones / kind) for kind in kinds))))
            for number in range(int(options.get("essais", 3))):
                for case in cases[number % len(cases):] + cases[:number % len(cases)]:
                    steps = await try_once(playwright, port, case, phones, supabases[CASES[case][0]], out, has_photo="photo" in options)
                    found.setdefault(case, []).append(steps)
                    print(case, number + 1, json.dumps({name: value for name, value in steps.items() if name not in ("écart avec le chargement", "appels")}, ensure_ascii=False), flush=True)
                    (out / "mesures.json").write_text(json.dumps(found, ensure_ascii=False))
    for case, tries in found.items():
        values = [one["prête pour de bon"] for one in tries]
        print(f"{case} | île prête pour de bon : {statistics.median(values):.2f} ({min(values):.2f} à {max(values):.2f}) | écrans de chargement : {[len(one['écrans']) for one in tries]}")

asyncio.run(main())
