"""The whole way of the account, with a false Google and a false Supabase: python -m outils.pc python3 espace/developpeur2/compte/essai.py /tmp/compte [names of cases]
Side effects: writes pictures in the folder. The site is the real one (serveur/site/site.py), on another port and with other folders. VERSION=/tmp/v023 also plays the real game.
real_progress, only when named: the game of this copy of the base, exported here with the watch of espace/developpeur/copie_page.py."""
import asyncio
import base64
import hashlib
import http.server
import importlib.util
import json
import os
import re
import sys
import threading
import time
import urllib.request
import uuid
from pathlib import Path

from playwright.async_api import async_playwright

BASE = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(BASE))
from espace.developpeur.copie_page import serve_copy  # noqa: E402
from outils import jeu as tool  # noqa: E402

OUT = Path(sys.argv[1])
KEY = "cleSecreteDuLien42"
SUPABASE, GOOGLE_ID = "https://faux.supabase.co", "faux.apps.googleusercontent.com"
SIZES = {"debout": (360, 614), "couche": (932, 476)}
FOLDER = "/userfs/godot/app_userdata/Uraviton/"  # where Godot 4.8 puts user:// (os.cpp, os_web.cpp); real_game proves it
OLD_LINE = 'fetch("derniere.json").then(answer => answer.json()).then(latest => {'
NEW_LINE = 'inTime(import("/compte/compte.js")).then(compte => compte.ouvrir()).catch(() => {}).then(() => inTime(fetch("derniere.json").then(answer => answer.json()))).then(latest => {'
MEMORY = {"times": {"1": [{"time_s": 15.32, "day": "2026-12-29", "ball": "rouge"}]}, "feats": ["arrivee"], "ball": "rouge", "touched": [], "feat_infos": {}}

FEATS = {"arrivee": "jaune", "minute": "bleue", "sans_chute": "pasteque", "mat_en_vol": "ballon", "mur": "agate", "grand_vol": "galet"}

FALSE_GAME = """<!doctype html><body style="margin:0;background:#4a9a3c"><script>
window.heard = [];
const say = message => parent.postMessage({ compte: message }, location.origin);
let memory = "", isPlayer = false;
window.tellProgress = () => { if (isPlayer && localStorage.jeu) say({ type: "progression", memoire: memory, ...JSON.parse(localStorage.jeu) }); };
addEventListener("message", event => {
  const message = event.data.compte;
  if (!message) return;
  heard.push(message);
  if (message.type !== "etat") return;
  [memory, isPlayer] = [message.memoire, !!message.joueur];
  tellProgress();
});
window.open_ = ecran => say({ type: "ouvrir", ecran });
say({ type: "pret" });
</script>"""

# What Google sees of the page is kept in window.seen.
FALSE_GOOGLE = """
window.seen = [document.referrer, location.href, JSON.stringify(history.state), JSON.stringify({...localStorage}), JSON.stringify({...sessionStorage}),
  ...performance.getEntries().map(entry => entry.name), ...(window.navigation?.entries() ?? []).map(entry => entry.url)].join("\\n");
let asked, encode = value => btoa(JSON.stringify(value)).replace(/=+$/, "").replace(/\\+/g, "-").replace(/\\//g, "_");
window.asked = [];
window.google = { accounts: { id: {
  initialize: options => { asked = options; window.asked.push(options.nonce); },
  renderButton: (box, options) => {
    const button = document.createElement("div");
    button.style.cssText = "width:217px;height:40px;border-radius:20px;background:#131314;color:#e3e3e3;font:14px/40px Arial;text-align:center";
    button.textContent = "Continuer avec Google";
    button.id = "faux-google";
    const mine = asked;
    button.onclick = () => setTimeout(() => mine.callback({ credential: encode({ alg: "RS256" }) + "." + encode({ aud: mine.client_id, nonce: mine.nonce, sub: window.name || "un" }) + ".faux" }), 50);
    box.append(button);
  } } } };
"""


def make_site() -> int:
    spec = importlib.util.spec_from_file_location("site_du_jeu", BASE / "serveur/site/site.py")
    site = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(site)
    os.environ["CLE_DU_LIEN"] = KEY
    work = OUT / "site"
    (work / "compte").mkdir(parents=True, exist_ok=True)
    (work / "publie/v001").mkdir(parents=True, exist_ok=True)
    (work / "avis").mkdir(exist_ok=True)
    for path in (BASE / "docs/developpeur/page").iterdir():
        if path.suffix != ".md":
            (work / "compte" / path.name).write_bytes(path.read_bytes())
    (work / "compte/reglages.json").write_text(json.dumps({"supabase": SUPABASE, "cle": "sb_publishable_faux", "google": GOOGLE_ID}))
    (work / "publie/v001/index.html").write_text(FALSE_GAME)
    (work / "publie/derniere.json").write_text('{"version": 1}')
    page = (BASE / "serveur/site/page.html").read_text()
    assert page.count(OLD_LINE) == 1 or page.count(NEW_LINE) == 1
    (work / "page.html").write_text(page.replace(OLD_LINE, NEW_LINE))
    site.PUBLIC_DIR, site.RELEASES_DIR, site.REVIEWS_DIR, site.PAGES = work / "compte", work / "publie", work / "avis", {"": work / "page.html"}
    site.mimetypes.add_type("application/wasm", ".wasm")
    site.mimetypes.add_type("text/javascript", ".js")
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), site.Handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server.server_port


def decode(part: str) -> dict[str, object]:
    return json.loads(base64.urlsafe_b64decode(part + "=" * (-len(part) % 4)))


