# The web page where the game is played. Side effects: reads /publie, writes /avis, listens on port 8080, calls Supabase four times a day.
# Under /j/KEY/: the page of the user, who gives opinions. At the root: the page of everyone, closed until its file publique.html is there; it accepts nothing.
# The only free text is the comment of an opinion: short, on one line, and the team reads it as an opinion, never as an order.
import http.server
import json
import math
import mimetypes
import os
import re
import threading
import time
import urllib.request
from pathlib import Path

RELEASES_DIR, REVIEWS_DIR = Path("/publie"), Path("/avis")
PAGES = {"": Path("/site/page.html"), "banc/": Path("/site/banc.html")}
PUBLIC_PAGES = {"": Path("/site/publique.html"), "confidentialite": Path("/site/confidentialite.html")}
ACCOUNTS_FILE = Path("/site/comptes.json")  # only on the server: address of the Supabase project, publishable key, Google client id; none is secret
PING_EVERY_S = 6 * 3600  # Supabase pauses a free project left unused
MAX_BODY_BYTES, MAX_LINE_COUNT, MAX_REVIEW_FILE_BYTES = 200_000, 200, 200_000_000
MAX_TRACE_VALUE_COUNT, MAX_WORDS_LENGTH, MAX_SETTING_COUNT = 20_000, 500, 40
OPINIONS = ("fun", "frustrant", "nul")
REASONS = ("la bille", "la caméra", "trop dur", "trop facile", "les niveaux", "le style", "les sons", "ça rame")
KINDS = ("pret", "debut", "chute", "reussite", "abandon", "images", "quitte", "moment_bien", "moment_penible", "trace", "banc")
FILES_BY_KIND = {"trace": "traces.jsonl", "banc": "bancs.jsonl"}  # the others: parties.jsonl
NUMBER_NAMES = ("t", "niveau", "x", "y", "z", "duree", "par_seconde", "largeur", "hauteur",
                "essai", "images", "moyenne", "mediane", "p95", "pire", "processeur", "carte", "triangles", "appels", "dessins", "doigt", "mesures")
TRACE_ROW_SIZES = {"poses": 11, "gestes": 7}  # numbers per row, see jeu/journal/journal.gd
SESSION_PATTERN = re.compile(r"[a-z0-9]{8,32}")
SETTING_PATTERN = re.compile(r"[a-z][a-z0-9_]{0,49}")
FILE_PATTERN = re.compile(r"(v\d{3}|banc\d{1,3})/([A-Za-z0-9_.-]+)")
PUBLIC_FILE_PATTERN = re.compile(r"(v\d{3})/([A-Za-z0-9_.-]+)")
LOCK = threading.Lock()


def parse_head(body: dict[str, object]) -> dict[str, object]:
    session, version = body["session"], body["version"]
    if not isinstance(session, str) or not SESSION_PATTERN.fullmatch(session) or type(version) is not int or not 0 < version < 1000:
        raise ValueError("bad session or version")
    return {"session": session, "version": version}


def check_number(value: object) -> float:
    if type(value) not in (int, float) or not math.isfinite(value) or abs(value) >= 1e6:
        raise ValueError("not a number")
    return value


def parse_line(line: dict[str, object]) -> dict[str, object]:
    if line["kind"] not in KINDS:
        raise ValueError("unknown kind")
    parsed = {"kind": line["kind"]} | {name: round(check_number(line[name]), 2) for name in NUMBER_NAMES if name in line}
    if line["kind"] == "trace":
        for name, size in TRACE_ROW_SIZES.items():
            if not isinstance(line[name], list) or len(line[name]) % size or len(line[name]) > MAX_TRACE_VALUE_COUNT:
                raise ValueError("bad trace")
            parsed[name] = [round(check_number(value), 3) for value in line[name]]
    return parsed


def parse_events(body: dict[str, object]) -> dict[str, list[dict[str, object]]]:
    """The lines to add, by file."""
    lines = body["lines"]
    if not isinstance(lines, list) or len(lines) > MAX_LINE_COUNT:
        raise ValueError("bad lines")
    parsed = [parse_head(body) | parse_line(line) for line in lines]
    files: dict[str, list[dict[str, object]]] = {"parties.jsonl": [], "traces.jsonl": [], "bancs.jsonl": []}
    for line in parsed:
        files[FILES_BY_KIND.get(line["kind"], "parties.jsonl")].append(line)
    return files


def parse_settings(values: object) -> dict[str, float]:
    """What the player set in the game: names of the code, and numbers."""
    if not isinstance(values, dict) or len(values) > MAX_SETTING_COUNT or not all(SETTING_PATTERN.fullmatch(name) for name in values):
        raise ValueError("bad settings")
    return {name: round(check_number(value), 5) for name, value in values.items()}


