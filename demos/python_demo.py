"""The Python demonstration.  It answers questions from the pages in the web folder, which it opens in a window.

    python demos/python_demo.py                        Show the window
    python demos/python_demo.py --port 8123 --serve    Only answer questions, for a test or another browser

It loads both versions of the package, compiled and ctypes, and the page chooses which one answers."""
import argparse
import importlib
import json
import os
import re
import shutil
import subprocess
import sys
import threading
import time
import timeit
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qsl, urlsplit

WEB = Path(__file__).resolve().parent / "web"
FILES = {"/": "index.html", "/style.css": "style.css", "/app.js": "app.js", "/code.js": "code.js", "/text.json": "text.json"}
TYPES = {".html": "text/html", ".css": "text/css", ".js": "text/javascript", ".json": "application/json"}


def load(implementation):
    """Import another copy of the package.  Each copy has its own classes, so they cannot be mixed."""
    for name in [name for name in sys.modules if name.split(".")[0] == "ultimate_datetime"]:
        del sys.modules[name]
    os.environ["ULTIMATE_DATETIME_IMPLEMENTATION"] = implementation
    return importlib.import_module("ultimate_datetime")


def load_versions():
    try:
        import ultimate_datetime  # noqa: F401
    except ImportError:  # Not installed, so use the project folder
        sys.path.insert(0, str(WEB.parent.parent / "python"))
    versions = {}
    for name in ("compiled", "ctypes"):
        try:
            versions[name] = load(name)
        except ImportError:
            if name == "ctypes":
                raise
    return versions


# The answers ----------------------------------------------------------------------------------------------------
# Each function has the package as its first argument, and the values from the page as text

TOUR = """
meet = LocalDatetime(2019, 7, 23, 10, zone="America/New_York", precision=Precision.MINUTE, uncertainty=1)
meet.to_zone("Europe/London")
meet.to_zone("Asia/Kathmandu")
meet.to_utc()
len(meet.to_bytes())
depart = LocalDatetime(2019, 7, 23, 19, 30, zone="America/New_York", precision=Precision.MINUTE, uncertainty=5)
arrive = LocalDatetime(2019, 7, 24, 7, 35, zone="Europe/London", precision=Precision.MINUTE, uncertainty=5)
arrive - depart
noon = LocalDatetime(2019, 11, 2, 12, zone="America/New_York", precision=Precision.MINUTE, uncertainty=1)
noon + TAIRelDatetime(days=1)
noon + RelCalCoords(days=1)
LocalDatetime(2019, 11, 3, 1, 30, zone="America/New_York")
first = LocalDatetime(2019, 11, 3, 1, 30, zone="America/New_York", occurrence=1)
second = LocalDatetime(2019, 11, 3, 1, 30, zone="America/New_York", occurrence=2)
second - first
LocalDatetime(2019, 3, 10, 2, 30, zone="America/New_York")
LocalDatetime(1870, 5, 15, 4, zone="America/Chicago").to_zone("America/New_York")
CalCoords(2019, 1, 31) + RelCalCoords(months=1)
CalCoords(2019, 1, 31) + RelCalCoords(months=1, end_of_month=NDONM)
CalCoords(2019, 7, 23) - CalCoords(1776, 7, 4)
DateCoords.from_weekday_rule(2019, 11, 4, Weekday.THURSDAY)
holiday = LocalDatetime(2019, 7, 4, zone="America/New_York", precision=Precision.DAY, uncertainty=1)
paris = LocalDatetime(2019, 7, 4, 15, zone="Europe/Paris", precision=Precision.SECOND, uncertainty=1)
holiday.can_equal(paris)
holiday.must_equal(paris)
holiday < paris
holiday.can_be_less(paris)
a = UncertainFloat(10, precision=1, uncertainty=2)
b = UncertainFloat(8, precision=1, uncertainty=1)
a + b
a * b
TAIRelDatetime(hours=3, precision=Precision.MINUTE, uncertainty=1) / TAIRelDatetime(hours=2)
UTCDatetime(1582, 10, 4, 12, precision=Precision.DAY) + RelCalCoords(days=1)
UTCDatetime(1582, 10, 5)
CalCoords(1752, 9, 1, calendar=Calendar.BRITAIN) + RelCalCoords(days=2)
DateCoords(1712, 2, 30, calendar=Calendar.SWEDISH).to_gregorian()
DateCoords(1917, 10, 25, calendar=Calendar.RUSSIA).to_gregorian()
UTCDatetime(2016, 12, 31, 23, 59, 60)
UTCDatetime(2017, 1, 1) - UTCDatetime(2016, 12, 31, 23, 59, 59)
UTCDatetime(2016, 12, 31, 23, 58, 60)
before = UTCDatetime(1964, 3, 31, 23, 59, 59)
UTCDatetime(1964, 4, 1) - before
UTCDatetime(-4_539_999_999, precision=12, uncertainty=5)
UTCDatetime(99_999_999_999, 12, 31, 23, 59, 59, 999_999_999, 999_999_999)
TAIRelDatetime(attoseconds=1)
""".strip().split("\n")

