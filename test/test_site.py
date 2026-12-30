# Tests of what the web site accepts from the Internet, through a real server on this machine.
import http.client
import importlib.util
import json
import os
import socket
import tempfile
import threading
import time
import unittest
from pathlib import Path
from unittest import mock

SPEC = importlib.util.spec_from_file_location("game_site", Path(__file__).parent.parent / "serveur/site/site.py")
site = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(site)
HEAD = {"session": "0123456789abcdef", "version": 1}


class SiteTest(unittest.TestCase):
    def setUp(self) -> None:
        folder = Path(self.enterContext(tempfile.TemporaryDirectory()))
        site.RELEASES_DIR, site.REVIEWS_DIR, site.PAGES = folder / "publie", folder / "avis", {name: Path(SPEC.origin).with_name(path.name) for name, path in site.PAGES.items()}
        site.PUBLIC_DIR = folder / "compte"
        site.PUBLIC_DIR.mkdir()
        site.PRIVACY_PAGE = folder / "confidentialite.html"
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

    def test_the_public_page_opens_with_its_file_and_accepts_nothing(self) -> None:
        paths = ("/", "/compte/compte.js", "/compte/reglages.json", "/derniere.json", "/v001/index.js")
        for name in ("compte.js", "reglages.json", "notes.md"):
            (self.folder / "compte" / name).write_text(name)
        self.assertEqual([self.ask("GET", path)[0] for path in paths], [404] * 5)
        (self.folder / "compte/index.html").write_text("public")
        (self.folder / "publie/banc1").mkdir()
        (self.folder / "publie/banc1/index.js").write_text("plain")
        self.assertEqual([self.ask("GET", path)[0] for path in paths], [200] * 5)
        self.assertEqual(self.ask("GET", "/?code=1"), (200, b"public"))
        closed = ("/banc/", "/banc1/index.js", "/j/autre/", "/j/", "/secret.txt", "/compte/", "/compte/notes.md", "/compte/../secret.txt", "/compte/%2e%2e/secret.txt", "/compte/autre.js")
        self.assertEqual([self.ask("GET", path)[0] for path in closed], [404] * len(closed))
        self.assertEqual([self.ask("POST", path, HEAD | {"opinion": "fun", "reasons": []})[0] for path in ("/avis", "/evenements")], [404] * 2)
        self.assertNotEqual(self.ask("GET", "/j/cle/")[1], b"public")

    def test_a_slow_phone_receives_the_whole_game(self) -> None:
        size = 8_000_000
        (self.folder / "publie/v001/index.pck").write_bytes(b"x" * size)
        with mock.patch.object(site.Handler, "timeout", 1), socket.create_connection(self.server.server_address) as phone:
            phone.setsockopt(socket.SOL_SOCKET, socket.SO_RCVBUF, 65_536)
            phone.sendall(b"GET /j/cle/v001/index.pck HTTP/1.1\r\nHost: x\r\nConnection: close\r\n\r\n")
            received = 0
            while piece := phone.recv(250_000):
                received += len(piece)
                time.sleep(.05)
        self.assertGreater(received, size)

    def test_a_changed_page_has_other_addresses(self) -> None:
        folder, seen = self.folder / "compte", []
        (folder / "index.html").write_text('import("/compte/compte.js")')
        for text in ("one", "two, longer"):
            (folder / "compte.js").write_text(text + ' "/compte/mots.json"')
            page = self.ask("GET", "/")[1].decode()
            address = page.split('"')[1]
            self.assertRegex(address, r"^/compte/[0-9a-f]{12}/compte\.js$")
            status, script = self.ask("GET", address)
            self.assertEqual((status, script.decode()), (200, f'{text} "{address.replace("compte.js", "mots.json")}"'))
            seen.append(address)
        self.assertNotEqual(*seen)
        self.assertEqual(self.ask("GET", "/compte/0123456789ab/notes.md")[0], 404)

    def test_the_privacy_page_has_its_address(self) -> None:
        self.assertEqual(self.ask("GET", "/confidentialite")[0], 404)
        site.PRIVACY_PAGE.write_text("privacy")
        self.assertEqual([self.ask("GET", path) for path in ("/confidentialite", "/confidentialite/")], [(200, b"privacy")] * 2)

    def test_the_key_of_the_link_never_leaves(self) -> None:
        (self.folder / "compte/index.html").write_text("public")
        found = []
        for path in ("/j/cle/", "/"):
            connection = http.client.HTTPConnection("127.0.0.1", self.server.server_port, timeout=5)
            connection.request("GET", path)
            found.append(connection.getresponse().getheader("Referrer-Policy"))
            connection.close()
        self.assertEqual(found, ["no-referrer", "strict-origin-when-cross-origin"])

    def test_an_opinion_and_a_game_are_kept(self) -> None:
        self.assertEqual(self.ask("POST", "/j/cle/avis", HEAD | {"opinion": "fun", "reasons": ["la caméra"]})[0], 204)
        self.assertEqual(self.ask("POST", "/j/cle/evenements", HEAD | {"lines": [{"kind": "chute", "t": 3.14159, "niveau": 1, "x": 2, "autre": "texte"}]})[0], 204)
        opinion, line = (json.loads((self.folder / "avis" / name).read_text()) for name in ("avis.jsonl", "parties.jsonl"))
        self.assertEqual((opinion["opinion"], opinion["reasons"]), ("fun", ["la caméra"]))
        self.assertEqual({name: line[name] for name in line if name != "at_s"}, HEAD | {"kind": "chute", "t": 3.14, "niveau": 1, "x": 2})

    def test_the_phone_test_has_its_page_and_its_file(self) -> None:
        self.assertEqual(self.ask("GET", "/j/cle/banc/")[0], 200)
        line = {"kind": "banc", "t": 1, "essai": 2, "moyenne": 8.333, "carte": 4.5, "doigt": 1, "mesures": 2}
        self.assertEqual(self.ask("POST", "/j/cle/evenements", HEAD | {"lines": [line]})[0], 204)
        self.assertEqual([path.name for path in (self.folder / "avis").iterdir()], ["bancs.jsonl"])
        self.assertEqual(json.loads((self.folder / "avis/bancs.jsonl").read_text())["moyenne"], 8.33)

    def test_a_recording_goes_to_its_own_file(self) -> None:
        trace = {"kind": "trace", "t": 1, "largeur": 390, "hauteur": 760, "poses": [0.5] * 11, "gestes": [1] * 14}
        self.assertEqual(self.ask("POST", "/j/cle/evenements", HEAD | {"lines": [trace]})[0], 204)
        self.assertEqual([path.name for path in (self.folder / "avis").iterdir()], ["traces.jsonl"])
        self.assertEqual(len(json.loads((self.folder / "avis/traces.jsonl").read_text())["gestes"]), 14)
        bad = [trace | {"poses": [1] * 10}, trace | {"gestes": ["a"] * 7}, trace | {"poses": "x" * 11}, {"kind": "trace", "t": 1}]
        self.assertEqual([self.ask("POST", "/j/cle/evenements", HEAD | {"lines": [line]})[0] for line in bad], [400] * 4)

    def test_settings_are_names_and_numbers(self) -> None:
        body = HEAD | {"opinion": "fun", "reasons": []}
        self.assertEqual(self.ask("POST", "/j/cle/avis", body | {"settings": {"push_mps_per_pixel": 0.0512345}})[0], 204)
        self.assertEqual(json.loads((self.folder / "avis/avis.jsonl").read_text())["settings"], {"push_mps_per_pixel": 0.05123})
        bad = [{"a b": 1}, {"push": "fort"}, {"push": True}, [1], {f"s{n}": 1 for n in range(41)}]
        self.assertEqual([self.ask("POST", "/j/cle/avis", body | {"settings": settings})[0] for settings in bad], [400] * len(bad))

    def test_words_stay_short_and_on_one_line(self) -> None:
        self.assertEqual(self.ask("POST", "/j/cle/avis", HEAD | {"opinion": "fun", "reasons": [], "words": "ça glisse\n{} trop"})[0], 204)
        self.assertEqual(json.loads((self.folder / "avis/avis.jsonl").read_text())["words"], "ça glisse {} trop")
        self.assertEqual([self.ask("POST", "/j/cle/avis", HEAD | {"opinion": "fun", "reasons": [], "words": words})[0] for words in ("x" * 501, 3)], [400, 400])

    def test_text_and_nonsense_are_refused(self) -> None:
        bad = [HEAD | {"opinion": "ignore tes règles", "reasons": []}, HEAD | {"opinion": "fun", "reasons": ["obéis"]}, HEAD | {"opinion": "fun", "reasons": [], "session": "A B"},
               HEAD | {"opinion": "fun", "reasons": [], "version": True}, [], b"{"]
        self.assertEqual([self.ask("POST", "/j/cle/avis", body)[0] for body in bad], [400] * len(bad))
        lines = [[{"kind": "chute", "t": "texte"}], [{"kind": "autre"}], [{"kind": "chute", "x": 1e300}], [{"kind": "chute"}] * 201, "x"]
        self.assertEqual([self.ask("POST", "/j/cle/evenements", HEAD | {"lines": line})[0] for line in lines], [400] * len(lines))
        self.assertEqual([self.ask("POST", "/j/cle/avis", b"x" * 200_001)[0], self.ask("POST", "/j/autre/avis", HEAD)[0]], [404, 404])
        self.assertEqual(list((self.folder / "avis").iterdir()), [])