class Supabase:
    """Answers as the real one for what the page asks. status: makes it break down; None: it never answers."""

    def __init__(self) -> None:
        self.players: dict[str, str | None] = {}
        self.taken = {"pris"}
        self.used_nonces: set[str] = set()
        self.calls: list[str] = []
        self.status: int | None = 200
        self.waits_s = 0.0
        self.balls: dict[str, str] = {}
        self.times: dict[str, list[dict]] = {}
        self.feats: dict[str, list[dict]] = {}
        self.tries_left = 1000
        self.friendships: set[frozenset[str]] = set()
        self.code_tries_left = 1000

    def meet(self, pseudo: str, time_cs: int | None = None, ball: str | None = "bleue") -> str:
        """Another player, who came before."""
        user = str(uuid.uuid5(uuid.NAMESPACE_DNS, pseudo))
        self.players[user] = pseudo
        if time_cs:
            self.times[user] = [{"level": 1, "course": 1, "time_cs": time_cs, "ball": ball, "day": "2026-12-29"}]
        return user

    def get_friends(self, user: str) -> list[str]:
        return [other for pair in self.friendships if user in pair for other in pair - {user}]

    @staticmethod
    def get_code(user: str) -> str:
        signs = "23456789BCDFGHJKMNPQRSTVWXZ"
        return "".join(signs[byte % len(signs)] for byte in hashlib.sha256(user.encode()).digest()[:6])

    def add_friend(self, user: str, code: str) -> str:
        """add_friend of docs/developpeur/supabase/1_tables.sql."""
        if self.code_tries_left <= 0:
            return "too_many"
        self.code_tries_left -= 1
        friend = next((other for other, pseudo in self.players.items() if pseudo and self.get_code(other) == code), None)
        if friend is None:
            return "unknown"
        if friend == user:
            return "self"
        if friend in self.get_friends(user):
            return "already"
        if max(len(self.get_friends(one)) for one in (user, friend)) >= 100:
            return "full"
        self.friendships.add(frozenset((user, friend)))
        return "added"

    def rank(self, line: dict, user: str) -> list[dict]:
        """board of docs/developpeur/supabase/1_tables.sql."""
        shown = [user, *self.get_friends(user)] if line["p_friends"] else list(self.players)
        best = [(min(times, key=lambda time_: time_["time_cs"]), who) for who in shown if (times := [time_ for time_ in self.times.get(who, []) if (time_["level"], time_["course"]) == (line["p_level"], line["p_course"])])]
        best.sort(key=lambda pair: pair[0]["time_cs"])
        mine = next((place for place, (_, who) in enumerate(best, 1) if who == user), -1)
        return [{"place": place, "pseudo": self.players[who], "ball": time_["ball"], "time_cs": time_["time_cs"], "day": time_["day"] if who == user else None, "is_me": who == user}
                for place, (time_, who) in enumerate(best, 1) if line["p_friends"] or place <= 50 or place - mine in (-1, 0)]

    async def answer(self, route) -> None:
        request = route.request
        heads = {"Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "*, authorization, apikey, content-type, x-client-info, x-supabase-api-version, accept-profile, content-profile, prefer", "Access-Control-Allow-Methods": "*"}
        if request.method == "OPTIONS":
            return await route.fulfill(status=200, headers=heads)
        path = request.url.removeprefix(SUPABASE)
        self.calls.append(path)
        if self.status is None:
            return
        await asyncio.sleep(self.waits_s)
        status, body = (self.status, {"message": "down"}) if self.status != 200 else self.find(path, request)
        await route.fulfill(status=status, headers=heads, content_type="application/json", body=json.dumps(body))

    def make_session(self, user: str) -> dict[str, object]:
        head, claims = (base64.urlsafe_b64encode(json.dumps(part).encode()).decode().rstrip("=") for part in ({"alg": "HS256", "typ": "JWT"}, {"sub": user, "exp": int(time.time()) + 3600}))
        return {"access_token": f"{head}.{claims}.c2lnbg", "token_type": "bearer", "expires_in": 3600, "expires_at": int(time.time()) + 3600, "refresh_token": user, "user": {"id": user, "aud": "authenticated", "app_metadata": {}, "user_metadata": {}, "created_at": "2026-12-30T00:00:00Z"}}

    def keep(self, action: str, line: dict, user: str) -> str:
        """add_record, add_feat and choose_ball of docs/developpeur/supabase/1_tables.sql."""
        times, feats = self.times.setdefault(user, []), self.feats.setdefault(user, [])
        if action == "choose_ball":
            if line["p_ball"] != "rouge" and not any(FEATS[feat["feat"]] == line["p_ball"] for feat in feats):
                return "refused"
            self.balls[user] = line["p_ball"]
            return "chosen"
        if self.tries_left <= 0:
            return "too_many"
        self.tries_left -= 1
        if action == "add_feat":
            if line["p_feat"] not in FEATS or line["p_day"] and line["p_day"] < "2026-12-29":
                return "refused"
            if not any(feat["feat"] == line["p_feat"] for feat in feats):
                feats.append({"feat": line["p_feat"], "level": line["p_level"], "day": line["p_day"]})
            return "kept"
        if (line["p_level"], line["p_course"]) != (1, 1) or line["p_day"] < "2026-12-29":
            return "refused"
        if line["p_time_cs"] < 700:
            return "too_fast"
        new = {"level": 1, "course": 1, "time_cs": line["p_time_cs"], "ball": line["p_ball"], "day": line["p_day"]}
        if not any((time_["time_cs"], time_["day"]) == (new["time_cs"], new["day"]) for time_ in times):
            times.append(new)
        times.sort(key=lambda time_: time_["time_cs"])
        del times[3:]
        return "kept" if any((time_["time_cs"], time_["day"]) == (new["time_cs"], new["day"]) for time_ in times) else "not_better"

    def find(self, path: str, request) -> tuple[int, object]:
        body = json.loads(request.post_data) if request.post_data else {}
        if path.startswith("/auth/v1/token?grant_type=id_token"):
            proof = decode(body["id_token"].split(".")[1])
            assert body["provider"] == "google" and proof["aud"] == GOOGLE_ID
            assert proof["nonce"] == hashlib.sha256(body["nonce"].encode()).hexdigest(), "the nonces do not agree"
            assert body["nonce"] not in self.used_nonces
            self.used_nonces.add(body["nonce"])
            user = str(uuid.uuid5(uuid.NAMESPACE_DNS, proof["sub"]))
            self.players.setdefault(user, None)
            return 200, self.make_session(user)
        if path.startswith("/auth/v1/token?grant_type=refresh_token"):
            user = body["refresh_token"]
            return 200, self.make_session(user)
        bearer = request.headers.get("authorization", "").removeprefix("Bearer ")
        user = decode(bearer.split(".")[1])["sub"] if bearer.count(".") == 2 else None
        if user not in self.players:
            return (200, []) if path.startswith("/rest/v1/players") else (401, {"message": "no"})
        if path.startswith("/rest/v1/players?select=pseudo%2Cball"):
            assert f"id=neq.{user}" in path
            return 200, [{"pseudo": self.players[other], "ball": self.balls.get(other, "rouge")} for other in self.get_friends(user)]
        if path.startswith("/rest/v1/friend_codes"):
            assert f"player_id=eq.{user}" in path
            return 200, [{"code": self.get_code(user)}] if self.players[user] else []
        if path == "/rest/v1/rpc/add_friend":
            return 200, self.add_friend(user, body["p_code"])
        if path == "/rest/v1/rpc/remove_friend":
            friend = next((other for other in self.get_friends(user) if self.players[other] == body["p_pseudo"]), None)
            self.friendships.discard(frozenset((user, friend)))
            return 200, "removed" if friend else "unknown"
        if path.startswith("/rest/v1/players"):
            assert f"id=eq.{user}" in path
            return 200, [{"pseudo": self.players[user]} if "select=pseudo" in path else {"ball": self.balls.get(user, "rouge")}] if self.players[user] else []
        if path == "/rest/v1/records?select=level%2Ccourse%2Ctime_cs%2Cball%2Cday":
            return 200, self.times.get(user, [])
        if path == "/rest/v1/player_feats?select=feat%2Clevel%2Cday":
            return 200, self.feats.get(user, [])
        if (action := path.removeprefix("/rest/v1/rpc/")) in ("add_record", "add_feat", "choose_ball"):
            return 200, self.keep(action, body, user)
        if path == "/rest/v1/rpc/set_pseudo":
            pseudo = body["p_pseudo"]
            if not re.fullmatch(r"\w{3,12}", pseudo):
                return 200, "invalid"
            if pseudo.lower() in self.taken:
                return 200, "taken"
            self.players[user] = pseudo
            return 200, "ok"
        if path == "/rest/v1/rpc/board":
            return 200, self.rank(body, user)
        if path == "/rest/v1/friendships?select=player_a&limit=1":
            return 200, [{"player_a": min(user, other)} for other in self.get_friends(user)[:1]]
        if path == "/rest/v1/rpc/delete_account":
            del self.players[user]
            return 200, None
        return 404, {"message": path}


class Phone:
    """One player, in their own browser."""

    def __init__(self, name: str, size: str, context, origin: str) -> None:
        self.name, self.size, self.context, self.origin = name, size, context, origin
        self.supabase, self.google, self.sent, self.errors = Supabase(), "yes", [], []

    async def open(self) -> None:
        # The computer of the tests may have no Internet: a page would then believe it is offline.
        await self.context.add_init_script("Object.defineProperty(Navigator.prototype, 'onLine', { get: () => sessionStorage.getItem('coupe') === null })")
        await self.context.route(SUPABASE + "/**", self.supabase.answer)
        await self.context.route("https://accounts.google.com/**", self.answer_google)
        self.context.on("request", lambda request: self.sent.append((request.url, json.dumps(request.headers), request.post_data or "")))
        self.page = await self.context.new_page()
        self.page.set_default_timeout(12000)
        self.page.on("pageerror", lambda error: self.errors.append(str(error)))

    async def answer_google(self, route) -> None:
        if self.google == "yes":
            await route.fulfill(content_type="text/javascript", body=FALSE_GOOGLE)
        elif self.google == "blocked":
            await route.abort()

    async def join(self) -> "Phone":
        """Another phone, empty, with the same Supabase."""
        width, height = SIZES[self.size]
        context = await self.context.browser.new_context(viewport={"width": width, "height": height}, device_scale_factor=2, has_touch=True, locale="fr-FR")
        phone = Phone(self.name + "_autre", self.size, context, self.origin)
        phone.supabase, phone.sent, phone.errors = self.supabase, self.sent, self.errors
        await phone.open()
        return phone

    async def cut(self, is_cut: bool) -> None:
        """Only what is outside: the site of the test stays, as the page is already open."""
        await self.context.unroute(SUPABASE + "/**")
        await self.context.route(SUPABASE + "/**", (lambda route: route.abort()) if is_cut else self.supabase.answer)
        await self.page.evaluate("isCut => { isCut ? sessionStorage.setItem('coupe', '1') : sessionStorage.removeItem('coupe'); dispatchEvent(new Event(isCut ? 'offline' : 'online')); }", is_cut)

    async def keep(self, **progress) -> None:
        """What the false game has in its file."""
        await self.page.evaluate("text => { localStorage.jeu = text; }", json.dumps(progress))

    async def go(self, path: str = "/") -> None:
        await self.page.goto(self.origin + path)

    async def write_memory(self, name: str = "memoire.json", **changes) -> None:
        """As Godot does it, from an address without the page."""
        await self.go("/derniere.json")
        await self.page.evaluate("""([folder, name, text]) => new Promise(resolve => {
            const opening = indexedDB.open("/userfs", 21);
            opening.onupgradeneeded = () => opening.result.createObjectStore("FILE_DATA").createIndex("timestamp", "timestamp");
            opening.onsuccess = () => {
                const work = opening.result.transaction("FILE_DATA", "readwrite");
                const files = work.objectStore("FILE_DATA"), parts = folder.split("/").slice(1, -1);
                for (let count = 2; count <= parts.length; count++) files.put({ timestamp: new Date(), mode: 16895 }, "/" + parts.slice(0, count).join("/"));
                files.put({ timestamp: new Date(), mode: 33206, contents: new TextEncoder().encode(text) }, folder + name);
                work.oncomplete = () => { opening.result.close(); resolve(); };
            };
        })""", [FOLDER, name, json.dumps(MEMORY | changes)])

    async def read_memory(self, name: str = "memoire.json") -> dict | None:
        text = await self.page.evaluate("""path => new Promise(resolve => {
            const opening = indexedDB.open("/userfs");
            opening.onsuccess = () => {
                const asked = opening.result.transaction("FILE_DATA").objectStore("FILE_DATA").get(path);
                asked.onsuccess = () => { opening.result.close(); resolve(asked.result ? new TextDecoder().decode(asked.result.contents) : null); };
            };
        })""", FOLDER + name)
        return text and json.loads(text)

    async def photo(self, name: str) -> None:
        await self.page.wait_for_timeout(500)
        await self.page.screenshot(path=OUT / f"{name}_{self.size}.png")

    async def game(self):
        await self.page.wait_for_selector("iframe")
        frame = await (await self.page.query_selector("iframe")).content_frame()
        await frame.wait_for_function("window.heard?.length")
        return frame

    async def last_heard(self, count: int = 1) -> list[dict]:
        await self.page.wait_for_timeout(300)
        return (await (await self.game()).evaluate("heard"))[-count:]

    async def ask(self, screen: str) -> None:
        await (await self.game()).evaluate("screen => open_(screen)", screen)

    async def sign_in(self) -> None:
        await self.page.click(".age")
        await self.page.click("#faux-google")

    async def choose_name(self, pseudo: str) -> None:
        await self.page.fill(".champ", pseudo)
        await self.page.click(".haute .plein")

    async def show_keyboard(self) -> None:
        """The room left by a keyboard, supposed as in docs/ux/comptes_amis.md. On a phone the page keeps its size: only what is seen gets smaller. The grey is where the keyboard is."""
        await self.page.evaluate("""part => {
            const height = innerHeight * part;
            Object.defineProperty(visualViewport, "height", { get: () => height, configurable: true });
            visualViewport.dispatchEvent(new Event("resize"));
            const keys = document.createElement("div");
            keys.id = "clavier";
            keys.style.cssText = `position:fixed;z-index:99;left:0;right:0;bottom:0;top:${height}px;background:#888`;
            document.body.append(keys);
        }""", .56 if self.size == "debout" else .52)

    async def hide_keyboard(self) -> None:
        await self.page.evaluate("() => { delete visualViewport.height; visualViewport.dispatchEvent(new Event('resize')); document.querySelector('#clavier').remove(); }")

    async def words(self, selector: str) -> str:
        await self.page.wait_for_selector(selector + ":visible")
        return (await self.page.inner_text(selector + ":visible")).strip()

    async def is_shown(self, selector: str) -> bool:
        return await self.page.is_visible(selector)


async def guest(phone: Phone) -> None:
    await phone.go()
    await phone.page.wait_for_selector("#faux-google")
    await phone.photo("1_ouverture")
    box = await (await phone.page.query_selector(".place")).bounding_box()
    await phone.page.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)
    assert await phone.is_shown(".oubli"), "the box should ask to be checked"
    await phone.photo("2_ouverture_oubli")
    assert not phone.supabase.calls
    await phone.page.click(".jouer")
    assert (await phone.last_heard())[0] == {"type": "etat", "joueur": None, "memoire": "", "apres": None}
    await phone.page.reload()
    await phone.game()
    assert not await phone.is_shown(".ouverture") and not phone.supabase.calls


