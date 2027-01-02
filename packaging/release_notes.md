Dates and times from the Big Bang to the year 100 billion, to a resolution of one attosecond, with precision, uncertainty, leap seconds, time zones and historical calendars.

## New in 2.3.0

- **Combine uncertain times.** If one person saw something at 10:00 ± 10 minutes, and another at 10:15 ± 10 minutes, it was between 10:05 and 10:10. The library finds that, or tells you that they can't both be right.
- **How likely is one time before another?** From 0 to 1, for two uncertain times. [The manual](https://github.com/JayDweck/Ultimate-Datetime/blob/master/MANUAL.md#how-likely-is-one-time-before-another) says what it assumes.
- **Round** to the nearest hour, 15 minutes, day, quarter of a year and so on, or up or down. A local time is rounded in its time zone, also when the clocks change.
- **Unix time, Julian dates and GPS time**, to exchange times with other programs.
- **Read lengths of time from text**, such as `3d 4h ± 5 minutes`, `90 min` or `P3DT4H`.
- **Time zone abbreviations**, such as EST, or EDT in summer.

| | Combine | Likelihood | Round | Unix time | Lengths | Abbreviation |
|---|---|---|---|---|---|---|
| C | `commonRangeUTCDatetimes` | `probabilityLessUTCDatetimes` | `roundUTCDatetime` | `unixTimeOfUTCDatetime` | `readTAIRelDatetime` | `getTimeZoneAbbreviation` |
| C++, JavaScript | `commonRange` | `probabilityBefore` | `roundTo` | `toUnix` | `fromText` | `zoneAbbreviation` |
| C# | `CommonRange` | `ProbabilityBefore` | `RoundTo` | `ToUnix` | `Parse` | `ZoneAbbreviation` |
| Julia | `commonRange` | `probabilityBefore` | `roundTo` | `toUnix` | `TAIRelDatetime(text)` | `zoneAbbreviation` |
| PostgreSQL | `*`, for two ranges | `probability_before` | `round_to` | `to_unix` | `tai_duration` | `zone_abbreviation` |
| Python | `common_range` | `probability_before` | `round_to` | `to_unix` | `from_text` | `zone_abbreviation` |
| R | `common_range` | `probability_before` | `round_to` | `to_unix` | `rel_from_text` | `zone_abbreviation` |

**PostgreSQL:** the extension is now version 1.1. In each database that has it, run `ALTER EXTENSION ultimate_datetime UPDATE;` after you install the new files.

Nothing that worked before has changed.

If you use a version before 2.2.0, please read [what it changed](https://github.com/JayDweck/Ultimate-Datetime/releases/tag/v2.2.0): in PostgreSQL, 8 digits are now a date.

If you use a version before 2.1.0 with Julia, please read [what it changed](https://github.com/JayDweck/Ultimate-Datetime/releases/tag/v2.1.0).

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
