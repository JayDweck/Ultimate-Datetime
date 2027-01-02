Dates and times from the Big Bang to the year 100 billion, to a resolution of one attosecond, with precision, uncertainty, leap seconds, time zones and historical calendars.

## New in 2.1.0

**Julia has a real package.** Add it once, then `using UltimateDatetime` loads it in a moment. [The manual](https://github.com/JayDweck/Ultimate-Datetime/blob/master/MANUAL.md#14-julia) describes it.

- An invalid date or time is an exception, such as `SkippedTimeError`, in place of a printed message and an empty `Nullable`.
- Times can be sorted, and used in `unique`, `Set` and `Dict`, even if they are uncertain.
- Ranges, such as `start:RelCalCoords(months=1):stop`, and whole arrays, such as `times .+ TAIRelDatetime(hours=1)`.
- Conversion to and from Julia's own `Dates`, and `now`.
- Long names for the arguments, such as `year` and `precision=:minute`, beside the short ones.

**The demonstrations show their code.** As you change a date, you see how to do the same in the language that you chose, and can copy it.

**Installers** for Windows, Linux and macOS, for people who use the library and for those who change it.

### If you use Julia

The package replaces `UltimateDT.jl`. Your types, operators and short names are the same. Change `include("Julia Integration/UltimateDT.jl")` to `using UltimateDatetime`, and catch a `DatetimeError` where you tested for an empty `Nullable`. A `DateCoords` is shown without a time, and a `CalCoords` without "UTC". The other languages have no changes of this kind.

### Also new, and corrected

- The difference of a local time from UTC is found by the C library. In Python, `utc_offset` is about 12 times faster. It is new in Julia, as `utcOffset`, and in C, as `utcOffsetOfLocalDatetime`.
- R left out powers of 10 if it could not show characters such as ⁻¹, so an uncertain 0.1 was shown as "1.0 x 10". It now shows `10^-1`.

If you use a version before 2.0.0, please read [what it changed](https://github.com/JayDweck/Ultimate-Datetime/releases/tag/v2.0.0): a date without an uncertainty is now the whole day.

## Downloads

| You want | Download |
|---|---|
| **The easiest way, on Windows** | `Install-Ultimate-Datetime.bat`. Double-click it, and it asks what you want. |
| **To see what it does, on Windows** | `...-demonstrations-Windows-x64.zip`. Extract the whole folder, then read `READ ME FIRST.txt`. |
| **The easiest way, on Linux or macOS** | `install-ultimate-datetime.sh`. Run `sh install-ultimate-datetime.sh` in a terminal. |
| To change Ultimate Datetime | `Set-Up-Ultimate-Datetime-Developer.bat` on Windows, or `set-up-ultimate-datetime-developer.sh`. It copies the project, and installs what you need to build and test it. |
| The manual, to print | `...-manual.pdf` |
| C, C++, C# or Julia | `...-libraries-...` for your system |
| PostgreSQL 16, 17 or 18 on Windows | `...-PostgreSQL-Windows-x64.zip`. Extract it, then read `READ ME FIRST.txt`. On other systems, [build it from the source](https://github.com/JayDweck/Ultimate-Datetime/blob/master/MANUAL.md#17-postgresql). |
| Python 3.9 or later | The `.whl` file for your version of Python and your system. `cp313` is Python 3.13. Then `python -m pip install` and the name of the file. |
| R 4.6 on Windows | `ultimatedatetime_....zip`, then `install.packages("the file", repos = NULL)` |
| R on another system or version | `ultimatedatetime_....tar.gz`, then `install.packages("the file", repos = NULL, type = "source")` |

- [How to use it from each language](https://github.com/JayDweck/Ultimate-Datetime/blob/master/MANUAL.md)
- The programs are not signed, so Windows may say that it protected your PC. Select **More info**, then **Run anyway**. On macOS, run `xattr -dr com.apple.quarantine .` in the extracted folder.
- `SHA256SUMS.txt` lets you check that a file is the one that GitHub built.

This has the IANA 2026f time zones and 27 leap seconds.
