"""Put the files for one download in a folder, and compress it.  .github/workflows/downloads.yml runs this.

    python packaging/make_downloads.py libraries PLATFORM    Build the libraries first
    python packaging/make_downloads.py demonstrations        Windows only.  See downloads.yml for what to build first.
    python packaging/make_downloads.py postgres              Windows only.  Run get_postgres.py first.
    python packaging/make_downloads.py r                     The R package with its C source

The results go into build/downloads.  Folders have the same names as in the project, so that what the manual says about the
project folder is also true of a download."""
import re
import shutil
import subprocess
import sys
import tarfile
import zipfile
from pathlib import Path

PROJECT = Path(__file__).resolve().parent.parent
OUTPUT = PROJECT / "build" / "downloads"
VERSION = re.search(r'^version = "(.+)"', (PROJECT / "python" / "pyproject.toml").read_text(encoding="utf-8"), re.M).group(1)
HEADERS = ["UltimateDatetimeDLL/UltimateDatetime.h", "LocalDatetimeDLL/LocalDatetime.h", "LocalDatetimeDLL/rules.h", "LocalDatetimeDLL/timezones.h"]
LIBRARIES = {"win32": ["x64/Release/%s.dll", "x64/Release/%s.lib"], "darwin": ["build/lib%s.dylib"]}.get(sys.platform, ["build/lib%s.so"])


def tracked(*paths):
    """The files in git, so that nothing else is included by accident"""
    names = subprocess.check_output(["git", "ls-files", "-z", "--", *paths], cwd=str(PROJECT)).decode("utf-8").split("\0")
    assert len(names) > 1, paths
    return [name for name in names if name]


def copy(folder, names):
    for name in names:
        target = folder / name
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(str(PROJECT / name), str(target))


def built(pattern=None):
    return [pattern % name for pattern in ([pattern] if pattern else LIBRARIES) for name in ("UltimateDatetimeDLL", "LocalDatetimeDLL")]


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(text.replace("\n", "\r\n" if sys.platform == "win32" else "\n").encode("utf-8"))


