"""Put the demonstration in JavaScript in a folder, as a web page that needs no other program.

    python demos/make_site.py build/site            Make it
    python demos/make_site.py build/site --open     Make it, and show it in a browser

javascript/build.sh must make javascript/src/library.js first.  A browser only runs the page from a web server, and not from a file, so
--open starts one on this computer."""
import functools
import hashlib
import http.server
import json
import shutil
import sys
import threading
import webbrowser
from pathlib import Path

HERE = Path(__file__).resolve().parent
PACKAGE = HERE.parent / "javascript" / "src"
FILES = ["index.html", "app.js", "code.js", "style.css", "text.json", "javascript_demo.js", "ultimate-datetime/index.js", "ultimate-datetime/native.js",
         "ultimate-datetime/library.js", "manifest.webmanifest", "install.js", "icon.svg", "icon-180.png", "icon-192.png", "icon-512.png"]
LOAD = """<script type="module">
  import { answer } from "./javascript_demo.js";
  window.answerHere = answer; // app.js asks this, and not a program
  for (const name of ["code.js", "app.js"]) document.body.append(Object.assign(document.createElement("script"), { src: name, async: false }));
</script>
<script type="module" src="install.js"></script>"""
HEAD = """<meta name="description" content="Time zones, calendars, leap seconds and uncertain times, from the Big Bang to the year 100 billion">
<meta name="theme-color" content="#1b2a41">
<link rel="manifest" href="manifest.webmanifest">
<link rel="apple-touch-icon" href="icon-180.png">
"""


def make(folder):
    folder = Path(folder)
    if not (PACKAGE / "library.js").is_file():
        sys.exit("Run javascript/build.sh first")
    (folder / "ultimate-datetime").mkdir(parents=True, exist_ok=True)
    for name in ("app.js", "code.js", "style.css", "text.json", "javascript_demo.js"):
        shutil.copy(HERE / "web" / name, folder / name)
    for name in ("index.js", "native.js", "library.js"):
        shutil.copy(PACKAGE / name, folder / "ultimate-datetime" / name)
    for name in ("manifest.webmanifest", "install.js", "icon.svg", "icon-180.png", "icon-192.png", "icon-512.png"):
        shutil.copy(HERE / "web" / "install" / name, folder / name)
    page = (HERE / "web" / "index.html").read_text(encoding="utf-8")
    scripts = '<script src="code.js"></script>\n<script src="app.js"></script>'
    assert page.count(scripts) == 1
    foot = "to one attosecond</p>"
    assert page.count(foot) == 1
    page = page.replace(foot, foot + '\n  <p class="foot"><a href="https://github.com/JayDweck/Ultimate-Datetime">About this project</a></p>')
    icon = '<link rel="icon" href="data:,">'
    assert page.count(icon) == 1
    page = page.replace("<title>", HEAD + "<title>").replace(icon, '<link rel="icon" href="icon.svg">')
    (folder / "index.html").write_text(page.replace(scripts, LOAD), encoding="utf-8")
    # sw.js keeps a copy of these files.  It changes when any of them does, which is how a browser knows to get them again.
    worker, version = (HERE / "web" / "install" / "sw.js").read_text(encoding="utf-8"), hashlib.sha256()
    for name in FILES:
        version.update((folder / name).read_bytes())
    assert worker.count('"VERSION"') == worker.count('["FILES"]') == 1
    worker = worker.replace('"VERSION"', '"%s"' % version.hexdigest()[:16]).replace('["FILES"]', json.dumps(["./", *FILES]))
    (folder / "sw.js").write_text(worker, encoding="utf-8")


class Handler(http.server.SimpleHTTPRequestHandler):
    # Windows can have another type for .js, which browsers then refuse
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, ".js": "text/javascript", ".json": "application/json", ".webmanifest": "application/manifest+json"}

    def log_message(self, *_):
        pass


class Server(http.server.ThreadingHTTPServer):
    def handle_error(self, *arguments):
        if not isinstance(sys.exc_info()[1], ConnectionError):  # A browser can stop a download when it leaves a page
            super().handle_error(*arguments)


def serve(folder, handler=Handler):
    """Serve a folder on this computer only.  Returns the server and its address."""
    server = Server(("127.0.0.1", 0), functools.partial(handler, directory=str(folder)))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server, "http://127.0.0.1:%d/" % server.server_port


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    make(sys.argv[1])
    print("Made", sys.argv[1])
    if "--open" in sys.argv:
        _, address = serve(sys.argv[1])
        webbrowser.open(address)
        input("It is at %s\nPress Enter to stop. " % address)