async def account(phone: Phone) -> None:
    await phone.write_memory()
    await phone.go()
    await phone.page.wait_for_selector("#faux-google")
    await phone.photo("3_ouverture_connue")
    phone.supabase.waits_s = 1
    await phone.sign_in()
    await phone.page.wait_for_selector(".google .message:visible")
    await phone.photo("4_connexion_en_cours")
    phone.supabase.waits_s = 0
    await phone.page.wait_for_selector(".champ")
    await phone.photo("5_pseudo")
    await phone.choose_name("a!")
    assert "3 à 12" in await phone.words(".haute .erreur")
    await phone.choose_name("Pris")
    await phone.page.wait_for_function("document.querySelector('.haute .erreur').innerText.includes('déjà pris')")
    await phone.photo("6_pseudo_pris")
    await phone.page.type(".champ", "e")
    assert not await phone.is_shown(".haute .erreur")
    await phone.choose_name("Bilou")
    assert (await phone.last_heard())[0] == {"type": "etat", "joueur": {"pseudo": "Bilou"}, "memoire": "", "apres": None}
    assert not await phone.is_shown("#compte")
    await phone.page.reload()
    assert (await phone.last_heard())[0]["joueur"] == {"pseudo": "Bilou"}
    await phone.ask("compte")
    await phone.page.wait_for_selector(".pseudo")
    await phone.photo("7_compte")
    await phone.page.click(".pseudo")
    await phone.page.wait_for_timeout(500)
    await phone.photo("8_pseudo_changer")
    await phone.choose_name("WWWWWWWWWWWW")
    assert (await phone.last_heard())[0]["joueur"] == {"pseudo": "WWWWWWWWWWWW"}
    assert not await phone.is_shown(".haute")
    await phone.photo("9_compte_large")
    await phone.page.click(".feuille > .souligne")
    await phone.page.wait_for_timeout(500)  # it slides in
    tops = await phone.page.eval_on_selector_all(".feuille", "all => all.map(sheet => sheet.getBoundingClientRect().top)")
    assert tops[1] <= tops[0], tops
    await phone.page.wait_for_selector(".creux")
    phone.supabase.status = 503
    await phone.page.click(".creux")
    assert "Pas de réponse" in await phone.words(".erreur")
    assert await phone.read_memory() and len(phone.supabase.players) == 1
    await phone.photo("10_supprimer_en_panne")
    phone.supabase.status = 200
    await phone.page.click(".creux")
    await phone.page.wait_for_selector(".ouverture")
    assert not phone.supabase.players and await phone.read_memory() is None
    kept = await phone.page.evaluate("JSON.stringify({...localStorage})")
    assert "WWWW" not in kept and "session" not in kept, kept


async def from_game(phone: Phone) -> None:
    await phone.go()
    await phone.page.click(".jouer")
    await phone.ask("amis")
    await phone.page.wait_for_selector("#faux-google")
    await phone.photo("11_se_connecter")
    await phone.page.evaluate("history.back()")
    assert (await phone.last_heard())[0] == {"type": "ferme"}
    await phone.ask("liste_amis")
    assert await phone.words(".feuille h1") == "Ajoute tes amis"
    await phone.page.click(".feuille .retour")
    assert (await phone.last_heard())[0] == {"type": "ferme"} and not await phone.is_shown("#compte .feuille:not(.part)")
    await phone.ask("amis")
    await phone.page.wait_for_timeout(300)
    await phone.sign_in()
    await phone.page.wait_for_selector(".champ")
    await phone.page.click(".haute .retour")  # gives up at the pseudo: nothing is left at Supabase
    await phone.page.wait_for_timeout(600)
    assert not phone.supabase.players and await phone.is_shown(".feuille .google")
    await phone.page.click("#faux-google")
    await phone.choose_name("Zoé")
    ended = await phone.last_heard(2)
    assert ended == [{"type": "ferme"}, {"type": "etat", "joueur": {"pseudo": "Zoé"}, "memoire": "", "apres": "amis"}], ended
    for screen in ("monde", "liste_amis"):
        await phone.ask(screen)
        assert (await phone.last_heard())[0]["apres"] == screen
    await phone.ask("amis")
    await phone.page.wait_for_function("document.querySelector('.liste p')?.innerText === 'Donne ton code à un ami'")
    await phone.page.evaluate("history.back()")
    assert (await phone.last_heard())[0] == {"type": "ferme"}
    assert await phone.page.evaluate("history.state?.compte ?? 0") == 0


