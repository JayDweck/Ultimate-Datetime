"""Include the C libraries, which must be built first, in the installed package.  The rest is in pyproject.toml."""
import os
import sys
from pathlib import Path

from setuptools import setup
from setuptools.command.build_py import build_py
from setuptools.dist import Distribution

PROJECT = Path(__file__).resolve().parent.parent
PREFIX, SUFFIX = {"win32": ("", ".dll"), "darwin": ("lib", ".dylib")}.get(sys.platform, ("lib", ".so"))
FOLDER = PROJECT / "x64" / "Release" if sys.platform == "win32" else PROJECT / "build"


class BuildWithLibraries(build_py):
    def run(self):
        super().run()
        if self.editable_mode:
            return  # The package finds the libraries in the project folder
        folder = Path(os.environ.get("ULTIMATE_DATETIME_LIBRARY") or FOLDER)
        for name in ("UltimateDatetimeDLL", "LocalDatetimeDLL"):
            source = folder / (PREFIX + name + SUFFIX)
            if not source.is_file():
                raise SystemExit("%s was not found.  Build the C libraries first: see README.md." % source)
            target = Path(self.build_lib) / "ultimate_datetime" / "lib"
            self.mkpath(str(target))
            self.copy_file(str(source), str(target / source.name))


class PlatformDistribution(Distribution):
    def has_ext_modules(self):
        return True  # The wheel is only for this platform


commands = {"build_py": BuildWithLibraries}
try:
    from setuptools.command.bdist_wheel import bdist_wheel
except ImportError:
    try:
        from wheel.bdist_wheel import bdist_wheel
    except ImportError:
        bdist_wheel = None
if bdist_wheel is not None:
    class AnyPythonWheel(bdist_wheel):
        def get_tag(self):
            return ("py3", "none", super().get_tag()[2])  # The libraries do not depend on the version of Python
    commands["bdist_wheel"] = AnyPythonWheel

setup(cmdclass=commands, distclass=PlatformDistribution)
