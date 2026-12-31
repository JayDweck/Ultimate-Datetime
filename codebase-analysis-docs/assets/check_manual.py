"""Run the examples in the manual, and check that they print what the manual says.  Also check that the appendix for each
language lists every public function, and that the links work.

    python check_manual.py                     Check everything
    python check_manual.py C Python            Check some languages: C, C++, C#, Julia, Python, R or PostgreSQL
    python check_manual.py --update [...]      Put what the examples print in the manual

Build the C libraries first, and install the R package.  This needs Python 3.9 or later with NumPy, a C and a C++ compiler (gcc, or
set CC and CXX), dotnet, julia and Rscript.  PostgreSQL is only checked if you name it, since it needs a server with the extension:
psql, or the program in PSQL, must connect without arguments.

The examples are in the chapter for each language:
- C, C++, C# and PostgreSQL: a block that is followed by "Output:" and a text block.  Each C block is separate, but a C++ or C#
  block can use variables from the ones before, and a PostgreSQL block the tables.  A C block with a main function is a whole program.
- Julia, Python and R: lines that begin with a prompt, followed by what they print."""
import contextlib
import io
import os
import re
import shutil
import subprocess
import sys
import tempfile
import traceback
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
MANUAL = ROOT / "MANUAL.md"
MARK = "@@next example@@"
WINDOWS = sys.platform == "win32"
LIBRARIES = ROOT / "x64" / "Release" if WINDOWS else ROOT / "build"
PROMPTS = {"Julia": "julia> ", "Python": ">>> ", "R": "> "}
BLOCKS = {"PostgreSQL": "sql", "C": "c", "C++": "cpp", "C#": "csharp", "Julia": "julia", "Python": "python", "R": "r"}


def run(command, **options):
    result = subprocess.run([str(part) for part in command], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, **options)
    text = result.stdout.decode("utf-8", "replace").replace("\r\n", "\n")
    if result.returncode != 0:
        sys.exit("%s failed:\n%s" % (command[0], text[-5000:]))
    return text


def compile_and_run(compiler, source, include, folder):
    names = ["LocalDatetimeDLL", "UltimateDatetimeDLL"]
    program = source.with_suffix(".exe" if WINDOWS else "")
    if WINDOWS:
        links = [LIBRARIES / (name + ".dll") for name in names]
        for name in names:
            shutil.copy(LIBRARIES / (name + ".dll"), folder)
    else:
        links = ["-L%s" % LIBRARIES] + ["-l" + name for name in names] + ["-Wl,-rpath,%s" % LIBRARIES, "-lm"]
    run(compiler + ["-w", "-I%s" % include, source] + links + ["-o", program])
    return run([program], cwd=str(folder))


def run_c(examples, folder):
    code, programs = ['#include "LocalDatetimeDLL/LocalDatetime.h"'], {}
    for i, example in enumerate(examples):
        if "int main" in example:
            (folder / ("program%d.c" % i)).write_text(example, encoding="utf-8")
            programs[i] = compile_and_run([os.environ.get("CC", "gcc"), "-std=gnu11"], folder / ("program%d.c" % i), ROOT, folder)
            example = ""
        code.append("static void example%d(void)\n{\nchar s[130];\n%s\n}" % (i, example))
    code.append("int main(void)\n{\n%s\nreturn 0;\n}" % "\n".join('example%d(); printf("%s\\n");' % (i, MARK) for i in range(len(examples))))
    (folder / "manual.c").write_text("\n".join(code), encoding="utf-8")
    printed = compile_and_run([os.environ.get("CC", "gcc"), "-std=gnu11"], folder / "manual.c", ROOT, folder).split(MARK + "\n")
    return [programs.get(i, text) for i, text in enumerate(printed[:-1])]


def run_cpp(examples, folder):
    code = ['#include "ultimate_datetime.hpp"', "#include <algorithm>", "#include <iostream>", "#include <unordered_set>",
            "using namespace ultimate_datetime;", "int main() {"]
    for example in examples:
        code += [line for line in example.split("\n") if not line.startswith(("#include", "using namespace"))]
        code.append('std::cout << "%s\\n";' % MARK)
    (folder / "manual.cpp").write_text("\n".join(code + ["}"]), encoding="utf-8")
    return compile_and_run([os.environ.get("CXX", "g++"), "-std=c++17"], folder / "manual.cpp", ROOT / "cpp", folder).split(MARK + "\n")[:-1]


