"""Put the demonstration in JavaScript in a folder, as a web page that needs no other program.

    python demos/make_site.py build/site            Make it
    python demos/make_site.py build/site --open     Make it, and show it in a browser

javascript/build.sh must make javascript/src/library.js first.  A browser only runs the page from a web server, and not from a file, so
--open starts one on this computer."""
import functools
import http.server
import shutil
import sys
import threading
import webbrowser
from pathlib import Path

HERE = Path(__file__).resolve().parent
PACKAGE = HERE.parent / "javascript" / "src"
LOAD = """<script type="module">
  import { answer } from "./javascript_demo.js";
  window.answerHere = answer; // app.js asks this, and not a program
  for (const name of ["code.js", "app.js"]) document.body.append(Object.assign(document.createElement("script"), { src: name, async: false }));
</script>"""


def make(folder):
    folder = Path(folder)
    if not (PACKAGE / "library.js").is_file():
        sys.exit("Run javascript/build.sh first")
    (folder / "ultimate-datetime").mkdir(parents=True, exist_ok=True)
    for name in ("app.js", "code.js", "style.css", "text.json", "javascript_demo.js"):
        shutil.copy(HERE / "web" / name, folder / name)
    for name in ("index.js", "native.js", "library.js"):
        shutil.copy(PACKAGE / name, folder / "ultimate-datetime" / name)
    page = (HERE / "web" / "index.html").read_text(encoding="utf-8")
    scripts = '<script src="code.js"></script>\n<script src="app.js"></script>'
    assert page.count(scripts) == 1
    foot = "to one attosecond</p>"
    assert page.count(foot) == 1
    page = page.replace(foot, foot + '\n  <p class="foot"><a href="https://github.com/JayDweck/Ultimate-Datetime">About this project</a></p>')
    page = page.replace("<title>", '<meta name="description" content="Time zones, calendars, leap seconds and uncertain times, from the Big Bang to the year 100 billion">\n<title>')
    (folder / "index.html").write_text(page.replace(scripts, LOAD), encoding="utf-8")


class Handler(http.server.SimpleHTTPRequestHandler):
    # Windows can have another type for .js, which browsers then refuse
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, ".js": "text/javascript", ".json": "application/json"}

    def log_message(self, *_):
        pass


def serve(folder):
    """Serve a folder on this computer only.  Returns the server and its address."""
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Handler, directory=str(folder)))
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
