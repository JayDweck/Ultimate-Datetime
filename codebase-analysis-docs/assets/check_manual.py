"""Run the C++ and C# examples in the manual, and check that they print what the manual says.

    python check_manual.py             Check
    python check_manual.py --update    Put what they print in the manual

An example is a cpp or csharp block that is followed by "Output:" and a text block.  The examples in a chapter can use
variables from earlier ones.  Build the C libraries first.  This needs g++ or clang++ (or set CXX) and dotnet.
Python and R check their own chapters: see python/tests and r/tests."""
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

root = Path(__file__).resolve().parent.parent.parent
manual = root / "MANUAL.md"
mark = "@@next example@@"


def run(command, **options):
    result = subprocess.run([str(part) for part in command], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, **options)
    text = result.stdout.decode("utf-8", "replace").replace("\r\n", "\n")
    if result.returncode != 0:
        sys.exit("%s failed:\n%s" % (command[0], text[-5000:]))
    return text


def cpp(examples, folder):
    code = ['#include "ultimate_datetime.hpp"', "#include <algorithm>", "#include <iostream>", "#include <unordered_set>",
            "using namespace ultimate_datetime;", "int main() {"]
    for example in examples:
        lines = [line for line in example.split("\n") if not line.startswith(("#include", "using namespace"))]
        code += lines + ['std::cout << "%s\\n";' % mark]
    (folder / "manual.cpp").write_text("\n".join(code + ["}"]), encoding="utf-8")
    windows = sys.platform == "win32"
    libraries = root / "x64" / "Release" if windows else root / "build"
    program = folder / ("manual.exe" if windows else "manual")
    names = ["LocalDatetimeDLL", "UltimateDatetimeDLL"]
    links = [libraries / (name + ".dll") for name in names] if windows else ["-L%s" % libraries] + ["-l" + name for name in names] + ["-Wl,-rpath,%s" % libraries]
    run([os.environ.get("CXX", "c++" if not windows else "g++"), "-std=c++17", "-I%s" % (root / "cpp"), folder / "manual.cpp"] + links + ["-o", program])
    if windows:
        for name in names:
            shutil.copy(libraries / (name + ".dll"), folder)
    return run([program], cwd=str(folder))


def csharp(examples, folder):
    shutil.copy(root / "csharp" / "Tests" / "Tests.csproj", folder / "Manual.csproj")
    project = (folder / "Manual.csproj").read_text(encoding="utf-8")
    library = root / "csharp" / "UltimateDatetime" / "UltimateDatetime.csproj"
    (folder / "Manual.csproj").write_text(project.replace("..\\UltimateDatetime\\UltimateDatetime.csproj", str(library)), encoding="utf-8")
    code = ["using System;", "using System.Collections.Generic;", "using System.Linq;", "using UltimateDatetime;",
            "Console.OutputEncoding = new System.Text.UTF8Encoding(false);"]
    for example in examples:
        code += [line for line in example.split("\n") if not line.startswith("using ")] + ['Console.WriteLine("%s");' % mark]
    (folder / "Program.cs").write_text("\n".join(code), encoding="utf-8")
    run(["dotnet", "build", "-c", "Release", "-v", "q", "-nologo", "-o", folder / "out"], cwd=str(folder))
    return run(["dotnet", folder / "out" / "Manual.dll"]).lstrip("\ufeff")


original = manual.read_bytes().decode("utf-8")
text = original.replace("\r\n", "\n")
wrong = 0
for language, function in (("cpp", cpp), ("csharp", csharp)):
    pattern = re.compile(r"^```%s\n(.*?)^```\n\nOutput:\n\n```text\n(.*?)^```$" % language, re.S | re.M)
    found = list(pattern.finditer(text))
    folder = Path(tempfile.mkdtemp())
    try:
        printed = function([match.group(1) for match in found], folder).split(mark + "\n")
    finally:
        shutil.rmtree(str(folder), ignore_errors=True)
    if len(found) < 5 or len(printed) != len(found) + 1:
        sys.exit("Only %d of %d %s examples ran" % (len(printed) - 1, len(found), language))
    for match, output in reversed(list(zip(found, printed))):
        if output != match.group(2):
            wrong += 1
            if "--update" in sys.argv:
                text = text[:match.start(2)] + output + text[match.end(2):]
            else:
                print("This %s example:\n%s\nprints:\n%s\nnot:\n%s" % (language, match.group(1), output, match.group(2)))
    print("%d %s examples ran" % (len(found), language))
if "--update" in sys.argv:
    manual.write_bytes((text.replace("\n", "\r\n") if "\r\n" in original else text).encode("utf-8"))
    print("%d outputs updated" % wrong)
elif wrong:
    sys.exit("%d outputs are different" % wrong)
