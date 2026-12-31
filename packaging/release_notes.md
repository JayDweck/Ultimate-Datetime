Dates and times from the Big Bang to the year 100 billion, to a resolution of one attosecond, with precision, uncertainty, leap seconds, time zones and historical calendars.

## New in 1.0.1

This version corrects some wrong answers. They came from calling the library billions of times with random values. If you use 1.0.0, please replace it.

- **Adding a calendar length with an uncertainty.** A time plus a `RelCalCoords` had an uncertainty 3 to 4 times too large, if the length's precision was months or coarser. "1 month ± 1 month" gave ± 3 months. If you saved results like this, calculate them again.
- **Adding an exact whole number to an uncertain number**, or subtracting one, rounded the result to a whole number. 1 - 0.25 gave 0 ± 0.5. Dates, times and lengths were not affected.
- **Years after the first billion.** Some weekdays, leap days and Julian dates were wrong. Julian dates that far ahead are now marked "Julian".
- **Values that are not valid.** A precision that does not exist could stop a program. This and some other mistakes now give an error, such as a calendar that is not a real date.
- **For C programs.** `isValidCalendar` is new. `offsetLocalCalCoords_old`, `offsetLocalCalCoordsDT_old` and `adjustPrecisionUncertainty`, which nothing used, are gone. `uInt32Mult` gives the right answer. The manual says when comparing local calendar values stops the program.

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
