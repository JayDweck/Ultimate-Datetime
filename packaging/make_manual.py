"""Make a PDF of the manual, to print.  .github/workflows/downloads.yml runs this.

    python -m pip install markdown-it-py pypdf
    python packaging/make_manual.py [letter|a4]

It needs Edge or Chrome, which lays out the pages twice: first to find the page of each heading, then with the numbers in
the contents.  The result goes into build/downloads."""
import html
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from markdown_it import MarkdownIt
from pypdf import PdfReader

PROJECT = Path(__file__).resolve().parent.parent
VERSION = re.search(r'^version = "(.+)"', (PROJECT / "python" / "pyproject.toml").read_text(encoding="utf-8"), re.M).group(1)
GITHUB = "https://github.com/JayDweck/Ultimate-Datetime"

STYLE = """
@page { size: %s; margin: 0.8in 0.75in 0.8in 0.85in;
  @bottom-left { content: "Ultimate Datetime %s"; font: 8pt "Segoe UI", sans-serif; color: #5c6b80; }
  @bottom-right { content: counter(page); font: 9pt "Segoe UI", sans-serif; color: #1b2a41; } }
@page :first { @bottom-left { content: none; } @bottom-right { content: none; } }
body { font: 10pt/1.42 "Segoe UI", "Noto Sans", sans-serif; color: #111; margin: 0; overflow-wrap: break-word; }
h1, h2, h3 { color: #1b2a41; line-height: 1.2; break-after: avoid; }
h1 { font-size: 24pt; margin: 0 0 14pt; }
h2 { font-size: 18pt; margin: 0 0 10pt; }
h3 { font-size: 12.5pt; margin: 15pt 0 5pt; }
h1.new, h2.new { break-before: page; }
p, ul, ol { margin: 0 0 7pt; orphans: 3; widows: 3; }
li { margin-bottom: 2pt; }
a { color: #0f5f58; text-decoration: none; }
code, pre { font-family: Consolas, "Cascadia Mono", "Segoe UI Symbol", Menlo, monospace; }
code { font-size: 9pt; }
pre { font-size: 7.5pt; line-height: 1.32; background: #f4f6fa; border: 0.5pt solid #d8dee8; border-radius: 3pt; padding: 5pt 7pt; margin: 0 0 8pt;
  white-space: pre-wrap; tab-size: 4; orphans: 4; widows: 4; -webkit-box-decoration-break: clone; box-decoration-break: clone; }
pre.short { break-inside: avoid; }
pre code { font-size: inherit; }
table { border-collapse: collapse; width: 100%%; margin: 0 0 9pt; font-size: 8.8pt; line-height: 1.32; }
th, td { border: 0.5pt solid #c3cbd8; padding: 2.5pt 5pt; text-align: left; vertical-align: top; }
th { background: #eef1f6; }
td code { font-size: 8.2pt; }
thead { display: table-header-group; }
tr { break-inside: avoid; }
hr { display: none; }
img { max-width: 100%%; }
.title { height: 8.6in; display: flex; flex-direction: column; justify-content: center; }
.title h1 { font-size: 38pt; margin: 0 0 8pt; }
.title p { font-size: 14pt; color: #5c6b80; max-width: 5.6in; }
.title .bar { width: 1.4in; height: 5pt; background: #0f766e; margin-bottom: 22pt; }
.contents { break-before: page; }
.contents div { display: flex; align-items: baseline; break-inside: avoid; }
.contents div::before { content: ""; order: 1; flex: 1; border-bottom: 0.6pt dotted #8a99ad; margin: 0 4pt; }
.contents a { color: inherit; }
.contents span { order: 2; }
.contents .h1 { font-weight: 700; font-size: 11.5pt; margin-top: 11pt; color: #0f766e; break-after: avoid; }
.contents .h2 { font-weight: 600; margin-top: 5pt; break-after: avoid; }
.contents .h3 { padding-left: 16pt; font-size: 8.8pt; line-height: 1.38; }
"""


def slug(text, seen):
    """The name that GitHub gives a heading, so that the links in the manual work"""
    name = re.sub(r"[^\w\- ]", "", text.lower()).replace(" ", "-")
    count = seen.get(name, 0)
    seen[name] = count + 1
    return "%s-%d" % (name, count) if count else name


