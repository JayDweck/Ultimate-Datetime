"""Run the code that the demonstrations show, and check that each result is the one beside it.

    python demos/test_code.py                 Test every language that is installed
    python demos/test_code.py python r        Test some: c, cpp, csharp, python, r or julia, which must then be there

This is for people who change web/code.js.  The demonstrations only show the code, and never run it.  It needs Edge or Chrome, as
code.js is for a browser, and GCC or Clang for C and C++."""
import concurrent.futures
import html
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from launcher import LANGUAGES, Missing, Program
from test_demos import find_browser

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parent
NEW_YORK, ROME = "America/New_York", "Europe/Rome"


def arithmetic(a, b, n, unit, end_of_month=0):
    return "arithmetic", "arithmetic", {"a": a, "b": b, "n": n, "unit": unit, "next": end_of_month}


# The page, the question that it asks, and the values.  All of these have answers that are not errors.
EXAMPLES = [
    ("zones", "zones", {"a": "2019,7,23,10,0,0,1,1,America/New_York,1", "zones": "Europe/London,America/Argentina/Buenos_Aires,Etc/UTC"}),
    ("zones", "zones", {"a": "2019,11,3,1,30,0,1,1,America/New_York,1", "zones": "Asia/Tokyo"}),
    ("zones", "zones", {"a": "2019,11,3,1,30,0,1,1,America/New_York,2", "zones": "Asia/Tokyo"}),
    ("zones", "zones", {"a": "-43,3,15,12,0,5,0,0,Europe/Rome,1", "zones": "Asia/Kathmandu"}),
    arithmetic("2019,11,2,12,0,0,1,1,America/New_York,1", "2019,11,3,1,30,0,99,0,America/New_York,2", 1, "days"),
    arithmetic("2019,1,31,9,0,0,1,1,Europe/London,1", "2019,3,1,9,0,0,1,1,Europe/London,1", 1, "months", 1),
    arithmetic("2019,1,31,9,0,0,1,1,Europe/London,1", "2019,3,1,9,0,0,1,1,Europe/London,1", -13, "months"),
    arithmetic("2016,12,31,23,59,59,99,0,Etc/UTC,1", "2017,1,1,0,0,0,99,0,Etc/UTC,1", 90061, "seconds"),
    arithmetic("1582,10,4,12,0,0,2,1,Europe/Rome,1", "1582,10,15,12,0,0,2,1,Europe/Rome,1", -3, "weeks"),
    arithmetic("2019,7,23,0,0,0,3,0,Asia/Kolkata,1", "2021,7,23,0,0,0,3,0,Asia/Kolkata,1", 2000000000, "years"),
    arithmetic("2019,7,23,0,0,0,99,0,Asia/Kolkata,1", "2021,7,23,0,0,0,99,0,Asia/Kolkata,1", 2000000000, "days"),
    ("uncertainty", "compare", {"a": "2019,7,23,10,10,0,1,5,Etc/UTC,1", "b": "2019,7,23,10,18,0,1,5,Etc/UTC,1"}),
    ("uncertainty", "compare", {"a": "-4540000000,1,1,0,0,0,13,1,Etc/UTC,1", "b": "2019,7,23,15,0,0,9,0,Etc/UTC,1"}),
    ("calendars", "calendar", {"year": 1752, "month": 9, "day": 2, "calendar": 17520902}),
    ("calendars", "calendar", {"year": -5000000000, "month": 2, "day": 28, "calendar": 0}),
]
LEAPS = [{"year": 2016, "month": 12, "after": 1, "text": "01-Jan-2017 00:00:00"}, {"year": 2015, "month": 6, "after": -2, "text": "30-Jun-2015 23:59:58"}]

PAGE = """<!DOCTYPE html><meta charset="utf-8"><script>
const CALENDARS = [["Gregorian", 0], ["Julian", 1], ["Swedish", 2], ["Britain", 17520902], ["Russia", 19180131], ["Greece", 19230215]];
const WEEKDAYS = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
</script><script>%s</script><pre id="code"></pre><script>
const two = n => String(n).padStart(2, "0");
const written = %s.map(([language, page, values, answer]) => {
  if (page === "zones") values = { time: values.a, isNow: !!values.now, cards: answer.cards.map(c => ({ zone: c.zone, text: `${c.date} ${two(c.hour)}:${two(c.minute)}:${two(c.second)}` })) };
  return codeFor(language, page, { ...values, answer });
});
document.getElementById("code").textContent = JSON.stringify(written);
</script>"""