def run_csharp(examples, folder):
    project = (ROOT / "csharp" / "Tests" / "Tests.csproj").read_text(encoding="utf-8")
    library = ROOT / "csharp" / "UltimateDatetime" / "UltimateDatetime.csproj"
    (folder / "Manual.csproj").write_text(project.replace("..\\UltimateDatetime\\UltimateDatetime.csproj", str(library)), encoding="utf-8")
    code = ["using System;", "using System.Collections.Generic;", "using System.Linq;", "using UltimateDatetime;",
            "Console.OutputEncoding = new System.Text.UTF8Encoding(false);"]
    for example in examples:
        code += [line for line in example.split("\n") if not line.startswith("using ")] + ['Console.WriteLine("%s");' % MARK]
    (folder / "Program.cs").write_text("\n".join(code), encoding="utf-8")
    run(["dotnet", "build", "-c", "Release", "-v", "q", "-nologo", "-o", folder / "out"], cwd=str(folder))
    return run(["dotnet", folder / "out" / "Manual.dll"]).lstrip("\ufeff").split(MARK + "\n")[:-1]


def find_python_package():
    """Use the project folder, or the installed package to test the compiled extension"""
    if os.environ.get("ULTIMATE_DATETIME_IMPLEMENTATION") != "compiled":
        sys.path.insert(0, str(ROOT / "python"))


def run_python(lines, folder):
    find_python_package()
    variables, results = {}, []
    for line in lines:
        printed = io.StringIO()
        with contextlib.redirect_stdout(printed):
            try:
                exec(compile(line, "manual", "single"), variables)
            except Exception as error:
                print("Traceback (most recent call last):\n    ...")
                print("".join(traceback.format_exception_only(type(error), error)), end="")
        results.append(printed.getvalue())
    return results


JULIA = r'''
source = replace(read(ARGS[1], String), "\r\n" => "\n")
source = source[1:first(findfirst("# Unit Tests", source))-1] * "\nusing .UltimateDatetime\n"
include_string(Main, source, ARGS[1])
for line in eachline(ARGS[2])
  original = stdout
  reader, writer = redirect_stdout()
  task = @async read(reader, String)
  try
    result = Core.eval(Main, Meta.parse(line))
    if result !== nothing && !endswith(rstrip(line), ";")
      Base.invokelatest(show, stdout, MIME("text/plain"), result)
      println(stdout)
    end
  catch problem
    println(stdout, "ERROR: ", first(split(sprint(showerror, problem), "\n")))
  end
  redirect_stdout(original)
  close(writer)
  print(fetch(task), "@@next example@@\n")
end
'''


def run_julia(lines, folder):
    (folder / "run.jl").write_text(JULIA, encoding="utf-8")
    (folder / "lines.txt").write_bytes(("\n".join(lines) + "\n").encode("utf-8"))
    julia = shutil.which("julia") or "julia"
    return run([julia, "--startup-file=no", folder / "run.jl", ROOT / "Julia Integration" / "UltimateDT.jl", folder / "lines.txt"]).split(MARK + "\n")[:-1]


R = r'''
arguments <- commandArgs(TRUE)
options(width = 100)
variables <- new.env()
output <- character()
for (line in readLines(arguments[1], encoding = "UTF-8")) {
  printed <- capture.output(result <- tryCatch(withVisible(eval(parse(text = line, encoding = "UTF-8"), variables)),
    error = function(e) list(value = paste("Error:", conditionMessage(e)), visible = NA)))
  if (is.na(result$visible)) printed <- result$value
  else if (result$visible) printed <- c(printed, capture.output(print(result$value)))
  output <- c(output, sub(" +$", "", printed), "@@next example@@")
}
connection <- file(arguments[2], "wb")
writeLines(enc2utf8(output), connection, useBytes = TRUE)
close(connection)
'''


def run_r(lines, folder):
    (folder / "run.R").write_text(R, encoding="utf-8")
    (folder / "lines.txt").write_bytes(("\n".join(lines) + "\n").encode("utf-8"))
    run([shutil.which("Rscript") or "Rscript", folder / "run.R", folder / "lines.txt", folder / "output.txt"])
    return (folder / "output.txt").read_bytes().decode("utf-8").split(MARK + "\n")[:-1]