async def breakdown(phone: Phone) -> None:
    phone.supabase.status = 503
    await phone.go()
    await phone.sign_in()
    assert "Pas de réponse" in await phone.words(".erreur")
    await phone.photo("12_supabase_en_panne")
    await phone.page.click(".jouer")
    assert (await phone.last_heard())[0]["joueur"] is None
    phone.supabase.status = 200
    await phone.ask("compte")
    await phone.sign_in()
    await phone.choose_name("Bilou")
    await phone.last_heard()
    phone.supabase.status = None  # silent, with a player who is already known
    start = time.monotonic()
    await phone.page.reload()
    assert (await phone.last_heard())[0]["joueur"] == {"pseudo": "Bilou"} and time.monotonic() - start < 4
    phone.supabase.status = 200
    phone.supabase.players.clear()  # deleted from another phone
    await phone.page.reload()
    await phone.page.wait_for_timeout(800)
    assert (await phone.last_heard())[0]["joueur"] is None


async def no_network(phone: Phone) -> None:
    await phone.go()
    await phone.sign_in()
    await phone.choose_name("Bilou")
    await phone.ask("compte")
    await phone.page.click(".feuille > .souligne")
    await phone.page.evaluate("sessionStorage.setItem('coupe', '1')")
    await phone.context.unroute(SUPABASE + "/**")
    await phone.context.route(SUPABASE + "/**", lambda route: route.abort())
    await phone.page.click(".creux")
    assert "Rien n’est supprimé" in await phone.words(".erreur")
    await phone.page.evaluate("history.go(-2)")
    await phone.page.wait_for_timeout(400)
    assert not await phone.is_shown("#compte")
    await phone.page.reload()
    assert (await phone.last_heard())[0]["joueur"] == {"pseudo": "Bilou"}


async def no_settings(phone: Phone) -> None:
    """Missing, unreadable or wrong settings: no opening, the game at once, as a guest."""
    good = {"supabase": SUPABASE, "cle": "sb_publishable_faux", "google": GOOGLE_ID}
    wrong = [{**good, "supabase": "pas une adresse"}, {**good, "cle": "sb_secret_faux"}, {**good, "google": None}, {"supabase": SUPABASE}, [], None]
    answer = {}
    await phone.context.route("**/compte/**/reglages.json", lambda route: route.fulfill(**answer))
    for answer in [{"body": ""}, {"body": '{"supabase": "https://fa'}, {"body": "<!doctype html>"}, *({"body": json.dumps(settings)} for settings in wrong), {"status": 500}, {"status": 404}]:
        await phone.go()
        assert (await phone.last_heard())[0]["joueur"] is None, answer
        assert not await phone.is_shown("#compte"), answer
    await phone.ask("monde")
    assert await phone.words(".place")
    await phone.page.click(".feuille .retour")
    assert (await phone.last_heard())[0] == {"type": "ferme"}


async def nothing_loads(phone: Phone) -> None:
    await phone.context.route("**/compte/**/compte.js", lambda route: route.fulfill(status=404))
    for path in ("/", f"/j/{KEY}/"):
        await phone.go(path)
        await phone.page.wait_for_selector("iframe")


async def google_blocked(phone: Phone) -> None:
    phone.google = "blocked"
    await phone.go()
    assert await phone.words(".place .erreur") == "Pas de réponse. Réessaie plus tard." and not await phone.is_shown(".age")
    await phone.photo("13_google_bloque")
    phone.google = "silent"
    await phone.page.reload()
    await phone.page.wait_for_function("document.querySelector('.place')?.innerText.trim()", timeout=8000)
    await phone.page.click(".jouer")
    await phone.game()


async def in_app(phone: Phone) -> None:
    await phone.go()
    assert "Chrome ou Safari" in await phone.words(".google .message")
    await phone.photo("14_dans_une_application")
    await phone.page.click(".jouer")
    await phone.game()


async def late(phone: Phone) -> None:
    """The guest goes on while Google answers: they stay a guest, and the account without a pseudo goes away."""
    phone.supabase.waits_s = 0.5
    await phone.go()
    await phone.sign_in()
    await phone.page.wait_for_timeout(200)
    await phone.page.click(".jouer")
    await phone.page.wait_for_timeout(3000)
    assert (await phone.last_heard())[0]["joueur"] is None and not phone.supabase.players
    assert "session" not in await phone.page.evaluate("JSON.stringify({...localStorage})")


async def two_accounts(phone: Phone) -> None:
    await phone.write_memory()
    await phone.go()
    await phone.sign_in()
    await phone.choose_name("Premier")
    await phone.last_heard()
    await phone.page.evaluate("for (const name of ['choix', 'joueur', 'memoire', 'session']) localStorage.removeItem('uraviton.' + name)")
    await phone.page.evaluate("window.name = 'deux'")
    await phone.page.reload()
    await phone.sign_in()
    await phone.choose_name("Second")
    heard = (await phone.last_heard())[0]
    assert heard["joueur"] == {"pseudo": "Second"} and re.fullmatch(r"_[0-9a-f]{8}", heard["memoire"]), heard
    assert await phone.read_memory() == MEMORY


def make_time(time_cs: int, ball: str | None = "rouge", day: str = "2026-12-29") -> dict:
    return {"niveau": 1, "parcours": 1, "temps_cs": time_cs, "boule": ball, "jour": day}


async def progress(phone: Phone) -> None:
    """The false game: sent without network then with it, a second phone, refusals, a session of yesterday, a second account."""
    base, arrival, minute = phone.supabase, {"nom": "arrivee", "niveau": 1, "jour": "2026-12-29"}, {"nom": "minute", "niveau": None, "jour": None}

    def count(action: str) -> int:
        return sum(call.endswith(action) for call in base.calls)

    async def finish(times: list[dict], ball: str | None, feats: list[dict]) -> None:
        await phone.keep(boule=ball, temps=times, hauts_faits=feats)
        await (await phone.game()).evaluate("tellProgress()")
        await phone.page.wait_for_timeout(700)

    await phone.go()
    await phone.keep(boule="bleue", temps=[make_time(2000), make_time(1900, None)], hauts_faits=[arrival, minute])
    await phone.sign_in()
    await phone.choose_name("Bilou")
    await phone.game()
    await phone.page.wait_for_timeout(700)
    heard = (await phone.last_heard())[0]
    assert heard == {"type": "progression", "memoire": "", "boule": "bleue", "temps": [make_time(1900, None), make_time(2000)], "hauts_faits": [arrival, minute]}, heard
    first = next(iter(base.players))
    assert [count(action) for action in ("add_record", "add_feat", "choose_ball")] == [2, 2, 1]
    await finish([make_time(1900, None), make_time(2000)], "bleue", [arrival, minute])
    assert count("add_record") == 2, "what the account has is not sent again"

    await phone.cut(True)
    times = [make_time(1800), make_time(1900, None), make_time(2000)]
    await finish(times, "bleue", [arrival, minute])
    assert len(base.times[first]) == 2
    await phone.cut(False)
    await phone.page.wait_for_timeout(900)
    assert [time_["time_cs"] for time_ in base.times[first]] == [1800, 1900, 2000]

    too_fast = [make_time(300), make_time(1800), make_time(1900, None)]
    before = count("add_record")
    for _ in range(3):
        await finish(too_fast, "bleue", [arrival, minute])
    assert count("add_record") == before + 1 and len(base.times[first]) == 3, "a refused time is tried once"
    base.tries_left = 0
    await finish([make_time(1700), make_time(1800)], "bleue", [arrival])
    assert (await phone.last_heard())[0]["temps"][0]["temps_cs"] == 1800
    base.tries_left = 1000

    # The next day: the session is over, it is renewed by itself. What was refused for a moment goes away now.
    await phone.keep(boule="bleue", temps=[make_time(1700), make_time(1800)], hauts_faits=[arrival])
    await phone.page.evaluate("const session = JSON.parse(localStorage['uraviton.session']); session.expires_at = 1; localStorage['uraviton.session'] = JSON.stringify(session)")
    await phone.page.reload()
    await phone.game()
    await phone.page.wait_for_timeout(900)
    assert any("refresh_token" in call for call in base.calls) and [time_["time_cs"] for time_ in base.times[first]] == [1700, 1800, 1900]

    other = await phone.join()
    await other.go()
    await other.keep(boule=None, temps=[make_time(1950, "jaune", "2026-12-30")], hauts_faits=[])
    await other.sign_in()
    await other.game()
    await other.page.wait_for_timeout(900)
    heard = (await other.last_heard())[0]
    assert [time_["temps_cs"] for time_ in heard["temps"]] == [1700, 1800, 1900] and heard["boule"] == "bleue" and heard["hauts_faits"] == [arrival, minute], heard

    # Another account on this second phone gets nothing from the first, and the first keeps all.
    kept = json.dumps([base.times[first], base.feats[first], base.balls[first]])
    await other.page.evaluate("for (const name of ['choix', 'joueur', 'memoire', 'session']) localStorage.removeItem('uraviton.' + name); window.name = 'deux'")
    await other.keep(boule=None, temps=[make_time(3000)], hauts_faits=[])
    await other.page.reload()
    await other.sign_in()
    await other.choose_name("Second")
    await other.game()
    await other.page.wait_for_timeout(900)
    heard = (await other.last_heard())[0]
    assert re.fullmatch(r"_[0-9a-f]{8}", heard["memoire"]) and heard["temps"] == [make_time(3000)] and heard["boule"] is None and heard["hauts_faits"] == [], heard
    assert kept == json.dumps([base.times[first], base.feats[first], base.balls[first]])