def render(source):
    """The manual as HTML, and its headings as (level, name, text)"""
    # The contents are made here instead, with page numbers
    source = re.sub(r"^## Contents\n.*?(?=^---$|^# )", "", source, count=1, flags=re.S | re.M)
    tokens = MarkdownIt("commonmark", {"html": False}).enable("table").parse(source)
    headings, seen = [], {}
    for i, token in enumerate(tokens):
        if token.type == "heading_open":
            level, text = int(token.tag[1]), tokens[i + 1].content.strip()
            name = slug(text, seen)
            token.attrSet("id", name)
            if level <= 2 and text != "How to use this manual" and not (level == 2 and headings and headings[-1][0] == 1):
                token.attrSet("class", "new")  # A chapter begins on a new page, unless the heading of its part did
            headings.append((level, name, re.sub(r"`", "", text)))
        for child in token.children or []:
            if child.type == "link_open" and not re.match(r"https?:|#", child.attrGet("href")):
                child.attrSet("href", "%s/blob/master/%s" % (GITHUB, child.attrGet("href")))
    body = MarkdownIt("commonmark").enable("table").renderer.render(tokens, MarkdownIt("commonmark").options, {})
    # Keep an example on one page, unless it is long
    body = re.sub(r"<pre>(.*?)</pre>", lambda m: ('<pre class="short">' if m.group(1).count("\n") <= 28 else "<pre>") + m.group(1) + "</pre>", body, flags=re.S)
    return body, headings


def find_browser():
    folders = [os.environ.get(name, "") for name in ("ProgramFiles(x86)", "ProgramFiles")]
    paths = [Path(f) / name for f in folders if f for name in ("Microsoft/Edge/Application/msedge.exe", "Google/Chrome/Application/chrome.exe")]
    paths += map(Path, filter(None, map(shutil.which, ("google-chrome", "chromium", "microsoft-edge"))))
    paths.append(Path("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"))
    return next((str(path) for path in paths if path.is_file()), None) or sys.exit("This needs Edge or Chrome")


def print_pdf(page, folder):
    source, result = folder / "manual.html", folder / "manual.pdf"
    source.write_text(page, encoding="utf-8")
    if result.exists():
        result.unlink()
    subprocess.run([find_browser(), "--headless=new", "--disable-gpu", "--no-first-run", "--no-sandbox", "--user-data-dir=%s" % (folder / "profile"), "--no-pdf-header-footer",
                    "--generate-pdf-document-outline", "--print-to-pdf=%s" % result, source.as_uri()], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=180)
    return result


def heading_pages(reader):
    """The page number of each heading, by its name"""
    return {name.lstrip("/"): reader.get_destination_page_number(place) + 1 for name, place in reader.named_destinations.items()}


def main():
    paper = (sys.argv[1:] or ["letter"])[0]
    source = (PROJECT / "MANUAL.md").read_text(encoding="utf-8").replace("\r\n", "\n")
    title, source = source.split("\n", 1)
    introduction, source = source.strip().split("\n", 1)
    body, headings = render(source)
    listed = [heading for heading in headings if heading[0] <= 3]

    def build(pages):
        contents = "".join('<div class="h%d"><a href="#%s">%s</a><span>%s</span></div>' % (level, name, html.escape(text), pages.get(name, "000")) for level, name, text in listed)
        return """<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><title>Ultimate Datetime User Manual</title><style>%s</style></head><body>
<div class="title"><div class="bar"></div><h1>%s</h1><p>%s</p><p>Version %s</p><p><a href="%s">%s</a></p></div>
<div class="contents"><h2>Contents</h2>%s</div><div style="break-before: page"></div>%s</body></html>""" % (
            STYLE % (paper, VERSION), html.escape(title.lstrip("# ")), html.escape(introduction), VERSION, GITHUB, GITHUB.replace("https://", ""), contents, body)

    folder = Path(tempfile.mkdtemp())
    pages = {}
    try:
        for _ in range(3):
            result = print_pdf(build(pages), folder)
            reader = PdfReader(str(result))
            numbers = heading_pages(reader)
            missing = [text for _, name, text in listed if name not in numbers]
            if missing:
                sys.exit("The PDF has no heading: %s" % missing)
            if numbers == pages:
                break
            pages = numbers
        else:
            sys.exit("The page numbers did not settle")
        output = PROJECT / "build" / "downloads" / ("Ultimate-Datetime-%s-manual%s.pdf" % (VERSION, "" if paper == "letter" else "-" + paper.upper()))
        output.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(str(result), str(output))
        print("%s: %d pages, %.1f MB, %d headings" % (output, len(reader.pages), output.stat().st_size / 1e6, len(headings)))
    finally:
        shutil.rmtree(str(folder), ignore_errors=True)


if __name__ == "__main__":
    main()