def write_code(language, folder):
    """What the pages show for the examples"""
    program = Program(language)
    program.start()
    try:
        entries = [[LANGUAGES[language][0], page, values, json.loads(program.ask(question, values).decode("utf-8"))] for page, question, values in EXAMPLES]
    finally:
        program.stop()
    for entry in entries:
        assert "error" not in json.dumps(entry[3]).replace("no exact length", "").replace('{"error": "A month or a year has "}', ""), entry
    entries += [[LANGUAGES[language][0], "leaps", values, {}] for values in LEAPS]
    entries.append([LANGUAGES[language][0], "zones", {"a": "2019,7,23,10,0,0,1,1,Asia/Tokyo,1", "now": 1}, {"utc": "", "cards": []}])
    page = folder / "page.html"
    script = (HERE / "web" / "code.js").read_text(encoding="utf-8")
    page.write_text(PAGE % (script, json.dumps(entries)), encoding="utf-8")
    output = subprocess.run([find_browser(), "--headless=new", "--disable-gpu", "--no-first-run", "--no-sandbox", "--user-data-dir=" + str(folder / "profile"), "--dump-dom",
                             page.as_uri()], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, timeout=100).stdout.decode("utf-8")
    found = re.search(r'<pre id="code">(\[.*?\])</pre>', output, re.S)
    assert found, "code.js stopped with an error"
    return json.loads(html.unescape(found.group(1)))


TYPES = r"(LocalDatetime|UTCDatetime|TAIRelDatetime|RelCalCoords|DateCoords|Weekday|int|var) "
TEXT = {"LocalDatetime": "asStringLocalDatetime(%s, s)", "UTCDatetime": "asStringUTCDatetime(%s, s, 0)", "TAIRelDatetime": "asStringTAIRelDatetime(%s, s)",
        "RelCalCoords": "asStringRelCalCoords(%s, s)", "DateCoords": "asStringDateCoords(%s, s)"}


def show(language, line, code):
    """Code that shows the result of a line"""
    declared = re.match(TYPES + r"(\w+)", code)
    assigned = re.match(r"(\w+) (=|<-) ", code)
    value = declared.group(2) if declared else assigned.group(1) if assigned else code.rstrip(";")
    if language == "python":
        return line if assigned else "", 'print("@", %s)' % value
    if language == "r":
        return line if assigned else "", 'cat("@", format(%s), "\\n")' % value
    if language == "julia":
        return line if assigned else "", 'println("@ ", %s)' % value
    if language == "csharp":
        return line if declared else "", 'Console.WriteLine("@ " + %s);' % value
    if language == "cpp":
        return line if declared else "", 'std::cout << "@ " << %s << "\\n";' % ("static_cast<int>(%s)" % value if "Weekday" in code else value)
    kind = declared.group(1) if declared else "int"
    if kind in TEXT:
        return line if declared else "", 'printf("@ %%s\\n", %s);' % (TEXT[kind] % value)
    return line if declared else "", 'printf("@ %%d\\n", (int)(%s));' % value


def prepare(language, codes):
    """A program that runs every example, and the results that it should show"""
    mark, blocks, expected, first = "//" if language in ("c", "cpp", "csharp") else "#", [], [], []
    for code in codes:
        block = []
        for line in code.split("\n"):
            if re.match(r"(from ultimate|library\(|include\(|using (?!Dates|var)|#include)", line):
                if line not in first:
                    first.append(line)
                continue
            at = line.rfind("  %s " % mark)
            result = line[at + len(mark) + 3:] if at >= 0 else ""
            if not result or line.startswith("    "):
                block.append(line)
                continue
            # The code is illustrated with the real answers
            before, after = show(language, line, line[:at].strip())
            block += [before, after]
            expected.append(result)
        blocks.append("\n".join(block))
    return first, blocks, expected


def run(command, folder, **options):
    result = subprocess.run([str(c) for c in command], cwd=str(folder), stdout=subprocess.PIPE, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, timeout=400, **options)
    text = result.stdout.decode("utf-8", "replace")
    if result.returncode != 0:
        raise SystemExit("%s failed:\n%s" % (command[0], text[-3000:]))
    return text


