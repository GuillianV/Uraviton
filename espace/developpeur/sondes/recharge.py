import functools, http.server, threading, sys
from playwright.sync_api import sync_playwright
site=sys.argv[1]
class Q(http.server.SimpleHTTPRequestHandler):
    def log_message(self,*a): pass
s=http.server.ThreadingHTTPServer(("127.0.0.1",0),functools.partial(Q,directory=site)); threading.Thread(target=s.serve_forever,daemon=True).start()
u=f"http://127.0.0.1:{s.server_port}/index.html"
with sync_playwright() as p:
    b=p.chromium.launch(executable_path="/usr/bin/chromium",args=["--no-sandbox","--use-angle=swiftshader","--enable-unsafe-swiftshader"])
    for wait in (100,300):
        page=b.new_context(viewport={"width":390,"height":844}).new_page()
        page.on("console",lambda l: print("console",l.text[:200]) if l.type=="error" else None)
        for query,label in (("?change","première page"),("","rechargée"),("","rechargée encore")):
            page.goto(u+query); page.wait_for_function("window.trouve !== undefined",timeout=60000)
            print(f"attente {wait} ms | {label}: trouvé {page.evaluate('trouve')}, après {page.evaluate('apres')}",flush=True)
            page.wait_for_timeout(wait)
    b.close()
