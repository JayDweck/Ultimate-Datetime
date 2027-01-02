"""Check that the web page in JavaScript gives the same answers as the Python demonstration, and that its pages work, also on a
phone and without the internet.

    python demos/test_site.py

It needs javascript/src/library.js, the Python package, and Edge or Chrome."""
import concurrent.futures
import html
import json
import os
import random
import re
import shutil
import subprocess
import sys
import tempfile
import threading
from pathlib import Path

import make_site
from test_demos import PAGES, Demo, check_page, find_browser, questions, same, simplify

ASK = """<!DOCTYPE html><meta charset="utf-8"><body><script type="module">
  import { answer } from "./javascript_demo.js";
  const questions = await (await fetch("questions.json")).json();
  const pre = document.createElement("pre");
  pre.textContent = JSON.stringify(questions.map(([name, values]) => answer(name, values)));
  document.body.append(pre);
</script>"""

# Show every page in a frame as wide as a phone.  Then wait until the browser has its copy, tell the server to stop answering, and open them again.
PHONE = """<!DOCTYPE html><meta charset="utf-8"><body><iframe style="width: 360px; height: 740px; border: 0"></iframe><script type="module">
  const frame = document.querySelector("iframe"), pause = () => new Promise(resolve => setTimeout(resolve, 50)), problems = [];
  const report = text => fetch("report", { method: "POST", body: text });
  async function show(name, when) {
    frame.src = "about:blank";
    while (frame.contentWindow.location.href !== "about:blank") await pause();
    frame.src = "index.html#" + name;
    for (let i = 0; i < 400; i++) {
      await pause();
      const body = frame.contentDocument?.body;
      if (body?.dataset.problem) return problems.push(`${name}, ${when}: ${body.dataset.problem}`);
      if (body?.dataset.ready !== name) continue;
      const wide = [...body.querySelectorAll("main *")].filter(item => !item.closest(".source") && item.getBoundingClientRect().right > 361);
      if (wide.length) problems.push(`${name}, ${when}: too wide for a phone: ${wide[0].outerHTML.slice(0, 200)}`);
      return;
    }
    problems.push(`${name}, ${when}: the page did not finish`);
  }
  try {
    for (const name of PAGES) await show(name, "with the internet");
    await navigator.serviceWorker.ready;
    await report("offline");
    if (await fetch("text.json?" + Math.random(), { cache: "no-store" }).then(answer => !answer.ok, () => true)) problems.push("The saved copy does not answer");
    if (await fetch("nothing.json").then(() => true, () => false)) problems.push("The server still answers");
    for (const name of PAGES) await show(name, "without the internet");
  } catch (error) { problems.push(String(error)); }
  await report(JSON.stringify(problems));
</script>"""


def check_phone(browser, folder, pages):
    """Return a list of problems"""
    (folder / "phone.html").write_text(PHONE.replace("PAGES", json.dumps(pages)), encoding="utf-8")
    offline, finished, result = threading.Event(), threading.Event(), []

    class Handler(make_site.Handler):
        def do_GET(self):
            if offline.is_set():
                self.close_connection = True  # Without an answer, as if there were no server
            else:
                super().do_GET()

        def do_POST(self):
            body = self.rfile.read(int(self.headers["Content-Length"])).decode("utf-8")
            if body == "offline":
                offline.set()
            else:
                result.extend(json.loads(body))
                finished.set()
            self.send_response(204)
            self.end_headers()

    server, address = make_site.serve(folder, Handler)
    profile = tempfile.mkdtemp()
    program = subprocess.Popen([browser, "--headless=new", "--disable-gpu", "--no-first-run", "--no-sandbox", "--user-data-dir=" + profile, "--remote-debugging-port=0", address + "phone.html"],
                               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        return result if finished.wait(90) else ["The browser did not finish" + (" without the internet" if offline.is_set() else "")]
    finally:
        program.terminate()
        program.wait()
        server.shutdown()
        shutil.rmtree(profile, ignore_errors=True)


def check(browser, address, page):
    """The test makes the clock of the browser run faster, so its time can end while the library is still loading.  Then try again."""
    for _ in range(4):
        problem = check_page(browser, address, page)
        loading = problem and "the page did not finish" in problem and ("window.answerHere" in problem or problem.endswith(": "))  # Or the browser did not start
        if not loading:
            break
    return problem


def main():
    browser = find_browser() or sys.exit("This needs Edge or Chrome")
    folder, profile, failures = Path(tempfile.mkdtemp()), tempfile.mkdtemp(), 0
    python = Demo("python")
    try:
        make_site.make(folder)
        asked = questions(int(os.environ.get("DEMO_COUNT", 300)), random.Random(int(os.environ.get("DEMO_SEED", 1))))
        asked = [(name, {key: str(value) for key, value in values.items()}) for name, values in asked]
        (folder / "questions.json").write_text(json.dumps(asked), encoding="utf-8")
        (folder / "ask.html").write_text(ASK, encoding="utf-8")
        server, address = make_site.serve(folder)
        python.start()
        command = [browser, "--headless=new", "--disable-gpu", "--no-first-run", "--no-sandbox", "--user-data-dir=" + profile, "--virtual-time-budget=60000", "--dump-dom", address + "ask.html"]
        for _ in range(5):  # As in check
            page = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=120).stdout.decode("utf-8", "replace")
            found = re.search("<pre>(.*)</pre>", page, re.S)
            if found:
                break
        else:
            sys.exit("The browser did not answer: " + page[:500])
        for (name, values), answer in zip(asked, json.loads(html.unescape(found.group(1))), strict=True):
            answer.pop("ms")
            expected = python.question(name, **values)
            if "problem" in answer or not same(simplify(answer), simplify(expected)):
                failures += 1
                if failures <= 10:
                    print("DIFFERENT %s %s\n  javascript %s\n  python     %s" % (name, values, json.dumps(answer, ensure_ascii=False)[:700], json.dumps(expected, ensure_ascii=False)[:700]))
        print("%d questions, %d different" % (len(asked), failures))
        pages = [page for page in PAGES if page != "speed"]  # Only Python has two versions to compare
        with concurrent.futures.ThreadPoolExecutor(3) as pool:
            for page, problem in zip(pages, pool.map(lambda page: check(browser, address, page), pages)):
                if problem:
                    failures += 1
                    print("FAILED page %s: %s" % (page, problem))
        print("%d pages opened, and all of their buttons pressed" % len(pages))
        server.shutdown()
        problems = check_phone(browser, folder, pages)
        for problem in problems:
            print("FAILED on a phone: " + problem)
        failures += len(problems)
        print("%d pages opened on a phone, with and without the internet" % len(pages))
    finally:
        python.stop()
        shutil.rmtree(folder, ignore_errors=True)
        shutil.rmtree(profile, ignore_errors=True)
    sys.exit(bool(failures))


if __name__ == "__main__":
    main()