def run_postgres(examples, folder):
    psql, name = os.environ.get("PSQL", "psql"), "ultimate_datetime_manual"
    run([psql, "-X", "-q", "-d", "postgres", "-c", "DROP DATABASE IF EXISTS " + name, "-c", "CREATE DATABASE %s ENCODING 'UTF8' TEMPLATE template0" % name])
    source = "\\set VERBOSITY terse\nSET timezone = 'UTC';\nCREATE EXTENSION ultimate_datetime;\n" + "".join("%s\\echo '%s'\n" % (example, MARK) for example in examples)
    try:
        text = run([psql, "-X", "-q", "-d", name], input=source.encode("utf-8"), env=dict(os.environ, PGCLIENTENCODING="UTF8"))
    finally:
        run([psql, "-X", "-q", "-d", "postgres", "-c", "DROP DATABASE " + name])
    # psql puts spaces at the end of headings, and an empty line after each table
    lines = re.sub(r" +$", "", text, flags=re.M)
    return [part.strip("\n") + "\n" for part in lines.split(MARK + "\n")[:-1]]


RUNNERS = {"PostgreSQL": run_postgres, "C": run_c, "C++": run_cpp, "C#": run_csharp, "Julia": run_julia, "Python": run_python, "R": run_r}


def section(text, heading):
    match = re.search(r"^## %s$.*?(?=^## |^# |\Z)" % heading, text, re.S | re.M)
    if match is None:
        sys.exit("The manual has no heading like: ## %s" % heading)
    return match


def check_examples(text, language, update):
    """Return the text, with new output if update is true, and the number of outputs that were different"""
    chapter = section(text, r"\d+\. " + re.escape(language))
    body, places = chapter.group(0), []  # Each place is the example, and the start and end of its output
    if language in PROMPTS:
        prompt = PROMPTS[language]
        for block in re.finditer(r"^```%s\n(%s.*?)^```$" % (BLOCKS[language], re.escape(prompt)), body, re.S | re.M):
            for match in re.finditer(r"^%s(.*)\n((?:(?!%s).*\n)*)" % (re.escape(prompt), re.escape(prompt)), block.group(1), re.M):
                places.append((match.group(1), block.start(1) + match.start(2), block.start(1) + match.end(2)))
    else:
        for match in re.finditer(r"^```%s\n((?:(?!```)[^\n]*\n)*)```\n\nOutput:\n\n```text\n((?:(?!```)[^\n]*\n)*)```$" % re.escape(BLOCKS[language]), body, re.S | re.M):
            places.append((match.group(1), match.start(2), match.end(2)))
    folder = Path(tempfile.mkdtemp())
    try:
        printed = RUNNERS[language]([place[0] for place in places], folder)
    finally:
        shutil.rmtree(str(folder), ignore_errors=True)
    if len(places) < 5 or len(printed) != len(places):
        sys.exit("Only %d of %d %s examples ran" % (len(printed), len(places), language))
    wrong = 0
    for (example, start, end), output in reversed(list(zip(places, printed))):
        if body[start:end] != output:
            wrong += 1
            if not update:
                print("This %s example:\n%s\nprints:\n%s\nnot:\n%s" % (language, example, output, body[start:end]))
            body = body[:start] + output + body[end:]
    print("%s: %d examples ran" % (language, len(places)))
    return (text[:chapter.start()] + body + text[chapter.end():] if update else text), wrong