async def lists(phone: Phone) -> None:
    """The three lines of the card, part 4 bis of CONTRAT.md."""
    base = phone.supabase

    async def ask(which: str, course: int = 1) -> tuple[str, list[tuple]]:
        frame = await phone.game()
        before = await frame.evaluate("heard.length")
        await frame.evaluate("([which, course]) => say({ type: 'liste', laquelle: which, niveau: 1, parcours: course })", [which, course])
        await frame.wait_for_function("before => heard.slice(before).some(message => message.type === 'liste')", arg=before, timeout=20000)
        answers = [message for message in await frame.evaluate("before => heard.slice(before)", before) if message["type"] == "liste"]
        assert len(answers) == 1 and (answers[0]["laquelle"], answers[0]["niveau"], answers[0]["parcours"]) == (which, 1, course), answers
        assert all(set(line) == {"rang", "pseudo", "boule", "temps_cs", "moi"} for line in answers[0]["lignes"]), answers
        return answers[0]["resultat"], [(line["rang"], line["pseudo"], line["boule"], line["temps_cs"], line["moi"]) for line in answers[0]["lignes"]]

    await phone.go()
    await phone.page.click(".jouer")
    assert await ask("monde") == ("panne", []), "a guest still gets an answer"
    await phone.ask("compte")
    await phone.sign_in()
    await phone.choose_name("Bilou")
    await phone.last_heard()
    me = next(iter(base.players))
    assert await ask("amis") == ("seul", []) and await ask("monde") == ("lignes", [])
    mine = lambda rank, time_cs: (rank, "Bilou", "rouge", time_cs, True)
    await phone.keep(boule=None, temps=[make_time(2130)], hauts_faits=[])
    await (await phone.game()).evaluate("tellProgress()")
    assert await ask("amis") == ("seul", [mine(1, 2130)]), "the time told just before is there"
    zoe = base.meet("Zoé")
    base.friendships.add(frozenset((me, zoe)))
    assert await ask("amis") == ("lignes", [mine(1, 2130)]), "a friend without a time"
    for place in range(60):
        base.meet(f"Joueur{place}", 1500 + place, None if place == 59 else "jaune")
    for pseudo, time_cs in (("Nino", 1980), ("Lou", 2050), ("Tornade", 2100), ("Sacha", 2500)):
        base.friendships.add(frozenset((me, base.meet(pseudo, time_cs))))
    assert await ask("amis") == ("lignes", [(1, "Nino", "bleue", 1980, False), (3, "Tornade", "bleue", 2100, False), mine(4, 2130)])
    assert await ask("monde") == ("lignes", [(1, "Joueur0", "jaune", 1500, False), (63, "Tornade", "bleue", 2100, False), mine(64, 2130)])
    assert await ask("monde", 2) == ("lignes", [])

    await phone.cut(True)
    await phone.keep(boule=None, temps=[make_time(2000), make_time(2130)], hauts_faits=[])
    await (await phone.game()).evaluate("tellProgress()")
    assert await ask("amis") == ("reseau", [])
    # The network is back and the page does not know it yet: the time that waited goes first.
    await phone.context.unroute(SUPABASE + "/**")
    await phone.context.route(SUPABASE + "/**", base.answer)
    assert await ask("amis") == ("lignes", [(1, "Nino", "bleue", 1980, False), mine(2, 2000), (3, "Lou", "bleue", 2050, False)])
    await phone.cut(False)
    await phone.page.wait_for_timeout(500)
    base.status = 503
    assert await ask("monde") == ("panne", [])
    base.status = None
    start = time.monotonic()
    await phone.keep(boule=None, temps=[make_time(1990)], hauts_faits=[])
    await (await phone.game()).evaluate("tellProgress()")  # both are silent, the sending and the list
    assert await ask("amis") == ("panne", []) and time.monotonic() - start < 20
    base.status = 200
    del base.players[me]  # deleted from another phone: the game learns it too
    assert await ask("amis") == ("panne", [])
    await phone.page.wait_for_timeout(500)
    assert (await phone.last_heard())[0] == {"type": "etat", "joueur": None, "memoire": "", "apres": None}


