# The web page where the user plays and gives an opinion. Side effects: reads /publie, writes /avis, listens on port 8080.
# Only addresses under /j/KEY/ answer. No free text is accepted: what comes from the Internet must not speak to the team.
import http.server
import json
import math
import mimetypes
import os
import re
import threading
import time
from pathlib import Path

RELEASES_DIR, REVIEWS_DIR, PAGE_PATH = Path("/publie"), Path("/avis"), Path("/site/page.html")
MAX_BODY_BYTES, MAX_LINE_COUNT, MAX_REVIEW_FILE_BYTES = 32_000, 200, 50_000_000
OPINIONS = ("fun", "frustrant", "nul")
REASONS = ("la bille", "la caméra", "trop dur", "trop facile", "les niveaux", "le style", "les sons", "ça rame")
KINDS = ("pret", "debut", "chute", "reussite", "abandon", "images", "quitte")
NUMBER_NAMES = ("t", "niveau", "x", "y", "z", "duree", "par_seconde")
SESSION_PATTERN = re.compile(r"[a-z0-9]{8,32}")
FILE_PATTERN = re.compile(r"(v\d{3})/([A-Za-z0-9_.-]+)")
LOCK = threading.Lock()


def parse_head(body: dict[str, object]) -> dict[str, object]:
    session, version = body["session"], body["version"]
    if not isinstance(session, str) or not SESSION_PATTERN.fullmatch(session) or type(version) is not int or not 0 < version < 1000:
        raise ValueError("bad session or version")
    return {"session": session, "version": version}


def parse_line(line: dict[str, object]) -> dict[str, object]:
    if line["kind"] not in KINDS:
        raise ValueError("unknown kind")
    numbers = {name: line[name] for name in NUMBER_NAMES if name in line}
    if not all(type(value) in (int, float) and math.isfinite(value) and abs(value) < 1e6 for value in numbers.values()):
        raise ValueError("not a number")
    return {"kind": line["kind"]} | {name: round(value, 2) for name, value in numbers.items()}


def parse_events(body: dict[str, object]) -> list[dict[str, object]]:
    lines = body["lines"]
    if not isinstance(lines, list) or len(lines) > MAX_LINE_COUNT:
        raise ValueError("bad lines")
    return [parse_head(body) | parse_line(line) for line in lines]


def parse_opinion(body: dict[str, object]) -> list[dict[str, object]]:
    if body["opinion"] not in OPINIONS or not isinstance(body["reasons"], list) or any(reason not in REASONS for reason in body["reasons"]):
        raise ValueError("bad opinion")
    return [parse_head(body) | {"opinion": body["opinion"], "reasons": [reason for reason in REASONS if reason in body["reasons"]]}]


POSTS = {"evenements": ("parties.jsonl", parse_events), "avis": ("avis.jsonl", parse_opinion)}


def save_lines(name: str, lines: list[dict[str, object]]) -> None:
    path = REVIEWS_DIR / name
    with LOCK:
        if path.exists() and path.stat().st_size > MAX_REVIEW_FILE_BYTES:
            raise ValueError("file full")
        with open(path, "a") as file:
            file.write("".join(json.dumps({"at_s": round(time.time())} | line, ensure_ascii=False) + "\n" for line in lines))


class Handler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    timeout = 30

    def log_message(self, *_: object) -> None:
        pass

    def reply(self, status: int, body: bytes = b"", **headers: str) -> None:
        self.send_response(status)
        for name, value in ({"Content-Length": str(len(body)), "X-Robots-Tag": "noindex", "X-Content-Type-Options": "nosniff", "Referrer-Policy": "no-referrer"} | headers).items():
            self.send_header(name.replace("_", "-"), value)
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(body)

    def get_rest(self) -> str | None:
        prefix = f"/j/{os.environ['CLE_DU_LIEN']}/"
        path = self.path.partition("?")[0]
        return path.removeprefix(prefix) if path.startswith(prefix) else None

    def do_GET(self) -> None:
        rest = self.get_rest()
        latest = RELEASES_DIR / "derniere.json"
        if rest == "":
            return self.reply(200, PAGE_PATH.read_bytes(), Content_Type="text/html; charset=utf-8", Cache_Control="no-store")
        if rest == "derniere.json":
            return self.reply(200, latest.read_bytes() if latest.exists() else b'{"version": 0}', Content_Type="application/json", Cache_Control="no-store")
        found = FILE_PATTERN.fullmatch(rest or "")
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
        target = POSTS.get(self.get_rest() or "")
        self.close_connection = True
        if target is None or not length.isdigit() or int(length) > MAX_BODY_BYTES:
            return self.reply(404)
        name, parse = target
        try:
            save_lines(name, parse(json.loads(self.rfile.read(int(length)))))
        except (ValueError, KeyError, TypeError, AttributeError):
            return self.reply(400)
        return self.reply(204)


if __name__ == "__main__":
    mimetypes.add_type("application/wasm", ".wasm")
    http.server.ThreadingHTTPServer(("", 8080), Handler).serve_forever()
