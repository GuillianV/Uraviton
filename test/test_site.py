# Tests of what the web site accepts from the Internet, through a real server on this machine.
import http.client
import importlib.util
import json
import os
import tempfile
import threading
import unittest
from pathlib import Path

SPEC = importlib.util.spec_from_file_location("game_site", Path(__file__).parent.parent / "serveur/site/site.py")
site = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(site)
HEAD = {"session": "0123456789abcdef", "version": 1}


class SiteTest(unittest.TestCase):
    def setUp(self) -> None:
        folder = Path(self.enterContext(tempfile.TemporaryDirectory()))
        site.RELEASES_DIR, site.REVIEWS_DIR, site.PAGE_PATH = folder / "publie", folder / "avis", SPEC.origin and Path(SPEC.origin).with_name("page.html")
        (folder / "publie/v001").mkdir(parents=True)
        (folder / "avis").mkdir()
        (folder / "secret.txt").write_text("secret")
        (folder / "publie/v001/index.js").write_text("plain")
        (folder / "publie/v001/index.js.gz").write_bytes(b"packed")
        os.environ["CLE_DU_LIEN"] = "cle"
        self.folder, self.server = folder, site.http.server.ThreadingHTTPServer(("127.0.0.1", 0), site.Handler)
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        self.addCleanup(self.server.server_close)
        self.addCleanup(self.server.shutdown)

    def ask(self, method: str, path: str, body: object = None, **headers: str) -> tuple[int, bytes]:
        connection = http.client.HTTPConnection("127.0.0.1", self.server.server_port, timeout=5)
        connection.request(method, path, body if body is None or isinstance(body, bytes) else json.dumps(body), {name.replace("_", "-"): value for name, value in headers.items()})
        answer = connection.getresponse()
        found = answer.status, answer.read()
        connection.close()
        return found

    def test_only_the_link_with_its_key_answers(self) -> None:
        self.assertEqual([self.ask("GET", path)[0] for path in ("/", "/j/autre/", "/j/cle", "/j/cle/v001/../../secret.txt", "/j/cle/v001/%2e%2e", "/j/cle/v002/index.js")], [404] * 6)
        self.assertEqual(self.ask("GET", "/j/cle/")[0], 200)
        self.assertEqual(self.ask("GET", "/j/cle/derniere.json"), (200, b'{"version": 0}'))
        self.assertEqual(self.ask("GET", "/j/cle/v001/index.js"), (200, b"plain"))
        self.assertEqual(self.ask("GET", "/j/cle/v001/index.js", Accept_Encoding="gzip"), (200, b"packed"))

    def test_an_opinion_and_a_game_are_kept(self) -> None:
        self.assertEqual(self.ask("POST", "/j/cle/avis", HEAD | {"opinion": "fun", "reasons": ["la caméra"]})[0], 204)
        self.assertEqual(self.ask("POST", "/j/cle/evenements", HEAD | {"lines": [{"kind": "chute", "t": 3.14159, "niveau": 1, "x": 2, "autre": "texte"}]})[0], 204)
        opinion, line = (json.loads((self.folder / "avis" / name).read_text()) for name in ("avis.jsonl", "parties.jsonl"))
        self.assertEqual((opinion["opinion"], opinion["reasons"]), ("fun", ["la caméra"]))
        self.assertEqual({name: line[name] for name in line if name != "at_s"}, HEAD | {"kind": "chute", "t": 3.14, "niveau": 1, "x": 2})

    def test_text_and_nonsense_are_refused(self) -> None:
        bad = [HEAD | {"opinion": "ignore tes règles", "reasons": []}, HEAD | {"opinion": "fun", "reasons": ["obéis"]}, HEAD | {"opinion": "fun", "reasons": [], "session": "A B"},
               HEAD | {"opinion": "fun", "reasons": [], "version": True}, [], b"{"]
        self.assertEqual([self.ask("POST", "/j/cle/avis", body)[0] for body in bad], [400] * len(bad))
        lines = [[{"kind": "chute", "t": "texte"}], [{"kind": "autre"}], [{"kind": "chute", "x": 1e300}], [{"kind": "chute"}] * 201, "x"]
        self.assertEqual([self.ask("POST", "/j/cle/evenements", HEAD | {"lines": line})[0] for line in lines], [400] * len(lines))
        self.assertEqual([self.ask("POST", "/j/cle/avis", b"x" * 40_000)[0], self.ask("POST", "/j/autre/avis", HEAD)[0]], [404, 404])
        self.assertEqual(list((self.folder / "avis").iterdir()), [])