async def friends(phone: Phone) -> None:
    """Two players: codes good and bad, removed and undone, without network; then a long list, and the keyboard."""
    base, page = phone.supabase, phone.page

    async def type_code(code: str) -> str:
        await page.fill(".champ", "")
        await page.type(".champ", code)
        await page.click(".haute:not(.amis) .plein")
        return await phone.words(".haute:not(.amis) .erreur")

    async def get_names() -> list[str]:
        return [name.strip() for name in await page.locator(".ami .nom span").all_inner_texts()]

    async def close() -> None:
        await page.click(".amis .retour")
        await page.wait_for_timeout(600)
        assert not await phone.is_shown("#compte .feuille:not(.part)")

    await page.context.grant_permissions(["clipboard-read", "clipboard-write"])
    await phone.go()
    await phone.sign_in()
    await phone.choose_name("Bilou")
    await phone.last_heard()
    me = next(iter(base.players))
    other = await phone.join()
    await other.context.add_init_script("window.name = 'deux'")
    await other.go()
    await other.sign_in()
    await other.choose_name("Zoé")
    await other.last_heard()
    zoe = next(user for user in base.players if user != me)
    base.balls[zoe] = "pasteque"
    mine, hers = base.get_code(me), base.get_code(zoe)

    base.waits_s = .4
    await phone.ask("amis")
    assert await phone.words(".liste p") == "Chargement"
    base.waits_s = 0
    await page.wait_for_function("document.querySelector('.liste p')?.innerText === 'Donne ton code à un ami'")
    assert await phone.words(".mien .pseudo") == f"{mine[:3]} {mine[3:]}" and await page.inner_text(".bande span") == ""
    await page.click(".mien .pseudo")
    await page.wait_for_function("document.querySelector('.mien h2').innerText === 'Copié'")
    assert await page.evaluate("navigator.clipboard.readText()") == f"{mine[:3]} {mine[3:]}"
    await phone.photo("25_amis_vide_copie")
    await page.wait_for_function("document.querySelector('.mien h2').innerText === 'Ton code'")

    await page.click(".amis .plein")
    await phone.show_keyboard()
    calls = len(base.calls)
    assert await type_code("ab1") == "Le code a 6 lettres ou chiffres" and len(base.calls) == calls
    for part in (".champ", ".erreur", ".retour", ".plein"):
        box = await page.locator(f".haute:not(.amis) {part}").bounding_box()
        limit = await page.evaluate("visualViewport.height")
        assert box["y"] >= 0 and box["y"] + box["height"] <= limit, (part, box, limit)
    await phone.photo("26_code_clavier")
    assert await type_code("222222") == "Aucun joueur n’a ce code"
    assert await type_code(mine.lower()) == "C’est ton code" and await page.input_value(".champ") == f"{mine[:3]} {mine[3:]}"
    await page.evaluate("const field = document.querySelector('.champ'); field.focus(); field.setSelectionRange(1, 1)")
    await page.keyboard.press("Backspace")
    await page.keyboard.type("w")
    assert await page.input_value(".champ") == f"W{mine[1:3]} {mine[3:]}" and await page.evaluate("document.querySelector('.champ').selectionStart") == 1
    base.code_tries_left = 0
    assert await type_code(hers) == "Trop d’essais. Réessaie dans une heure."
    base.code_tries_left = 1000
    await phone.cut(True)
    assert await type_code(hers) == "Pas de réseau"
    await phone.cut(False)
    await page.fill(".champ", hers)
    await page.click(".haute:not(.amis) .plein")
    await page.wait_for_selector(".ami")
    await phone.hide_keyboard()
    await page.wait_for_timeout(600)
    assert await get_names() == ["Zoé"] and await page.inner_text(".bande span") == "1"
    assert await page.evaluate("document.querySelector('.ami img').src.endsWith('uravi_pasteque.webp')")
    await page.click(".amis .plein")
    assert await type_code(hers) == "Vous êtes déjà amis"
    await page.click(".haute:not(.amis) .retour")
    await page.wait_for_timeout(600)

    await other.ask("amis")  # on both sides, without asking
    assert await other.words(".ami .nom span") == "Bilou"
    await other.page.click(".amis .retour")

    async def remove() -> None:
        await page.click(".ami .nom")
        await page.click(".ami .retirer")

    await remove()
    assert await phone.words(".ami .retirer") == "Annuler" and await page.inner_text(".bande span") == "" and base.friendships
    await page.click(".ami .retirer")
    await close()
    assert base.friendships, "undone: nothing was sent"
    await phone.ask("amis")
    await page.wait_for_selector(".ami")
    await remove()
    await page.click(".amis .plein")  # the one who was just removed comes back with their code
    await page.fill(".champ", hers)
    await page.click(".haute:not(.amis) .plein")
    await page.wait_for_timeout(1000)
    assert await get_names() == ["Zoé"] and not await phone.is_shown(".retirer") and base.friendships
    await phone.cut(True)
    await remove()
    await close()
    assert base.friendships
    await phone.ask("amis")
    await page.wait_for_function("document.querySelector('.liste p')?.innerText === 'Pas de réseau'")
    assert await phone.words(".mien .pseudo") == f"{mine[:3]} {mine[3:]}", "the code stays without network"
    await phone.photo("27_amis_sans_reseau")
    await close()
    await phone.keep(boule=None, temps=[], hauts_faits=[])
    await phone.cut(False)
    await page.wait_for_timeout(500)
    assert not base.friendships, "sent once the network is back"
    await other.ask("amis")
    await other.page.wait_for_function("document.querySelector('.liste p')?.innerText === 'Donne ton code à un ami'")

    for place, pseudo in enumerate(("Nino", "Lou", "Élodie", "Tornade", "Sacha", "Maximilien12", "Ana", "Bob", "Chloé", "Yanis", "Hugo", "Iris")):
        user = base.meet(pseudo)
        base.balls[user] = [*FEATS.values(), "rouge", "inconnue"][place % 8]
        base.friendships.add(frozenset((me, user)))
    await phone.ask("amis")
    await page.wait_for_selector(".ami")
    names = await get_names()
    assert len(names) == 12 and names[:5] == ["Ana", "Bob", "Chloé", "Élodie", "Hugo"], names
    await page.locator(".ami .nom").nth(1).click()
    await phone.photo("28_amis_longue_liste")
    await page.click(".ami.touche .retirer")
    await phone.photo("28_amis_annuler")
    await page.locator(".ami .nom").nth(11).click()
    await page.wait_for_timeout(600)
    row, foot = await page.locator(".ami").nth(11).bounding_box(), await page.locator(".amis .pied").bounding_box()
    assert row["y"] + row["height"] <= foot["y"] + 1, (row, foot)
    assert await page.inner_text(".bande span") == "11"
    await phone.photo("29_amis_bas_de_liste")
    await page.evaluate("history.back()")
    await page.wait_for_timeout(600)
    assert (await phone.last_heard())[0] == {"type": "ferme"} and len(base.get_friends(me)) == 11
    await other.context.close()


async def left_naming(phone: Phone) -> None:
    """The player goes back while the pseudo is on its way: at the opening, over the game, then for a change."""
    base, page = phone.supabase, phone.page

    async def leave(back: str, wait_ms: int) -> None:
        base.waits_s = .5
        await phone.choose_name("Bilou")
        await page.wait_for_timeout(150)
        await page.click(back)
        await page.wait_for_timeout(wait_ms)
        base.waits_s = 0

    await phone.go()
    await phone.sign_in()
    await page.wait_for_selector(".champ")
    await leave(".haute .retour", 2600)
    assert await phone.is_shown(".ouverture") and not base.players, "the pseudo stays taken"
    await page.click(".jouer")
    await phone.ask("compte")
    await phone.sign_in()
    await page.wait_for_selector(".champ")
    await leave(".haute .retour", 0)
    await page.click("#faux-google")  # at once: the account is still being left
    await phone.choose_name("Zoé")
    assert (await phone.last_heard())[0]["joueur"] == {"pseudo": "Zoé"}
    await phone.ask("compte")
    await page.click(".pseudo")
    base.waits_s = .8
    await phone.choose_name("Bilou")
    await page.wait_for_timeout(100)
    await page.click(".haute .retour")
    await page.wait_for_timeout(300)
    await page.click(".feuille > .souligne")
    await page.wait_for_timeout(1200)
    assert await phone.is_shown(".feuille:not(.part) .creux"), "the sheet above was closed"
    assert (await phone.last_heard())[0]["joueur"] == {"pseudo": "Bilou"}


async def two_taps(phone: Phone) -> None:
    await phone.go()
    await phone.page.click(".jouer")
    await phone.game()
    await phone.page.evaluate("history.pushState({ uraviton_depth: 1 }, '')")  # the card of the game, below
    await phone.ask("compte")
    await phone.page.wait_for_selector(".feuille .retour")
    await phone.page.evaluate("const back = document.querySelector('.feuille .retour'); back.click(); back.click()")
    await phone.page.wait_for_timeout(500)
    assert await phone.page.evaluate("history.state?.uraviton_depth") == 1, "one step too many"


async def removals(phone: Phone) -> None:
    """The friends taken away: by the code of another one, when the network is back, after another account was deleted."""
    base, page = phone.supabase, phone.page
    await phone.go()
    await phone.sign_in()
    await phone.choose_name("Bilou")
    await phone.last_heard()
    me = next(iter(base.players))
    for pseudo in ("Ana", "Bob", "Zoé"):
        base.friendships.add(frozenset((me, base.meet(pseudo))))

    async def remove() -> None:
        await page.locator(".ami .nom").first.click()
        await page.click(".ami.touche .retirer")

    await phone.ask("amis")
    await remove()
    await page.click(".amis .plein")
    await page.fill(".champ", base.get_code(base.meet("Zoé")))
    await page.click(".haute:not(.amis) .plein")
    assert await phone.words(".haute:not(.amis) .erreur") == "Vous êtes déjà amis"
    assert await page.locator(".ami").count() == len(base.get_friends(me)) == 2, "the list still shows who is gone"
    await page.click(".haute:not(.amis) .retour")
    await page.wait_for_timeout(500)

    await phone.cut(True)
    await remove()
    await page.click(".amis .retour")
    await page.wait_for_timeout(500)
    await phone.cut(False)  # in a game: it does not answer
    await page.wait_for_timeout(500)
    assert len(base.get_friends(me)) == 2, "sent while the ball rolls"
    await phone.keep(boule=None, temps=[], hauts_faits=[])
    await (await phone.game()).evaluate("tellProgress()")
    await page.wait_for_timeout(500)
    assert len(base.get_friends(me)) == 1

    await page.evaluate("localStorage['uraviton.retraits'] = JSON.stringify({ autre: ['Nino'] })")
    await phone.ask("compte")
    await page.click(".feuille > .souligne")
    await page.click(".creux")
    await page.wait_for_selector(".ouverture")
    assert "Nino" in (await page.evaluate("localStorage['uraviton.retraits']") or ""), "another account loses what it asked"


