"""Run the C# tests with the finished NuGet package, as a program that installed it would use it.

    python packaging/test_nuget.py build/nuget/UltimateDatetime.2.1.0.nupkg
"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

TESTS = Path(__file__).resolve().parent.parent / "csharp" / "Tests" / "Program.cs"
# Take this package only from the folder, even if NuGet has the same version.  Keep it out of the computer's own packages.
CONFIG = """<configuration>
  <config><add key="globalPackagesFolder" value="packages" /></config>
  <packageSources><clear /><add key="here" value="%s" /><add key="nuget.org" value="https://api.nuget.org/v3/index.json" /></packageSources>
  <packageSourceMapping>
    <packageSource key="here"><package pattern="UltimateDatetime" /></packageSource>
    <packageSource key="nuget.org"><package pattern="*" /></packageSource>
  </packageSourceMapping>
</configuration>"""
PROGRAM = """<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <OutputType>Exe</OutputType><TargetFramework>%s</TargetFramework><RollForward>Major</RollForward>
    <CheckEolTargetFramework>false</CheckEolTargetFramework><LangVersion>10</LangVersion><Nullable>enable</Nullable>%s
  </PropertyGroup>
  <ItemGroup><PackageReference Include="UltimateDatetime" Version="[%s]" /></ItemGroup>
</Project>"""
# The tests need a later .NET than this one
FRAMEWORK = """using System;
using UltimateDatetime;
internal static class Program
{
    private static void Main()
    {
        var meet = new LocalDatetime("America/New_York", 2019, 7, 23, 10, precision: Precision.Minute, uncertainty: 1);
        string text = meet.ToZone("Asia/Kathmandu").ToString();
        if (!text.StartsWith("23-Jul-2019 19:45") || !text.EndsWith("Asia/Kathmandu")) throw new Exception(text);
        Console.WriteLine("ok: " + Environment.Version);
    }
}"""


def run(folder, name, project, source):
    (folder / name).mkdir()
    (folder / name / (name + ".csproj")).write_text(project, encoding="utf-8")
    (folder / name / "Program.cs").write_text(source, encoding="utf-8")
    print("==", name, flush=True)
    subprocess.run(["dotnet", "run", "--project", str(folder / name), "-c", "Release"], check=True, cwd=folder)


def main(package):
    package = Path(package).resolve()
    version = package.stem[len("UltimateDatetime."):]
    environment = [name for name in os.environ if name.upper() == "ULTIMATE_DATETIME_LIBRARY"]
    for name in environment:
        del os.environ[name]  # Only the libraries in the package
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as name:
        folder = Path(name)
        (folder / "nuget.config").write_text(CONFIG % package.parent, encoding="utf-8")
        run(folder, "modern", PROGRAM % ("net6.0", "", version), TESTS.read_text(encoding="utf-8"))
        if sys.platform == "win32":
            run(folder, "framework", PROGRAM % ("net48", "<PlatformTarget>x64</PlatformTarget>", version), FRAMEWORK)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    main(sys.argv[1])
