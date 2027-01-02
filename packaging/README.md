# Making the downloads

The **Downloads** workflow on GitHub builds everything in a release, and tests the files as a user would. It runs when something in this folder changes, except a document, but only a tag creates a release.

The **Installers** workflow tests the installers on every system: when one of them changes, for each new version, and on the first day of each month, because winget, Homebrew and Linux change by themselves. GitHub stops the monthly test if the project has no changes for 60 days. To start it by hand, open **Actions**, **Installers**, **Run workflow**.

To make a new version:

1. Change the version in `python/pyproject.toml`, `python/ultimate_datetime/__init__.py`, `csharp/UltimateDatetime/UltimateDatetime.csproj`, `r/DESCRIPTION`, `julia/Project.toml`, `javascript/package.json` and `UltimateDatetimeDLL/UltimateDatetime.h`, and what is new in `release_notes.md` here.
2. Rehearse it: open **Actions**, **Downloads**, **Run workflow**, and choose the branch. That builds every file, and tests the installers with them.
3. Merge that into `master`, and wait for the **Test** workflow to pass there.
4. Tag it, with the same version:

   ```sh
   git tag v1.0.0
   git push origin v1.0.0
   ```

5. When the **Downloads** workflow finishes, there is a draft on the [releases page](https://github.com/JayDweck/Ultimate-Datetime/releases). Only people who can change the project see it. Check it, then select **Publish release**.
6. To put the Python packages of that release on [PyPI](https://pypi.org/project/ultimate-datetime/), open **Actions**, **PyPI**, **Run workflow**, and type the tag. A version on PyPI cannot be replaced.
7. To put the C# package on [NuGet](https://www.nuget.org/packages/UltimateDatetime), do the same with **NuGet**. It makes one package from the libraries of all systems in the release, and runs the C# tests with it on each of them first.
8. To put the JavaScript package on [npm](https://www.npmjs.com/package/ultimate-datetime), do the same with **npm**. It makes the package from the tag, and tests it first.

R needs nothing: [R-universe](https://jaydweck.r-universe.dev) builds the package from `master` by itself, after each change. The repository `jaydweck.r-universe.dev` tells it where that is.

| File | What it does |
|---|---|
| `make_downloads.py` | Puts the files for a download in a folder, and compresses it |
| `test_libraries.py` | Extracts the libraries somewhere else, and builds programs with them |
| `get_postgres.py` | Gets the official Windows files of PostgreSQL 16, 17 and 18, to build the extension with. Update the versions there. |
| `test_postgres.py` | Installs the extension from the download in each of those, and runs its tests |
| `make_nuget.py` and `test_nuget.py` | Make the NuGet package from the libraries of a release, and run the C# tests with it. `nuget` has its page and its build file. |
| `make_julia.py` | Makes the contents of [UltimateDatetime.jl](https://github.com/JayDweck/UltimateDatetime.jl), from which Julia's registry takes the package, with the C libraries of a release for Julia to download. `julia` has the files that are only there. |
| `make_manual.py` | Makes a PDF of `MANUAL.md` to print, with page numbers in the contents. For A4 paper, run it with `a4`. |
| `windows/Install-Ultimate-Datetime.bat` and `.ps1` | The installer for Windows, which is part of the release. It downloads the other files of the release. |
| `windows/Set-Up-Ultimate-Datetime-Developer.bat` | Runs the same installer with `-Developer`, which copies the project, builds it and tests it |
| `unix/install-ultimate-datetime.sh` and `set-up-ultimate-datetime-developer.sh` | The same two for Linux and macOS |
| `windows/test_installer.ps1` and `unix/test_installer.sh` | Install everything on one of GitHub's computers, update it, and remove it. Do not run them on yours. |
| `release_notes.md` | What the release page says |