async def next_account(phone: Phone) -> None:
    """The file of an account: kept by the player when it was deleted from another phone, never given again when it was deleted here, even if the browser does not erase it."""
    base, page = phone.supabase, phone.page
    await phone.write_memory()
    await phone.go()
    await phone.sign_in()
    await phone.choose_name("Premier")
    await phone.last_heard()
    base.players.clear()
    await page.evaluate("window.name = 'deux'")
    await page.reload()
    await page.wait_for_timeout(800)
    await phone.ask("compte")
    await phone.sign_in()
    await phone.choose_name("Second")
    heard = (await phone.last_heard())[0]
    assert heard["joueur"] == {"pseudo": "Second"} and heard["memoire"] == "", heard

    tab = await phone.context.new_page()
    await tab.goto(phone.origin)
    old_game = await (await tab.wait_for_selector("iframe")).content_frame()
    await old_game.wait_for_function("window.heard?.length")
    await phone.context.add_init_script("""if (!sessionStorage.efface) {
        const erase = IDBObjectStore.prototype.delete;
        IDBObjectStore.prototype.delete = function (name) { const asked = erase.call(this, name); this.transaction.abort(); return asked; };
    }""")
    await phone.ask("compte")
    await page.click(".feuille > .souligne")
    await page.click(".creux")
    await page.wait_for_selector(".ouverture")
    assert await phone.read_memory() == MEMORY
    await page.evaluate("window.name = 'trois'")
    await phone.sign_in()
    await phone.choose_name("Troisieme")
    heard = (await phone.last_heard())[0]
    assert re.fullmatch(r"_[0-9a-f]{8}", heard["memoire"]), "the file of the deleted account"
    await phone.keep(boule=None, temps=[make_time(2000)], hauts_faits=[])
    await old_game.evaluate("tellProgress()")
    await page.wait_for_timeout(700)
    assert not any(base.times.values()), "the times of the deleted account, from the other tab"
    await page.evaluate("sessionStorage.efface = 1")
    await page.reload()
    await phone.game()
    assert await phone.read_memory() is None, "tried again at the next start"


async def stalled(phone: Phone) -> None:
    """Answers that stop on their way: the game starts, or the page says so with a button. Signing in can be tried again."""
    async def stall(reader, writer) -> None:
        await reader.readuntil(b"\r\n\r\n")
        writer.write(b"HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nAccess-Control-Allow-Origin: *\r\nContent-Length: 999\r\n\r\n{")
        await asyncio.sleep(60)

    server = await asyncio.start_server(stall, "127.0.0.1", 0)
    address = f"http://127.0.0.1:{server.sockets[0].getsockname()[1]}/"

    async def start(name: str) -> None:
        other = await phone.join()
        if name == "indexedDB":
            await other.context.add_init_script("""localStorage['uraviton.effacer'] = '"memoire.json"'; IDBFactory.prototype.open = () => ({})""")
        else:
            await other.context.route("**/" + name, lambda route: route.continue_(url=address))
        await other.go()
        if name == "derniere.json":
            await other.page.click(".jouer")
            await other.page.wait_for_selector("#vide button", timeout=20000)
        else:
            await other.page.wait_for_selector("iframe, .ouverture", timeout=20000)
        await other.context.close()

    async def sign_in_again() -> None:
        await phone.context.route("**/supabase.js", lambda route: None)
        await phone.go()
        await phone.sign_in()
        await phone.page.wait_for_selector(".erreur:visible", timeout=20000)
        await phone.context.unroute("**/supabase.js")
        await phone.page.click("#faux-google")
        await phone.page.wait_for_selector(".champ")

    names = ("reglages.json", "mots.json", "compte.js", "derniere.json", "indexedDB")
    results = await asyncio.gather(*map(start, names), sign_in_again(), return_exceptions=True)
    late = [(name, str(result)[:300]) for name, result in zip((*names, "supabase.js"), results) if result]
    assert not late, late


async def nothing_answers(phone: Phone) -> None:
    for name in ("derniere.json", "compte/**"):
        await phone.context.route("**/" + name, lambda route: route.abort())
    await phone.go()
    assert await phone.words("#vide p") == "Pas de réponse. Réessaie plus tard."
    await phone.photo("30_pas_de_reponse")
    await phone.context.unroute_all()
    await phone.page.click("#vide button")
    await phone.page.wait_for_selector(".ouverture")


async def with_key(phone: Phone) -> None:
    link = f"/j/{KEY}/"
    await phone.write_memory()
    await phone.go(link)
    assert (await phone.last_heard())[0]["joueur"] is None and not await phone.is_shown("#compte")
    await phone.photo("15_lien_avec_cle")
    await phone.ask("amis")
    await phone.page.wait_for_selector("#faux-google")
    assert phone.page.url == phone.origin + "/"
    seen = await phone.page.evaluate("seen")
    assert KEY not in seen, "Google sees the key: " + seen
    assert await phone.page.evaluate("window.navigation === undefined")
    await phone.photo("16_se_connecter_depuis_le_lien")
    await phone.page.click(".feuille .retour")
    await phone.page.wait_for_url("**" + link)
    assert (await phone.last_heard())[0]["apres"] is None
    await phone.ask("compte")
    await phone.sign_in()
    await phone.choose_name("Bilou")
    await phone.page.wait_for_url("**" + link)
    assert (await phone.last_heard())[0] == {"type": "etat", "joueur": {"pseudo": "Bilou"}, "memoire": "", "apres": "compte"}
    assert await phone.read_memory() == MEMORY
    await phone.ask("compte")
    await phone.page.wait_for_selector(".pseudo")
    await phone.photo("17_compte_sous_le_lien")
    await phone.page.evaluate("dispatchEvent(new PageTransitionEvent('pageshow', { persisted: true }))")
    assert [message["type"] for message in await phone.last_heard(2)] == ["ferme", "etat"]
    # The back gesture on / itself: no loop.
    await phone.page.evaluate("localStorage.removeItem('uraviton.joueur')")
    await phone.page.reload()
    await phone.ask("monde")
    await phone.page.wait_for_selector("#faux-google")
    await phone.page.evaluate("history.back()")
    await phone.page.wait_for_url("**" + link)
    await phone.game()


async def keyboard(phone: Phone) -> None:
    await phone.go()
    await phone.sign_in()
    await phone.page.wait_for_selector(".champ")
    await phone.show_keyboard()
    await phone.choose_name("x")
    await phone.words(".haute .erreur")
    await phone.photo("18_clavier")


async def turned(phone: Phone) -> None:
    await phone.go()
    await phone.page.wait_for_selector("#faux-google")
    for size in ("couche", "debout"):
        await phone.page.set_viewport_size(dict(zip(("width", "height"), SIZES[size])))
        await phone.page.wait_for_timeout(300)
        place, button = [await (await phone.page.query_selector(name)).bounding_box() for name in (".place", "#faux-google")]
        assert all(abs(place[side] - button[side]) < 3 for side in ("y", "height")), (place, button)


async def real_game(phone: Phone) -> None:
    """The real game reads the file the page knows, then the page deletes it for good."""
    source = Path(os.environ["VERSION"])
    target = OUT / "site/publie" / source.name
    if not target.exists():
        target.symlink_to(source)
    await phone.context.route("**/derniere.json", lambda route: route.fulfill(json={"version": int(source.name[1:])}))
    await phone.write_memory()
    await phone.go()
    await phone.page.evaluate("window.said = []; addEventListener('message', event => event.data?.compte && said.push(event.data.compte))")
    await phone.sign_in()
    await phone.choose_name("Bilou")
    frame = await (await phone.page.wait_for_selector("iframe")).content_frame()
    await frame.wait_for_selector("canvas")
    await phone.page.wait_for_timeout(28000)
    await phone.photo("19_vrai_jeu")
    kept = await phone.read_memory()
    assert kept["times"] == MEMORY["times"] and kept["feats"] == MEMORY["feats"], kept
    said = await phone.page.evaluate("said")
    print("dit par le jeu :", json.dumps(said, ensure_ascii=False)[:600] or "rien")
    if said:  # from M186 on, the game speaks: only an answer with a player makes it send its times
        assert [message["type"] for message in said][:2] == ["pret", "progression"] and len(said[1]["temps"]) == len(MEMORY["times"]["1"]), said
    await frame.evaluate("parent.postMessage({ compte: { type: 'ouvrir', ecran: 'compte' } }, location.origin)")
    await phone.page.click(".feuille > .souligne", timeout=30000)
    await phone.photo("20_vrai_jeu_supprimer")
    await phone.page.click(".creux")
    await phone.page.wait_for_selector(".jouer", timeout=30000)
    assert await phone.read_memory() is None
    await phone.page.click(".jouer")
    await phone.page.wait_for_timeout(28000)
    await phone.photo("21_vrai_jeu_neuf")
    assert await phone.read_memory() is None


