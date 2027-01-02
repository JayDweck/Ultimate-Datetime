"""Make the contents of the repository github.com/JayDweck/UltimateDatetime.jl, from which Julia's registry takes the package.

    python packaging/make_julia.py FOLDER [URL]

FOLDER has the Ultimate-Datetime-...-libraries-... files of all five systems.  This makes, in build/julia:
    UltimateDatetime.jl  The files of the repository
    libraries            A file with the C libraries for each system, to put in a release there with the tag libraries-VERSION
URL is where the libraries will be, for a test.  Julia downloads the one for its system when somebody adds the package.
"""
import gzip
import hashlib
import io
import re
import shutil
import subprocess
import sys
import tarfile
from pathlib import Path

from make_nuget import libraries

PROJECT = Path(__file__).resolve().parent.parent
REPOSITORY = "https://github.com/JayDweck/UltimateDatetime.jl"
# The name in our files, then what Julia calls the system and the processor
SYSTEMS = {"Windows-x64": ("windows", "x86_64"), "Linux-x64": ("linux", "x86_64"), "Linux-ARM64": ("linux", "aarch64"),
           "macOS-Apple-silicon": ("macos", "aarch64"), "macOS-Intel": ("macos", "x86_64")}


def tree_hash(files):
    """What git would call a folder with these files, which is how Julia checks it"""
    entries = b""
    for name, data in sorted(files):
        entries += b"100755 " + name.encode() + b"\0" + hashlib.sha1(b"blob %d\0" % len(data) + data).digest()
    return hashlib.sha1(b"tree %d\0" % len(entries) + entries).hexdigest()


def compress(files):
    """The same files always make the same archive"""
    result = io.BytesIO()
    with gzip.GzipFile(fileobj=result, mode="wb", filename="", mtime=0) as zipped, tarfile.open(fileobj=zipped, mode="w", format=tarfile.USTAR_FORMAT) as archive:
        for name, data in sorted(files):
            item = tarfile.TarInfo(name)
            item.size, item.mode = len(data), 0o755  # Windows does not load a library that is not executable
            archive.addfile(item, io.BytesIO(data))
    return result.getvalue()


def main(folder, url=None):
    version = re.search(r'^version = "(.+)"', (PROJECT / "julia" / "Project.toml").read_text(encoding="utf-8"), re.M).group(1)
    url = url or "%s/releases/download/libraries-%s" % (REPOSITORY, version)
    output = PROJECT / "build" / "julia"
    shutil.rmtree(output, ignore_errors=True)
    package, archives = output / "UltimateDatetime.jl", output / "libraries"
    archives.mkdir(parents=True)
    tracked = subprocess.run(["git", "ls-files", "julia", "packaging/julia"], cwd=PROJECT, check=True, capture_output=True, text=True).stdout.split("\n")
    for name in filter(None, tracked):
        relative = Path(name).relative_to("julia" if name.startswith("julia/") else "packaging/julia")
        target = package / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes((PROJECT / name).read_bytes().replace(b"\r\n", b"\n"))
    (package / "LICENSE.md").write_bytes((PROJECT / "LICENSE.md").read_bytes().replace(b"\r\n", b"\n"))
    artifacts = "# The C libraries, from packaging/make_julia.py in github.com/JayDweck/Ultimate-Datetime\n"
    for system, (os, processor) in SYSTEMS.items():
        found = list(Path(folder).glob("Ultimate-Datetime-%s-libraries-%s.*" % (version, system)))
        if len(found) != 1:
            raise SystemExit("There must be one file of version %s for %s, and not %d" % (version, system, len(found)))
        files = libraries(found[0])
        data = compress(files)
        name = "ultimate-datetime-%s-%s-%s.tar.gz" % (version, os, processor)
        (archives / name).write_bytes(data)
        artifacts += '\n[[libraries]]\narch = "%s"\ngit-tree-sha1 = "%s"\n%sos = "%s"\n\n    [[libraries.download]]\n    sha256 = "%s"\n    url = "%s/%s"\n' % (
            processor, tree_hash(files), 'libc = "glibc"\n' if os == "linux" else "", os, hashlib.sha256(data).hexdigest(), url, name)
    (package / "Artifacts.toml").write_bytes(artifacts.encode())
    print("Made %s %s" % (package, version))


if __name__ == "__main__":
    if len(sys.argv) not in (2, 3):
        raise SystemExit(__doc__)
    main(*sys.argv[1:])
