Dates and times from the Big Bang to the year 100 billion, to a resolution of one attosecond, with precision, uncertainty, leap seconds, time zones and historical calendars.

## New in 1.0.2

This version corrects two wrong answers. They came from comparing the library with independent sources, such as the IANA time zone compiler, the leap second tables of the US Naval Observatory, and Java's calendars. The time zones, leap seconds and calendars agreed.

- **The last weekday of a month, on or after a day.** The rule ignored the earliest day. The last Tuesday of March 2019, from the 29th on, gave the 26th. There is no such day, so it is now an error. Rules for the last week without an earliest day were not affected.
- **An uncertain number smaller than its precision** always became 0. It is now rounded to the nearest. (891 ± 1) - (800 ± 200) gave 0 ± 200, and now gives 100 ± 200.
- **The manual** says that the uncertainty of a quotient is an estimate, if the relative uncertainties are large.

If you use 1.0.0, please also read [what 1.0.1 corrected](https://github.com/JayDweck/Ultimate-Datetime/releases/tag/v1.0.1).

## Downloads

| You want | Download |
|---|---|
| **To see what it does, on Windows** | `...-demonstrations-Windows-x64.zip`. Extract the whole folder, then read `READ ME FIRST.txt`. |
| The manual, to print | `...-manual.pdf` |
| C, C++, C# or Julia | `...-libraries-...` for your system |
| Python 3.9 or later | The `.whl` file for your version of Python and your system. `cp313` is Python 3.13. Then `python -m pip install` and the name of the file. |
| R 4.6 on Windows | `ultimatedatetime_....zip`, then `install.packages("the file", repos = NULL)` |
| R on another system or version | `ultimatedatetime_....tar.gz`, then `install.packages("the file", repos = NULL, type = "source")` |

- [How to use it from each language](https://github.com/JayDweck/Ultimate-Datetime/blob/master/MANUAL.md)
- The programs are not signed, so Windows may say that it protected your PC. Select **More info**, then **Run anyway**. On macOS, run `xattr -dr com.apple.quarantine .` in the extracted folder.
- `SHA256SUMS.txt` lets you check that a file is the one that GitHub built.

This has the IANA 2026f time zones and 27 leap seconds.