# The dates and uncertainties of the oldest events are approximate
EVENTS = """
UTCDatetime(-13_400_000_000, precision=13, uncertainty=2)
UTCDatetime(-4_539_999_999, precision=12, uncertainty=5)
UTCDatetime(-574_999_999, precision=12, uncertainty=3)
UTCDatetime(-65_999_999, precision=Precision.MEGAYEAR, uncertainty=1)
UTCDatetime(-299_999, precision=9, uncertainty=3)
UTCDatetime(-9499, precision=Precision.CENTURY, uncertainty=5)
UTCDatetime(-2559, precision=Precision.DECADE, uncertainty=3)
UTCDatetime(1450, precision=Precision.YEAR, uncertainty=5)
UTCDatetime(1903, 12, 17, 15, 35, precision=Precision.MINUTE, uncertainty=1)
UTCDatetime(1969, 7, 20, 20, 17, 40, precision=Precision.SECOND, uncertainty=1)
UTCDatetime(2016, 12, 31, 23, 59, 60)
UTCDatetime(2061, 7, 28, precision=Precision.DAY, uncertainty=1)
UTCDatetime(5_000_000_000, precision=Precision.GIGAYEAR, uncertainty=1)
UTCDatetime(99_999_999_999, 12, 31)
""".strip().split("\n")

COMPARISONS = """must_equal may_not_equal can_equal cannot_equal is_equal_midpoint is_not_equal_midpoint is_equal_range is_not_equal_range
must_be_less must_be_greater can_be_less can_be_greater is_less_midpoint is_greater_midpoint must_be_less_or_equal must_be_greater_or_equal
may_be_less_or_equal may_be_greater_or_equal is_less_or_equal_midpoint is_greater_or_equal_midpoint""".split()

CALENDARS = (0, 1, 2, 17520902, 19180131, 19230215)


def names(u):
    return {name: getattr(u, name) for name in u.__all__}


def info(u):
    return {"language": "Python", "implementations": list(VERSIONS), "zones": u.time_zones()}


def tour(u):
    variables, steps = names(u), []
    for code in TOUR:
        try:
            if re.match(r"\w+ = ", code):
                exec(code, variables)
                result, failed = variables[code.split(" = ")[0]], False
            else:
                result, failed = eval(code, variables), False
        except u.DatetimeError as error:
            result, failed = error, True
        steps.append({"code": code, "result": str(result), "failed": failed})
    return {"steps": steps}


def read_local(u, text):
    """The time from the page, and whether it happened twice"""
    *numbers, zone, occurrence = text.split(",")
    *date, precision, uncertainty = map(int, numbers)
    try:
        return u.LocalDatetime(*date, zone=zone, precision=precision, uncertainty=uncertainty), False
    except u.RepeatedTimeError:
        return u.LocalDatetime(*date, zone=zone, precision=precision, uncertainty=uncertainty, occurrence=int(occurrence)), True


def now(u, zone):
    try:
        t = u.LocalDatetime.now(zone, precision=u.Precision.SECOND, uncertainty=1)
    except u.DatetimeError as error:
        return {"error": str(error)}
    return {"time": [t.year, t.month, t.day, t.hour, t.minute, t.second, 0, 1, t.zone, int(t.occurrence or 1)]}


