"""Run the Python examples in DEVELOPER_GUIDE.md, and check that the functions, files and links that it names exist.

    python codebase-analysis-docs/assets/check_developer_guide.py

Build the C libraries first.  This uses the Python package in the project folder, not an installed one."""
import doctest
import re
import subprocess
import sys
import textwrap
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
GUIDE = ROOT / "DEVELOPER_GUIDE.md"
SOURCE = {".c", ".h", ".hpp", ".cs", ".py", ".jl", ".R", ".sql", ".yml", ".sh", ".bat", ".control", ".inc", ".cpp", ".awk"}
# Names that are not in the source: other software, placeholders, and the file that step 1 of an update makes
ELSEWHERE = {"ziguard.awk", "tzdata", "ultimate_datetime--1.0--1.1.sql", "REINDEX", "Europe/Amsterdam", "Etc/UTC"}


def run_examples(text):
    """Returns the number of examples and failures"""
    sys.path.insert(0, str(ROOT / "python"))
    runner = doctest.DocTestRunner(optionflags=doctest.IGNORE_EXCEPTION_DETAIL)
    parser, names = doctest.DocTestParser(), {}
    for match in re.finditer(r"^( *)```python\n(.*?)^ *```", text, re.M | re.S):
        line = text[:match.start()].count("\n") + 1
        test = parser.get_doctest(textwrap.dedent(match[2]), names, "the example", str(GUIDE), line)
        runner.run(test, clear_globs=False)
        names.update(test.globs)
    return runner.tries, runner.failures


def slug(heading):
    """The name that GitHub gives a heading"""
    return re.sub(r"[^\w\- ]", "", heading.replace("\\", "").lower()).replace(" ", "-")


def missing_names(text, files):
    """Names in backticks that are not in the source or the project"""
    source = "\n".join((ROOT / name).read_text(encoding="utf-8", errors="replace")
                       for name in files if Path(name).suffix in SOURCE and name != "DEVELOPER_GUIDE.md")
    parts = {part for name in files for part in Path(name).parts}
    words = set(re.findall(r"\w+", source))
    prose = re.sub(r"^ *```.*?^ *```", "", text, flags=re.M | re.S)
    names = set(re.findall(r"`([^`\n]+)`", prose))
    for command in [name for name in names if re.match(r"(sh|python|dotnet|julia|Rscript|codebase\S+\.bat|postgres\S+\.bat) ?", name) and " " in name]:
        # Check the files in a command
        names.remove(command)
        names.update(word.strip('"').replace("\\", "/") for word in re.findall(r'"[^"]+"|\S+', command) if re.search(r"[/\\]", word))
    missing = []
    for name in sorted(names - ELSEWHERE):
        if name.startswith("."):
            good = (ROOT / name).exists() or any(file.endswith(name) for file in files)
        elif re.fullmatch(r"[\w .\-]+(/[\w .\-]+)*/?", name) and ("/" in name or re.search(r"\.\w+$", name)):
            # A file or folder, either from the project folder or the end of a path.  "x64/Release" and "build" are made by a build.
            good = ((ROOT / name).exists() or name.split("/")[0] in ("x64", "build") or name.rstrip("/") in parts or
                    any(("/" + file).endswith("/" + name) for file in files))
        elif re.fullmatch(r"\w+\.\.\.", name):
            good = any(word.startswith(name[:-3]) for word in words)
        elif re.fullmatch(r"[A-Za-z_]\w*(\(\))?", name) and (len(name) > 5 or "_" in name):
            good = name.rstrip("()") in words or name in parts
        else:
            continue  # An expression or a command
        if not good:
            missing.append(name)
    return missing


def main():
    text = GUIDE.read_text(encoding="utf-8")
    files = subprocess.run(["git", "ls-files", "--cached", "--others", "--exclude-standard"], cwd=ROOT, stdout=subprocess.PIPE,
                           check=True).stdout.decode("utf-8").splitlines()
    tries, failures = run_examples(text)
    print("%d lines of examples ran, %d failed" % (tries, failures))
    missing = missing_names(text, [name for name in files if (ROOT / name).is_file()])
    print("Names that do not exist: %s" % (", ".join(missing) or "none"))
    outside = re.sub(r"^ *```.*?^ *```", "", text, flags=re.M | re.S)
    anchors = {"#" + slug(heading) for heading in re.findall(r"^#+ (.+)$", outside, re.M)}
    links = [link for link in re.findall(r"\]\(([^)]+)\)", outside) if "://" not in link]
    broken = [link for link in links if not (link in anchors if link.startswith("#") else (ROOT / link.split("#")[0]).exists())]
    print("%d links, broken: %s" % (len(links), ", ".join(broken) or "none"))
    return 1 if failures or missing or broken else 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
