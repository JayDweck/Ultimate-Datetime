"""Install the PostgreSQL extension from the download, in each version of PostgreSQL, and run its tests.

    python packaging/test_postgres.py build/downloads/Ultimate-Datetime-...-PostgreSQL-Windows-x64.zip

It uses the copies of PostgreSQL that get_postgres.py made, and starts each as a new server that it deletes afterwards."""
import os
import shutil
import socket
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

PROJECT = Path(__file__).resolve().parent.parent
SERVERS = PROJECT / "build" / "postgresql"


def test(version, download, folder):
    # A copy, so that an extension that was built and installed before is not tested by mistake
    server = folder / ("PostgreSQL (test) " + version)
    shutil.copytree(str(SERVERS / version), str(server), ignore=shutil.ignore_patterns("include", "ultimate_datetime*"))
    result = subprocess.run([str(download / "install.bat"), str(server)], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL)
    print(result.stdout.decode("utf-8", "replace").strip())
    if result.returncode != 0:
        raise SystemExit("install.bat failed")
    with socket.socket() as free:
        free.bind(("127.0.0.1", 0))
        port = str(free.getsockname()[1])
    data = folder / ("data" + version)
    environment = dict(os.environ, PGPORT=port, PGUSER="postgres", PGHOST="127.0.0.1", PGCLIENTENCODING="UTF8")

    def run(program, *arguments, **options):
        return subprocess.run([str(server / "bin" / program)] + [str(a) for a in arguments], env=environment, check=True, **options)

    run("initdb", "-D", data, "-U", "postgres", "-A", "trust", "-E", "UTF8", "--locale=C", stdout=subprocess.DEVNULL)
    run("pg_ctl", "-D", data, "-l", folder / ("log%s.txt" % version), "-o", "-p " + port, "-w", "start", stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        for name in ("ultimate_datetime", "uncertain"):
            with open(PROJECT / "postgres" / "sql" / (name + ".sql"), "rb") as source:
                output = run("psql", "-X", "-a", "-q", "-d", "postgres", stdin=source, stdout=subprocess.PIPE, stderr=subprocess.STDOUT).stdout
            right = (PROJECT / "postgres" / "expected" / (name + ".out")).read_text(encoding="utf-8")
            if output.decode("utf-8").replace("\r\n", "\n") != right:
                wrong = PROJECT / "build" / "postgres" / ("%s-%s.out" % (name, version))
                wrong.write_bytes(output)
                raise SystemExit("PostgreSQL %s: the results are different.  See %s" % (version, wrong))
    finally:
        run("pg_ctl", "-D", data, "-m", "fast", "-w", "stop", stdout=subprocess.DEVNULL)
    print("PostgreSQL %s: the tests passed" % version)


def main():
    folder = Path(tempfile.mkdtemp(prefix="extension "))
    try:
        with zipfile.ZipFile(sys.argv[1]) as archive:
            archive.extractall(str(folder))
        download, = folder.iterdir()
        for version in ("16", "17", "18"):
            test(version, download, folder)
        result = subprocess.run([str(download / "install.bat"), str(folder)], stdout=subprocess.PIPE, stdin=subprocess.DEVNULL)
        if result.returncode == 0 or b"does not have" not in result.stdout:
            raise SystemExit("install.bat did not report a folder without PostgreSQL")
    finally:
        shutil.rmtree(str(folder), ignore_errors=True)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main()
