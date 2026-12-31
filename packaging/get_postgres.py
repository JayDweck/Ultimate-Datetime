"""Get the official Windows files of each version of PostgreSQL that the download supports, to build and test the extension.

    python packaging/get_postgres.py

They go into build/postgresql, in a folder for each version.  To use a newer version, get its checksum by adding .sha256 to
the address.  An extension that is built with one minor version, such as 18.7, works with the others."""
import hashlib
import sys
import urllib.request
import zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

FOLDER = Path(__file__).resolve().parent.parent / "build" / "postgresql"
VERSIONS = {
    "16": ("16.16-4", "0e826c1a89861d42ebd2cbbb39a98a6ee500e5a4777851b28649351813a9dd96"),
    "17": ("17.12-4", "a8cc32b7b87f849fe02f53a07a08f5f3fea1941bd607d347f1454e0502806a08"),
    "18": ("18.7-4", "c9bf7cec5fc3943bd89a3212db22d23394b1b14fa021432395bd1cbd05e77347"),
}


def get(major):
    version, checksum = VERSIONS[major]
    target = FOLDER / major
    if (target / "bin" / "postgres.exe").is_file():
        return "%s is already in %s" % (version, target)
    FOLDER.mkdir(parents=True, exist_ok=True)
    archive = FOLDER / (version + ".zip")
    if not archive.is_file():
        part = archive.with_suffix(".part")
        with urllib.request.urlopen("https://get.enterprisedb.com/postgresql/postgresql-%s-windows-x64-binaries.zip" % version) as source, open(part, "wb") as file:
            while True:
                data = source.read(1 << 20)
                if not data:
                    break
                file.write(data)
        part.replace(archive)
    digest = hashlib.sha256()
    with open(archive, "rb") as file:
        for data in iter(lambda: file.read(1 << 20), b""):
            digest.update(data)
    if digest.hexdigest() != checksum:
        archive.unlink()
        raise SystemExit("%s does not have the right checksum" % archive.name)
    with zipfile.ZipFile(archive) as files:
        for name in files.namelist():
            parts = name.split("/")
            if parts[0] == "pgsql" and len(parts) > 2 and parts[1] in ("bin", "include", "lib", "share") and parts[-1] and ".." not in parts:
                path = target.joinpath(*parts[1:])
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(files.read(name))
    archive.unlink()
    return "%s is in %s" % (version, target)


if __name__ == "__main__":
    if sys.platform != "win32":
        sys.exit("This is only for Windows")
    with ThreadPoolExecutor(3) as pool:
        for message in pool.map(get, VERSIONS):
            print(message)
