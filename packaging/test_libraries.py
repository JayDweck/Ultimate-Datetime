"""Check a download of the libraries: extract it somewhere else, then follow the manual's instructions to build a program.

    python packaging/test_libraries.py ARCHIVE [c] [cpp] [csharp] [julia]"""
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

C = """#include "LocalDatetimeDLL/LocalDatetime.h"
int main(void)
{
	char text[130];
	LocalDatetime meet = createLocalDatetime(0, 2019, 7, 23, 10, 0, 0, 0, 0, 1, 1, 0, "America/New_York", 'w', ' ', 1);
	printf("%s\\n", asStringLocalDatetime(translateLocalDatetime(meet, "Asia/Kathmandu", 'w'), text));
	return 0;
}
"""
CPP = """#include "ultimate_datetime.hpp"
#include <iostream>
using namespace ultimate_datetime;
int main()
{
	LocalDatetime meet({ 2019, 7, 23, 10 }, "America/New_York", Options().precision(Precision::Minute, 1));
	std::cout << meet.toZone("Asia/Kathmandu") << std::endl;
}
"""
CSHARP = """using UltimateDatetime;
Console.WriteLine(new LocalDatetime("America/New_York", 2019, 7, 23, 10, precision: Precision.Minute, uncertainty: 1)
    .ToZone("Asia/Kathmandu").ToString().Replace("\\u00b1", "+/-"));
"""
PROJECT = """<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <OutputType>Exe</OutputType>
    <TargetFramework>net6.0</TargetFramework>
    <RollForward>Major</RollForward>
    <CheckEolTargetFramework>false</CheckEolTargetFramework>
    <ImplicitUsings>enable</ImplicitUsings>
  </PropertyGroup>
  <ItemGroup><ProjectReference Include="../csharp/UltimateDatetime/UltimateDatetime.csproj" /></ItemGroup>
</Project>
"""
JULIA = """source = replace(read("Julia Integration/UltimateDT.jl", String), "\\r\\n" => "\\n")
include_string(Main, source[1:first(findfirst("# Unit Tests", source))-1], abspath("Julia Integration/UltimateDT.jl"))
using .UltimateDatetime
println(replace(string(translate(LocalDatetime(7, 23, 2019, "America/New_York"; h=10, p=1, u=1), tz="Asia/Kathmandu")), "\\u00b1" => "+/-"))
"""
WINDOWS = sys.platform == "win32"


def run(command, folder):
    result = subprocess.run(command, cwd=str(folder), stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    text = result.stdout.decode("utf-8", "replace")
    if result.returncode != 0:
        sys.exit("%s failed:\n%s" % (command, text))
    return text


def visual_c(command, folder):
    finder = Path("C:/Program Files (x86)/Microsoft Visual Studio/Installer/vswhere.exe")
    studio = run([str(finder), "-latest", "-products", "*", "-property", "installationPath"], folder).strip()
    batch = folder / "compile.bat"
    batch.write_text('@call "%s\\VC\\Auxiliary\\Build\\vcvars64.bat" >nul\n@%s\n' % (studio, command))
    run(["cmd", "/d", "/c", str(batch)], folder)


def main():
    archive, languages = Path(sys.argv[1]).resolve(), sys.argv[2:] or ["c", "cpp"]
    place = Path(tempfile.mkdtemp(prefix="a folder with spaces "))
    shutil.unpack_archive(str(archive), str(place))
    folder = next(place.iterdir())
    answers = {}
    for language, name, code in (("c", "myprogram.c", C), ("cpp", "myprogram.cpp", CPP)):
        if language not in languages:
            continue
        (folder / name).write_text(code)
        if WINDOWS:
            options = "/O2 /I." if language == "c" else "/std:c++17 /EHsc /O2 /Icpp"
            visual_c("cl /nologo %s %s x64\\Release\\LocalDatetimeDLL.lib x64\\Release\\UltimateDatetimeDLL.lib /Fe:x64\\Release\\%s.exe" % (options, name, language), folder)
            answers[language] = run([str(folder / "x64" / "Release" / (language + ".exe"))], folder)
        else:
            compiler = ["cc", "-std=gnu11", "-I."] if language == "c" else ["c++", "-std=c++17", "-Icpp"]
            program = folder / ("program_" + language)
            run(compiler + ["-O2", name, "-o", str(program), "-Lbuild", "-lLocalDatetimeDLL", "-lUltimateDatetimeDLL", "-Wl,-rpath,%s" % (folder / "build"), "-lm"], folder)
            answers[language] = run([str(program)], folder)
    if "csharp" in languages:
        (folder / "test").mkdir()
        (folder / "test" / "test.csproj").write_text(PROJECT)
        (folder / "test" / "Program.cs").write_text(CSHARP)
        answers["csharp"] = run(["dotnet", "run", "--project", "test"], folder)
    if "julia" in languages:
        (folder / "test.jl").write_text(JULIA)
        answers["julia"] = run([shutil.which("julia"), "--startup-file=no", "test.jl"], folder)
    shutil.rmtree(str(place), ignore_errors=True)
    for language, answer in answers.items():
        print("%s: %s" % (language, answer.strip()))
        if answer.strip().splitlines()[-1] != "23-Jul-2019 19:45 +/- 1 minute Asia/Kathmandu":
            sys.exit("That is wrong")


if __name__ == "__main__":
    main()
