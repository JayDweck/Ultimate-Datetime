Dates and times from the Big Bang to the year 100 billion, to a resolution of one attosecond, with precision, uncertainty, leap seconds, time zones and historical calendars.

## New in 1.1.0

**You can now store these dates and times in PostgreSQL.** The new extension, for PostgreSQL 16 or later, has types for:

- **Exact times**, in 16 bytes, with leap seconds and attoseconds, for time series.
- **Times with an uncertainty**, in UTC or in a time zone, such as `2019-07-23 10:00 America/New_York +/- 5 minutes`.
- **Numbers with an uncertainty**, such as `9.81 +/- 0.05`, with arithmetic, sums and averages.
- **Exact lengths of time, and periods.**

They can be sorted, indexed, and grouped by hour, day or any interval. Searches can find every time that *could* be in a period. For Windows, there is a download that is ready to install. [Chapter 17 of the manual](https://github.com/JayDweck/Ultimate-Datetime/blob/master/MANUAL.md#17-postgresql) explains it.

The libraries for C, C++, C#, Julia, Python and R are the same as in 1.0.2.

If you use an earlier version, please also read what [1.0.2](https://github.com/JayDweck/Ultimate-Datetime/releases/tag/v1.0.2) and [1.0.1](https://github.com/JayDweck/Ultimate-Datetime/releases/tag/v1.0.1) corrected.

## Downloads

| You want | Download |
|---|---|
| **To see what it does, on Windows** | `...-demonstrations-Windows-x64.zip`. Extract the whole folder, then read `READ ME FIRST.txt`. |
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
