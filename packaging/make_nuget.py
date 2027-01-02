"""Make the NuGet package from the C libraries of a release.

    python packaging/make_nuget.py FOLDER

FOLDER has the Ultimate-Datetime-...-libraries-... files of all five systems.  The package goes in build/nuget.
"""
import shutil
import subprocess
import sys
import tarfile
import zipfile
from pathlib import Path, PurePosixPath

PROJECT = Path(__file__).resolve().parent.parent
SYSTEMS = {"Windows-x64": "win-x64", "Linux-x64": "linux-x64", "Linux-ARM64": "linux-arm64",
           "macOS-Apple-silicon": "osx-arm64", "macOS-Intel": "osx-x64"}


def libraries(path):
    """The name and contents of each C library in an archive"""
    if path.suffix == ".zip":
        with zipfile.ZipFile(path) as archive:
            files = [(name, archive.read(name)) for name in archive.namelist() if name.endswith(".dll")]
    else:
        with tarfile.open(path) as archive:
            files = [(item.name, archive.extractfile(item).read()) for item in archive if item.isfile() and item.name.endswith((".so", ".dylib"))]
    return [(PurePosixPath(name).name, data) for name, data in files]


def main(folder):
    output = PROJECT / "build" / "nuget"
    shutil.rmtree(output, ignore_errors=True)
    for system, runtime in SYSTEMS.items():
        found = list(Path(folder).glob("Ultimate-Datetime-*-libraries-%s.*" % system))
        if len(found) != 1:
            raise SystemExit("There must be one file of libraries for %s, and not %d" % (system, len(found)))
        files = libraries(found[0])
        if sorted("Local" in name for name, _ in files) != [False, True]:
            raise SystemExit("%s must have two libraries, and not %s" % (found[0].name, [name for name, _ in files]))
        native = output / "runtimes" / runtime / "native"
        native.mkdir(parents=True)
        for name, data in files:
            (native / name).write_bytes(data)
    subprocess.run(["dotnet", "pack", str(PROJECT / "csharp" / "UltimateDatetime"), "-c", "Release", "-o", str(output),
                    "-p:PackageRuntimes=%s" % (output / "runtimes")], check=True)
    print(*(path.name for path in output.glob("*.nupkg")))


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    main(sys.argv[1])
