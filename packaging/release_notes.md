Dates and times from the Big Bang to the year 100 billion, to a resolution of one attosecond, with precision, uncertainty, leap seconds, time zones and historical calendars.

## New in 2.2.0

**Read dates and times from text**, in every language. Whatever the library writes, it can read back, with the uncertainty and the time zone:

```python
>>> LocalDatetime.from_text("20190304 10:00 America/New_York ± 5 minutes")
<LocalDatetime 04-Mar-2019 10:00 ± 5 minutes America/New_York>
```

Write dates as `20190304` or `2019-03-04`, which everybody reads in the same way. **Avoid `03/04/2019`, which is read as 4 March, as in the US, and `03.04.2019`, which is read as 3 April, as in the UK.** [The manual](https://github.com/JayDweck/Ultimate-Datetime/blob/master/MANUAL.md#dates-in-text) has all the forms.

- **ISO 8601**, such as `2019-03-04T10:00:00-05:00`, to exchange dates with other programs.
- **The next or previous clock change** of a time zone.
- **The versions** of the library and its time zones, and the last leap second that it knows. Save them with your values, to know when to adjust them.
- **PostgreSQL** also reads the text of the other languages. There, a time without an uncertainty is still exact.

| | Read text | ISO 8601 | Clock changes |
|---|---|---|---|
| C | `readUTCDatetime`, `readLocalDatetime` | `asISOUTCDatetime`, `asISOLocalDatetime` | `nextClockChange`, `previousClockChange` |
| C++ | `fromText` | `toIso` | `nextClockChange`, `previousClockChange` |
| C# | `Parse` | `ToIso` | `NextClockChange`, `PreviousClockChange` |
| JavaScript | `fromText` | `toIso` | `nextClockChange`, `previousClockChange` |
| Julia | `UTCDatetime(text)`, `LocalDatetime(text)` | `isoString` | `nextClockChange`, `previousClockChange` |
| Python | `from_text` | `to_iso` | `next_clock_change`, `previous_clock_change` |
| R | `utc_from_text`, `local_from_text` | `to_iso` | `next_clock_change`, `previous_clock_change` |

### Results that changed

- **1 to 4 billion BCE, to the nearest 10 billion years, is now 0.** It was not rounded, and 2 to 4 billion BCE was shown as "0,000,000,000 BCE".
- **In PostgreSQL, 8 digits are now a date.** `20190304 +/- 5 minutes` was in the year 20,190,304. Write that year as `20190304-01-01`.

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
