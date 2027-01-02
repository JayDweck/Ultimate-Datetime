"""Show all of the demonstrations in one window, with a button for each language.

    python demos/launcher.py                        Show the window
    python demos/launcher.py --port 8123 --serve    Only answer questions, for a test or another browser

It starts the program for a language when you first choose it, and passes on the questions from the pages.  The programs
stop when you close the window.  It needs Python 3.9 or later.  The others are only needed to choose them."""
import atexit
import json
import os
import re
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import time
import urllib.parse
import urllib.request
from pathlib import Path

import python_demo

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parent
WINDOWS = sys.platform == "win32"
BUILT = PROJECT / "build" / "demos" / "Release"


class Missing(Exception):
    """A language cannot be used.  The message says what it needs."""


def newest(*folders):
    """When a file in the folders was last changed"""
    return max(path.stat().st_mtime for folder, pattern in folders for path in folder.glob(pattern))


def build(command):
    """Run a compiler, and return an error with its last lines if it fails"""
    result = subprocess.run(command, cwd=str(PROJECT), stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if result.returncode != 0:
        lines = result.stdout.decode("utf-8", "replace").strip().splitlines()
        raise Missing("It could not be built:  " + "  ".join([line for line in lines if "error" in line.lower()][:6] or lines[-6:]))


BUILDING = threading.Lock()  # C and C++ are built together


def find_c(name):
    program = BUILT / (name + (".exe" if WINDOWS else ""))

    def prepare():
        if not (HERE / "server.h").is_file():
            return  # These were downloaded without their source
        with BUILDING:
            changed = newest((HERE, "*.c*"), (HERE, "*.h"), (HERE, "CMakeLists.txt"), (PROJECT / "cpp", "*.hpp"), (PROJECT / "LocalDatetimeDLL", "*.[ch]"),
                             (PROJECT / "UltimateDatetimeDLL", "*.[ch]"))
            if program.is_file() and program.stat().st_mtime >= changed:
                return
            if WINDOWS:
                build(["cmd", "/d", "/c", str(HERE / "build.bat")])
            else:
                build(["cmake", "-S", str(HERE), "-B", str(BUILT.parent), "-DCMAKE_BUILD_TYPE=Release"])
                build(["cmake", "--build", str(BUILT.parent)])
            os.utime(str(program))  # It is up to date, even if it did not need to be built again
    if not program.is_file():
        studio = Path(os.environ.get("ProgramFiles(x86)", "/none"), "Microsoft Visual Studio", "Installer", "vswhere.exe")
        if not (studio.is_file() if WINDOWS else shutil.which("cmake")):
            raise Missing("C and C++ need %s." % ("Visual Studio" if WINDOWS else "CMake and a compiler"))
    return [str(program)], prepare


def find_csharp():
    program = HERE / "csharp" / "csharp_demo.exe"
    if program.is_file():  # This was downloaded, and includes .NET
        return [str(program)], None
    dotnet = shutil.which("dotnet")
    if not dotnet:
        raise Missing("C# needs the .NET SDK.")
    return ([dotnet, str(HERE / "csharp" / "bin" / "Release" / "net6.0" / "csharp_demo.dll")],
            lambda: build([dotnet, "build", str(HERE / "csharp"), "-c", "Release", "-v", "quiet", "-nologo"]))


def find_python():
    return [sys.executable, str(HERE / "python_demo.py")], None


def find_r():
    path = shutil.which("Rscript")
    if not path and WINDOWS:
        installed = Path(os.environ.get("ProgramFiles", "/none"), "R").glob("R-*/bin/Rscript.exe")
        path = max(map(str, installed), key=lambda name: [int(part) for part in Path(name).parent.parent.name[2:].split(".") if part.isdigit()], default=None)
    if not path:
        raise Missing("R was not found.")
    return [path, str(HERE / "r_demo.R")], None


def find_julia():
    path = shutil.which("julia")
    if not path and WINDOWS:  # Its installer does not add it to the path, unless you ask
        installed = Path(os.environ.get("LocalAppData", "/none"), "Programs").glob("Julia*/bin/julia.exe")
        path = max(map(str, installed), key=lambda name: [int(part) for part in re.findall(r"\d+", Path(name).parent.parent.name)], default=None)
    if not path:
        raise Missing("Julia was not found.")
    return [path, "--startup-file=no", str(HERE / "julia_demo.jl")], None


# The order on the page: the name, how to find the program, and what to say while it starts
COMPILED = "The first time, this builds it, which takes about half a minute."
LANGUAGES = {
    "c": ("C", lambda: find_c("c_demo"), COMPILED),
    "cpp": ("C++", lambda: find_c("cpp_demo"), COMPILED),
    "csharp": ("C#", find_csharp, "This builds it first."),
    "python": ("Python", find_python, ""),
    "r": ("R", find_r, ""),
    "julia": ("Julia", find_julia, "Julia compiles each page the first time that you open it."),
}


# What a program prints without the package that it needs, and what to do about it
PACKAGES = {
    "ultimatedatetime": "R needs the Ultimate Datetime package for R.  The manual says how to install it.  Then open this window again.",
    "No module named 'ultimate_datetime'": "Python needs the Ultimate Datetime package.  The manual says how to install it.  Then open this window again.",
}


class Program:
    """The demonstration in one language"""

    def __init__(self, language):
        self.language = language
        self.command, self.prepare = LANGUAGES[language][1]()
        self.starting, self.process, self.address = threading.Lock(), None, ""

    def start(self):
        """Start the program, unless it is running, and wait until it answers"""
        with self.starting:
            if self.process and self.process.poll() is None:
                return
            if self.prepare:
                self.prepare()
            with socket.socket() as s:
                s.bind(("127.0.0.1", 0))
                port = s.getsockname()[1]
            self.log = tempfile.TemporaryFile()
            self.process = subprocess.Popen(self.command + ["--port", str(port), "--serve"], stdin=subprocess.DEVNULL, stdout=self.log, stderr=subprocess.STDOUT)
            self.address = "http://127.0.0.1:%d/" % port + ("custom/ultimate_datetime/" if self.language == "r" else "")
            for _ in range(600):
                try:
                    self.ask("ping", {})
                    return
                except OSError:
                    if self.process.poll() is not None:
                        break
                    time.sleep(0.1)
            self.stop()
            output = self.output()
            for problem, advice in PACKAGES.items():
                if problem in output:
                    raise Missing(advice)
            raise Missing("%s did not start:  %s" % (LANGUAGES[self.language][0], "  ".join(output.strip().splitlines()[:4])))

    def output(self):
        """What the program has printed"""
        self.log.seek(0)
        return self.log.read().decode("utf-8", "replace")

    def ask(self, name, values):
        """The answer to a question, as JSON"""
        url = self.address + "api/" + name + ("?" + urllib.parse.urlencode(values) if values else "")
        with urllib.request.urlopen(url, timeout=60) as reply:
            return reply.read()

    def stop(self):
        if self.process and self.process.poll() is None:
            if WINDOWS:  # Some start another program, which must also stop
                subprocess.run(["taskkill", "/F", "/T", "/PID", str(self.process.pid)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            else:
                self.process.kill()
            self.process.wait()


class Launcher(python_demo.Handler):
    programs = {}
    missing = {}

    def answer(self, name, values):
        start = time.perf_counter()
        language = values.pop("language", "python")
        try:
            if name == "ping":
                answer = b"{}"
            else:
                program = self.programs[language]
                program.start()
                answer = program.ask(name, values)
            answer = json.loads(answer.decode("utf-8"))
            if name == "info":
                answer["chosen"] = language
                answer["languages"] = [{"id": key, "name": entry[0], "note": entry[2], "missing": self.missing.get(key)} for key, entry in LANGUAGES.items()]
        except Missing as error:
            answer = {"error": str(error)}
        except Exception as error:
            answer = {"problem": "%s: %s" % (type(error).__name__, error)}
        answer.setdefault("ms", (time.perf_counter() - start) * 1000)
        return json.dumps(answer).encode()


def main():
    options = python_demo.read_options("The demonstrations of Ultimate Datetime in every language")
    chosen = os.environ.get("DEMO_LANGUAGES")  # For the test, which may not have every language
    for language in LANGUAGES:
        if chosen and language not in chosen.split(","):
            Launcher.missing[language] = "Not chosen."
            continue
        try:
            Launcher.programs[language] = Program(language)
        except Missing as error:
            Launcher.missing[language] = str(error)
    atexit.register(lambda: [program.stop() for program in Launcher.programs.values()])
    python_demo.run(options, Launcher)


if __name__ == "__main__":
    main()