def zones(u, a, zones):
    try:
        time, repeated = read_local(u, a)
    except u.DatetimeError as error:
        return {"error": str(error), "repeated": False}
    cards = []
    for zone in filter(None, zones.split(",")):
        try:
            t = time.to_zone(zone)
        except u.DatetimeError:  # There is no such zone, or it would be before the Big Bang or after the last year
            continue
        cards.append({"zone": t.zone, "hour": t.hour, "minute": t.minute, "second": t.second, "date": str(t.date),
                      "day": (t.date > time.date) - (t.date < time.date), "offset": t.utc_offset.total_seconds(),
                      "saving": t.daylight_saving_minutes})
    return {"utc": str(time.to_utc()), "repeated": repeated, "cards": cards}


def arithmetic(u, a, b, n, unit, next):
    def attempt(function):
        try:
            return {"text": str(function())}
        except (u.DatetimeError, OverflowError) as error:
            return {"error": str(error)}

    def exact():
        if unit in ("months", "years"):
            raise u.DatetimeError("A month or a year has no exact length")
        return start() + (u.TAIRelDatetime(days=7 * n) if unit == "weeks" else u.TAIRelDatetime(**{unit: n}))

    def period():
        end = u.NDONM if next == "1" else u.LDOM
        return start() + (u.RelCalCoords(days=7 * n) if unit == "weeks" else u.RelCalCoords(**{unit: n}, end_of_month=end))

    def start():
        value, repeated["A"] = read_local(u, a)
        return value

    def end():
        value, repeated["B"] = read_local(u, b)
        return value
    n, repeated = int(n), {"A": False, "B": False}
    answer = {"exact": attempt(exact), "period": attempt(period), "exactBetween": attempt(lambda: end() - start()),
              "periodBetween": attempt(lambda: end().cal_coords - start().cal_coords)}
    return {**answer, "repeatedA": repeated["A"], "repeatedB": repeated["B"]}


def compare(u, a, b):
    try:
        a, b = (read_local(u, text)[0].to_utc() for text in (a, b))
    except u.DatetimeError as error:
        return {"error": str(error)}
    return {"a": {"text": str(a), "size": a.uncertainty_seconds()}, "b": {"text": str(b), "size": b.uncertainty_seconds()},
            "difference": (b.tai - a.tai) / 1e18, "tests": [getattr(a, name)(b) for name in COMPARISONS],
            "codes": ["a.%s(b)" % name for name in COMPARISONS]}


def calendar(u, year, month, day, calendar):
    dates = {}
    for i in range(1, 32):
        try:
            dates[i] = u.DateCoords(int(year), int(month), i, calendar=int(calendar))
        except u.DatetimeError:
            pass
    if not dates:
        return {"error": "This month is before the Big Bang or after the last year"}
    date = dates.get(int(day)) or next(iter(dates.values()))

    def on(other):
        try:
            return str(date.to_calendar(other))
        except u.DatetimeError as error:
            return str(error)
    return {"days": [[i, int(value.day_of_week)] for i, value in dates.items()], "day": date.day, "text": str(date),
            "weekday": int(date.day_of_week), "dayOfYear": date.day_of_year, "others": [on(other) for other in CALENDARS]}


def leaps(u):
    result = []
    for year in range(1972, 2030):
        for month, day in ((6, 30), (12, 31)):
            try:
                leap = u.UTCDatetime(year, month, day, 23, 59, 60)
            except u.DatetimeError:  # An ordinary day
                continue
            start = leap - u.TAIRelDatetime(seconds=3)
            times = [start + u.TAIRelDatetime(seconds=n) for n in range(9)]
            result.append({"date": str(leap.cal_coords.date), "year": year, "month": month,
                           "ticks": [[str(t.cal_coords.date), t.hour, t.minute, t.second, round((t - start).total_seconds())] for t in times]})
    return {"leaps": result}


def timeline(u):
    today, events = u.UTCDatetime.now(precision=u.Precision.SECOND, uncertainty=1), []
    for code in EVENTS:
        t = eval(code, names(u))
        years = (t.tai - today.tai) / 1e18 / (365.2425 * 86400)
        events.append({"code": code, "text": str(t), "years": years, "distance": str(today - t if years < 0 else t - today), "tai": str(t.tai)})
    return {"events": events}