def execute(language, first, blocks, folder):
    sources = [PROJECT / "UltimateDatetimeDLL" / "UltimateDatetime.c", PROJECT / "LocalDatetimeDLL" / "LocalDatetime.c"]
    save = lambda name, text: (folder / name).write_text(text, encoding="utf-8")
    environment = dict(os.environ, PYTHONUTF8="1")
    if language == "python":
        path = "import sys\nsys.path.insert(0, %r)\n" % str(PROJECT / "python")
        save("code.py", ("" if shutil.which("python") is None else path if (PROJECT / "python").is_dir() else "") + "\n".join(first + blocks))
        return run([sys.executable, "code.py"], folder, env=dict(environment, ULTIMATE_DATETIME_IMPLEMENTATION="ctypes"))
    if language == "r":
        save("code.R", "\n".join(first + blocks))
        return run([LANGUAGES["r"][1]()[0][0], "--encoding=UTF-8", "code.R"], folder)
    if language == "julia":
        loading = [line.replace('"Julia Integration', '"' + PROJECT.as_posix() + "/Julia Integration") for line in first]
        save("code.jl", "\n".join(loading + blocks))
        return run([shutil.which("julia"), "code.jl"], folder)
    if language == "csharp":
        save("code.cs", "using System;\n%s\nclass Code { static void Main() { Console.OutputEncoding = System.Text.Encoding.UTF8;\n%s\n} }" % ("\n".join(first), "\n".join("{%s}" % b for b in blocks)))
        save("code.csproj", """<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><OutputType>Exe</OutputType><TargetFramework>net6.0</TargetFramework><RollForward>Major</RollForward>
<CheckEolTargetFramework>false</CheckEolTargetFramework></PropertyGroup><ItemGroup><ProjectReference Include="%s" /></ItemGroup></Project>""" % (PROJECT / "csharp" / "UltimateDatetime" / "UltimateDatetime.csproj"))
        return run([shutil.which("dotnet"), "run"], folder, env=dict(environment, DOTNET_NOLOGO="1"))
    compiler = shutil.which("gcc") or shutil.which("clang")
    flags, program = ["-w", "-O1", "-I" + str(PROJECT)], folder / "code.exe"
    for source in sources:
        run([compiler, "-c", *flags, source, "-o", folder / (source.stem + ".o")], folder)
    objects = [folder / (source.stem + ".o") for source in sources]
    # On Windows, the library prepares the time zones when its DLL is loaded, and this has no DLL
    start = "#ifdef _WIN32\ncreateTimeZonePeriods();\n#endif\n"
    body = "\n".join("{%s}" % b for b in blocks)
    if language == "c":
        save("code.c", '%s\n#include <stdio.h>\n#include <time.h>\nint createTimeZonePeriods(void);\nint main(void) { char s[300];\n%s%s\nreturn 0; }' % ("\n".join(first), start, body))
        run([compiler, "-c", *flags, "code.c"], folder)
    else:
        save("code.cpp", '%s\n#include <iostream>\nextern "C" int createTimeZonePeriods(void);\nint main() { std::cout << std::boolalpha;\n%s%s\n}' % ("\n".join(first), start, body))
        run([shutil.which("g++") or shutil.which("clang++"), "-std=c++17", "-c", *flags, "-I" + str(PROJECT / "cpp"), "code.cpp"], folder)
    run([shutil.which("g++") or shutil.which("clang++"), "code.o", *objects, "-o", program, "-lm"], folder)
    return run([program], folder)


def same(shown, expected):
    """The page has some results in another form"""
    shown, expected = (text.strip().replace("+/-", "±") for text in (shown, expected))
    if ":" not in expected:  # C and Julia show a date with the time 0:00
        shown = re.sub(r" 00:00:00\.0{9} 0{9} (UTC|Universal)", "", shown)
    if expected in ("true", "false"):
        return {"True": "true", "TRUE": "true", "1": "true", "False": "false", "FALSE": "false", "0": "false"}.get(shown, shown) == expected
    if expected.endswith("day") and " " not in expected:
        return True  # Some languages number the days of the week
    # The clocks show a time to the second, without its uncertainty or zone
    return shown == expected or bool(re.search(r"\d\d:\d\d:\d\d$", expected)) and shown.startswith(expected[:-3])


def test(language):
    folder = Path(tempfile.mkdtemp(prefix="shown code "))
    try:
        first, blocks, expected = prepare(language, write_code(language, folder))
        shown = [line[2:] for line in execute(language, first, blocks, folder).splitlines() if line.startswith("@ ")]
        wrong = ["%s is beside code that gives %s" % (e, s) for s, e in zip(shown, expected) if not same(s, e)]
        if len(shown) != len(expected):
            wrong.append("%d results, not %d" % (len(shown), len(expected)))
        return len(expected), wrong
    except (SystemExit, AssertionError, subprocess.SubprocessError) as problem:
        return 0, [str(problem)]
    finally:
        shutil.rmtree(str(folder), ignore_errors=True)


def main():
    chosen, languages = sys.argv[1:], []
    for language in chosen or LANGUAGES:
        try:
            Program(language)
            if language in ("c", "cpp") and not (shutil.which("gcc") or shutil.which("clang")):
                raise Missing("It needs GCC or Clang")
            languages.append(language)
        except Missing as problem:
            if chosen:
                raise SystemExit("%s: %s" % (language, problem))
            print("%s was not tested.  %s" % (LANGUAGES[language][0], problem))
    failed = False
    with concurrent.futures.ThreadPoolExecutor(2) as pool:
        for language, (count, wrong) in zip(languages, pool.map(test, languages)):
            print("%s: %d results, %d wrong" % (LANGUAGES[language][0], count, len(wrong)))
            for problem in wrong[:12]:
                print("  " + problem)
            failed = failed or bool(wrong)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
