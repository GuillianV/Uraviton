# Does what the game keeps under /j/KEY/v021/ show at another path of the same site, and at another site? python espace/developpeur/sondes/meme_adresse.py (5 s)
# Real browser, small pages in place of the game: same store as Godot's user:// (IndexedDB "/userfs", "FILE_DATA").
import http.server
import threading

from playwright.sync_api import sync_playwright

WRITE = """() => new Promise(done => { const ask = indexedDB.open('/userfs', 21);
  ask.onupgradeneeded = () => ask.result.createObjectStore('FILE_DATA');
  ask.onsuccess = () => { const work = ask.result.transaction('FILE_DATA', 'readwrite');
    work.objectStore('FILE_DATA').put('18.12', 'memoire.json'); work.oncomplete = () => { ask.result.close(); done(); }; }; })"""
READ = """() => new Promise(done => { const ask = indexedDB.open('/userfs', 21);
  ask.onupgradeneeded = () => ask.result.createObjectStore('FILE_DATA');
  ask.onsuccess = () => { const get = ask.result.transaction('FILE_DATA').objectStore('FILE_DATA').get('memoire.json');
    get.onsuccess = () => { ask.result.close(); done(get.result ?? 'rien'); }; }; })"""


class Page(http.server.BaseHTTPRequestHandler):
    def log_message(self, *_: object) -> None:
        pass

    def do_GET(self) -> None:
        body = b"<iframe src='/v022/'></iframe>" if self.path == "/" else b"<p>jeu</p>"
        self.send_response(200)
        self.send_header("Content-Type", "text/html")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Page)
threading.Thread(target=server.serve_forever, daemon=True).start()
port = server.server_port
with sync_playwright() as play:
    browser = play.chromium.launch(executable_path="/usr/bin/chromium", args=["--no-sandbox"])
    page = browser.new_page()
    page.goto(f"http://localhost:{port}/j/cle/v021/")
    page.evaluate(WRITE)
    page.goto(f"http://localhost:{port}/")
    print("même site, sans clé, jeu dans la page :", page.frames[1].evaluate(READ))
    page.goto(f"http://jeu.localhost:{port}/")
    print("autre sous-domaine :", page.evaluate(READ))
    browser.close()