def speed(_):
    """The nanoseconds for one operation, for each version"""
    results = {}
    with MEASURING:
        for name, u in VERSIONS.items():
            a = u.UTCDatetime(2019, 7, 23, 10, precision=1, uncertainty=1)
            b, day = a.to_zone("Europe/London"), u.TAIRelDatetime(days=1)
            c = u.UTCDatetime(2020, 1, 1)
            results[name] = [min(timeit.repeat(function, number=1000, repeat=5)) * 1e6 for function in (
                lambda: u.UTCDatetime(2019, 7, 23, 10, 30),
                lambda: u.LocalDatetime(2019, 7, 23, 10, 30, zone="America/New_York"),
                lambda: b.to_zone("Asia/Tokyo"), lambda: a + day, lambda: c - a, lambda: a < c, lambda: str(a))]
    return {"results": results}


def ping(_):
    return {}


ANSWERS = {f.__name__: f for f in (info, tour, now, zones, arithmetic, compare, calendar, leaps, timeline, speed, ping)}
MEASURING = threading.Lock()

# The server and the window --------------------------------------------------------------------------------------


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        url = urlsplit(self.path)
        self.server.stop_at = None  # The page is still there
        if url.path in FILES:
            file = WEB / FILES[url.path]
            return self.reply(200, TYPES[file.suffix], file.read_bytes())
        if not url.path.startswith("/api/"):
            return self.reply(404, "text/plain", b"Not found")
        values = dict(parse_qsl(url.query, keep_blank_values=True))
        self.reply(200, "application/json", self.answer(url.path[5:], values))

    def answer(self, name, values):
        """The answer to a question, as JSON.  launcher.py replaces this."""
        start = time.perf_counter()
        try:
            u = VERSIONS[values.pop("implementation", next(iter(VERSIONS)))]
            answer = ANSWERS[name](u, **values)
        except Exception as error:
            answer = {"problem": "%s: %s" % (type(error).__name__, error)}
        answer["ms"] = (time.perf_counter() - start) * 1000
        return json.dumps(answer).encode()

    def do_POST(self):
        """The page is closing.  Stop soon, unless there is another request, such as when it is reloaded."""
        self.server.stop_at = time.monotonic() + 3
        self.reply(204, "text/plain", b"")

    def reply(self, status, kind, body):
        self.send_response(status)
        self.send_header("Content-Type", kind + "; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *_):
        pass


class Server(ThreadingHTTPServer):
    daemon_threads = True
    request_queue_size = 64  # The usual 5 can be too few for a browser
    stop_at = None


def open_window(address):
    """Use Edge or Chrome to show the page in its own window, or else the usual browser"""
    folders = [os.environ.get(name, "") for name in ("ProgramFiles(x86)", "ProgramFiles", "LocalAppData")]
    browsers = [os.path.join(folder, name) for name in (r"Microsoft\Edge\Application\msedge.exe", r"Google\Chrome\Application\chrome.exe") for folder in folders if folder]
    browsers += ["/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge"]
    browsers += filter(None, map(shutil.which, ("google-chrome", "chromium", "microsoft-edge")))
    for browser in browsers:
        if os.path.isfile(browser):
            subprocess.Popen([browser, "--app=" + address, "--window-size=1240,840"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            return
    webbrowser.open(address)


def main():
    global VERSIONS
    options = read_options("The Python demonstration of Ultimate Datetime")
    VERSIONS = load_versions()
    run(options, Handler)


def read_options(description):
    parser = argparse.ArgumentParser(description=description)
    parser.add_argument("--port", type=int, default=0)
    parser.add_argument("--serve", action="store_true", help="do not open a window")
    return parser.parse_args()


def run(options, handler):
    """Serve the pages until the window closes"""
    server = Server(("127.0.0.1", options.port), handler)
    address = "http://127.0.0.1:%d/" % server.server_address[1]
    print("The demonstration is at %s\nIt stops when you close its window, or press Ctrl+C here." % address, flush=True)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    if not options.serve:
        open_window(address)
    try:
        while options.serve or server.stop_at is None or time.monotonic() < server.stop_at:
            time.sleep(0.2)
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
