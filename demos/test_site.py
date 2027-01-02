"""Check that the web page in JavaScript gives the same answers as the Python demonstration, and that its pages work.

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
    finally:
        python.stop()
        shutil.rmtree(folder, ignore_errors=True)
        shutil.rmtree(profile, ignore_errors=True)
    sys.exit(bool(failures))


if __name__ == "__main__":
    main()
