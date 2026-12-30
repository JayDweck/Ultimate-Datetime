"""Include the C libraries, which must be built first, in the installed package.  The rest is in pyproject.toml."""
import os
import sys
from pathlib import Path

from setuptools import Extension, setup
from setuptools.command.build_ext import build_ext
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


class BuildExtension(build_ext):
    def build_extension(self, extension):
        """Never install the result of an earlier build if this one fails"""
        path = Path(self.get_ext_fullpath(extension.name))
        if path.is_file():
            path.unlink()
        super().build_extension(extension)


class PlatformDistribution(Distribution):
    def has_ext_modules(self):
        return True  # The wheel is only for this platform


commands = {"build_ext": BuildExtension, "build_py": BuildWithLibraries}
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
            python, abi, platform = super().get_tag()
            built = self.distribution.get_command_obj("build_ext")
            if any(Path(output).is_file() for output in built.get_outputs()):
                return (python, abi, platform)
            return ("py3", "none", platform)  # Without the extension, it does not depend on the version of Python
    commands["bdist_wheel"] = AnyPythonWheel

# The extension makes the package much faster.  Without a C compiler, the package is installed without it.
compiled = Extension("ultimate_datetime._compiled", ["ultimate_datetime/_compiled.c"], include_dirs=[str(PROJECT)], optional=True,
                     extra_compile_args=["/O2", "/std:c11"] if sys.platform == "win32" else ["-O2", "-std=gnu11"])
setup(cmdclass=commands, distclass=PlatformDistribution, ext_modules=[compiled])