def public_names(language):
    def read(*path):
        return (ROOT.joinpath(*path)).read_text(encoding="utf-8", errors="replace")
    if language == "C":
        code = re.sub(r"//.*", "", read("UltimateDatetimeDLL", "UltimateDatetime.h") + read("LocalDatetimeDLL", "LocalDatetime.h"))
        return set(re.findall(r"DLLExport[^;{(]*?(\w+)\s*\(", code)) - {"__attribute__", "__declspec"}
    if language == "C++":
        code = read("cpp", "ultimate_datetime.hpp")
        code = code[code.index("// Constants"):]
        names = set(re.findall(r"^\t(?!\t|using|if|for|return|throw|return)[^\n(=:]*?(?:::[^\n(=:]*?)*\b(\w+)\(", code, re.M))
        names |= set(re.findall(r"^(?:class|struct) (\w+)", code, re.M)) | {"timeZones"}
        names |= set(re.findall(r"X\((\w+)\)", read("cpp", "ultimate_datetime.hpp"))) - {"name"}
        private = {"part", "nextAdjust", "cPrecision", "cUncertainty", "cCalendar", "cFutureAdjust", "cOccurrence", "cFrame", "size_t", "hashCombine"}
        return {name for name in names if not name.startswith(("operator", "ULTIMATE")) and name not in private}
    if language == "C#":
        code = read("csharp", "UltimateDatetime", "Types.cs") + read("csharp", "UltimateDatetime", "Comparisons.cs")
        names = set(re.findall(r"^\s+public (?:static |override |unsafe |const |sealed |partial |readonly )*[\w<>?\[\], ().]+? (\w+)(?: ?\(| ?=>| ?\{|$| = )", code, re.M))
        return {name for name in names if name[0].isupper()}
    if language == "Julia":
        code = read("Julia Integration", "UltimateDT.jl")
        return {name for line in re.findall(r"^export (.*)$", code, re.M) for name in re.split(r",\s*", line) if re.match(r"\w", name)}
    if language == "Python":
        find_python_package()
        import ultimate_datetime
        import ultimate_datetime.arrays
        names = set()
        for module in (ultimate_datetime, ultimate_datetime.arrays):
            names |= set(module.__all__)
            for name in module.__all__:
                value = getattr(module, name)
                if isinstance(value, type) and (hasattr(value, "_struct") or hasattr(value, "_dtype")):
                    names |= {member for member in dir(value) if not member.startswith("_")}
        return names
    if language == "PostgreSQL":
        # The types, aggregates and functions that nothing else in the file uses, such as an operator, a cast or a type
        code = re.sub(r"'[^']*'|--.*", "", read("postgres", "ultimate_datetime--1.0.sql"))
        names = set(re.findall(r"CREATE (?:TYPE|AGGREGATE) (\w+)", code))
        functions = re.findall(r"CREATE FUNCTION (\w+)\(", code)
        return names | {name for name in functions if len(re.findall(r"\b%s\b" % name, code)) == functions.count(name)}
    return set(re.findall(r"export\((\w+)\)", read("r", "NAMESPACE")))


def check_names(text, language):
    appendix = section(text, r"Appendix [A-Z]\. %s reference" % re.escape(language)).group(0)
    listed = set(re.findall(r"\w+", appendix))
    for table in re.findall(r"^\| Beginning \| Ending \|\n\|---\|---\|\n\| (.*?) \| (.*?) \|$", appendix, re.M):  # Names in two parts
        listed |= {a + b for a in re.findall(r"`(\w+)`", table[0]) for b in re.findall(r"`(\w+)`", table[1])}
    names = public_names(language)
    missing = sorted(name for name in names if name not in listed and not (language == "C" and re.search("(64|32)$", name) and name[:-2] in listed))
    print("%s: %d public names, %d not listed%s" % (language, len(names), len(missing), ": " + ", ".join(missing) if missing else ""))
    return len(missing)


def check_links(text):
    plain = re.sub(r"^```.*?^```$", "", text, flags=re.S | re.M)
    seen, anchors = {}, set()
    for heading in re.findall(r"^#+ (.*)$", plain, re.M):
        anchor = re.sub(r"[^\w\- ]", "", heading.lower()).replace(" ", "-")
        count = seen.get(anchor, 0)
        seen[anchor] = count + 1
        anchors.add("%s-%d" % (anchor, count) if count else anchor)
    broken = sorted({link for link in re.findall(r"\]\(#([^)]+)\)", plain) if link not in anchors})
    broken += sorted({link for link in re.findall(r"\]\(((?!https?:|#)[^)#]+)", plain) if not (ROOT / link).exists()})
    if broken:
        print("Broken links: " + ", ".join(broken))
    return len(broken)


def main():
    update = "--update" in sys.argv
    languages = [name for name in sys.argv[1:] if name != "--update"] or [name for name in RUNNERS if name != "PostgreSQL"]
    original = MANUAL.read_bytes().decode("utf-8")
    text, wrong = original.replace("\r\n", "\n"), 0
    for language in languages:
        text, different = check_examples(text, language, update)
        wrong += 0 if update else different
        wrong += check_names(text, language)
    wrong += check_links(text)
    if update:
        MANUAL.write_bytes((text.replace("\n", "\r\n") if "\r\n" in original else text).encode("utf-8"))
    if wrong:
        sys.exit("%d problems" % wrong)


if __name__ == "__main__":
    main()
