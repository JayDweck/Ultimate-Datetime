"""Start the demonstrations, and check that every language gives the same answers and that the pages work.

    python demos/test_demos.py                 Test every language that is installed
    python demos/test_demos.py python cpp      Test some: python, r, cpp or julia, which must then be there

Build the C++ one first: see README.md.  The pages need Edge or Chrome, and are skipped without one unless
DEMO_BROWSER is set to required."""
import concurrent.futures
import json
import math
import os
import random
import re
import shutil
import socket
import subprocess
import sys
import tempfile
import time
import urllib.parse
import urllib.request
from pathlib import Path

HERE = Path(__file__).resolve().parent
TEXT = json.loads((HERE / "web" / "text.json").read_text(encoding="utf-8"))
STEPS = sum(len(chapter) - 1 for chapter in TEXT["tour"])
ZONES = ["America/New_York", "Europe/London", "Asia/Kolkata", "Australia/Lord_Howe", "Etc/UTC", "Africa/Monrovia", "Pacific/Apia"]
UNITS = ["seconds", "minutes", "hours", "days", "weeks", "months", "years"]
PAGES = ["tour", "zones", "arithmetic", "uncertainty", "calendars", "leaps", "timeline", "speed"]


JULIA_ERRORS = {"Before / after specification": "The clocks went back, so this local time happened twice",
                "is within a skipped period": "The clocks went forward and skipped this local time"}


def find_program(language):
    if language == "python":
        return [sys.executable, str(HERE / "python_demo.py")]
    if language == "cpp":
        build = HERE.parent / "build" / "demos"
        found = [path for path in (build / "Release" / "cpp_demo.exe", build / "Release" / "cpp_demo") if path.is_file()]
        return [str(found[0])] if found else None
    if language == "julia":
        path = shutil.which("julia")
        return [path, "--startup-file=no", str(HERE / "julia_demo.jl")] if path else None
    installed = sorted(Path(os.environ.get("ProgramFiles", "/none")).glob("R/R-*/bin/Rscript.exe"))
    path = shutil.which("Rscript") or (str(installed[-1]) if installed else None)
    return [path, str(HERE / "r_demo.R")] if path else None