def compress(folder, windows):
    """Use the format that each system can open without installing anything"""
    files = sorted(path for path in folder.rglob("*") if path.is_file())
    if windows:
        result = OUTPUT / (folder.name + ".zip")
        with zipfile.ZipFile(str(result), "w", zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
            for path in files:
                archive.write(str(path), str(path.relative_to(folder.parent)))
    else:
        result = OUTPUT / (folder.name + ".tar.gz")
        with tarfile.open(str(result), "w:gz") as archive:
            for path in files:
                archive.add(str(path), str(path.relative_to(folder.parent)))
    print("%s: %d files, %.1f MB" % (result, len(files), result.stat().st_size / 1e6))


def new_folder(name):
    folder = OUTPUT / name
    if folder.exists():
        shutil.rmtree(str(folder))
    folder.mkdir(parents=True)
    return folder


def libraries(platform):
    folder = new_folder("Ultimate-Datetime-%s-libraries-%s" % (VERSION, platform))
    copy(folder, HEADERS + built() + tracked("LICENSE.md", "MANUAL.md", "cpp/ultimate_datetime.hpp", "cpp/README.md", "csharp/UltimateDatetime", "Julia Integration/UltimateDT.jl"))
    write(folder / "READ ME FIRST.txt", """Ultimate Datetime %s: libraries for %s

These are the built C libraries, and the files that C, C++, C# and Julia programs need to use them.  Nothing needs to be
built.  This folder has the same layout as the project folder in the manual, so its instructions work here:

    C       MANUAL.md, chapter 11
    C++     MANUAL.md, chapter 12
    C#      MANUAL.md, chapter 13
    Julia   MANUAL.md, chapter 14

The Python and R packages are separate downloads.%s

https://github.com/JayDweck/Ultimate-Datetime
""" % (VERSION, platform, "" if sys.platform != "darwin" else """

macOS does not let programs use libraries from the internet at first.  To allow these, run this in this folder:

    xattr -dr com.apple.quarantine ."""))
    compress(folder, sys.platform == "win32")


def demonstrations():
    folder = new_folder("Ultimate-Datetime-%s-demonstrations-Windows-x64" % VERSION)
    source = (".c", ".cpp", ".h", ".cs", ".csproj")
    demos = [name for name in tracked("demos") if not name.endswith(source) and name not in ("demos/build.bat", "demos/CMakeLists.txt", "demos/test_demos.py", "demos/test_code.py")]
    copy(folder, demos + built("x64/Release/%s.dll") + built("build/demos/Release/%s.dll") + ["build/demos/Release/c_demo.exe", "build/demos/Release/cpp_demo.exe"] +
         tracked("LICENSE.md", "MANUAL.md", "Julia Integration/UltimateDT.jl", "python/ultimate_datetime", "csharp/README.md", "csharp/Demo/picture.png"))
    # dotnet publish made these, with .NET included
    for name, target in (("csharp", "demos/csharp"), ("wpf", "demos/wpf")):
        shutil.copytree(str(PROJECT / "build" / "publish" / name), str(folder / target), ignore=shutil.ignore_patterns("*.pdb", "*.xml"))
        assert (folder / target / "UltimateDatetimeDLL.dll").is_file() and (folder / target / "LocalDatetimeDLL.dll").is_file(), target
    write(folder / "launcher.bat", '@echo off\nrem Show the demonstrations in every language, in one window.  Double-click this file.\ncall "%~dp0demos\\launcher.bat"\n')
    write(folder / "READ ME FIRST.txt", """Ultimate Datetime %s: demonstrations for Windows

Extract this whole folder first.  Do not run the programs from inside the zip file.

To see every language in one window, double-click launcher.bat.  It needs Python 3.9 or later, from https://www.python.org.
Without Python, double-click one of these in the demos folder:

    c_demo.bat           C, which needs nothing else
    cpp_demo.bat         C++, which needs nothing else
    csharp_demo.bat      C#, which needs nothing else
    python_demo.bat      Python 3.9 or later
    julia_demo.bat       Julia 1.10 or later, with the package Nullables
    r_demo.bat           R 4.2 or later, with the Ultimate Datetime package for R, which is a separate download

There is another C# program, with similar pages, in demos\\wpf\\UltimateDatetimeDemo.exe.

Windows may say that it protected your PC, since these programs are not signed.  Select "More info", then "Run anyway".
The programs only use this computer, and never the internet.

https://github.com/JayDweck/Ultimate-Datetime
""" % VERSION)
    compress(folder, True)


def postgres():
    """The extension for each version of PostgreSQL, which must be built separately"""
    folder = new_folder("Ultimate-Datetime-%s-PostgreSQL-Windows-x64" % VERSION)
    servers = sorted((PROJECT / "build" / "postgresql").iterdir())
    versions = [server.name for server in servers if server.is_dir()]
    assert versions == ["16", "17", "18"], versions
    for version in versions:
        library = PROJECT / "build" / "postgres" / "ultimate_datetime.dll"
        if library.is_file():
            library.unlink()
        subprocess.run([str(PROJECT / "postgres" / "build.bat"), str(PROJECT / "build" / "postgresql" / version)], check=True)
        (folder / version).mkdir()
        shutil.copy2(str(library), str(folder / version))
    (folder / "extension").mkdir()
    for name in tracked("postgres/*.control", "postgres/ultimate_datetime--*.sql"):
        shutil.copy2(str(PROJECT / name), str(folder / "extension"))
    copy(folder, ["LICENSE.md", "MANUAL.md"])
    shutil.copy2(str(PROJECT / "postgres" / "install.bat"), str(folder))
    write(folder / "READ ME FIRST.txt", """Ultimate Datetime %s: PostgreSQL extension for Windows

This is for PostgreSQL 16, 17 and 18, for 64-bit Windows.

1. Extract this whole folder.  Do not run the program from inside the zip file.
2. Right-click install.bat, and select "Run as administrator".  It finds PostgreSQL in C:\\Program Files\\PostgreSQL.
   For another place, use a command prompt:  install.bat "D:\\PostgreSQL\\18"
3. In each database that needs it, run as a superuser:  CREATE EXTENSION ultimate_datetime;

Windows may say that it protected your PC, since this is not signed.  Select "More info", then "Run anyway".

How to use it is in chapter 17 of MANUAL.md, and Appendix H lists everything.

https://github.com/JayDweck/Ultimate-Datetime
""" % VERSION)
    compress(folder, True)


def r_source():
    """R compiles the C library from the project folder, so put a copy of it in the package"""
    folder = new_folder("ultimatedatetime")
    for name in tracked("r"):
        target = folder / Path(name).relative_to("r")
        target.parent.mkdir(parents=True, exist_ok=True)
        data = (PROJECT / name).read_bytes().replace(b"\r\n", b"\n")
        if name.startswith("r/src/") and name.endswith(".c"):
            assert data.count(b"../../") == 1, name
            data = data.replace(b"../../", b"library/")
        target.write_bytes(data)
    for name in tracked("UltimateDatetimeDLL/*.[ch]", "LocalDatetimeDLL/*.[ch]"):
        target = folder / "src" / "library" / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes((PROJECT / name).read_bytes().replace(b"\r\n", b"\n"))
    result = OUTPUT / ("ultimatedatetime_%s.tar.gz" % VERSION)
    with tarfile.open(str(result), "w:gz") as archive:
        archive.add(str(folder), "ultimatedatetime")
    print("%s: %.1f MB" % (result, result.stat().st_size / 1e6))


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "libraries":
        libraries(sys.argv[2])
    elif sys.argv[1:] == ["demonstrations"]:
        demonstrations()
    elif sys.argv[1:] == ["postgres"]:
        postgres()
    elif sys.argv[1:] == ["r"]:
        r_source()
    else:
        sys.exit(__doc__)
