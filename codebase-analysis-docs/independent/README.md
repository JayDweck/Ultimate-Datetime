# Comparison with independent sources

These scripts compare the library with programs and tables that other people wrote.

```
build.bat                                         (or: sh build.sh)
sh codebase-analysis-docs/independent/run.sh
```

It takes about 2 minutes, and stops with an error if anything differs. It needs the internet the first time, a C compiler, Java 11 or later and Python 3.9 or later. On Windows, use Git Bash with `gcc` on the path. Set `CC`, `JAVA_HOME` or `PYTHON` to choose the programs. Everything goes in `build/independent`; delete that folder to download the sources again. GitHub does not run it.

| Script | Compares | With |
|---|---|---|
| `zones.py` | All 598 time zone names from 1583 to 2499, in both directions, with skipped and repeated times | IANA's own compiler, `zic`, given the library's zone file. Also Python's `tzdata` package, from 1970. |
| `daylight.py`, `Daylight.java` | The minutes of daylight saving | Joda-Time, whose compiler reads the same file |
| `utc.py` | UTC and TAI from 1961, and the dates of leap seconds | US Naval Observatory, IERS and ERFA |
| `calendars.py`, `Calendars.java` | Julian and country calendars, weekdays, sums, differences and weekday rules, up to a billion years away | Java, and Python's `calendar` |
| `local_math.py` | Arithmetic in time zones | Python's `zoneinfo` and `dateutil` |
| `uncertain.py` | Uncertain numbers and the 20 comparisons | Exact ranges, with fractions |

## Differences that are expected

- **Fractions of a second.** A few zones had offsets such as 0:19:32.13 before 1940. `zic` and Joda-Time round them, and the library does not.
- **Differences between dates**, if the day is missing from the month reached. 30 March minus 31 January is 58 days here, and 1 month and 30 days in Java.
- **1958 to 1960** is not compared, since there was no official UTC. ERFA differs from the library by about 0.005 s in 1960.
- **Products and quotients** are only checked if both relative uncertainties are below 1%. Otherwise the library's uncertainty is an estimate.

After updating the time zones, change `version` in `run.sh`. After a new leap second, delete `build/independent` first.