class Demo:
    def __init__(self, language, program):
        with socket.socket() as s:
            s.bind(("127.0.0.1", 0))
            self.port = s.getsockname()[1]
        self.language = language
        self.log = tempfile.TemporaryFile()
        self.process = subprocess.Popen(program + ["--port", str(self.port), "--serve"], stdout=self.log, stderr=self.log)
        self.address = "http://127.0.0.1:%d/" % self.port + ("custom/ultimate_datetime/" if language == "r" else "")

    def wait(self):
        for _ in range(300):
            try:
                return self.ask("ping")
            except OSError:
                if self.process.poll() is not None:
                    break
                time.sleep(0.2)
        self.log.seek(0)
        sys.exit("%s did not start:\n%s" % (self.language, self.log.read().decode("utf-8", "replace")))

    def stop(self):
        if sys.platform == "win32":  # Rscript starts another program, which must also stop
            subprocess.run(["taskkill", "/F", "/T", "/PID", str(self.process.pid)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        else:
            self.process.kill()
        self.process.wait()

    def ask(self, question, **values):
        url = self.address + "api/" + question + ("?" + urllib.parse.urlencode(values) if values else "")
        with urllib.request.urlopen(url, timeout=60) as reply:
            answer = json.loads(reply.read().decode("utf-8"))
        assert answer.pop("ms") >= 0
        if "problem" in answer:
            sys.exit("%s cannot answer %s: %s" % (self.language, url, answer["problem"]))
        return answer


def questions(count, r):
    """Random questions, some of which have wrong or extreme values"""
    def time_text():
        kind = r.random()
        year = r.choice([r.randint(1900, 2100), r.randint(1960, 1973), r.randint(-3000, 4000), r.randint(-13 * 10**9, 99_999_999_999)])
        parts = [year, r.randint(1, 12), r.randint(1, 28), r.randint(0, 23), r.randint(0, 59), r.randint(0, 59)]
        if kind < .25:  # When clocks change
            parts = [2019, *r.choice([(11, 3), (3, 10), (10, 27), (3, 31), (4, 7), (10, 6)]), r.randint(0, 3), r.choice([0, 30, 59]), 0]
        elif kind < .3:
            parts = [2016, 12, 31, 23, 59, r.randint(58, 60)]
        elif kind < .4:
            parts[r.randrange(6)] = r.choice([-1, 0, 13, 32, 60, 255, 256, 1000, -1000, 10**12, -10**12])
        elif kind < .43:
            parts[0] = r.choice([99_999_999_999, -13_798_000_000, -13_900_000_000])
        precision = r.choice([[99, 0], [99, 0], [1, 5], [0, 1], [3, 1], [5, 3], [12, 5], [2, 0], [-3, 7], [99, 5], [1, 60], [1, -1000]])
        zone = r.choice(ZONES) if r.random() < .97 else r.choice(["Nowhere", "", "Z" * 60])
        return ",".join(map(str, parts + precision + [zone, r.randint(1, 2)]))
    result = [("tour", {}), ("leaps", {}), ("info", {})]
    for _ in range(count):
        result.append(("zones", {"a": time_text(), "zones": ",".join(ZONES + ["Nowhere"])}))
        result.append(("compare", {"a": time_text(), "b": time_text()}))
        n = r.choice([r.randint(-40, 40), r.randint(-10**4, 10**4), r.randint(-10**11, 10**11), 0])
        result.append(("arithmetic", {"a": time_text(), "b": time_text(), "n": n, "unit": r.choice(UNITS), "next": r.randint(0, 1)}))
        year, month = r.choice([(r.randint(1500, 2100), r.randint(1, 12)), (r.randint(-10**10, 10**10), 2), (1752, 9), (1712, 2), (1700, 2), (1923, 2), (1918, 2), (0, 1)])
        result.append(("calendar", {"year": year, "month": month, "day": r.randint(1, 31), "calendar": r.choice([0, 1, 2, 17520902, 19180131, 19230215])}))
    return result


def simplify(value, name=""):
    """Leave out what is meant to be different: the code, and how to say which of two times it is"""
    if isinstance(value, dict):
        return {key: simplify(item, key) for key, item in value.items() if key not in ("code", "codes", "language", "implementations")}
    if isinstance(value, list):
        return [simplify(item, name) for item in value]
    if isinstance(value, bool) or not isinstance(value, (int, float, str)):
        return value
    if isinstance(value, str):
        value = value.lower() if value in ("True", "False", "TRUE", "FALSE") else value
        for part, meaning in JULIA_ERRORS.items():
            if part in value:
                return meaning
        # The other languages explain more than Julia, which prints the text of the C library
        return re.sub(r"\.  (Use occurrence|The largest uncertainty).*", "", value)
    return float(value)


def same(a, b):
    if isinstance(a, float) and isinstance(b, float):
        return math.isclose(a, b, rel_tol=1e-9, abs_tol=1e-6)
    if isinstance(a, dict) and isinstance(b, dict):
        return a.keys() == b.keys() and all(same(a[key], b[key]) for key in a)
    if isinstance(a, list) and isinstance(b, list):
        return len(a) == len(b) and all(map(same, a, b))
    return type(a) is type(b) and a == b


def find_browser():
    folders = [os.environ.get(name, "") for name in ("ProgramFiles(x86)", "ProgramFiles")]
    paths = [Path(f) / name for f in folders if f for name in ("Microsoft/Edge/Application/msedge.exe", "Google/Chrome/Application/chrome.exe")]
    paths += map(Path, filter(None, map(shutil.which, ("google-chrome", "chromium", "microsoft-edge"))))
    return next((str(path) for path in paths if path.is_file()), None)


def check_page(browser, demo, page):
    """Open a page and press all of its buttons.  Return a problem or None."""
    profile = tempfile.mkdtemp()
    try:
        command = [browser, "--headless=new", "--disable-gpu", "--no-first-run", "--no-sandbox", "--user-data-dir=" + profile, "--window-size=1240,840",
                   "--virtual-time-budget=60000", "--dump-dom", demo.address + "#%s/test" % page]
        html = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=120).stdout.decode("utf-8", "replace")
    finally:
        shutil.rmtree(profile, ignore_errors=True)
    problem = re.search('data-problem="([^"]*)"', html)
    if problem:
        return problem.group(1)
    if 'data-ready="%s"' % page not in html:
        return "the page did not finish: " + re.sub(r"\s+", " ", re.sub(r"<style.*?</style>|<[^>]*>", " ", html, flags=re.S))[:300]
    return "a value is missing" if re.search(r">[^<]*\b(undefined|NaN)\b", html.split("<main")[1]) else None


def main():
    chosen = sys.argv[1:] or ["python", "r", "cpp", "julia"]
    programs = {language: find_program(language) for language in chosen}
    for language in [language for language, program in programs.items() if program is None]:
        if sys.argv[1:]:
            sys.exit("%s was not found" % language)
        print("%s: skipped, since it was not found" % language)
        del programs[language]
    demos = [Demo(language, program) for language, program in programs.items()]
    failures = 0
    try:
        for demo in demos:
            demo.wait()
        ways = [(demo.language, demo, {}) for demo in demos]
        python = next((demo for demo in demos if demo.language == "python"), None)
        if python:
            versions = python.ask("info")["implementations"]
            ways = [("python, " + v, python, {"implementation": v}) for v in versions] + [way for way in ways if way[1] is not python]
        seed = int(os.environ.get("DEMO_SEED", 1))
        asked = questions(int(os.environ.get("DEMO_COUNT", 60)), random.Random(seed))
        with concurrent.futures.ThreadPoolExecutor(len(ways)) as pool:
            answers = list(pool.map(lambda way: [simplify(way[1].ask(name, **values, **way[2])) for name, values in asked], ways))
        for (name, _, _), other in zip(ways[1:], answers[1:]):
            for question, one, two in zip(asked, answers[0], other):
                if not same(one, two):
                    failures += 1
                    if failures <= 10:
                        print("DIFFERENT: %s\n  %s: %s\n  %s: %s" % (question, ways[0][0], json.dumps(one)[:1500], name, json.dumps(two)[:1500]))
        print("%d questions, answered by: %s" % (len(asked), "; ".join(way[0] for way in ways)))
        for demo in demos:  # These depend on the clock
            events, now = demo.ask("timeline")["events"], demo.ask("now", zone="Asia/Tokyo")["time"]
            assert len(events) == len(TEXT["events"]) and now[8] == "Asia/Tokyo" and abs(now[0] - time.gmtime().tm_year) <= 1
            assert [round(e["years"]) for e in events[:3]] == [round(e["years"]) for e in demos[0].ask("timeline")["events"][:3]]
            assert [(e["text"], e["tai"]) for e in events] == [(e["text"], e["tai"]) for e in demos[0].ask("timeline")["events"]]
            for name in ("index.html", "style.css", "app.js", "text.json"):
                with urllib.request.urlopen(demo.address + name.replace("index.html", ""), timeout=60) as reply:
                    if reply.read() != (HERE / "web" / name).read_bytes():
                        failures += 1
                        print("%s sent a different %s" % (demo.language, name))
            assert len(demo.ask("tour")["steps"]) == STEPS and "error" in demo.ask("now", zone="Nowhere")
        browser = find_browser()
        if browser is None:
            if os.environ.get("DEMO_BROWSER") == "required":
                sys.exit("No browser was found")
            print("The pages were not tested, since there is no browser")
        else:
            checks = [(demo, page) for demo in demos for page in PAGES if page != "speed" or demo is python]
            with concurrent.futures.ThreadPoolExecutor(min(6, os.cpu_count() or 2)) as pool:
                for (demo, page), problem in zip(checks, pool.map(lambda check: check_page(browser, *check), checks)):
                    if problem:
                        failures += 1
                        print("%s, page %s: %s" % (demo.language, page, problem))
            print("%d pages opened, and all of their buttons pressed" % len(checks))
        for demo in demos:
            if demo.process.poll() is not None:
                failures += 1
                demo.log.seek(0)
                print("%s stopped with the code %#x:\n%s" % (demo.language, demo.process.returncode & 0xFFFFFFFF, demo.log.read().decode("utf-8", "replace")))
    finally:
        for demo in demos:
            demo.stop()
    sys.exit("%d failures" % failures if failures else 0)


if __name__ == "__main__":
    main()