async def real_progress(phone: Phone) -> None:
    """The real game: a time made without network, sent when it is back; a second phone that gets everything; a second account apart."""
    base, before_day = phone.supabase, MEMORY["times"]["1"][0]

    async def start(player: Phone):
        await player.context.route("**/derniere.json", lambda route: route.fulfill(json={"version": 900}))
        await player.page.evaluate("window.events = []; addEventListener('message', event => event.data?.uraviton && events.push(event.data.uraviton.kind))")
        frame = await (await player.page.wait_for_selector("iframe")).content_frame()
        await frame.wait_for_function("window.accueil?.is_home && accueil.is_ready && !accueil.is_loading", timeout=60000)
        await player.page.wait_for_timeout(4000)  # the news of the page may show the loading screen once more
        await frame.wait_for_function("accueil.is_ready && !accueil.is_loading", timeout=60000)
        return frame

    async def open_site(player: Phone, *, has_memory: bool) -> None:
        await player.context.route("**/derniere.json", lambda route: route.fulfill(json={"version": 900}))
        if has_memory:
            await player.write_memory(ball="jaune")
        await player.go()

    async def tap(frame, name: str) -> None:
        box, (x, y) = await (await phone.page.query_selector("iframe")).bounding_box(), await frame.evaluate(f"accueil.zones.{name}")
        await phone.page.touchscreen.tap(box["x"] + x * box["width"], box["y"] + y * box["height"])

    def get_times(account: str) -> list[int]:
        return [time_["time_cs"] for time_ in base.times.get(account, [])]

    await open_site(phone, has_memory=True)
    await phone.sign_in()
    await phone.choose_name("Bilou")
    frame = await start(phone)
    first = next(iter(base.players))
    assert get_times(first) == [1532] and [feat["feat"] for feat in base.feats[first]] == ["arrivee"], base.times
    print("1. le compte a reçu le temps d'avant :", get_times(first), flush=True)

    await phone.cut(True)
    await tap(frame, "jouer")
    await frame.wait_for_function("accueil.has_sheet && accueil.is_still", timeout=60000)
    await phone.page.wait_for_timeout(500)
    await tap(frame, "ilot_jouer")
    await frame.wait_for_function("!accueil.is_home && !accueil.is_loading", timeout=60000)
    cdp = await phone.context.new_cdp_session(phone.page)
    for kind, y in (("Start", 450), ("Move", 440), ("Move", 430), ("End", None)):  # a short push starts the clock
        await cdp.send("Input.dispatchTouchEvent", {"type": f"touch{kind}", "touchPoints": [{"x": 180, "y": y}] if y else []})
        await phone.page.wait_for_timeout(60)
    await frame.wait_for_function("accueil.time_s > 8", timeout=90000)
    calls = len(base.calls)
    await frame.evaluate("window.au_mat = true")
    await phone.page.wait_for_function("events.includes('reussite')", timeout=60000)
    await frame.evaluate("window.au_mat = false")
    await phone.page.wait_for_timeout(5000)
    kept = await phone.read_memory()
    assert len(kept["times"]["1"]) == 2 and get_times(first) == [1532] and len(base.calls) == calls, (kept, base.times)
    await phone.photo("22_arrivee_hors_reseau")
    print("2. fini sans réseau : dans le téléphone", [time_["time_s"] for time_ in kept["times"]["1"]], ", dans le compte", get_times(first), flush=True)

    await tap(frame, "fin_retour")
    await frame.wait_for_function("accueil.is_home && accueil.is_ready && !accueil.is_loading", timeout=60000)
    await phone.cut(False)
    await phone.page.wait_for_timeout(6000)
    in_phone = sorted(round(time_["time_s"] * 100) for time_ in kept["times"]["1"])
    assert get_times(first) == in_phone and sorted(feat["feat"] for feat in base.feats[first]) == sorted(kept["feats"]), (base.times, base.feats, kept)
    after = await phone.read_memory()
    assert after["times"] == kept["times"] and after["feats"] == kept["feats"] and before_day in after["times"]["1"], (kept, after)
    print("3. réseau revenu : dans le compte", get_times(first), [feat["feat"] for feat in base.feats[first]], flush=True)

    other = await phone.join()
    await open_site(other, has_memory=False)
    await other.sign_in()
    frame = await start(other)
    await other.page.wait_for_timeout(5000)
    got, seen = await other.read_memory(), await frame.evaluate("accueil")
    assert got and sorted(round(time_["time_s"] * 100) for time_ in got["times"]["1"]) == in_phone and sorted(got["feats"]) == sorted(kept["feats"]) and seen["stage"] == 1, (got, seen)
    await other.photo("23_second_telephone")
    print("4. second téléphone :", got["times"], got["feats"], "; Uravi : compte", base.balls.get(first), ", second téléphone", got["ball"], flush=True)
    assert base.balls.get(first) == got["ball"] == "jaune", (base.balls, got)

    await other.page.evaluate("for (const name of ['choix', 'joueur', 'memoire', 'session']) localStorage.removeItem('uraviton.' + name); window.name = 'deux'")
    await other.page.reload()
    await other.sign_in()
    await other.choose_name("Second")
    frame = await start(other)
    seen, second = await frame.evaluate("accueil"), next(name for name in base.players if name != first)
    assert seen["times"] == [] and seen["stage"] == 0 and not base.times.get(second) and not base.feats.get(second), (seen, base.times)
    assert (await other.read_memory())["times"] == got["times"] and get_times(first) == in_phone
    await other.photo("24_second_compte")
    print("5. second compte : île neuve, le premier garde", get_times(first), flush=True)


def export_game() -> None:
    folder = OUT / "site/publie/v900"
    folder.mkdir(parents=True, exist_ok=True)
    with serve_copy(scale=.4) as url:
        for name in ("index.html", "index.js", "index.wasm", "index.pck", "index.png", "index.audio.worklet.js", "index.audio.position.worklet.js"):
            urllib.request.urlretrieve(url.replace("index.html", name), folder / name)


CASES = {case.__name__: case for case in (guest, account, from_game, breakdown, no_network, no_settings, nothing_loads, google_blocked, in_app, late, two_accounts, left_naming, two_taps, removals, next_account, stalled, nothing_answers, progress, lists, friends, with_key, keyboard, turned)}
BOTH_SIZES = ("guest", "account", "from_game", "breakdown", "google_blocked", "in_app", "friends", "with_key", "keyboard")


async def play(browser, origin: str, name: str, size: str, room: asyncio.Semaphore) -> bool:
    async with room:
        width, height = SIZES[size]
        agent = {"user_agent": "Mozilla/5.0 (Linux; Android 16; wv) Instagram 400.0"} if name == "in_app" else {}
        context = await browser.new_context(viewport={"width": width, "height": height}, device_scale_factor=2, has_touch=True, locale="fr-FR", **agent)
        phone, start = Phone(name, size, context, origin), time.monotonic()
        problem = ""
        try:
            await phone.open()
            await CASES[name](phone)
            leaks = [url for url, heads, body in phone.sent if not url.startswith(origin) and KEY in url + heads + body]
            assert not leaks, leaks
            assert not phone.errors, phone.errors
        except Exception as error:  # one case must not hide the others
            problem = f"{type(error).__name__}: {str(error)[:600]} at line {error.__traceback__.tb_next.tb_lineno if error.__traceback__.tb_next else '?'} errors={phone.errors}"
            await phone.page.screenshot(path=OUT / f"ECHEC_{name}_{size}.png")
        print("BON  " if not problem else "ECHEC", name, size, f"{time.monotonic() - start:.0f} s", problem, flush=True)
        await context.close()
        return not problem


async def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    origin = f"http://127.0.0.1:{make_site()}"
    if "VERSION" in os.environ:
        CASES["real_game"] = real_game
    names = sys.argv[2:] or list(CASES)
    if "real_progress" in names:
        CASES["real_progress"] = real_progress
        export_game()
    async with async_playwright() as playwright:
        browser = await playwright.chromium.launch(executable_path="/usr/bin/chromium", args=tool.BROWSER_ARGUMENTS)
        room = asyncio.Semaphore(6)
        results = await asyncio.gather(*(play(browser, origin, name, size, room) for name in names for size in SIZES if size == "debout" or name in BOTH_SIZES))
        await browser.close()
    print(f"{sum(results)} sur {len(results)}")
    sys.exit(not all(results))

asyncio.run(main())