def parse_opinion(body: dict[str, object]) -> dict[str, list[dict[str, object]]]:
    if body["opinion"] not in OPINIONS or not isinstance(body["reasons"], list) or any(reason not in REASONS for reason in body["reasons"]):
        raise ValueError("bad opinion")
    words = body.get("words", "")
    if not isinstance(words, str) or len(words) > MAX_WORDS_LENGTH:
        raise ValueError("bad words")
    return {"avis.jsonl": [parse_head(body) | {"opinion": body["opinion"], "reasons": [reason for reason in REASONS if reason in body["reasons"]], "words": " ".join(words.split()), "settings": parse_settings(body.get("settings", {}))}]}


PARSERS = {"evenements": parse_events, "avis": parse_opinion}


def save_lines(name: str, lines: list[dict[str, object]]) -> None:
    path = REVIEWS_DIR / name
    with LOCK:
        if path.exists() and path.stat().st_size > MAX_REVIEW_FILE_BYTES:
            raise ValueError("file full")
        with open(path, "a") as file:
            file.write("".join(json.dumps({"at_s": round(time.time())} | line, ensure_ascii=False) + "\n" for line in lines))


def ping_accounts() -> None:
    accounts = json.loads(ACCOUNTS_FILE.read_text())
    request = urllib.request.Request(accounts["url"] + "/rest/v1/rpc/ping", b"{}", {"apikey": accounts["cle"], "Content-Type": "application/json"})
    with urllib.request.urlopen(request, timeout=20) as answer:
        if answer.read().strip() != b"1":
            raise ValueError("unexpected answer")


def keep_accounts_awake() -> None:
    while True:
        try:
            ping_accounts()
            print("supabase: awake", flush=True)
        except (OSError, ValueError, KeyError) as error:
            print("supabase:", repr(error), flush=True)
        time.sleep(PING_EVERY_S)


class Handler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    timeout = 30

    def log_message(self, *_: object) -> None:
        pass

    # Referrer-Policy: Google's button needs the name of the site; the rest of the address, with the key, never leaves.
    def reply(self, status: int, body: bytes = b"", **headers: str) -> None:
        self.send_response(status)
        for name, value in ({"Content-Length": str(len(body)), "X-Robots-Tag": "noindex", "X-Content-Type-Options": "nosniff", "Referrer-Policy": "strict-origin"} | headers).items():
            self.send_header(name.replace("_", "-"), value)
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(body)

    def get_rest(self) -> str | None:
        prefix = f"/j/{os.environ['CLE_DU_LIEN']}/"
        path = self.path.partition("?")[0]
        return path.removeprefix(prefix) if path.startswith(prefix) else None

    def do_GET(self) -> None:
        rest, pages, pattern = self.get_rest(), PAGES, FILE_PATTERN
        if rest is None and PUBLIC_PAGES[""].is_file():
            rest, pages, pattern = self.path.partition("?")[0].removeprefix("/"), PUBLIC_PAGES, PUBLIC_FILE_PATTERN
        latest = RELEASES_DIR / "derniere.json"
        if rest in pages and pages[rest].is_file():
            return self.reply(200, pages[rest].read_bytes(), Content_Type="text/html; charset=utf-8", Cache_Control="no-store")
        if rest == "derniere.json":
            return self.reply(200, latest.read_bytes() if latest.exists() else b'{"version": 0}', Content_Type="application/json", Cache_Control="no-store")
        if rest == "comptes.json" and ACCOUNTS_FILE.is_file():
            return self.reply(200, ACCOUNTS_FILE.read_bytes(), Content_Type="application/json", Cache_Control="no-store")
        found = pattern.fullmatch(rest or "")
        path = RELEASES_DIR / found[1] / found[2] if found else None
        if path is None or not path.is_file():
            return self.reply(404)
        kind = mimetypes.guess_type(path.name)[0] or "application/octet-stream"
        headers = {"Content_Type": kind, "Cache_Control": "public, max-age=31536000, immutable"}
        packed = path.with_name(path.name + ".gz")
        if packed.is_file() and "gzip" in self.headers.get("Accept-Encoding", ""):
            return self.reply(200, packed.read_bytes(), Content_Encoding="gzip", Vary="Accept-Encoding", **headers)
        return self.reply(200, path.read_bytes(), **headers)

    do_HEAD = do_GET

    def do_POST(self) -> None:
        length = self.headers.get("Content-Length", "")
        parse = PARSERS.get(self.get_rest() or "")
        self.close_connection = True
        if parse is None or not length.isdigit() or int(length) > MAX_BODY_BYTES:
            return self.reply(404)
        try:
            for name, lines in parse(json.loads(self.rfile.read(int(length)))).items():
                if lines:
                    save_lines(name, lines)
        except (ValueError, KeyError, TypeError, AttributeError):
            return self.reply(400)
        return self.reply(204)


if __name__ == "__main__":
    mimetypes.add_type("application/wasm", ".wasm")
    threading.Thread(target=keep_accounts_awake, daemon=True).start()
    http.server.ThreadingHTTPServer(("", 8080), Handler).serve_forever()
