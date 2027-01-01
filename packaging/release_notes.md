Dates and times from the Big Bang to the year 100 billion, to a resolution of one attosecond, with precision, uncertainty, leap seconds, time zones and historical calendars.

## New in 2.0.0

**A date without an uncertainty is now the whole day.** 23 July 2019, to the day, is from midnight to midnight. Before, it was 23 July ± 12 hours, which is from noon to noon:

| Could it be 23 July? | 1.1.0 | 2.0.0 |
|---|---|---|
| 22 July 15:00 | Yes | No |
| 23 July 09:00 | Yes | Yes |
| 23 July 15:00 | No | Yes |

The same is true for every unit up to a year, in UTC and in time zones, in every language and in PostgreSQL. A day in a time zone has 23 or 25 hours when the clocks change, and a month has its own length. [The manual](https://github.com/JayDweck/Ultimate-Datetime/blob/master/MANUAL.md#whole-units) explains it.

**The time between two dates on the calendar,** such as 1 year, 2 months and 3 days, with its uncertainty. It is `calendar_difference` in Python and R, `calendarDifference` in C++ and Julia, `CalendarDifference` in C#, and `calendarDifferenceUTCDatetimes` or `calendarDifferenceLocalDatetimes` in C.

**A [developer guide](https://github.com/JayDweck/Ultimate-Datetime/blob/master/DEVELOPER_GUIDE.md)** describes how the library works, and its algorithms.

### If you use an earlier version

- **Some comparisons have other answers,** as in the table. For the old meaning, give the uncertainty: a precision of a day with an uncertainty of -12 is still 12 hours each way.
- **Saved values keep their old meaning.** A day that was saved by an earlier version is still ± 12 hours.
- **PostgreSQL:** the types and their sizes are the same, so your tables do not change. Install the new library, then connect again. Write `'2019-07-23 to the day'` for a whole day.
- **The calendar codes with 1 or 2 billion added are gone.** Use the code itself.

### Corrected

- Adding an offset to a `CalCoords` could be wrong when it crossed the days that a change of calendar skipped.
- Going back from the first 0.05 second of August 1961 to the Big Bang gave an error.
- The manual's example for TimescaleDB did not work.

Please also read what [1.0.2](https://github.com/JayDweck/Ultimate-Datetime/releases/tag/v1.0.2) and [1.0.1](https://github.com/JayDweck/Ultimate-Datetime/releases/tag/v1.0.1) corrected, if yours is older.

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
