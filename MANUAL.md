# Ultimate Datetime User Manual

Ultimate Datetime represents any instant from the Big Bang to the end of the year 99,999,999,999, to a resolution of one attosecond (10⁻¹⁸ second). It knows how accurately each time is known, and handles leap seconds, time zones and historical calendars. It is a C library that can be used from six languages, and to store dates and times in PostgreSQL.

## How to use this manual

- **Part 1** explains the ideas. They are the same in every language, so read it once.
- **Part 2** has a chapter for each language, with the same sections in the same order. Read the one for yours. To see it work first, start with the quick tour in that chapter. The last chapter is about storing values in a PostgreSQL database.
- **Part 3** lists every function in each language, and the error codes.

The examples in part 2 are run by the project's tests, so the output shown is what the library prints. The library has the IANA 2026f time zones and 27 leap seconds.

## Contents

**Part 1. The ideas**

1. [Getting started](#1-getting-started)
2. [Dates, times and lengths of time](#2-dates-times-and-lengths-of-time)
3. [Precision and uncertainty](#3-precision-and-uncertainty)
4. [Calendars](#4-calendars)
5. [Time zones](#5-time-zones)
6. [Leap seconds and the history of UTC](#6-leap-seconds-and-the-history-of-utc)
7. [Arithmetic](#7-arithmetic)
8. [Comparisons](#8-comparisons)
9. [Saving values, and updating the library](#9-saving-values-and-updating-the-library)
10. [Limits](#10-limits)

**Part 2. The languages**

11. [C](#11-c)
12. [C++](#12-c)
13. [C#](#13-c)
14. [Julia](#14-julia)
15. [Python](#15-python)
16. [R](#16-r)
17. [PostgreSQL](#17-postgresql)
18. [JavaScript](#18-javascript)

**Part 3. Reference**

- [Appendix A. C reference](#appendix-a-c-reference)
- [Appendix B. C++ reference](#appendix-b-c-reference)
- [Appendix C. C# reference](#appendix-c-c-reference)
- [Appendix D. Julia reference](#appendix-d-julia-reference)
- [Appendix E. Python reference](#appendix-e-python-reference)
- [Appendix F. R reference](#appendix-f-r-reference)
- [Appendix G. Error codes](#appendix-g-error-codes)
- [Appendix H. PostgreSQL reference](#appendix-h-postgresql-reference)

---

# Part 1. The ideas

## 1. Getting started

### Choose a language

| Language | Needs | Average time compared with C |
|---|---|---|
| [C](#11-c) | A C compiler | 1.0 |
| [C++](#12-c) | C++17 or later | 1.0 |
| [C#](#13-c) and other .NET languages | .NET 5 or later, or .NET Framework 4.6.1 or later | 1.2 times |
| [Julia](#14-julia) | Julia 1.10 or later | 1.2 times |
| [R](#16-r) | R 4.2 or later | 2.4 times |
| [Python](#15-python) | 64-bit Python 3.9 or later | 3 times with a C compiler, or 11 times without |

The times are the average of eight common operations on an Intel i7-11700. In C, creating a time takes 0.1 to 0.4 microseconds, and in Python 0.7 to 0.9, or about 6 [without a compiler](#the-two-versions). R is measured on whole vectors.

### Download it, ready to use

**On Windows, there is an installer.** Download [`Install-Ultimate-Datetime.bat`](https://github.com/JayDweck/Ultimate-Datetime/releases/latest/download/Install-Ultimate-Datetime.bat) and double-click it. You do not need a GitHub account. It asks which parts you want: the demonstrations, Python, R, Julia, the libraries for C, C++ and C#, and PostgreSQL. It can also install the languages themselves, if they are not on the computer. Nothing changes until it has shown you the list and you agree. Run it again to update.

Afterwards, press Start and type `Ultimate`. To remove it, choose **Uninstall Ultimate Datetime** there, or use the list of apps in Windows' settings. It asks whether to also remove each program that the installer added, such as R or Julia. It never offers to remove one that was there before, and it leaves your own files and databases.

**On Linux and macOS, there is one too.** In a terminal:

```sh
curl -fsSLO https://github.com/JayDweck/Ultimate-Datetime/releases/latest/download/install-ultimate-datetime.sh
sh install-ultimate-datetime.sh
```

It asks the same kind of questions. It needs Debian, Ubuntu, Fedora, Arch Linux or a system like them, or a Mac. Programs come from the system itself, or from [Homebrew](https://brew.sh) on a Mac with Apple silicon. On a Mac with an Intel processor, it installs Julia, but you must install Python, R or PostgreSQL yourself first. Do not run it with `sudo`: it asks for your password if it needs it. Python gets its own environment, as new systems do not let other packages into theirs. To remove everything, run the `Uninstall` file that it names at the end.

Or get the files yourself. The [latest release](https://github.com/JayDweck/Ultimate-Datetime/releases/latest) has these, so you don't need to build anything. `1.0.0` stands for the version.

| File | What it is |
|---|---|
| `Ultimate-Datetime-1.0.0-demonstrations-Windows-x64.zip` | The [demonstrations](demos/README.md) for Windows. Extract the whole folder, then read `READ ME FIRST.txt`. |
| `Ultimate-Datetime-1.0.0-libraries-....zip` or `.tar.gz` | The C libraries for one system, and the files to use them from C, C++, C# and Julia. The folder has the same layout as the project, so follow the chapter for your language in the extracted folder. |
| `ultimate_datetime-1.0.0-cp313-....whl` | The Python package. Choose the one for your version of Python, where `cp313` is 3.13, and your system. Install it with `python -m pip install` and the name of the file. |
| `Ultimate-Datetime-1.0.0-manual.pdf` | This manual, to print on Letter paper. |
| `ultimatedatetime_1.0.0.zip` | The R package for Windows, and the version of R in the release notes. Install it with `install.packages("ultimatedatetime_1.0.0.zip", repos = NULL)`. |
| `Ultimate-Datetime-2.3.0-PostgreSQL-Windows-x64.zip` | The [PostgreSQL extension](#17-postgresql) for Windows, from version 1.1.0. Extract it, then read `READ ME FIRST.txt`. |
| `ultimatedatetime_1.0.0.tar.gz` | The R package for other systems and versions of R. Install it with `install.packages("ultimatedatetime_1.0.0.tar.gz", repos = NULL, type = "source")`. It needs R's tools for compiling packages. |

The programs are not signed. Windows may say that it protected your PC: select **More info**, then **Run anyway**. On macOS, run `xattr -dr com.apple.quarantine .` in the extracted folder to allow the libraries.

### Set it up from the source

**There is a setup for developers** that does all of this: it copies the project from GitHub, installs what it needs, builds it, and runs the tests for the languages that you choose. On Windows, download [`Set-Up-Ultimate-Datetime-Developer.bat`](https://github.com/JayDweck/Ultimate-Datetime/releases/latest/download/Set-Up-Ultimate-Datetime-Developer.bat) and double-click it. On Linux and macOS:

```sh
curl -fsSLO https://github.com/JayDweck/Ultimate-Datetime/releases/latest/download/set-up-ultimate-datetime-developer.sh
sh set-up-ultimate-datetime-developer.sh
```

Or do it yourself.

These steps start with a new computer, and finish with the demonstrations.

**Windows**

1. Install Git, Python, and Visual Studio 2022 with *Desktop development with C++*. In PowerShell:

   ```powershell
   winget install --id Git.Git -e
   winget install --id Python.Python.3.13 -e
   winget install --id Microsoft.VisualStudio.2022.Community -e --override "--passive --wait --add Microsoft.VisualStudio.Workload.NativeDesktop --includeRecommended"
   ```

2. Open a new PowerShell window. Go to the folder where you keep projects, then copy the project from GitHub and build the libraries:

   ```powershell
   git clone https://github.com/JayDweck/Ultimate-Datetime.git
   cd Ultimate-Datetime
   .\build.bat test
   ```

   The last line should say that the C tests passed.

3. Start the demonstrations. The buttons for C and C++ build their programs the first time.

   ```powershell
   .\demos\launcher.bat
   ```

**Linux and macOS**

1. Install a C and a C++ compiler, Git, CMake and Python 3.9 or later. On Debian and Ubuntu:

   ```sh
   sudo apt install git build-essential cmake python3
   ```

   On macOS, run `xcode-select --install`, then `brew install cmake python` if you have [Homebrew](https://brew.sh).

2. Copy the project from GitHub, build the libraries, and start the demonstrations:

   ```sh
   git clone https://github.com/JayDweck/Ultimate-Datetime.git
   cd Ultimate-Datetime
   sh build.sh test
   python3 demos/launcher.py
   ```

**The other languages.** Install only those you want. Then, in the project folder:

| Language | Install on Windows | Then |
|---|---|---|
| Python | Above | `python -m pip install ./python`, to use it in your own programs |
| C# | `winget install --id Microsoft.DotNet.SDK.10 -e` | Nothing |
| Julia | `winget install --id Julialang.Julia -e` | In Julia: `using Pkg; Pkg.develop(path="julia")` |
| R | `winget install --id RProject.R -e` and `winget install --id RProject.Rtools -e` | In R: `install.packages("./r", repos = NULL, type = "source")` |

On other systems, get them from [dotnet.microsoft.com](https://dotnet.microsoft.com/download), [julialang.org](https://julialang.org/downloads/) and [r-project.org](https://www.r-project.org).

To update later, run `git pull`, then build again.

### Build the C library

Every language uses the C library, so build it first, unless you downloaded it. R is the exception, because its package compiles the library itself.

**Windows.** With Visual Studio 2022 installed, run `.\build.bat test` in the project folder. Or open `Ultimate Datetime.sln` in Visual Studio and build the **Release, x64** configuration. The libraries go into `x64\Release`, and need Windows 10 or later. A **Debug** build is several times slower.

**Linux and macOS.** With a C compiler installed, run this in the project folder:

```sh
sh build.sh test
```

It builds the libraries in `build/` and runs the C tests.

Then follow *Install it* in the chapter for your language.

### How values are shown

| Text | Meaning |
|---|---|
| `23-Jul-2019 10:30:15.123456789 987654321 UTC` | The last 18 digits are nanoseconds and attoseconds |
| `23-Jul-2019 10:30 ± 5 minutes UTC` | Known to within 5 minutes. C and C++ show `+/-`. |
| `15-Mar-44 BCE` | 44 BCE. Years without BCE are CE. |
| `America/New_York (-)`, `(+)` | The first or second of two repeated times: see [When the clocks go back](#when-the-clocks-go-back-repeated-times) |
| `Standard` | Standard time, without daylight saving |
| `Julian`, `Swedish` | The calendar, if it is not Gregorian |
| `1d 2h 3m 4s TAI` | An exact length of time |

---

## 2. Dates, times and lengths of time

### The types

| Type | What it is | Example |
|---|---|---|
| `UTCDatetime` | An instant in UTC, with its precision and uncertainty | 23-Jul-2019 14:00 ± 1 minute UTC |
| `LocalDatetime` | An instant in a time zone, with its precision and uncertainty | 23-Jul-2019 10:00 ± 1 minute America/New_York |
| `TAIRelDatetime` | An exact length of time | 1d 0h 0m 1s |
| `RelCalCoords` | A period on a calendar, whose length depends on where it starts | 1 year 2 months |
| `DateCoords` | A date on a calendar | 14 September 1752 |
| `CalCoords` | A date and time on a calendar, with no time zone | 14 September 1752 09:00 |
| `LocalCalCoordsDT` | A `CalCoords` with a time zone, but no precision | 23-Jul-2019 10:00 America/New_York |
| `UTCOffset` | The difference between two clocks | -05:00 |
| Uncertain number | A number with an uncertainty | 10 ± 2 |

The names are the same in every language except R, which uses `utc_datetime`, `local_datetime` and so on. An uncertain number is an `UncertainDouble` in C, C++ and C#, `UncertainFloat64` in Julia, `UncertainFloat` in Python and `uncertain` in R.

### Which should you use?

- **A time that belongs to a place**, such as a meeting: `LocalDatetime`.
- **Any other instant**, such as a measurement: `UTCDatetime`.
- **An exact number of hours or seconds:** `TAIRelDatetime`.
- **A month, or "the same time tomorrow":** `RelCalCoords`.
- **A date with no time:** `DateCoords`.

You will rarely need the others.

### TAI, UTC and local time

- **TAI** (International Atomic Time) is a steady count of seconds. The library counts them from an epoch it treats as the Big Bang, noon on 25 December 13,826,151,189 BCE. Every `UTCDatetime` and `LocalDatetime` holds this count, which identifies the instant.
- **UTC** follows the calendar and the Earth's rotation, so leap seconds are added to it.
- **Local time** is UTC plus an offset that depends on the place and date.

Because of the TAI count, differences are exact. They include leap seconds, daylight saving and time zone changes.

### Years

Years have no gap at zero: 2019 is 2019, 1 BCE is 0, 2 BCE is -1, and 44 BCE is -43.

In C++, C#, Python and R, a year is one number, however large. 4,540,000,000 BCE is -4,539,999,999. In C and Julia, billions of years are a separate number, the *gigayear*, with the same sign. That year is a gigayear of -4 and a year of -539,999,999.

### Dates in text

The library reads dates and times from text, and writes them. It reads everything that it writes, with the uncertainty.

**Write dates as `20190304` or `2019-03-04`.** Everybody reads these as 4 March 2019, and they sort in the right order. `4-Mar-2019`, which the library writes, is also clear.

**Avoid `03/04/2019` and `03.04.2019`.** People in different countries read them as different days. The library has to choose, and can't warn you if it chose wrongly:

| Text | Read as | Convention |
|---|---|---|
| `03/04/2019` | 4 **March** 2019 | US: slashes have the month first |
| `03.04.2019` | 3 **April** 2019 | UK: dots have the day first |

Many people in the UK and elsewhere also write 3 April with slashes, as 03/04/2019. **The library reads that as 4 March, without an error.** If your dates come from other people or programs, find out which way round they are, and change them to `20190403` first. In both forms, the year must have 4 digits.

These can all be read:

| Part | Examples |
|---|---|
| Date | `20190723`, `2019-07-23`, `23-Jul-2019`, `23 July 2019` |
| Month or year | `2019-07`, `Jul-2019`, `2019`, `44 BCE`, `13,800,000,000 BCE`. A year of more than 4 digits needs commas. |
| Time, after a date | `10h`, `10:00`, `10:00:15`, `10:00:15.25`, `T10:00`. After `20190723`, also `T1000` and `T100015`. |
| UTC, or an offset from it | `Z`, `UTC`, `-04:00` |
| Time zone | `America/New_York`, and `(-)` or `(+)` for the first or second of two [repeated times](#when-the-clocks-go-back-repeated-times) |
| Uncertainty | `± 5 minutes`, `+/- 0.25 seconds`, `± exact` |
| Calendar | `Julian`, `Swedish` |

**Without an uncertainty, the digits are the precision.** So `20190723` is the whole day, and `10:00` is the whole minute: see [Whole units](#whole-units). Add `± exact` for midnight exactly.

With the name of a month, the year is as it is written, so `23-Jul-19` is in the year 19.

[PostgreSQL](#dates-and-times-6) reads these too, with one difference: without an uncertainty, a time there is exact.

**ISO 8601** is the standard form for other programs, such as `2019-07-23T10:00:00-04:00`. The library reads and writes it, but it has no place for an uncertainty or the name of a time zone. Dates before 15 October 1582 are on the Julian calendar, as everywhere in the library, and other programs can differ.

### Lengths of time in text

The library also reads the lengths that it writes, and other usual forms:

| Form | Examples |
|---|---|
| With units | `3d 4h 5m 6.5s`, `3 days 4 hours`, `90 min`, `1.5 hours`, `2 weeks`, `250 ms` |
| As a clock | `10:30` is 10 hours and 30 minutes, and `3 days 10:30:15` |
| ISO 8601 | `P3DT4H30M` |
| On the calendar | `1 year 2 months 3 days`, `P1Y2M3D` |
| With an uncertainty | `3d 4h ± 5 minutes` |

- **Without an uncertainty, a length is exact.** This is different from a date, as "3 days" usually means 3 days exactly, and "4 March" means some time on that day.
- **Months and years need a `RelCalCoords`**, as they are not always the same length.
- Write the largest unit first. Only the last number can have a decimal point, and a minus sign at the start applies to everything.
- `m` is minutes. For months, write `mo` or `months`.

---

## 3. Precision and uncertainty

Dates, times and lengths can say how accurately they are known.

- **Precision** is the unit the value is given in.
- **Uncertainty** is how many of those units it may be off by, either way.

A precision of minutes with an uncertainty of 5 is ± 5 minutes.

### The numbers

Every language has names for the common units, and these numbers work everywhere:

| Precision | Dates, times and `RelCalCoords` | `TAIRelDatetime` | Largest uncertainty |
|---|---|---|---|
| 99 | Not specified: treated as exact | The same | 0 |
| 15, 14, ... 6 | 10¹⁰, 10⁹, ... 10 years | 10¹², 10¹¹, ... 1,000 days | 9 |
| 5 | Year | 100 days | 9 |
| 4 | Month | 10 days | 11 months, or 9 |
| 3 | Day | Day | 29 days, or 9 |
| 2 | Hour | Hour | 23 |
| 1 | Minute | Minute | 59 |
| 0 | Second | Second | 59 |
| -1, -2, ... -18 | 10⁻¹, 10⁻², ... 10⁻¹⁸ second | The same | 9 |

A `TAIRelDatetime` can also have a precision of 16, for 10¹³ days. If an uncertainty is too large for its unit, use the next larger unit: 50 million years is 5 units of 10 million years, which is a precision of 12.

### The rules

- **The default is exact**, with no uncertainty.
- **A precision without an uncertainty is the whole unit**, up to a year. 23 July 2019 with a precision of days is any time on that day. See [Whole units](#whole-units).
- **For 10 years or more, no uncertainty means half a unit.** "2015", to the decade, is 2020 ± 5 years.
- **A negative uncertainty counts the next smaller unit**, and must be at least half of the larger one. With a precision of seconds, -8 is 0.8 second.
- **Creating a value cuts it to its precision.** If you give an uncertainty, it is measured from the *start* of that unit. Decades and longer are rounded instead.

### Whole units

When you write "23 July 2019", you usually mean the whole day, and not midnight. So that is what a precision without an uncertainty means. An uncertainty that you write is still on each side of the time:

| Could it be the same time as this? | 23 July 2019, to the day | 23 July 2019 ± 12 hours |
|---|---|---|
| 22 July, 15:00 | No | Yes |
| 23 July, 09:00 | Yes | Yes |
| 23 July, 15:00 | Yes | No |
| 24 July, 00:00 | No | No |
| **The range** | Midnight to midnight | Noon on the 22nd to noon on the 23rd |

- **The length comes from the calendar.** February has 28 or 29 days, and a day in a time zone has 23 or 25 hours when the clocks change.
- **A whole unit ends just before the next one begins.** So 23 July *must be* less than 24 July, and cannot equal midnight on the 24th.
- **It is shown without "±"**, as "23-Jul-2019 UTC". Its uncertainty is 0.
- **Its midpoint is the middle of the unit**, such as noon. Sorting uses this.

In arithmetic, the result covers every time that it could be. If that is exactly one whole unit, it stays one. Otherwise, it is the middle of the range with an ordinary uncertainty:

| Calculation | Result |
|---|---|
| 23 July + 1 calendar month | 23 August, the whole day |
| 23 July + 24 hours | 24 July, the whole day |
| 23 July + 1 hour | 23 July 13:00 ± 12 hours, which is from 01:00 to 01:00 |
| 23 July + (1 hour ± 30 minutes) | 23 July 13:00 ± 13 hours |
| 25 July - 23 July | 2 days ± 1 day |

**Changing the time zone keeps the instant that the unit begins.** 23 July in New York begins at 04:00 in UTC, and still lasts one day. If you convert a day when the clocks change to UTC, it becomes 24 hours long. So compare such values in their own zones, which every language does for you.

### Uncertain numbers

Dividing one length of time by another gives an uncertain number. You can also create them, for example to multiply a length by a measured rate.

- The precision is the unit itself, such as 0.1, not a code such as -1. It is reduced to a power of 10.
- A whole number up to 2⁵³ is exact unless you give it an uncertainty.
- Any other number gets the uncertainty of a floating point number, about 16 digits.
- An exact number does not make a result less precise: 1 + (0.1 ± 0.01) is 1.10 ± 0.01.

**The uncertainty of a quotient is an estimate.** It adds the two relative uncertainties, which is accurate when they are small. (10 ± 1) / (2 ± 1) is 5 ± 3, but the quotient can be anything from 3 to 11. The same applies to dividing one length of time by another.

---

## 4. Calendars

A calendar is a number, and the common ones have names. It is the calendar that a date is written on:

| Number | Calendar |
|---|---|
| 0 | Gregorian. It is Julian up to 4 October 1582, and the next day is 15 October 1582. |
| 1 | Julian, for all dates |
| 2 | Swedish, including its 30 February 1712 |
| `yyyymmdd` | Julian up to and including this date, then Gregorian. From 15821004 to 41000228, and it must be a real date. |

Some countries' last Julian dates, to use as the calendar:

| Country | Calendar |
|---|---|
| Italy, Spain, Portugal, Poland | 0 |
| Britain and its colonies | 17520902 |
| Russia | 19180131 |
| Greece | 19230215 |

- **Dates that a country skipped are errors.** 5 September 1752 did not happen in Britain.
- **A `UTCDatetime` is stored on the Gregorian calendar**, whatever calendar you gave the date on.
- **A `LocalDatetime` keeps its calendar.** A time zone does not choose one: a date in `Europe/Moscow` is Gregorian unless you give Russia's calendar.

### Weekday rules

Many dates are defined by a weekday, such as the fourth Thursday in November. A rule has a year, month, week and weekday. The week is 1 to 5, or 6 for the last. It can also have the earliest day of the month to consider: US election day is the first Tuesday from 2 November.

If there is no such date, such as a fifth Monday in a month with four, it is an error. So is a last Tuesday from the 29th on, if the last Tuesday is the 26th.

---

## 5. Time zones

### Zone names

Use names from the IANA database, such as `Europe/London`, with the same capital letters. The library has 440 zones, with their full history, including local mean time before standard time began.

- **Older names work**, such as `US/Eastern`, but the current name is shown: `America/New_York`.
- **For UTC**, use `UTC`. It is shown as `Etc/UTC`.
- **Prefer a city to an abbreviation.** `EST` is accepted, but it is an old name for `America/Panama`, which has no daylight saving.

### Frames of reference

A local time can be in one of three frames:

| Frame | Number | What it is |
|---|---|---|
| Wall | 2 | What clocks show. This is the default. |
| Standard | 1 | Without daylight saving |
| Universal | 0 | UTC |

### When the clocks go forward: skipped times

On 10 March 2019, New York clocks went from 02:00 to 03:00. 02:30 did not happen, so it is an error.

### When the clocks go back: repeated times

On 3 November 2019, 01:30 happened twice in New York. You must say which one you mean, or it is an error. The first is shown with `(-)` and the second with `(+)`. If you give this for a time that was not repeated, it is ignored.

### Changing the zone

Changing to another zone or frame keeps the exact instant, and does not round again. That matters for a precision of days. The 4th of July in Tokyo starts at midnight there, which is still the 3rd in New York. Changing it back to Tokyo gives the 4th again.

### The next clock change

The library can find when the clocks next change in a time zone, or last changed before a time. The result is the first instant after the change, such as 03:00 when the clocks go from 02:00 to 03:00. It includes changes for daylight saving, and changes of the time zone itself. Future changes follow the current rules, which governments can change.

### Abbreviations

The library can tell you what the clocks are called at a time, such as `EST`, or `EDT` in summer. Use it to show a time to people, and not to identify a place: `IST` is used in India, Ireland and Israel, and many places have only a number, such as `+03`. `LMT` is local mean time, from before the place had standard time.

---

## 6. Leap seconds and the history of UTC

A leap second is second 60 of the last minute of a day in UTC. It is only accepted where there was one.

### Four periods

| Period | What the library does |
|---|---|
| Before 1958 | Days of exactly 86,400 seconds |
| 1958 to 1960 | There was no official UTC. The 1.422818 s that atomic time gained is spread evenly. |
| 1961 to 1971 | The official formula, in which seconds were slightly longer and there were small jumps |
| From 1972 | Ordinary seconds, and leap seconds. From 2400, no more leap seconds. |

So a difference that crosses 1958 to 1971 includes a fraction of a second.

UTC went *back* twice, by 0.05 s on 1 August 1961 and 0.1 s on 1 February 1968. Times just before and just after share a TAI count. The library remembers which side each is on, so comparisons stay in the right order. A sum that crosses one of these jumps can be off by the size of the jump.

### The future

Leap seconds are announced only a few months ahead, and governments change time zones. If the library is updated later, a saved future time and its TAI count may no longer agree. *Future adjust* says which one you want to keep:

| Number | Keep | Use it for |
|---|---|---|
| 1 | The date and time as written. This is the default. | A meeting at 10:00 |
| 2 | The instant | An eclipse, or a satellite launch window |

In C you can also give 0, for a time up to the end of 2016, when the last leap second was added. It only matters when you [update saved values](#9-saving-values-and-updating-the-library).

### Other counts of time

Other programs often store a time as one number. The library converts these to and from UTC:

| Count | What it is | Leap seconds |
|---|---|---|
| **Unix time** | Seconds since 1 January 1970. Many programs use milliseconds instead. | Left out, so a leap second has the same number as the second after it |
| **Julian date** | Days since noon on 1 January 4713 BCE, for astronomy. Noon on 1 January 2000 is 2451545. | A day with one is divided into 86,401 parts |
| **GPS time** | Weeks since 6 January 1980, and the seconds of the week | None, so it is now 18 seconds ahead of UTC |

- **Find out the unit of a Unix time.** 1563892215 is in seconds, and 1563892215000 is the same time in milliseconds.
- **A Julian date in one number** is only good to about 0.00004 seconds. To create a time, you can give it in two parts. For a modified Julian date, subtract 2400000.5.
- **A GPS receiver can give a week that went back to 0**, which happens every 1,024 weeks, such as in April 2019. Add 1,024 or 2,048 first.
- A Julian date has nothing to do with the Julian calendar.

None of them has an uncertainty. Give one when you create the time.

---

## 7. Arithmetic

### What you can combine

| Operation | Result |
|---|---|
| Instant - instant, in any zones | `TAIRelDatetime` |
| `CalCoords` - `CalCoords` | `RelCalCoords`, which is always exact |
| The [calendar difference](#the-time-between-two-dates-on-the-calendar) of two instants | `RelCalCoords`, with their uncertainties |
| Instant ± `TAIRelDatetime` | The same type of instant |
| Instant or `CalCoords` ± `RelCalCoords` | The same type |
| `TAIRelDatetime` ± `TAIRelDatetime` | `TAIRelDatetime` |
| `TAIRelDatetime` × number | `TAIRelDatetime` |
| `TAIRelDatetime` ÷ `TAIRelDatetime` | Uncertain number |

An instant is a `UTCDatetime`, `LocalDatetime` or `LocalCalCoordsDT`. A `DateCoords` has no arithmetic, so use a `CalCoords`. Two `RelCalCoords` cannot be added to each other: add them to the date one at a time.

### One day later: exact or calendar?

This is the most important choice in local arithmetic.

- **1 day as a `TAIRelDatetime`** is exactly 86,400 seconds. The clock may show a different time of day.
- **1 day as a `RelCalCoords`** is the next date at the same time of day.

New York clocks went back on the night of 2 November 2019. From noon that day, the first gives 11:00 on the 3rd, and the second gives 12:00.

When a `RelCalCoords` gives a local time that the clocks skipped, it is an error. If the time was repeated, the result is the same occurrence as the original, or the first.

### Adding months: the end of the month

What is one month after 31 January? There is no 31 February, so you choose:

| Convention | Meaning | 31 Jan 2019 + 1 month |
|---|---|---|
| `LDOM` (default) | The last day of the month | 28 February |
| `NDONM` | Continue the missing days in the next month | 3 March |
| Error | Report an error | Error |

- **Years and months are added first**, then the convention applies, then days, then the time.
- **Subtracting returns to the start**, unless a convention was needed: 31 January + 1 month - 1 month is 28 January with `LDOM`.
- **Days are counted on the calendar**, so skipped dates are jumped over. One day after 2 September 1752 in Britain is 14 September.
- **A difference has as many whole months as possible**, then days. 30 March minus 31 January is 58 days, because one month after 31 January would be 31 February.

### The time between two dates, on the calendar

Subtracting two instants gives days and hours. The *calendar difference* gives years, months and days, and adds the uncertainties:

| Calculation | `-` | Calendar difference |
|---|---|---|
| 15 March 2020 ± 2 days, and 10 January 2019 ± 1 day | 430 days ± 3 days | 1 year 2 months 5 days ± 3 days |

It is a function, such as `calendar_difference` in Python: see the reference for your language. PostgreSQL does not have it, as it has no `RelCalCoords`.

- **With local times, both are on the clock of the second one.** From noon to noon is 1 day, even if the clocks changed.
- **Two [whole units](#whole-units) of the same size** are subtracted from start to start. 25 July - 23 July is 2 days ± 1 day.
- **A whole unit and anything else** are subtracted from midpoint to midpoint.

### Leap seconds

`TAIRelDatetime` arithmetic counts them. `RelCalCoords` arithmetic does not. From noon on 31 December 2016, which had a leap second, 24 hours later is 11:59:59, and one calendar day later is 12:00.

### Uncertainty

The uncertainties are added, and the result is rounded to the coarser of the two precisions. An exact value adds nothing. The uncertainty of a [whole unit](#whole-units), such as a day, is half of its length. Multiplying by an exact number multiplies the uncertainty. So three times "10 hours 30 minutes ± 2 minutes" is 31 hours 30 minutes ± 6 minutes.

### Rounding

A time can be rounded to the start of a unit, from a fraction of a second to a year. The result is exact.

| | 10:07:30 to a quarter of an hour |
|---|---|
| To the nearest, or the later one if it is halfway | 10:15 |
| Down | 10:00 |
| Up, unless it is already at the start of one | 10:15 |

You can round to several units, such as 15 minutes, 6 hours, or 3 months for a quarter of a year. The number must divide 60 seconds or minutes, 24 hours or 12 months.

**A local time is rounded in its time zone**, so a day begins at midnight there. If the clocks skip midnight, the day begins when they change. When an hour happens twice, each one has its own start: rounding 01:40 up gives 01:00 again, if the clocks are about to go back.

The uncertainty is not used, and a [whole unit](#whole-units), such as a day, is rounded from its start.

---

## 8. Comparisons

Two uncertain times are ranges, so "is A before B?" has several answers. The library lets you ask the exact question you mean.

### The questions

| Question | C, C++ and C# | Python and R | Julia |
|---|---|---|---|
| Must they be equal? | `mustEqual` | `must_equal` | `==` |
| Might they differ? | `mayNotEqual` | `may_not_equal` | `!=` |
| Are the midpoints equal? | `isEqualMidpoint` | `is_equal_midpoint` | `==′` |
| Are the midpoints different? | `isNotEqualMidpoint` | `is_not_equal_midpoint` | `!=′` |
| Can they be equal? (The ranges overlap) | `canEqual` | `can_equal` | `==″` |
| Is it impossible for them to be equal? | `cannotEqual` | `cannot_equal` | `!=″` |
| Are the ranges the same? | `isEqualRange` | `is_equal_range` | `==‴` |
| Are the ranges different? | `isNotEqualRange` | `is_not_equal_range` | `!=‴` |
| Must A be greater? | `mustBeGreater` | `must_be_greater` | `>` |
| Is A's midpoint greater? | `isGreaterMidpoint` | `is_greater_midpoint` | `>′` |
| Can A be greater? | `canBeGreater` | `can_be_greater` | `>″` |
| Must A be less? | `mustBeLess` | `must_be_less` | `<` |
| Is A's midpoint less? | `isLessMidpoint` | `is_less_midpoint` | `<′` |
| Can A be less? | `canBeLess` | `can_be_less` | `<″` |
| Must A be greater or equal? | `mustBeGreaterOrEqual` | `must_be_greater_or_equal` | `>=` |
| Is A's midpoint greater or equal? | `isGreaterOrEqualMidpoint` | `is_greater_or_equal_midpoint` | `>=′` |
| Can A be greater or equal? | `mayBeGreaterOrEqual` | `may_be_greater_or_equal` | `>=″` |
| Must A be less or equal? | `mustBeLessOrEqual` | `must_be_less_or_equal` | `<=` |
| Is A's midpoint less or equal? | `isLessOrEqualMidpoint` | `is_less_or_equal_midpoint` | `<=′` |
| Can A be less or equal? | `mayBeLessOrEqual` | `may_be_less_or_equal` | `<=″` |

In C, the name ends with the type, such as `mustEqualUTCDatetimes`. In C#, it begins with a capital letter.

These work for `UTCDatetime`, `LocalDatetime` and uncertain numbers. The other types have only ordinary comparisons, such as less and greater, which ignore uncertainty.

### What == means

**This is different in Julia.**

| Language | `==` means | A time ± 5 minutes `==` itself |
|---|---|---|
| Julia | They must be equal | **False** |
| C++, C#, Python, R | They are the same value: the same instant and the same uncertainty | True |

Julia's answer is the strict one: two events that were both "about 10:00" need not have been at the same time. The others use the meaning that lists, sets and dictionaries need. To ask Julia's question there, use `mustEqual`. To ask theirs in Julia, use `==‴`.

`<`, `<=`, `>` and `>=` mean "must be" in all of them. C has no operators for these types.

### Different zones and calendars

Comparisons are between instants, so 10:00 in New York equals 14:00 UTC in July. Dates on different calendars are equal if they are the same day.

### Sorting

"Must be less" cannot put overlapping ranges in order, so sort by midpoint. Each chapter in part 2 says how.

### Do uncertain times agree?

Two people saw the same event. One says 10:00 ± 10 minutes, and the other says 10:15 ± 10 minutes. If both are right, it was between 10:05 and 10:10. The library finds that **common range** for any number of times, or tells you that they can't all be right.

It assumes that all of them are about the same event. With only one time, it gives the ends of its range.

### How likely is one time before another?

"Can be less" says that it is possible, and "must be less" that it is certain. The library can also give the probability, from 0 to 1. For 10:00 ± 10 minutes and 10:05 ± 10 minutes, it is 0.72 that the first was earlier.

It makes two assumptions, so check that they are right for your times:

- **Every time in a range is equally likely.** 9:51 is as likely as 10:00 for 10:00 ± 10 minutes, and 9:49 is impossible. So the probability is 1 when "must be less" is true. Measurements often have a bell curve instead, where the middle is more likely, and the answer is then a little different.
- **The two errors are separate.** If both times came from the same clock, and it was 5 minutes fast, both are wrong by the same amount. Their order is then more certain than the library says.

For two exact times, it is 1 or 0. If they are equal it is 0, since neither is before the other.

---

## 9. Saving values, and updating the library

### Save them

Every language can save values and load them again: see *Save values* in its chapter. They can be loaded on the same kind of computer. A saved `LocalDatetime` holds a permanent zone number, so it still means the same place after the zones are updated.

To keep many values, or search them, store them in [PostgreSQL](#17-postgresql).

To exchange dates with other programs, use [text](#dates-in-text): ISO 8601, or the library's own form, which keeps the uncertainty and the time zone.

### After a new leap second or time zone change

*Adjust* each saved value once, before you use it. If the date and the instant still agree, nothing changes. If not, [future adjust](#the-future) decides which is kept. If a kept local time is now skipped by the clocks, it moves later by the size of the change.

To know whether there was a change, save the version of the time zones and the date of the last leap second with your values. The library can tell you the current ones.

Two kinds of older values need attention:

- **Saved before December 2026, for 1958 to 1971:** their counts are less accurate, and adjusting does not correct them. Create them again.
- **Saved by version 1.1 or earlier, with a precision but no uncertainty that you gave:** these were saved as half a unit on each side, such as ± 12 hours for a day, and keep that meaning. Create them again if you want the [whole unit](#whole-units).

### Add a leap second

In `UltimateDatetimeDLL/UltimateDatetime.h`, increase `numLeapSeconds`, and add the date to `UTCLeapDates` and its ticks to `leapTicks`. All three must change together. Then rebuild and run the tests. The [developer guide](DEVELOPER_GUIDE.md#add-a-leap-second) has the steps, and the tests whose answers change.

### Update the time zones

The zones come from the IANA database, and are generated by `Julia Integration/TZFileReader.jl`. The steps are in chapter 16 of `DEVELOPER_GUIDE.md`. Do not edit `rules.h`, `timezones.h` or existing lines of `zone-numbers.txt` by hand.

---

## 10. Limits

| | |
|---|---|
| Earliest instant | 25 December 13,826,151,189 BCE, 12:00 |
| Latest instant | 31 December 99,999,999,999, 23:59:59.999999999999999999 |
| Resolution | 1 attosecond |
| Leap seconds known | 27, the last on 31 December 2016 |
| Time zones | 440, from IANA 2026f |

- **Future leap seconds are unknown**, so the time between now and a distant date can change when they are announced.
- **The distant past uses today's day length.** The Earth turned faster then, and the library does not model it.
- **Threads.** Several threads can use the library at the same time, as long as they don't change the same variable.
- **Not tested recently:** the Xcode projects, and the 32-bit tick option of the C library. Use `build.sh` on a Mac.

---

# Part 2. The languages

## 11. C

### Install it

[Build the library](#build-the-c-library). In your program, include `LocalDatetimeDLL/LocalDatetime.h`, which includes everything else. If you only need UTC, you can include `UltimateDatetimeDLL/UltimateDatetime.h` and link only `UltimateDatetimeDLL`. There is also a [demonstration](demos/README.md) with clocks, calendars and a timeline.

```c
#include "LocalDatetimeDLL/LocalDatetime.h"

int main(void)
{
	char text[130];
	// 23 July 2019, 10:00 in New York, to the nearest minute
	LocalDatetime meet = createLocalDatetime(0, 2019, 7, 23, 10, 0, 0, 0, 0, 1, 1, 0,
		"America/New_York", 'w', ' ', 1);
	if (meet.ldtInit != 0) return 1; // Not a valid date and time
	printf("%s\n", asStringLocalDatetime(meet, text));
	printf("%s\n", asStringLocalDatetime(translateLocalDatetime(meet, "Europe/London", 'w'), text));
	return 0;
}
```

Output:

```text
23-Jul-2019 10:00 +/- 1 minute America/New_York
23-Jul-2019 15:00 +/- 1 minute Europe/London
```

**Windows.** In an *x64 Native Tools Command Prompt*, from the project folder:

```bat
cl /O2 /I. myprogram.c x64\Release\LocalDatetimeDLL.lib x64\Release\UltimateDatetimeDLL.lib
```

`UltimateDatetimeDLL.dll` and `LocalDatetimeDLL.dll` must be next to your program, or on the `PATH`.

**Linux and macOS.** From the project folder:

```sh
cc -std=gnu11 -O2 -I. myprogram.c -o myprogram -Lbuild -lLocalDatetimeDLL -lUltimateDatetimeDLL "-Wl,-rpath,$PWD/build" -lm
```

In the examples below, `s` is a buffer declared as `char s[130]`. Error checks are left out to save space, but your code should have them: see [Errors](#errors).

### A quick tour

```c
	// A local time, then the same instant somewhere else
	LocalDatetime meet = createLocalDatetime(0, 2019, 7, 23, 10, 0, 0, 0, 0, 1, 1, 0,
		"America/New_York", 'w', ' ', 1);
	printf("%s\n", asStringLocalDatetime(meet, s));
	printf("%s\n", asStringLocalDatetime(translateLocalDatetime(meet, "Asia/Kathmandu", 'w'), s));
	printf("%s\n", asStringUTCDatetime(createUTCDatetimeFromLocalDatetime(meet), s, 0));

	// The last day of 2016 had a leap second
	UTCDatetime a = createUTCDatetime(0, 2016, 12, 31, 0, 0, 0, 0, 0, 99, 0, 0, 1);
	UTCDatetime b = createUTCDatetime(0, 2017, 1, 1, 0, 0, 0, 0, 0, 99, 0, 0, 1);
	printf("%s\n", asStringTAIRelDatetime(diffUTCDatetimes(b, a), s));

	// Exactly 24 hours later, and the same time on the next day
	LocalDatetime noon = createLocalDatetime(0, 2019, 11, 2, 12, 0, 0, 0, 0, 1, 1, 0,
		"America/New_York", 'w', ' ', 1);
	TAIRelDatetime hours24 = createTAIRelDatetime(0, 1, 0, 0, 0, 0, 0, 0, 99, 0);
	RelCalCoords oneDay = createRelCalCoords(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 99, 0, LDOM);
	printf("%s\n", asStringLocalDatetime(addRelToLocalDatetime(noon, hours24, 1), s));
	printf("%s\n", asStringLocalDatetime(addRelCalToLocalDatetime(noon, oneDay, 1), s));

	// The age of the Earth
	printf("%s\n", asStringUTCDatetime(createUTCDatetime(-4, -539999999, 1, 1, 0, 0, 0, 0, 0, 12, 5, 0, 1), s, 0));
```

Output:

```text
23-Jul-2019 10:00 +/- 1 minute America/New_York
23-Jul-2019 19:45 +/- 1 minute Asia/Kathmandu
23-Jul-2019 14:00 +/- 1 minute UTC
1d 0h 0m 1.000000000 000000000s TAI
03-Nov-2019 11:00 +/- 1 minute America/New_York
03-Nov-2019 12:00 +/- 1 minute America/New_York
4,540,000,000 BCE +/- 50 megayears UTC
```

### Dates and times

All the arguments are required:

```c
UTCDatetime createUTCDatetime(int8_t gigayear, int32_t year, uint8_t month, uint8_t dayOfMonth,
	uint8_t hour, uint8_t minute, uint8_t second, uint32_t nanosecond, uint32_t attosecond,
	int8_t precision, int8_t uncertainty, uint32_t calendar, uint8_t futureAdjust);
```

`gigayear` is 0 for ordinary dates. For an exact value, `precision` is 99 and `uncertainty` is 0. `calendar` is 0 and `futureAdjust` is 1, unless you need something else.

```c
	UTCDatetime u = createUTCDatetime(0, 2019, 7, 23, 10, 30, 15, 123456789, 0, -3, 2, 0, 1);
	printf("%s\n", asStringUTCDatetime(u, s, 0));
	// 0.75 of a day, to the second
	printf("%s\n", asStringUTCDatetime(createUTCDatetimeFromDayFrac(0, 2019, 7, 23, 0.75, 0, 0, 0, 1), s, 0));
	// 10:00 and 15.25 seconds, to the hundredth of a second
	printf("%s\n", asStringUTCDatetime(createUTCDatetimeFromSecondFrac(0, 2019, 7, 23, 10, 0, 15.25, -2, 0, 0, 1), s, 0));
	// The ides of March, 44 BCE
	printf("%s\n", asStringUTCDatetime(createUTCDatetime(0, -43, 3, 15, 0, 0, 0, 0, 0, 3, 0, 0, 1), s, 0));
	// Read the fields
	printf("%d-%02d-%02d %02d:%02d:%02d.%09u\n", (int)u.year, u.month, u.dayOfMonth, u.hour, u.minute, u.second,
		getUTCNanosecond(u));
	printf("%s\n", asStringTAITicks(u.tai));
```

Output:

```text
23-Jul-2019 10:30:15.123 +/- 2 milliseconds UTC
23-Jul-2019 18:00:00 UTC
23-Jul-2019 10:00:15.25 UTC
15-Mar-44 BCE UTC
2019-07-23 10:30:15.123000000
436320212430637852.123000000000000000
```

The structures have fields for everything except nanoseconds and attoseconds, which have functions. Treat the fields as read-only. To change a value, create a new one: otherwise the fields and the TAI count will disagree.

`readUTCDatetime` reads [text](#dates-in-text), and `asISOUTCDatetime` writes ISO 8601:

```c
	UTCDatetime u = readUTCDatetime("20190304 10:00 +/- 5 minutes", 1);
	printf("%s\n", asStringUTCDatetime(u, s, 0));
	printf("%s\n", asISOUTCDatetime(u, s));
	// Avoid these two: the first is 4 March, and the second is 3 April
	printf("%s\n", asStringUTCDatetime(readUTCDatetime("03/04/2019", 1), s, 0));
	printf("%s\n", asStringUTCDatetime(readUTCDatetime("03.04.2019", 1), s, 0));
	if (readUTCDatetime("next Tuesday", 1).taiInit == UnreadableText) printf("That is not a date\n");
```

Output:

```text
04-Mar-2019 10:00 +/- 5 minutes UTC
2019-03-04T10:00Z
04-Mar-2019 UTC
03-Apr-2019 UTC
That is not a date
```

### Time zones

A `LocalDatetime` has the same arguments, then the zone, frame, occurrence and future adjust:

```c
LocalDatetime createLocalDatetime(int8_t gigayear, int32_t year, uint8_t month, uint8_t dayOfMonth,
	uint8_t hour, uint8_t minute, uint8_t second, uint32_t nanosecond, uint32_t attosecond,
	int8_t precision, int8_t uncertainty, uint32_t calendar, const char timezone[], uint8_t frame,
	uint8_t bOrA, uint8_t futureAdjust);
```

`frame` is `'w'` for wall, `'s'` for standard or `'u'` for universal. `bOrA` says which of two repeated times it is: `'b'` for the first (before the clocks went back), `'a'` for the second (after), or `' '` if you don't know that it was repeated.

```c
	LocalDatetime t = createLocalDatetime(0, 2019, 11, 3, 1, 30, 0, 0, 0, 99, 0, 0,
		"America/New_York", 'w', ' ', 1);
	if (t.ldtInit & MissingBOrA) // It happened twice, so choose the first
		t = createLocalDatetime(0, 2019, 11, 3, 1, 30, 0, 0, 0, 99, 0, 0,
			"America/New_York", 'w', 'b', 1);
	printf("%s\n", asStringLocalDatetime(t, s));
	printf("%s\n", asStringLocalDatetime(translateLocalDatetime(t, getLDTTimeZoneName(t), 's'), s));
	UTCDatetime u = createUTCDatetime(0, 2019, 7, 23, 14, 0, 0, 0, 0, 1, 1, 0, 1);
	printf("%s\n", asStringLocalDatetime(createLocalDatetimeFromUTCDatetime(u, "Asia/Kolkata", 'w', 0, 1), s));
```

Output:

```text
03-Nov-2019 01:30:00.000000000 000000000 America/New_York (-)
03-Nov-2019 00:30:00.000000000 000000000 America/New_York Standard
23-Jul-2019 19:30 +/- 1 minute Asia/Kolkata
```

`readLocalDatetime` reads text with a time zone. Its second argument is the zone for text that has none. `nextClockChange` and `previousClockChange` find [when the clocks change](#the-next-clock-change):

```c
	LocalDatetime t = readLocalDatetime("2026-07-04 12:00 America/New_York", "", 1);
	printf("%s\n", asISOLocalDatetime(t, s));
	printf("%s\n", asISOLocalDatetime(nextClockChange(t), s));
	printf("%s\n", asISOLocalDatetime(previousClockChange(t), s));
	// This is in UTC, so it is converted to the zone
	printf("%s\n", asStringLocalDatetime(readLocalDatetime("2026-07-04T16:00Z", "Asia/Tokyo", 1), s));
```

Output:

```text
2026-07-04T12:00-04:00
2026-11-01T01:00:00-05:00
2026-03-08T03:00:00-04:00
05-Jul-2026 01:00 Asia/Tokyo
```

### Lengths of time

The last argument of a function that adds to a date is the `futureAdjust` of the result.

```c
	// Billions of days, days, hours, minutes, seconds, ns, as, isNegative, precision, uncertainty
	TAIRelDatetime hour = createTAIRelDatetime(0, 0, 1, 0, 0, 0, 0, 0, 99, 0);
	printf("%s\n", asStringTAIRelDatetime(intMultRelDatetime(-3, hour), s));
	printf("%s\n", asStringTAIRelDatetime(doubleMultRelDatetime(createUncertainDouble(2.5, 0, 0), hour), s));
	TAIRelDatetime r = createTAIRelDatetimeFromDayFrac(1.5, 1, 0);
	printf("%s = %.1f seconds\n", asStringTAIRelDatetime(r, s), doubleSecondsRelDatetime(r));

	// Billions of years, years, months, days, hours, minutes, seconds, ns, as,
	//	isNegative, precision, uncertainty, end of month convention
	RelCalCoords month = createRelCalCoords(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 99, 0, NDONM);
	CalCoords jan31 = createCalCoords(0, 2019, 1, 31, 0, 0, 0, 0, 0, 0);
	printf("%s\n", asStringCalCoords(addRelCalToCalCoords(jan31, month), s));
	printf("%s\n", asStringRelCalCoords(diffCalCoords(createCalCoords(0, 2019, 7, 23, 0, 0, 0, 0, 0, 0),
		createCalCoords(0, 1776, 7, 4, 0, 0, 0, 0, 0, 0)), s));
```

Output:

```text
-3h 0m 0.000000000 000000000s TAI
2h 30m 0.000000000 000s +/- 4 picoseconds TAI
1d 12h 0m +/- 30 seconds TAI = 129600.0 seconds
03-Mar-2019 00:00:00.000000000 000000000 UTC
243 years 19 days
```

The parts of a `TAIRelDatetime` are not carried over, so 36 hours is an error: use 1 day and 12 hours. Those of a `RelCalCoords` can be any size.

### Rounding, other counts, and uncertain times together

See [Lengths of time in text](#lengths-of-time-in-text), [Other counts of time](#other-counts-of-time), [Rounding](#rounding), [Do uncertain times agree?](#do-uncertain-times-agree) and [How likely is one time before another?](#how-likely-is-one-time-before-another) for what these mean.

```c
	LocalDatetime t = readLocalDatetime("2019-07-23 10:07:30 America/New_York", "", 1), first, last;
	LocalDatetime seen[2];
	UnixTime unix1 = unixTimeOfUTCDatetime(createUTCDatetimeFromLocalDatetime(t));
	GPSTime gps = gpsTimeOfUTCDatetime(createUTCDatetimeFromLocalDatetime(t));
	printf("%s\n", asStringTAIRelDatetime(readTAIRelDatetime("3d 4h +/- 5 minutes"), s));
	printf("%s\n", asStringRelCalCoords(readRelCalCoords("P1Y2M"), s));
	printf("%s\n", asISOLocalDatetime(roundLocalDatetime(t, 1, 15, RoundNearest), s)); /* 15 minutes */
	printf("%s\n", asISOLocalDatetime(roundLocalDatetime(t, 3, 1, RoundDown), s)); /* The start of the day */
	printf("%s\n", getTimeZoneAbbreviation(t, s));
	printf("Unix %lld, GPS week %lld second %u\n", (long long)unix1.seconds, (long long)gps.week, gps.second);
	printf("%s\n", asISOUTCDatetime(createUTCDatetimeFromUnixTime(1563890850, 0, 0, 99, 0, 1), s));
	seen[0] = readLocalDatetime("2019-07-23 10:00 +/- 10 minutes", "America/New_York", 1);
	seen[1] = readLocalDatetime("2019-07-23 10:15 +/- 10 minutes", "America/New_York", 1);
	if (commonRangeLocalDatetimes(seen, 2, &first, &last))
	{
		printf("From %s ", asISOLocalDatetime(first, s));
		printf("to %s\n", asISOLocalDatetime(last, s));
	}
	printf("%.3f\n", probabilityLessLocalDatetimes(seen[0], seen[1]));
```

Output:

```text
3d 4h 0m +/- 5 minutes TAI
1 year 2 months
2019-07-23T10:15:00-04:00
2019-07-23T00:00:00-04:00
EDT
Unix 1563890850, GPS week 2063 second 223668
2019-07-23T14:07:30Z
From 2019-07-23T10:05:00-04:00 to 2019-07-23T10:10:00-04:00
0.969
```

Errors are as for other values: `UnreadableLength` in `relInit` or `rccInit` for text that is not a length, and `InvalidPrecision` for a unit that a time cannot be rounded to. An invalid time has the abbreviation "" and a probability of `NaN`.

### Calendars

```c
	DateCoords d = createDateCoords(0, 1917, 10, 25, 1); // On the Julian calendar
	DateCoords g = convertToUTCGregorian(d);
	printf("%s\n", asStringDateCoords(g, s));
	printf("The same day: %d\n", isEqualDateCoords(d, g));
	printf("Weekday of 4 July 1776, where 0 is Sunday: %d\n", dayOfTheWeek(createDateCoords(0, 1776, 7, 4, 0)));
	// Thanksgiving: billions of years, year, month, on or after day, week number, weekday, calendar
	printf("%s\n", asStringDateCoords(createDateCoordsFromWeekdayRule(0, 2019, 11, 1, 4, 4, 0), s));
	// A UTCDatetime can be shown on any calendar
	UTCDatetime u = createUTCDatetime(0, 1752, 9, 2, 0, 0, 0, 0, 0, 3, 1, 17520902, 1);
	printf("%s\n%s\n", asStringUTCDatetime(u, s, 0), asStringUTCDatetime(u, (char[130]){ 0 }, 17520902));
```

Output:

```text
07-Nov-1917 00:00:00.000000000 000000000 UTC
The same day: 1
Weekday of 4 July 1776, where 0 is Sunday: 4
28-Nov-2019 00:00:00.000000000 000000000 UTC
13-Sep-1752 +/- 1 day UTC
02-Sep-1752 +/- 1 day Universal Julian
```

A `DateCoords` or `CalCoords` is shown with a time and "UTC" or "Universal", although it has no time zone.

### Comparisons

Each function returns 1 or 0. Add `UTCDatetimes`, `LocalDatetimes` or `UncertainDoubles` to the names in [Comparisons](#8-comparisons).

```c
	UTCDatetime a = createUTCDatetime(0, 2019, 7, 23, 10, 0, 0, 0, 0, 1, 5, 0, 1);
	UTCDatetime b = createUTCDatetime(0, 2019, 7, 23, 10, 8, 0, 0, 0, 1, 5, 0, 1);
	printf("%d %d %d\n", mustBeLessUTCDatetimes(a, b), canBeLessUTCDatetimes(a, b), canEqualUTCDatetimes(a, b));
	printf("%d %d\n", isEqualRangeUTCDatetimes(a, a), mustEqualUTCDatetimes(a, a));
```

Output:

```text
0 1 1
1 0
```

To sort with `qsort`, use `isLessMidpointUTCDatetimes` or `isLessMidpointLocalDatetimes` in your comparison function.

### Uncertain numbers

```c
	UncertainDouble a = createUncertainDouble(10, 1, 2); // Value, precision, uncertainty
	UncertainDouble b = createUncertainDouble(5, 0.1, 3);
	printf("%s\n", asStringUncertainDouble(addUncertainDoubles(a, b)));
	printf("%s\n", asStringUncertainDouble(multiplyUncertainDoubles(a, b)));
	printf("%s\n", asStringUncertainDouble(divideUncertainDoubles(a, b)));
```

Output:

```text
15 +/- 2
50 +/- 10
2.0 +/- 0.5
```

### Errors

Nothing is printed. Each type has a field that is 0 if the value is valid. **Check it before you use the value.**

| Type | Field | To describe the error |
|---|---|---|
| `UTCDatetime` | `taiInit` | `reportUTCConstructionError` |
| `LocalDatetime` | `ldtInit` | `reportUTCConstructionError` |
| `LocalCalCoordsDT`, `LocalCalCoords` | `lccInit` | `reportUTCConstructionError` |
| `CalCoords` | `ccInit` | `reportUTCConstructionError` |
| `DateCoords`, `TimeCoords` | `dateInit`, `timeInit` | `reportUTCConstructionError` |
| `TAIRelDatetime` | `relInit` | `reportTAIRelConstructionError` |
| `RelCalCoords` | `rccInit` | `reportTAIRelConstructionError` |
| `UTCOffset` | `uOffInit` | `reportUTCOffsetConstructionError` |

```c
	char message[800];
	UTCDatetime u = createUTCDatetime(0, 2019, 13, 32, 0, 0, 0, 0, 0, 99, 0, 0, 1);
	if (u.taiInit != 0)
		printf("%s\n", reportUTCConstructionError(u.taiInit, message, sizeof(message), 0));
	if (u.taiInit & InvalidMonth) printf("The month is wrong\n");
```

Output:

```text
FAILED Month is invalid / Invalid day of the month
The month is wrong
```

[Appendix G](#appendix-g-error-codes) lists the codes. Arithmetic and conversions pass an error on to their result, so you can check once at the end. An invalid datetime is never equal to, greater than or less than another.

### Save values

The structures contain no pointers, so use `fwrite(&x, sizeof(x), 1, file)` and `fread`. After the library is updated, call `adjustUTCDatetime` or `adjustLocalDatetime` on each one: see [Saving values](#9-saving-values-and-updating-the-library).

### Troubleshooting

- **A printed date makes no sense.** The value is probably invalid. Check its error field.
- **The program stops when it compares two values.** They are probably `LocalCalCoords` in different zones or frames. See [Ordinary comparisons](#ordinary-comparisons).
- **The same text is printed twice.** `asStringTAITicks`, `asStringUncertainDouble`, `asStringUTCOffset` and the `sprintf...` functions return a buffer that they use again. Copy the text before you call the function again. Each thread has its own buffer.
- **The program cannot find `UltimateDatetimeDLL.dll`.** Copy both DLLs next to it.

---

## 12. C++

The C++ wrapper is one header file, `cpp/ultimate_datetime.hpp`, for C++17 or later. It works with Visual C++, GCC and Clang. Everything is in the namespace `ultimate_datetime`. There is also a [demonstration](demos/README.md) with clocks, calendars and a timeline.

### Install it

Build the C libraries first, as in [Getting started](#build-the-c-library). Include only `ultimate_datetime.hpp`, not the C headers.

**Windows.** In an *x64 Native Tools Command Prompt*, from the project folder:

```bat
cl /std:c++17 /EHsc /O2 /Icpp myprogram.cpp x64\Release\LocalDatetimeDLL.lib x64\Release\UltimateDatetimeDLL.lib
```

`UltimateDatetimeDLL.dll` and `LocalDatetimeDLL.dll` must be next to your program, or on the `PATH`.

**Linux and macOS.** From the project folder:

```sh
c++ -std=c++17 -O2 -Icpp myprogram.cpp -o myprogram -Lbuild -lLocalDatetimeDLL -lUltimateDatetimeDLL "-Wl,-rpath,$PWD/build"
```

**CMake.** This builds the C libraries too:

```cmake
add_subdirectory(path/to/Ultimate-Datetime/cpp ultimate_datetime)
target_link_libraries(myprogram PRIVATE ultimate_datetime)
```

### A quick tour

```cpp
#include "ultimate_datetime.hpp"
#include <iostream>
using namespace ultimate_datetime;

LocalDatetime meet({ 2019, 7, 23, 10 }, "America/New_York", Options().precision(Precision::Minute, 1));
std::cout << meet << "\n" << meet.toZone("Asia/Kathmandu") << "\n" << meet.toUtc() << "\n";
// A leap second
std::cout << UTCDatetime({ 2017, 1, 1 }) - UTCDatetime({ 2016, 12, 31 }) << "\n";
// Exactly 24 hours later, and the same time on the next day
LocalDatetime noon({ 2019, 11, 2, 12 }, "America/New_York", Options().precision(Precision::Minute, 1));
std::cout << noon + TAIRelDatetime::days(1) << "\n" << noon + RelCalCoords::ofDays(1) << "\n";
// The age of the Earth.  10 megayears, which has no name, is Precision(12).
std::cout << UTCDatetime({ -4539999999 }, Options().precision(Precision(12), 5)) << "\n";
```

Output:

```text
23-Jul-2019 10:00 +/- 1 minute America/New_York
23-Jul-2019 19:45 +/- 1 minute Asia/Kathmandu
23-Jul-2019 14:00 +/- 1 minute UTC
1d 0h 0m 1.000000000 000000000s TAI
03-Nov-2019 11:00 +/- 1 minute America/New_York
03-Nov-2019 12:00 +/- 1 minute America/New_York
4,540,000,000 BCE +/- 50 megayears UTC
```

### Dates and times

The first argument is the date and time in braces: year, month, day, hour, minute, second, nanosecond, attosecond. Leave out what you don't need from the end. The year includes the billions, and 0 is 1 BCE.

The options come last, as `Options()` followed by any of these:

| Option | Meaning | Default |
|---|---|---|
| `.precision(unit, uncertainty)` | See [Precision and uncertainty](#3-precision-and-uncertainty) | `Precision::Exact`, 0 |
| `.calendar(c)` | `Calendar::Gregorian`, `Julian`, `Swedish`, `Britain`, `Russia`, `Greece`, or `Calendar(yyyymmdd)` | `Gregorian` |
| `.futureAdjust(f)` | What `adjust` keeps: `FutureAdjust::KeepTime` or `KeepInstant` | `KeepTime` |
| `.occurrence(o)` | `Occurrence::First` or `Second`, for local times that were repeated | `None` |
| `.frame(f)` | `Frame::Wall`, `Standard` or `Universal`, for local times | `Wall` |

```cpp
UTCDatetime x({ 2019, 7, 23, 10, 30, 15, 123456789 }, Options().precision(Precision::Millisecond, 2));
std::cout << x << "\n" << x.year() << " " << x.month() << " " << x.day() << " " << x.nanosecond() << "\n";
std::cout << UTCDatetime::fromDayFraction(2019, 7, 23, 0.75, Options().precision(Precision::Second)) << "\n";
std::cout << UTCDatetime::fromSecondFraction(2019, 7, 23, 10, 0, 15.25, Options().precision(Precision(-2))) << "\n";
std::cout << UTCDatetime({ -43, 3, 15 }, Options().precision(Precision::Day)) << "\n"; // The ides of March
```

Output:

```text
23-Jul-2019 10:30:15.123 +/- 2 milliseconds UTC
2019 7 23 123000000
23-Jul-2019 18:00:00 UTC
23-Jul-2019 10:00:15.25 UTC
15-Mar-44 BCE UTC
```

| You want | Use |
|---|---|
| Text | `x.str()`, `std::cout << x`, or `u.str(Calendar::Julian)` for a `UTCDatetime` on another calendar |
| Fields | `x.year()`, `month()`, `day()`, `hour()`, `minute()`, `second()`, `nanosecond()`, `attosecond()` |
| Another zone or frame | `x.toZone("Asia/Tokyo")`, `x.toFrame(Frame::Standard)`, `x.toUtc()` |
| A calendar value | `x.calCoords()`, `x.date()` |
| The computer's clock | `UTCDatetime::now()`, `LocalDatetime::now(zone)` |
| `std::chrono` | `UTCDatetime::fromTimePoint(t)`, `u.toTimePoint()`, `TAIRelDatetime::fromDuration(d)`, `r.toDuration()` |
| All the time zones | `timeZones()` |

`fromText` reads [text](#dates-in-text), and `toIso` writes ISO 8601:

```cpp
UTCDatetime read = UTCDatetime::fromText("20190304 10:00 +/- 5 minutes");
std::cout << read << "\n" << read.toIso() << "\n";
// Avoid these two: the first is 4 March, and the second is 3 April
std::cout << UTCDatetime::fromText("03/04/2019") << "\n" << UTCDatetime::fromText("03.04.2019") << "\n";
std::cout << LocalDatetime::fromText("2019-03-04 10:00 America/New_York") << "\n";
std::cout << LocalDatetime::fromText("2019-03-04T15:00Z", "America/New_York") << "\n"; // Converted to the zone
```

Output:

```text
04-Mar-2019 10:00 +/- 5 minutes UTC
2019-03-04T10:00Z
04-Mar-2019 UTC
03-Apr-2019 UTC
04-Mar-2019 10:00 America/New_York
04-Mar-2019 10:00 America/New_York
```

### Time zones

The time zone comes after the date and time.

```cpp
LocalDatetime first({ 2019, 11, 3, 1, 30 }, "America/New_York", Options().occurrence(Occurrence::First));
LocalDatetime second({ 2019, 11, 3, 1, 30 }, "America/New_York", Options().occurrence(Occurrence::Second));
std::cout << first << "\n" << second << "\n" << second - first << "\n" << first.toFrame(Frame::Standard) << "\n";
LocalDatetime moscow({ 1917, 10, 25, 21, 40 }, "Europe/Moscow", Options().calendar(Calendar::Russia).precision(Precision::Minute, 5));
std::cout << moscow << "\n" << moscow.toUtc() << "\n" << moscow.utcOffset() << "\n";
```

Output:

```text
03-Nov-2019 01:30:00.000000000 000000000 America/New_York (-)
03-Nov-2019 01:30:00.000000000 000000000 America/New_York (+)
1h 0m 0.000000000 000000000s TAI
03-Nov-2019 00:30:00.000000000 000000000 America/New_York Standard
25-Oct-1917 21:40 +/- 5 minutes Europe/Moscow Julian
07-Nov-1917 18:08 +/- 5 minutes UTC
3h 31m 19.000000000 000000000s TAI
```

Find [when the clocks change](#the-next-clock-change). The result is a `std::optional`, which is empty if they don't:

```cpp
LocalDatetime summer({ 2026, 7, 4 }, "America/New_York"), tokyo({ 2026, 7, 4 }, "Asia/Tokyo");
std::cout << summer.nextClockChange()->toIso() << "\n" << summer.previousClockChange()->toIso() << "\n";
std::cout << (tokyo.nextClockChange() ? "The clocks will change" : "No change is planned") << "\n";
```

Output:

```text
2026-11-01T01:00:00-05:00
2026-03-08T03:00:00-04:00
No change is planned
```

### Lengths of time

```cpp
TAIRelDatetime hour = TAIRelDatetime::hours(1);
std::cout << -3 * hour << "\n" << hour * 2.5 << "\n" << TAIRelDatetime::hours(3) / TAIRelDatetime::hours(2) << "\n";
// Days, hours and minutes, to the nearest minute
std::cout << TAIRelDatetime({ 1, 0, -1 }, Precision::Minute) << "\n";
std::cout << TAIRelDatetime::fromSeconds(2.5, Precision(-1)).totalSeconds() << "\n";
// Periods on a calendar
CalCoords jan31({ 2019, 1, 31 });
std::cout << jan31 + RelCalCoords::ofMonths(1) << "\n" << jan31 + RelCalCoords::ofMonths(1, EndOfMonth::NDONM) << "\n";
std::cout << CalCoords({ 2019, 7, 23 }) - CalCoords({ 1776, 7, 4 }) << "\n";
```

Output:

```text
-3h 0m 0.000000000 000000000s TAI
2h 30m 0.000000000 000s +/- 4 picoseconds TAI
1.500 000 000 000 000 +/- 6 x 10^-16
23h 59m +/- 30 seconds TAI
2.5
28-Feb-2019 00:00:00.000000000 000000000
03-Mar-2019 00:00:00.000000000 000000000
243 years 19 days
```

The parts in braces are days, hours, minutes, seconds, nanoseconds and attoseconds. A `RelCalCoords` has years and months before them.

### Rounding, other counts, and uncertain times together

See [Lengths of time in text](#lengths-of-time-in-text), [Other counts of time](#other-counts-of-time), [Rounding](#rounding), [Do uncertain times agree?](#do-uncertain-times-agree) and [How likely is one time before another?](#how-likely-is-one-time-before-another) for what these mean.

```cpp
std::cout << TAIRelDatetime::fromText("3d 4h +/- 5 minutes") << "\n" << RelCalCoords::fromText("P1Y2M") << "\n";
LocalDatetime exact = LocalDatetime::fromText("2019-07-23 10:07:30 America/New_York");
std::cout << exact.roundTo(Precision::Minute, 15).toIso() << "\n" << exact.roundDown(Precision::Day).toIso() << "\n" << exact.zoneAbbreviation() << "\n";
std::cout << exact.toUnix() << " " << exact.toUnix(Precision::Millisecond) << " " << exact.toGps().week << "\n";
std::cout << UTCDatetime::fromUnix(1563890850).toIso() << " " << UTCDatetime::fromJulianDate(2451545).toIso() << " " << UTCDatetime::fromGps(2063).toIso() << "\n";
UTCDatetime saw = UTCDatetime::fromText("2019-07-23 10:00 +/- 10 minutes"), heard = UTCDatetime::fromText("2019-07-23 10:15 +/- 10 minutes");
if (auto both = commonRange(saw, heard)) std::cout << both->first.toIso() << " to " << both->second.toIso() << "\n";
std::cout << saw.probabilityBefore(heard) << "\n";
```

Output:

```text
3d 4h 0m +/- 5 minutes TAI
1 year 2 months
2019-07-23T10:15:00-04:00
2019-07-23T00:00:00-04:00
EDT
1563890850 1563890850000 2063
2019-07-23T14:07:30Z 2000-01-01T12:00:00Z 2019-07-20T23:59:42Z
2019-07-23T10:05:00Z to 2019-07-23T10:10:00Z
0.96875
```

`commonRange` also takes a `std::vector`, and returns an empty `std::optional` if the times do not agree.

### Calendars

```cpp
std::cout << DateCoords(1776, 7, 4).toJulian() << "\n";
std::cout << DateCoords(1917, 10, 25, Calendar::Julian).toGregorian() << "\n";
std::cout << DateCoords::fromWeekdayRule(2019, 11, 4, Weekday::Thursday) << "\n"; // Thanksgiving
std::cout << DateCoords::fromWeekdayRule(2019, 5, LastWeek, Weekday::Monday) << "\n"; // Memorial Day
```

Output:

```text
23-Jun-1776 Julian
07-Nov-1917
28-Nov-2019
27-May-2019
```

### Comparisons

`==` is true if the instant and the uncertainty are both the same, whatever the time zone. This is different from Julia, where it means "must be equal". `<`, `<=`, `>` and `>=` mean "must be". The 20 comparisons have the same names as in [C](#8-comparisons), without the type at the end.

```cpp
UTCDatetime a({ 2019, 7, 23, 10, 0 }, Options().precision(Precision::Minute, 5));
UTCDatetime b({ 2019, 7, 23, 10, 8 }, Options().precision(Precision::Minute, 5));
std::cout << std::boolalpha << (a < b) << " " << a.canBeLess(b) << " " << a.canEqual(b) << "\n";
std::cout << (a == a) << " " << a.mustEqual(a) << " " << (a == a.toZone("Asia/Tokyo")) << "\n";
```

Output:

```text
false true true
true false true
```

To sort, or for a `std::set` or `std::map`, use `ByMidpoint()`: `std::sort(v.begin(), v.end(), ByMidpoint())`. The types can also be used in `std::unordered_set` and as keys of `std::unordered_map`.

### Uncertain numbers

`UncertainDouble` works with ordinary numbers.

```cpp
UncertainDouble length(10, 1, 2); // The value, precision and uncertainty
std::cout << length * 3 + 1 << "\n" << length / UncertainDouble(5, 0.1, 3) << "\n" << length.error() << "\n";
```

Output:

```text
31 +/- 6
2.0 +/- 0.5
2
```

### Errors

Every error is a `DatetimeError`, which is a kind of `std::invalid_argument`. `SkippedTimeError`, `RepeatedTimeError` and `DateRangeError` are kinds of `DatetimeError`. For a date or time, `code()` says what is wrong, such as `ErrorCode::Month`.

```cpp
try { UTCDatetime({ 2019, 2, 29 }); }
catch (const DatetimeError & e) { std::cout << e.what() << "\n"; }
try { LocalDatetime({ 2019, 11, 3, 1, 30 }, "America/New_York"); }
catch (const RepeatedTimeError &)
{
	std::cout << LocalDatetime({ 2019, 11, 3, 1, 30 }, "America/New_York", Options().occurrence(Occurrence::First)) << "\n";
}
```

Output:

```text
Invalid day of the month
03-Nov-2019 01:30:00.000000000 000000000 America/New_York (-)
```

### Save values

`x.native()` is the C structure, which you can write to a file as it is. To load it, read a `c::LocalDatetime` or `c::UTCDatetime`, and pass it to the constructor. Then call `adjust()` if the library has been updated: see [Saving values](#9-saving-values-and-updating-the-library).

### Troubleshooting

- **"conflicting types" or "redefinition" errors.** You included a C header as well as `ultimate_datetime.hpp`. Use only one of them in a file.
- **"unresolved external symbol" or "undefined reference".** Link both libraries.
- **The program cannot find `UltimateDatetimeDLL.dll`.** Copy both DLLs next to it.

---

## 13. C#

The C# library, `csharp/UltimateDatetime`, works with .NET 5 or later, .NET Core 2.0 or later, and .NET Framework 4.6.1 or later, in 64-bit programs. It can also be used from F# and Visual Basic.

### Install it

In the folder of your program:

```sh
dotnet add package UltimateDatetime
```

The package has the C libraries for Windows, Linux and macOS. To use your own copy of the project instead, build the C libraries first, as in [Getting started](#build-the-c-library). Then add a reference to the project:

```sh
dotnet add reference path/to/Ultimate-Datetime/csharp/UltimateDatetime/UltimateDatetime.csproj
```

The C libraries are copied next to your program when you build it.

### A quick tour

```csharp
using System;
using UltimateDatetime;

var meet = new LocalDatetime("America/New_York", 2019, 7, 23, 10, precision: Precision.Minute, uncertainty: 1);
Console.WriteLine(meet);
Console.WriteLine(meet.ToZone("Asia/Kathmandu"));
Console.WriteLine(meet.ToUtc());
Console.WriteLine(new UTCDatetime(2017, 1, 1) - new UTCDatetime(2016, 12, 31)); // A leap second
var noon = new LocalDatetime("America/New_York", 2019, 11, 2, 12, precision: Precision.Minute, uncertainty: 1);
Console.WriteLine(noon + new TAIRelDatetime(days: 1)); // Exactly 24 hours later
Console.WriteLine(noon + new RelCalCoords(days: 1)); // The same time on the next day
// The age of the Earth.  10 megayears, which has no name, is (Precision)12.
Console.WriteLine(new UTCDatetime(-4_539_999_999, precision: (Precision)12, uncertainty: 5));
```

Output:

```text
23-Jul-2019 10:00 ± 1 minute America/New_York
23-Jul-2019 19:45 ± 1 minute Asia/Kathmandu
23-Jul-2019 14:00 ± 1 minute UTC
1d 0h 0m 1.000000000 000000000s TAI
03-Nov-2019 11:00 ± 1 minute America/New_York
03-Nov-2019 12:00 ± 1 minute America/New_York
4,540,000,000 BCE ± 50 megayears UTC
```

To see `±` correctly in a Windows console, run `Console.OutputEncoding = System.Text.Encoding.UTF8;` first.

There is a [demonstration](demos/README.md) with clocks, calendars and a timeline. There is also a [similar one that uses WPF](csharp/README.md#demonstration), for Windows only:

```sh
dotnet run --project csharp/Demo -c Release
```

### Dates and times

The order is year, month, day, hour, minute, second, nanosecond, attosecond. For a `LocalDatetime`, the time zone comes first. Name the rest:

| Argument | Meaning | Default |
|---|---|---|
| `precision`, `uncertainty` | See [Precision and uncertainty](#3-precision-and-uncertainty) | `Precision.Exact`, 0 |
| `calendar` | `Calendar.Gregorian`, `Julian`, `Swedish`, `Britain`, `Russia`, `Greece`, or `(Calendar)yyyymmdd` | `Gregorian` |
| `futureAdjust` | What `Adjust` keeps: `FutureAdjust.KeepTime` or `KeepInstant` | `KeepTime` |
| `occurrence` | `Occurrence.First` or `Second`, for local times that were repeated | `None` |
| `frame` | `Frame.Wall`, `Standard` or `Universal`, for local times | `Wall` |

```csharp
var x = new UTCDatetime(2019, 7, 23, 10, 30, 15, 123456789, precision: Precision.Millisecond, uncertainty: 2);
Console.WriteLine(x);
Console.WriteLine($"{x.Year} {x.Month} {x.Day} {x.Nanosecond}");
Console.WriteLine(UTCDatetime.FromDayFraction(2019, 7, 23, 0.75, Precision.Second));
Console.WriteLine(UTCDatetime.FromSecondFraction(2019, 7, 23, 10, 0, 15.25, (Precision)(-2)));
Console.WriteLine(new UTCDatetime(-43, 3, 15, precision: Precision.Day)); // The ides of March
```

Output:

```text
23-Jul-2019 10:30:15.123 ± 2 milliseconds UTC
2019 7 23 123000000
23-Jul-2019 18:00:00 UTC
23-Jul-2019 10:00:15.25 UTC
15-Mar-44 BCE UTC
```

| You want | Use |
|---|---|
| Another zone or frame | `x.ToZone("Asia/Tokyo")`, `x.ToFrame(Frame.Standard)`, `x.ToUtc()` |
| A calendar value | `x.CalCoords`, `x.Date` |
| Another calendar | `u.ToString(Calendar.Julian)` |
| The computer's clock | `UTCDatetime.Now()`, `LocalDatetime.Now(zone)` |
| .NET's own types | `UTCDatetime.FromDateTimeOffset(t)`, `x.ToDateTimeOffset()`, `LocalDatetime.FromDateTime(zone, t)`, `TAIRelDatetime.FromTimeSpan(s)`, `r.ToTimeSpan()` |
| All the time zones | `TimeZones.Names()` |

.NET's types have no uncertainty and stop at 100 nanoseconds, and they use the Gregorian calendar for all dates. So only dates from 15 October 1582 to the year 9999 can be converted.

`Parse` reads [text](#dates-in-text), and `ToIso` writes ISO 8601:

```csharp
var read = UTCDatetime.Parse("20190304 10:00 ± 5 minutes");
Console.WriteLine(read);
Console.WriteLine(read.ToIso());
// Avoid these two: the first is 4 March, and the second is 3 April
Console.WriteLine($"{UTCDatetime.Parse("03/04/2019")}, {UTCDatetime.Parse("03.04.2019")}");
Console.WriteLine(LocalDatetime.Parse("2019-03-04 10:00 America/New_York"));
Console.WriteLine(LocalDatetime.Parse("2019-03-04T15:00Z", "America/New_York")); // Converted to the zone
```

Output:

```text
04-Mar-2019 10:00 ± 5 minutes UTC
2019-03-04T10:00Z
04-Mar-2019 UTC, 03-Apr-2019 UTC
04-Mar-2019 10:00 America/New_York
04-Mar-2019 10:00 America/New_York
```

Unlike .NET's own `Parse`, this does not depend on the country that the computer is set to.

### Time zones

The time zone comes before the date and time.

```csharp
var first = new LocalDatetime("America/New_York", 2019, 11, 3, 1, 30, occurrence: Occurrence.First);
var second = new LocalDatetime("America/New_York", 2019, 11, 3, 1, 30, occurrence: Occurrence.Second);
Console.WriteLine(first);
Console.WriteLine(second);
Console.WriteLine(second - first);
Console.WriteLine(first.ToFrame(Frame.Standard));
var moscow = new LocalDatetime("Europe/Moscow", 1917, 10, 25, 21, 40, calendar: Calendar.Russia, precision: Precision.Minute, uncertainty: 5);
Console.WriteLine(moscow);
Console.WriteLine(moscow.ToUtc());
Console.WriteLine(moscow.UtcOffset);
```

Output:

```text
03-Nov-2019 01:30:00.000000000 000000000 America/New_York (-)
03-Nov-2019 01:30:00.000000000 000000000 America/New_York (+)
1h 0m 0.000000000 000000000s TAI
03-Nov-2019 00:30:00.000000000 000000000 America/New_York Standard
25-Oct-1917 21:40 ± 5 minutes Europe/Moscow Julian
07-Nov-1917 18:08 ± 5 minutes UTC
3h 31m 19.000000000 000000000s TAI
```

Find [when the clocks change](#the-next-clock-change). The result is `null` if they don't:

```csharp
var summer = new LocalDatetime("America/New_York", 2026, 7, 4);
Console.WriteLine(summer.NextClockChange()?.ToIso());
Console.WriteLine(summer.PreviousClockChange()?.ToIso());
Console.WriteLine(new LocalDatetime("Asia/Tokyo", 2026, 7, 4).NextClockChange() is null);
```

Output:

```text
2026-11-01T01:00:00-05:00
2026-03-08T03:00:00-04:00
True
```

### Lengths of time

```csharp
var hour = new TAIRelDatetime(hours: 1);
Console.WriteLine(-3 * hour);
Console.WriteLine(hour * 2.5);
Console.WriteLine(new TAIRelDatetime(hours: 3) / new TAIRelDatetime(hours: 2));
Console.WriteLine(new TAIRelDatetime(days: 1, minutes: -1, precision: Precision.Minute));
// Periods on a calendar
var jan31 = new CalCoords(2019, 1, 31);
Console.WriteLine(jan31 + new RelCalCoords(months: 1));
Console.WriteLine(jan31 + new RelCalCoords(months: 1, endOfMonth: EndOfMonth.NDONM));
Console.WriteLine(new CalCoords(2019, 7, 23) - new CalCoords(1776, 7, 4));
```

Output:

```text
-3h 0m 0.000000000 000000000s TAI
2h 30m 0.000000000 000s ± 4 picoseconds TAI
1.500 000 000 000 000 ± 6 x 10⁻¹⁶
23h 59m ± 30 seconds TAI
28-Feb-2019 00:00:00.000000000 000000000
03-Mar-2019 00:00:00.000000000 000000000
243 years 19 days
```

### Rounding, other counts, and uncertain times together

See [Lengths of time in text](#lengths-of-time-in-text), [Other counts of time](#other-counts-of-time), [Rounding](#rounding), [Do uncertain times agree?](#do-uncertain-times-agree) and [How likely is one time before another?](#how-likely-is-one-time-before-another) for what these mean.

```csharp
Console.WriteLine(TAIRelDatetime.Parse("3d 4h ± 5 minutes"));
Console.WriteLine(RelCalCoords.Parse("P1Y2M"));
LocalDatetime exact = LocalDatetime.Parse("2019-07-23 10:07:30 America/New_York");
Console.WriteLine(exact.RoundTo(Precision.Minute, 15).ToIso() + " " + exact.RoundDown(Precision.Day).ToIso() + " " + exact.ZoneAbbreviation);
Console.WriteLine(exact.ToUnix() + " " + exact.ToUnix(Precision.Millisecond) + " " + exact.ToGps().Week);
Console.WriteLine(UTCDatetime.FromUnix(1563890850).ToIso() + " " + UTCDatetime.FromJulianDate(2451545).ToIso() + " " + UTCDatetime.FromGps(2063).ToIso());
UTCDatetime saw = UTCDatetime.Parse("2019-07-23 10:00 ± 10 minutes"), heard = UTCDatetime.Parse("2019-07-23 10:15 ± 10 minutes");
if (UTCDatetime.CommonRange(saw, heard) is var (from, to)) Console.WriteLine(from.ToIso() + " to " + to.ToIso());
Console.WriteLine(saw.ProbabilityBefore(heard) > 0.95);
```

Output:

```text
3d 4h 0m ± 5 minutes TAI
1 year 2 months
2019-07-23T10:15:00-04:00 2019-07-23T00:00:00-04:00 EDT
1563890850 1563890850000 2063
2019-07-23T14:07:30Z 2000-01-01T12:00:00Z 2019-07-20T23:59:42Z
2019-07-23T10:05:00Z to 2019-07-23T10:10:00Z
True
```

`CommonRange` is `null` if the times do not agree.

### Calendars

```csharp
Console.WriteLine(new DateCoords(1776, 7, 4).ToJulian());
Console.WriteLine(new DateCoords(1917, 10, 25, Calendar.Julian).ToGregorian());
Console.WriteLine(DateCoords.FromWeekdayRule(2019, 11, 4, DayOfWeek.Thursday)); // Thanksgiving
Console.WriteLine(DateCoords.FromWeekdayRule(2019, 5, DateCoords.LastWeek, DayOfWeek.Monday)); // Memorial Day
```

Output:

```text
23-Jun-1776 Julian
07-Nov-1917
28-Nov-2019
27-May-2019
```

### Comparisons

`==` and `Equals` are true if the instant and the uncertainty are both the same, whatever the time zone. This is different from Julia, where `==` means "must be equal". `<`, `<=`, `>` and `>=` mean "must be". The 20 comparisons have the same names as in [C](#8-comparisons), with a capital letter and without the type at the end.

```csharp
var a = new UTCDatetime(2019, 7, 23, 10, 0, precision: Precision.Minute, uncertainty: 5);
var b = new UTCDatetime(2019, 7, 23, 10, 8, precision: Precision.Minute, uncertainty: 5);
Console.WriteLine($"{a < b} {a.CanBeLess(b)} {a.CanEqual(b)}");
Console.WriteLine($"{a.Equals(a)} {a.MustEqual(a)} {a == a.ToZone("Asia/Tokyo")}");
Console.WriteLine(new[] { b, a }.OrderBy(t => t).First() == a);
```

Output:

```text
False True True
True False True
True
```

`Sort` and `OrderBy` sort by midpoint. The types work in a `HashSet`, and as keys of a `Dictionary`.

### Uncertain numbers

`UncertainDouble` works with ordinary numbers.

```csharp
var length = new UncertainDouble(10, precision: 1, uncertainty: 2);
Console.WriteLine(length * 3 + 1);
Console.WriteLine(length / new UncertainDouble(5, 0.1, 3));
Console.WriteLine(length.Error);
```

Output:

```text
31 ± 6
2.0 ± 0.5
2
```

### Errors

Every error is a `DatetimeException`, which is a kind of `ArgumentException`. `SkippedTimeException`, `RepeatedTimeException` and `DateRangeException` are kinds of `DatetimeException`. For a date or time, `Code` says what is wrong, such as `ErrorCode.Month`.

```csharp
try { new UTCDatetime(2019, 2, 29); }
catch (DatetimeException e) { Console.WriteLine($"{e.Code}: {e.Message}"); }
try { new LocalDatetime("America/New_York", 2019, 11, 3, 1, 30); }
catch (RepeatedTimeException)
{
    Console.WriteLine(new LocalDatetime("America/New_York", 2019, 11, 3, 1, 30, occurrence: Occurrence.First));
}
```

Output:

```text
Day: Invalid day of the month
03-Nov-2019 01:30:00.000000000 000000000 America/New_York (-)
```

### Save values

Values cannot be changed, so they are safe to share between threads. Save them with `ToBytes()`, and load them with `FromBytes(bytes)` on the same kind of computer. Then call `Adjust()` if the library has been updated: see [Saving values](#9-saving-values-and-updating-the-library).

### Troubleshooting

- **"The Ultimate Datetime C libraries were not found" when you build.** Build them first: see [Build the C library](#build-the-c-library).
- **`BadImageFormatException`.** The program is running as 32-bit. Set its platform to x64.
- **`±` is shown as another character.** Set `Console.OutputEncoding` as above.

---

## 14. Julia

### Install it

It works with Julia 1.10 and later. [Build the C library](#build-the-c-library), then add the package once, from the project folder:

```julia
using Pkg
Pkg.develop(path="julia")
```

Then, in any session and from any folder:

```julia
using UltimateDatetime
```

Keep the project folder where it is, as Julia uses the package and the C library from there. To use a C library in another folder, set the environment variable `ULTIMATE_DATETIME_LIBRARY`. `Pkg.test("UltimateDatetime")` runs the tests.

For a guided tour, add the package `UnicodePlots`, then run `julia "Julia Integration/JuliaCon 2019 Demonstration.jl"` and press Enter to move through each step. Or run `julia demos/julia_demo.jl` for a [demonstration in a window](demos/README.md).

### A quick tour

```julia
julia> meet = LocalDatetime(7, 23, 2019, "America/New_York"; h=10, p=1, u=1)
23-Jul-2019 10:00 ± 1 minute America/New_York
julia> translate(meet, tz="Asia/Kathmandu")
23-Jul-2019 19:45 ± 1 minute Asia/Kathmandu
julia> UTCDatetime(meet)
23-Jul-2019 14:00 ± 1 minute UTC
julia> UTCDatetime(y=2017, m=1, d=1) - UTCDatetime(y=2016, m=12, d=31) # A leap second
1d 0h 0m 1.000000000 000000000s TAI
julia> noon = LocalDatetime(11, 2, 2019, "America/New_York"; h=12, p=1, u=1);
julia> noon + TAIRelDatetime(d=1) # Exactly 24 hours later
03-Nov-2019 11:00 ± 1 minute America/New_York
julia> noon + RelCalCoords(d=1) # The same time on the next day
03-Nov-2019 12:00 ± 1 minute America/New_York
julia> UTCDatetime(gy=-4, y=-539999999, p=12, u=5) # The age of the Earth
4,540,000,000 BCE ± 50 megayears UTC
```

### Dates and times

`UTCDatetime` takes only named arguments. Each has a short name and a long one. Leave out what you don't need.

| Argument | Meaning | Default |
|---|---|---|
| `y` or `year`, `m` or `month`, `d` or `day` | Year, month, day | 0, 1, 1 |
| `h` or `hour`, `min` or `minute`, `s` or `second` | Hour, minute, second | 0 |
| `ns` or `nanosecond`, `as` or `attosecond` | Nanoseconds, attoseconds | 0 |
| `p` or `precision`, `u` or `uncertainty` | [Precision and uncertainty](#3-precision-and-uncertainty). The precision is a number, or a name such as `:minute` | 99, 0 |
| `c` or `calendar` | [Calendar](#4-calendars) of the date given: a number, or a name such as `:julian` | 0 |
| `f` or `futureAdjust` | [Future adjust](#the-future) | 1 |
| `dfrac` | Fraction of a day, instead of the time | 0.0 |
| `splusfrac` | Seconds and a fraction, instead of `s`, `ns` and `as` | 0.0 |
| `gy` | Billions of years, if you would rather give them separately | 0 |

The year defaults to 0, which is 1 BCE, so don't forget it.

```julia
julia> x = UTCDatetime(y=2019, m=7, d=23, h=10, min=30, s=15, ns=123456789, p=-3, u=2)
23-Jul-2019 10:30:15.123 ± 2 milliseconds UTC
julia> UTCDatetime(year=2019, month=7, day=23, hour=10, precision=:minute, uncertainty=5)
23-Jul-2019 10:00 ± 5 minutes UTC
julia> UTCDatetime(y=2019, m=7, d=23, dfrac=0.75, p=0)
23-Jul-2019 18:00:00 UTC
julia> UTCDatetime(y=2019, m=7, d=23, h=10, splusfrac=15.25, p=-2)
23-Jul-2019 10:00:15.25 UTC
julia> UTCDatetime(y=-43, m=3, d=15, p=3) # The ides of March
15-Mar-44 BCE UTC
julia> x.tai
436320212430637852.123000000000000000
```

The fields are `year`, `month`, `dayOfMonth`, `gigayear`, `hour`, `minute`, `second`, `precision`, `uncertainty` and `tai`. Small ones are unsigned bytes, which Julia shows in hexadecimal. The [functions of `Dates`](#julias-own-dates) give ordinary numbers.

Both types can also be created from [text](#dates-in-text), and `isoString` writes ISO 8601:

```julia
julia> fromText = UTCDatetime("20190304 10:00 ± 5 minutes")
04-Mar-2019 10:00 ± 5 minutes UTC
julia> isoString(fromText)
"2019-03-04T10:00Z"
julia> UTCDatetime("03/04/2019") # Avoid this: slashes have the month first
04-Mar-2019 UTC
julia> UTCDatetime("03.04.2019") # Avoid this: dots have the day first
03-Apr-2019 UTC
julia> LocalDatetime("2019-03-04 10:00 America/New_York")
04-Mar-2019 10:00 America/New_York
julia> LocalDatetime("2019-03-04T15:00Z", "America/New_York") # Converted to the zone
04-Mar-2019 10:00 America/New_York
```

### Time zones

`LocalDatetime` takes the month, day, year and zone, in that order. The rest are named, as for a `UTCDatetime`, except:

| Argument | Meaning | Default |
|---|---|---|
| Fifth, unnamed | Frame: 2 = wall, 1 = standard, 0 = universal | 2 |
| `ba` or `occurrence` | Which of two repeated times: 1 or `'b'` is the first, 2 or `'a'` is the second | 0 |
| `cal` or `calendar` | Calendar | 0 |
| `fa` or `futureAdjust` | Future adjust | 1 |

```julia
julia> first130 = LocalDatetime(11, 3, 2019, "America/New_York"; h=1, min=30, ba='b')
03-Nov-2019 01:30:00.000000000 000000000 America/New_York (-)
julia> second130 = LocalDatetime(11, 3, 2019, "America/New_York"; h=1, min=30, ba='a')
03-Nov-2019 01:30:00.000000000 000000000 America/New_York (+)
julia> second130 - first130
1h 0m 0.000000000 000000000s TAI
julia> translate(first130, f=1)
03-Nov-2019 00:30:00.000000000 000000000 America/New_York Standard
julia> moscow = LocalDatetime(10, 25, 1917, "Europe/Moscow"; cal=19180131, h=21, min=40, p=1, u=5)
25-Oct-1917 21:40 ± 5 minutes Europe/Moscow Julian
julia> UTCDatetime(moscow)
07-Nov-1917 18:08 ± 5 minutes UTC
julia> LocalDatetime(UTCDatetime(y=2019, m=7, d=23, h=14, p=1, u=1), "Asia/Kolkata")
23-Jul-2019 19:30 ± 1 minute Asia/Kolkata
julia> timeZoneName(LocalDatetime(7, 23, 2019, "US/Eastern"))
"America/New_York"
julia> utcOffset(LocalDatetime(7, 23, 2019, "Asia/Kolkata"))
5h 30m 0.000000000 000000000s TAI
```

Find [when the clocks change](#the-next-clock-change). The result is `nothing` if they don't:

```julia
julia> isoString(nextClockChange(LocalDatetime(7, 4, 2026, "America/New_York")))
"2026-11-01T01:00:00-05:00"
julia> isoString(previousClockChange(LocalDatetime(7, 4, 2026, "America/New_York")))
"2026-03-08T03:00:00-04:00"
julia> nextClockChange(LocalDatetime(7, 4, 2026, "Asia/Tokyo")) === nothing
true
```

### Lengths of time

In a `TAIRelDatetime`, minutes are `m`. In a `RelCalCoords`, `m` is months and `min` is minutes. The long names are clearer: `days`, `hours`, `minutes` and `seconds`, and also `years` and `months` for a `RelCalCoords`. The parts can be any whole numbers, including negative ones.

```julia
julia> TAIRelDatetime(hours=36, minutes=-1)
1d 11h 59m 0.000000000 000000000s TAI
julia> -3 * TAIRelDatetime(h=1)
-3h 0m 0.000000000 000000000s TAI
julia> TAIRelDatetime(h=1) * 2.5
2h 30m 0.000000000 000s ± 4 picoseconds TAI
julia> TAIRelDatetime(h=3) / TAIRelDatetime(h=2)
1.500 000 000 000 000 ± 6 x 10⁻¹⁶
julia> TAIRelDatetime(dfrac=1.5, p=1)
1d 12h 0m ± 30 seconds TAI
julia> CalCoords(1, 31, 2019) + RelCalCoords(m=1)
28-Feb-2019 00:00:00.000000000 000000000
julia> CalCoords(1, 31, 2019) + RelCalCoords(m=1, eom=NDONM)
03-Mar-2019 00:00:00.000000000 000000000
julia> CalCoords(7, 23, 2019) - CalCoords(7, 4, 1776)
243 years 19 days
```

### Rounding, other counts, and uncertain times together

See [Lengths of time in text](#lengths-of-time-in-text), [Other counts of time](#other-counts-of-time), [Rounding](#rounding), [Do uncertain times agree?](#do-uncertain-times-agree) and [How likely is one time before another?](#how-likely-is-one-time-before-another) for what these mean.

```julia
julia> TAIRelDatetime("3d 4h ± 5 minutes")
3d 4h 0m ± 5 minutes TAI
julia> RelCalCoords("P1Y2M")
1 year 2 months
julia> t = LocalDatetime("2019-07-23 10:07:30 America/New_York");
julia> isoString(roundTo(t, :minute, 15)), isoString(roundDown(t, :day)), zoneAbbreviation(t)
("2019-07-23T10:15:00-04:00", "2019-07-23T00:00:00-04:00", "EDT")
julia> toUnix(t), toUnix(t, :millisecond), toJulianDate(t), toGps(t)
(1563890850, 1563890850000, 2.4586880885416665e6, (week = 2063, seconds = 223668.0))
julia> isoString.([fromUnix(1563890850), fromJulianDate(2451545), fromGps(2063)])
3-element Vector{String}:
 "2019-07-23T14:07:30Z"
 "2000-01-01T12:00:00Z"
 "2019-07-20T23:59:42Z"
julia> saw, heard = UTCDatetime("2019-07-23 10:00 ± 10 minutes"), UTCDatetime("2019-07-23 10:15 ± 10 minutes");
julia> isoString.(values(commonRange(saw, heard)))
("2019-07-23T10:05:00Z", "2019-07-23T10:10:00Z")
julia> probabilityBefore(saw, heard)
0.96875
```

`roundUp` rounds up. `commonRange` takes any number of times, and is `nothing` if they do not agree. Otherwise, its parts are `earliest` and `latest`.

### Calendars

The order is month, day, year.

```julia
julia> asJulian(DateCoords(7, 4, 1776))
23-Jun-1776 Julian
julia> asGregorian(DateCoords(10, 25, 1917, calendar=:julian))
07-Nov-1917
julia> CalCoords(9, 2, 1752, cal=17520902) + RelCalCoords(d=1)
14-Sep-1752 00:00:00.000000000 000000000
julia> DateCoords(2019, 11, 4, 4) # Thanksgiving: year, month, week, weekday, where 0 is Sunday
28-Nov-2019
julia> DateCoords(2019, 5, 6, 1) # Memorial Day: week 6 is the last
27-May-2019
```

### Comparisons

`==` means "must be equal", so an uncertain time is not equal to itself. Use `==‴` to ask whether two values are the same. To type the marks, enter `\prime`, `\pprime` or `\ppprime` after `==`, then press Tab. [Comparisons](#8-comparisons) lists all 20.

```julia
julia> a = UTCDatetime(y=2019, m=7, d=23, h=10, p=1, u=5);
julia> b = UTCDatetime(y=2019, m=7, d=23, h=10, min=8, p=1, u=5);
julia> a < b, a <″ b, a ==″ b
(false, true, true)
julia> a ==‴ a, a == a
(true, false)
julia> sort([b, a])[1] ==‴ a
true
julia> isequal(a, a), length(unique([a, a, b]))
(true, 2)
```

`sort`, `minimum` and `maximum` use the middle of each time. `isequal` means the same range, so `unique`, `Set` and `Dict` work with uncertain times.

### Arrays and ranges

Put a dot before an operator or after a function to use it on an array. Nothing is created for each element, so this is fast.

```julia
julia> times = [UTCDatetime(y=2019, m=7, d=d, p=3) for d in 1:3];
julia> string.(times .+ RelCalCoords(months=1))
3-element Vector{String}:
 "01-Aug-2019 UTC"
 "02-Aug-2019 UTC"
 "03-Aug-2019 UTC"
```

A range has a start, a step and an end. Each time is calculated from the start, so the ends of months do not drift:

```julia
julia> months = UTCDatetime(y=2019, m=1, d=31, p=3):RelCalCoords(months=1):UTCDatetime(y=2019, m=5, d=1, p=3);
julia> join(string.(months), ", ")
"31-Jan-2019 UTC, 28-Feb-2019 UTC, 31-Mar-2019 UTC, 30-Apr-2019 UTC"
```

### Julia's own dates

Load `Dates` too, and its functions work with these types: `year`, `month`, `day`, `hour`, `minute`, `second`, `dayofweek`, `dayname`, `monthname`, `dayofyear` and `now`.

```julia
julia> using Dates
julia> t = LocalDatetime(7, 23, 2019, "America/New_York"; h=10);
julia> year(t), month(t), day(t), dayname(t)
(2019, 7, 23, "Tuesday")
julia> DateTime(t)
2019-07-23T10:00:00
julia> LocalDatetime(DateTime(2019, 7, 23, 10), "America/New_York") == t
true
julia> UTCDatetime(Date(2019, 7, 23)) # The whole day
23-Jul-2019 UTC
julia> t + TAIRelDatetime(Hour(36))
24-Jul-2019 22:00:00.000000000 000000000 America/New_York
```

`now(UTCDatetime)` and `now(LocalDatetime, "America/New_York")` give the time of the computer's clock. A `DateTime` has no time zone, uncertainty or leap seconds, and stops at a millisecond, so converting to one loses those. Dates before 15 October 1582 or after 9999 cannot be converted.

### Uncertain numbers

```julia
julia> length1 = UncertainFloat64(10, p=1, u=2)
10 ± 2
julia> length1 * 3
30 ± 6
julia> length1 / UncertainFloat64(5, p=0.1, u=3)
2.0 ± 0.5
julia> length1 ==″ UncertainFloat64(12)
true
```

Compare with another `UncertainFloat64`, as `length1 > 7` is an error.

### Errors

A date, time or length that is not valid throws an exception, which is a kind of `DatetimeError`:

| Exception | Reason |
|---|---|
| `SkippedTimeError` | The clocks went forward and skipped the local time |
| `RepeatedTimeError` | The clocks went back and repeated it, and you did not say which one |
| `DateRangeError` | It is before the Big Bang or after the year 99,999,999,999 |
| `InvalidDatetimeError` | Anything else, such as 30 February |

```julia
julia> UTCDatetime(y=2019, m=2, d=29)
ERROR: InvalidDatetimeError: Invalid day of the month
julia> try LocalDatetime(3, 10, 2019, "America/New_York"; h=2, min=30) catch e; e isa SkippedTimeError; end
true
```

The field `message` has the reason, and `code` has the [numbers of the errors](#appendix-g-error-codes). Arguments that make no sense together, such as `s` and `splusfrac`, throw an `ArgumentError`.

### Save values

`UTCDatetime` and `LocalDatetime` can be written as they are. After the library is updated, call `adjust` on each one: see [Saving values](#9-saving-values-and-updating-the-library).

```julia
julia> io = IOBuffer();
julia> write(io, Ref(LocalDatetime(7, 4, 2030, "Europe/London"; h=10, p=1, u=1)));
julia> seekstart(io);
julia> saved = Ref{LocalDatetime}();
julia> read!(io, saved);
julia> adjust(saved[])
04-Jul-2030 10:00 ± 1 minute Europe/London
```

### Troubleshooting

- **"The C libraries were not found."** [Build them](#build-the-c-library) first.
- **"Package UltimateDatetime not found".** [Add it](#install-it-3) to Julia, once.
- **A build cannot write a DLL.** Windows locks the DLLs while a Julia session has them open. Close it.
- **A year is 1 BCE.** You left out `y`.
- **The month and day are the wrong way round.** `DateCoords`, `CalCoords` and `LocalDatetime` take month, day, year.
- **`TAIRelDatetime(min=30)` is an error.** Minutes are `m` in a `TAIRelDatetime` or `UTCOffset`.
- **A time is an hour off.** You may have added `TAIRelDatetime(d=1)` where you meant `RelCalCoords(d=1)`.

---

## 15. Python

The Python package has the same types as Julia and C, used in the way Python programmers expect. It needs 64-bit Python 3.9 or later. 
### Install it

```sh
pip install ultimate-datetime
```

For whole arrays, which need NumPy, use `pip install "ultimate-datetime[numpy]"`. These packages have the C library and the faster compiled version, for Windows, macOS, and Linux with glibc 2.17 or later.

To install it from a copy of the project instead, build the C libraries first, as in [Getting started](#build-the-c-library). Then, in the project folder:

```sh
pip install ./python
```

This copies the libraries into the installed package. While you are changing the library itself, use `pip install -e ./python` instead, which uses the project folder directly.

### The two versions

The package has two versions of the same thing, which give the same answers:

| `implementation` | Average time compared with C | Needs |
|---|---|---|
| `"compiled"` | 3 times | A C compiler when you install the package |
| `"ctypes"` | 11 times | No compiler |

From a copy of the project, `pip install` builds the compiled version if it finds a C compiler. Otherwise it installs the `ctypes` version, without an error. Programs are the same for both. To see which one you have:

```sh
python -c "import ultimate_datetime; print(ultimate_datetime.implementation)"
```

To compare them, run `python demos/python_demo.py`, a [demonstration](demos/README.md) with a switch between the two and a page that measures their speed.

To choose one, set the environment variable `ULTIMATE_DATETIME_IMPLEMENTATION` to `compiled` or `ctypes` before Python starts. With `compiled`, the import fails if that version was not built.

### What is different from Julia and C

| | Python |
|---|---|
| Order of a date | Year, month, day, hour, minute, second, nanosecond, attosecond, as in Python's `datetime`. The rest are named. |
| Years | One number, including the billions: `-4_539_999_999` is 4,540,000,000 BCE |
| `==` | **The same value**: the same instant and the same uncertainty. In Julia it means "must be equal". |
| Other comparisons | Methods, such as `a.can_equal(b)` in place of `==″` |
| Errors | Exceptions |
| Constants | Names, such as `Precision.MINUTE` and `Frame.STANDARD`. The numbers in the rest of this manual work too. |

### A quick tour

```python
>>> from ultimate_datetime import *
>>> meet = LocalDatetime(2019, 7, 23, 10, zone="America/New_York", precision=Precision.MINUTE, uncertainty=1)
>>> print(meet)
23-Jul-2019 10:00 ± 1 minute America/New_York
>>> print(meet.to_zone("Asia/Kathmandu"))
23-Jul-2019 19:45 ± 1 minute Asia/Kathmandu
>>> print(meet.to_utc())
23-Jul-2019 14:00 ± 1 minute UTC
>>> print(UTCDatetime(2017, 1, 1) - UTCDatetime(2016, 12, 31))    # A leap second
1d 0h 0m 1.000000000 000000000s TAI
>>> noon = LocalDatetime(2019, 11, 2, 12, zone="America/New_York", precision=Precision.MINUTE, uncertainty=1)
>>> print(noon + TAIRelDatetime(days=1))    # Exactly 24 hours later
03-Nov-2019 11:00 ± 1 minute America/New_York
>>> print(noon + RelCalCoords(days=1))    # The same time on the next day
03-Nov-2019 12:00 ± 1 minute America/New_York
>>> print(UTCDatetime(-4_539_999_999, precision=12, uncertainty=5))    # The age of the Earth
4,540,000,000 BCE ± 50 megayears UTC
```

### Dates and times

`UTCDatetime(year, month=1, day=1, hour=0, minute=0, second=0, nanosecond=0, attosecond=0)` takes these named arguments:

| Argument | Meaning | Default |
|---|---|---|
| `precision`, `uncertainty` | See [Precision and uncertainty](#3-precision-and-uncertainty) | `Precision.EXACT`, 0 |
| `calendar` | A `Calendar`, or a country's last Julian date such as `17520902` | `Calendar.GREGORIAN` |
| `future_adjust` | What [`adjust`](#9-saving-values-and-updating-the-library) keeps: `FutureAdjust.KEEP_TIME` or `KEEP_INSTANT` | `KEEP_TIME` |

`LocalDatetime` takes the same arguments, and:

| Argument | Meaning | Default |
|---|---|---|
| `zone` | The time zone. This is required. | |
| `occurrence` | 1 or 2, for the first or second of two repeated times | `None` |
| `frame` | `Frame.WALL`, `STANDARD` or `UNIVERSAL` | `Frame.WALL` |

```python
>>> x = UTCDatetime(2019, 7, 23, 10, 30, 15, 123456789, precision=Precision.MILLISECOND, uncertainty=2)
>>> x
<UTCDatetime 23-Jul-2019 10:30:15.123 ± 2 milliseconds UTC>
>>> x.year, x.month, x.day, x.nanosecond
(2019, 7, 23, 123000000)
>>> x.precision, x.uncertainty, x.uncertainty_seconds()
(<Precision.MILLISECOND: -3>, 2, 0.002)
>>> UTCDatetime.from_day_fraction(2019, 7, 23, 0.75, precision=Precision.SECOND)
<UTCDatetime 23-Jul-2019 18:00:00 UTC>
>>> UTCDatetime.from_second_fraction(2019, 7, 23, 10, 0, 15.25, precision=-2)
<UTCDatetime 23-Jul-2019 10:00:15.25 UTC>
>>> UTCDatetime(-43, 3, 15, precision=Precision.DAY)    # The ides of March
<UTCDatetime 15-Mar-44 BCE UTC>
```

| Convert | With |
|---|---|
| To another zone | `x.to_zone("Asia/Tokyo")` |
| To standard or universal time | `x.to_frame(Frame.STANDARD)` |
| Between UTC and a zone | `x.to_utc()`, `u.to_zone("Asia/Tokyo")` |
| To a `CalCoords` or `DateCoords` | `x.cal_coords`, `x.date` for a `LocalDatetime` |
| To a TAI count, and back | `u.tai`, `UTCDatetime.from_tai(n)`. It is an integer number of attoseconds. |
| To text | `str(x)`, or `u.format(Calendar.JULIAN)` for a `UTCDatetime` on another calendar |

`UTCDatetime.now()` and `LocalDatetime.now(zone)` give the time of the computer's clock. `time_zones()` lists the zones, and `time_zones(older_names=True)` adds older names such as `US/Eastern`.

`from_text` reads [text](#dates-in-text), and `to_iso` writes ISO 8601:

```python
>>> x = UTCDatetime.from_text("20190304 10:00 ± 5 minutes")
>>> x
<UTCDatetime 04-Mar-2019 10:00 ± 5 minutes UTC>
>>> x.to_iso()
'2019-03-04T10:00Z'
>>> UTCDatetime.from_text("03/04/2019"), UTCDatetime.from_text("03.04.2019")    # Avoid these
(<UTCDatetime 04-Mar-2019 UTC>, <UTCDatetime 03-Apr-2019 UTC>)
>>> LocalDatetime.from_text("2019-03-04 10:00 America/New_York")
<LocalDatetime 04-Mar-2019 10:00 America/New_York>
>>> LocalDatetime.from_text("2019-03-04T15:00Z", "America/New_York")    # Converted to the zone
<LocalDatetime 04-Mar-2019 10:00 America/New_York>
```

### Time zones

```python
>>> first = LocalDatetime(2019, 11, 3, 1, 30, zone="America/New_York", occurrence=1)
>>> second = LocalDatetime(2019, 11, 3, 1, 30, zone="America/New_York", occurrence=2)
>>> first
<LocalDatetime 03-Nov-2019 01:30:00.000000000 000000000 America/New_York (-)>
>>> second - first
<TAIRelDatetime 1h 0m 0.000000000 000000000s TAI>
>>> first.to_frame(Frame.STANDARD)
<LocalDatetime 03-Nov-2019 00:30:00.000000000 000000000 America/New_York Standard>
>>> moscow = LocalDatetime(1917, 10, 25, 21, 40, zone="Europe/Moscow", calendar=Calendar.RUSSIA, precision=1, uncertainty=5)
>>> print(moscow)
25-Oct-1917 21:40 ± 5 minutes Europe/Moscow Julian
>>> print(moscow.to_utc())
07-Nov-1917 18:08 ± 5 minutes UTC
>>> moscow.utc_offset
<TAIRelDatetime 3h 31m 19.000000000 000000000s TAI>
```

Find [when the clocks change](#the-next-clock-change). The result is `None` if they don't:

```python
>>> t = LocalDatetime(2026, 7, 4, zone="America/New_York")
>>> print(t.next_clock_change().to_iso(), t.previous_clock_change().to_iso())
2026-11-01T01:00:00-05:00 2026-03-08T03:00:00-04:00
>>> print(LocalDatetime(2026, 7, 4, zone="Asia/Tokyo").next_clock_change())
None
```

### Python's own datetime

`from_datetime` and `to_datetime` convert to and from Python's `datetime`, and `from_timedelta` and `to_timedelta` do the same for lengths of time. `DateCoords` has `from_date` and `to_date`.

```python
>>> import datetime
>>> standard = datetime.datetime(2019, 7, 23, 10, 0, tzinfo=datetime.timezone.utc)
>>> UTCDatetime.from_datetime(standard, precision=Precision.MINUTE)
<UTCDatetime 23-Jul-2019 10:00 UTC>
>>> UTCDatetime(2019, 7, 23, 10).to_datetime()
datetime.datetime(2019, 7, 23, 10, 0, tzinfo=datetime.timezone.utc)
>>> LocalDatetime.from_datetime(datetime.datetime(2019, 7, 23, 10), zone="Asia/Tokyo")
<LocalDatetime 23-Jul-2019 10:00:00.000000000 000000000 Asia/Tokyo>
>>> TAIRelDatetime.from_timedelta(datetime.timedelta(hours=36))
<TAIRelDatetime 1d 12h 0m 0.000000000 000000000s TAI>
```

Python's type has no uncertainty, stops at microseconds, and cannot hold a leap second, so some information can be lost. It also uses the Gregorian calendar for all dates, so only dates from 15 October 1582 to the year 9999 can be converted.

### Lengths of time

In Python, the parts of a `TAIRelDatetime` can be any whole numbers, including negative ones, and are added together. For a fraction, use `from_seconds` or `from_days`.

```python
>>> TAIRelDatetime(hours=36)
<TAIRelDatetime 1d 12h 0m 0.000000000 000000000s TAI>
>>> TAIRelDatetime(days=1, minutes=-1, precision=Precision.MINUTE)
<TAIRelDatetime 23h 59m ± 30 seconds TAI>
>>> TAIRelDatetime.from_seconds(2.5, precision=-1)
<TAIRelDatetime 2.5s ± 50 milliseconds TAI>
>>> -3 * TAIRelDatetime(hours=1)
<TAIRelDatetime -3h 0m 0.000000000 000000000s TAI>
>>> TAIRelDatetime(hours=3) / TAIRelDatetime(hours=2)
<UncertainFloat 1.500 000 000 000 000 ± 6 x 10⁻¹⁶>
>>> TAIRelDatetime(hours=36).total_seconds()
129600.0
```

`RelCalCoords(years=0, months=0, days=0, hours=0, ...)` is a period on a calendar. `end_of_month` is `LDOM`, `NDONM` or `EndOfMonth.ERROR`: see [Adding months](#adding-months-the-end-of-the-month).

```python
>>> RelCalCoords(years=1, months=14)
<RelCalCoords 2 years 2 months>
>>> CalCoords(2019, 1, 31) + RelCalCoords(months=1)
<CalCoords 28-Feb-2019 00:00:00.000000000 000000000>
>>> CalCoords(2019, 1, 31) + RelCalCoords(months=1, end_of_month=NDONM)
<CalCoords 03-Mar-2019 00:00:00.000000000 000000000>
>>> CalCoords(2019, 7, 23) - CalCoords(1776, 7, 4)
<RelCalCoords 243 years 19 days>
```

### Rounding, other counts, and uncertain times together

See [Lengths of time in text](#lengths-of-time-in-text), [Other counts of time](#other-counts-of-time), [Rounding](#rounding), [Do uncertain times agree?](#do-uncertain-times-agree) and [How likely is one time before another?](#how-likely-is-one-time-before-another) for what these mean.

```python
>>> TAIRelDatetime.from_text("3d 4h ± 5 minutes"), RelCalCoords.from_text("P1Y2M")
(<TAIRelDatetime 3d 4h 0m ± 5 minutes TAI>, <RelCalCoords 1 year 2 months>)
>>> t = LocalDatetime.from_text("2019-07-23 10:07:30 America/New_York")
>>> t.round_to(Precision.MINUTE, 15).to_iso(), t.round_down(Precision.DAY).to_iso(), t.zone_abbreviation
('2019-07-23T10:15:00-04:00', '2019-07-23T00:00:00-04:00', 'EDT')
>>> t.to_unix(), t.to_unix(Precision.MILLISECOND), t.to_julian_date(), t.to_gps()
(1563890850, 1563890850000, 2458688.0885416665, (2063, 223668.0))
>>> [x.to_iso() for x in (UTCDatetime.from_unix(1563890850), UTCDatetime.from_julian_date(2451545), UTCDatetime.from_gps(2063))]
['2019-07-23T14:07:30Z', '2000-01-01T12:00:00Z', '2019-07-20T23:59:42Z']
>>> saw, heard = UTCDatetime.from_text("2019-07-23 10:00 ± 10 minutes"), UTCDatetime.from_text("2019-07-23 10:15 ± 10 minutes")
>>> [x.to_iso() for x in common_range(saw, heard)]
['2019-07-23T10:05:00Z', '2019-07-23T10:10:00Z']
>>> saw.probability_before(heard)
0.96875
```

`round_up` rounds up. `common_range` takes any number of times, and is `None` if they do not agree.

### Calendars

```python
>>> DateCoords(1776, 7, 4).to_julian()
<DateCoords 23-Jun-1776 Julian>
>>> DateCoords(1917, 10, 25, calendar=Calendar.JULIAN).to_gregorian()
<DateCoords 07-Nov-1917>
>>> CalCoords(1752, 9, 2, calendar=Calendar.BRITAIN) + RelCalCoords(days=1)
<CalCoords 14-Sep-1752 00:00:00.000000000 000000000>
>>> DateCoords(1776, 7, 4).day_of_week
<Weekday.THURSDAY: 4>
>>> DateCoords.from_weekday_rule(2019, 11, 4, Weekday.THURSDAY)    # Thanksgiving
<DateCoords 28-Nov-2019>
>>> DateCoords.from_weekday_rule(2019, 5, LAST, Weekday.MONDAY)    # Memorial Day
<DateCoords 27-May-2019>
```

### Comparisons

`==` is true if the instant and the uncertainty are both the same, whatever the time zone. So values can be found in lists, and used in sets and as dictionary keys. `<`, `<=`, `>` and `>=` mean "must be", as in Julia.

```python
>>> a = UTCDatetime(2019, 7, 23, 10, 0, precision=Precision.MINUTE, uncertainty=5)
>>> b = UTCDatetime(2019, 7, 23, 10, 8, precision=Precision.MINUTE, uncertainty=5)
>>> a < b    # Must a be earlier?
False
>>> a.can_be_less(b), a.is_less_midpoint(b), a.can_equal(b)
(True, True, True)
>>> a == a, a.must_equal(a)
(True, False)
>>> a == a.to_zone("Asia/Tokyo")
True
>>> sorted([b, a], key=lambda t: t.sort_key) == [a, b]
True
```

Use `sort_key` to sort by midpoint. The methods are named after the C functions in [Comparisons](#8-comparisons), with underscores: `mustEqual` is `must_equal`, and `isLessMidpoint` is `is_less_midpoint`.

### Uncertain numbers

`UncertainFloat` works with ordinary numbers.

```python
>>> length = UncertainFloat(10, precision=1, uncertainty=2)
>>> length * 3 + 1
<UncertainFloat 31 ± 6>
>>> length / UncertainFloat(5, precision=0.1, uncertainty=3)
<UncertainFloat 2.0 ± 0.5>
>>> length.value, length.error
(10.0, 2.0)
```

### Errors

Every error is a `DatetimeError`, which is a kind of `ValueError`. Three have their own names:

| Exception | When |
|---|---|
| `SkippedTimeError` | The clocks went forward and skipped this time |
| `RepeatedTimeError` | The clocks went back, and you did not give `occurrence` |
| `DateRangeError` | Before the Big Bang, or after the year 99,999,999,999 |

For the others, `error.code` says what is wrong, such as `ErrorCode.MONTH`.

```python
>>> UTCDatetime(2019, 2, 29)
Traceback (most recent call last):
    ...
ultimate_datetime.DatetimeError: Invalid day of the month
>>> LocalDatetime(2019, 3, 10, 2, 30, zone="America/New_York")
Traceback (most recent call last):
    ...
ultimate_datetime.SkippedTimeError: The clocks went forward and skipped this local time
>>> LocalDatetime(2019, 11, 3, 1, 30, zone="America/New_York")
Traceback (most recent call last):
    ...
ultimate_datetime.RepeatedTimeError: The clocks went back, so this local time happened twice.  Use occurrence=1 for the first or occurrence=2 for the second.
>>> LocalDatetime(2019, 11, 3, 1, 30, zone="America/New_York", occurrence=2)
<LocalDatetime 03-Nov-2019 01:30:00.000000000 000000000 America/New_York (+)>
```

### NumPy arrays

To work with many dates at once, use `ultimate_datetime.arrays`. It has an array for each of four types, which works like the single values but on every element. It needs NumPy: `python -m pip install numpy`.

Any argument can be an array. Those that are not apply to every element.

```python
>>> import numpy as np
>>> from ultimate_datetime.arrays import *
>>> starts = UTCDatetimeArray(2019, [1, 4, 7, 10], 1, precision=Precision.DAY, uncertainty=1)
>>> starts
<UTCDatetimeArray of 4
 01-Jan-2019 ± 1 day UTC
 01-Apr-2019 ± 1 day UTC
 01-Jul-2019 ± 1 day UTC
 01-Oct-2019 ± 1 day UTC>
>>> starts.month
array([ 1,  4,  7, 10])
>>> starts + RelCalCoords(months=1)
<UTCDatetimeArray of 4
 01-Feb-2019 ± 1 day UTC
 01-May-2019 ± 1 day UTC
 01-Aug-2019 ± 1 day UTC
 01-Nov-2019 ± 1 day UTC>
>>> starts > UTCDatetime(2019, 5)
array([False, False,  True,  True])
>>> starts[starts > UTCDatetime(2019, 5)]
<UTCDatetimeArray of 2
 01-Jul-2019 ± 1 day UTC
 01-Oct-2019 ± 1 day UTC>
>>> starts[0]
<UTCDatetime 01-Jan-2019 ± 1 day UTC>
>>> (starts - starts[0]).total_seconds()
array([       0.,  7776000., 15638400., 23587200.])
>>> UTCDatetime(2019, 1, 31) + RelCalCoordsArray(months=range(4))    # The end of each month
<UTCDatetimeArray of 4
 31-Jan-2019 00:00:00.000000000 000000000 UTC
 28-Feb-2019 00:00:00.000000000 000000000 UTC
 31-Mar-2019 00:00:00.000000000 000000000 UTC
 30-Apr-2019 00:00:00.000000000 000000000 UTC>
```

Convert from and to NumPy's own `datetime64`. It has no leap seconds, time zone or uncertainty, so these are lost when you convert to it.

```python
>>> logged = np.array(["2019-03-10T06:59", "2019-03-10T07:00"], "M8[s]")
>>> times = UTCDatetimeArray.from_datetime64(logged).to_zone("America/New_York")
>>> times
<LocalDatetimeArray of 2
 10-Mar-2019 01:59:00.000000000 000000000 America/New_York
 10-Mar-2019 03:00:00.000000000 000000000 America/New_York>
>>> times.to_datetime64("s")    # The local times
array(['2019-03-10T01:59:00', '2019-03-10T03:00:00'],
      dtype='datetime64[s]')
>>> times.zone
array(['America/New_York', 'America/New_York'], dtype='<U16')
```

If any elements are not valid, the error is the same as for a single value, and `positions` says which ones they are:

```python
>>> days = np.array([9, 10, 11])
>>> LocalDatetimeArray(2019, 3, days, 2, 30, zone="America/New_York")
Traceback (most recent call last):
    ...
ultimate_datetime.SkippedTimeError: Element 1: The clocks went forward and skipped this local time
```

To leave those out, catch the error and use `days = np.delete(days, error.positions)`.

- **Missing values** are not allowed. Remove `NaT` first, with `values[~np.isnat(values)]`.
- **Sort** with `times[times.argsort()]`, which uses the midpoints.
- **Join arrays** through their `data`: `UTCDatetimeArray.from_data(np.concatenate([a.data, b.data]))`.
- **Save an array** with `np.save("times.npy", times.data)`, and load it with `UTCDatetimeArray.from_data(np.load("times.npy"))`.
- **Arrays of single values**, such as a column in pandas, need converting: `UTCDatetimeArray.from_values(column)`.
- **Divide lengths** as numbers: `a.total_seconds() / b.total_seconds()`.

With the compiled version, arrays of 20,000 or more are divided between threads, one for each processor up to 8. To choose the number, set the environment variable `ULTIMATE_DATETIME_THREADS` before Python starts. With 8 threads, a million elements were about 4 to 9 times faster than a loop over single values. Smaller arrays use one thread, and gain much less. With `ctypes`, arrays give the same answers but use one thread.

### Save values

Values cannot be changed, so they are safe to share between threads. Save them with `pickle`, or as bytes:

```python
>>> saved = LocalDatetime(2030, 7, 4, 10, zone="Europe/London").to_bytes()
>>> len(saved)
48
>>> LocalDatetime.from_bytes(saved).adjust()
<LocalDatetime 04-Jul-2030 10:00:00.000000000 000000000 Europe/London>
```

Call `adjust()` on saved values after you update the library. Bytes and pickles can be loaded on the same kind of computer.

### Troubleshooting

- **"The Ultimate Datetime C libraries were not found."** Build them first: see [Build the C library](#build-the-c-library).
- **"No module named install".** The word `pip` is missing: use `python -m pip install ./python`.
- **A `UnicodeEncodeError` on Windows**, when you send the output to a file. Run `$env:PYTHONUTF8=1` in PowerShell, or `set PYTHONUTF8=1` in a Command Prompt, before you start Python.
- **What can this value do?** `help(LocalDatetime)` shows everything.

---

## 16. R

The R package, `r/`, needs R 4.2 or later. Everything in it works on whole vectors, so a column of a data frame can hold these dates and times.

### Install it

```r
install.packages("ultimatedatetime", repos = c("https://jaydweck.r-universe.dev", "https://cloud.r-project.org"))
```

On Windows and macOS, that is ready to use. Elsewhere, R compiles it, which takes less than a minute. To install it from the project folder instead, you don't need to build the C library first, as the package compiles that itself. R needs its usual tools for compiling packages: [Rtools](https://cran.r-project.org/bin/windows/Rtools/) on Windows, Xcode's command line tools on macOS, or `r-base-dev` on Debian and Ubuntu. Then, in R, with the project folder as the working directory:

```r
install.packages("./r", repos = NULL, type = "source")
```

For a [demonstration](demos/README.md) with clocks, calendars and a timeline, run `source("demos/r_demo.R")`.

### A quick tour

```r
> library(ultimatedatetime)
> meet <- local_datetime(2019, 7, 23, 10, zone = "America/New_York", precision = "minute", uncertainty = 1)
> meet
[1] 23-Jul-2019 10:00 ± 1 minute America/New_York
> to_zone(meet, c("Asia/Kathmandu", "Europe/London"))
[1] 23-Jul-2019 19:45 ± 1 minute Asia/Kathmandu 23-Jul-2019 15:00 ± 1 minute Europe/London
> as_utc(meet)
[1] 23-Jul-2019 14:00 ± 1 minute UTC
> utc_datetime(2017, 1, 1) - utc_datetime(2016, 12, 31) # A leap second
[1] 1d 0h 0m 1.000000000 000000000s TAI
> noon <- local_datetime(2019, 11, 2, 12, zone = "America/New_York", precision = "minute", uncertainty = 1)
> noon + tai_rel_datetime(days = 1) # Exactly 24 hours later
[1] 03-Nov-2019 11:00 ± 1 minute America/New_York
> noon + rel_cal_coords(days = 1) # The same time on the next day
[1] 03-Nov-2019 12:00 ± 1 minute America/New_York
> utc_datetime(-4539999999, precision = 12, uncertainty = 5) # The age of the Earth
[1] 4,540,000,000 BCE ± 50 megayears UTC
```

### Dates and times

| Function | Creates | In C |
|---|---|---|
| `utc_datetime(year, month, day, ...)` | An instant in UTC | `UTCDatetime` |
| `local_datetime(year, month, day, ..., zone)` | An instant in a time zone | `LocalDatetime` |
| `tai_rel_datetime(days, hours, minutes, ...)` | An exact length of time | `TAIRelDatetime` |
| `rel_cal_coords(years, months, days, ...)` | A period on a calendar | `RelCalCoords` |
| `date_coords(year, month, day)` | A date on a calendar | `DateCoords` |
| `cal_coords(year, month, day, ...)` | A date and time on a calendar | `CalCoords` |
| `local_cal_coords(...)`, `utc_offset(hours, ...)` | The less common types | `LocalCalCoordsDT`, `UTCOffset` |
| `uncertain(value, precision, uncertainty)` | An uncertain number | `UncertainDouble` |

Dates and times continue with `hour`, `minute`, `second`, `nanosecond` and `attosecond`. The year includes the billions, and 0 is 1 BCE. Name the rest:

| Argument | Meaning | Default |
|---|---|---|
| `precision`, `uncertainty` | A name such as `"minute"`, or a number: see [Precision and uncertainty](#3-precision-and-uncertainty) | `"exact"`, 0 |
| `calendar` | `"gregorian"`, `"julian"`, `"swedish"`, `"britain"`, `"russia"`, `"greece"`, or a number such as 17520902 | `"gregorian"` |
| `future_adjust` | What `adjust` keeps: `"time"` or `"instant"` | `"time"` |
| `occurrence` | 1 or 2, for local times that were repeated | 0 |
| `frame` | `"wall"`, `"standard"` or `"universal"`, for local times | `"wall"` |

```r
> x <- utc_datetime(2019, 7, 23, 10, 30, 15, 123456789, precision = "millisecond", uncertainty = 2)
> x
[1] 23-Jul-2019 10:30:15.123 ± 2 milliseconds UTC
> c(x$year, x$month, x$day, x$nanosecond)
[1]      2019         7        23 123000000
> utc_from_day_fraction(2019, 7, 23, 0.75, precision = "second")
[1] 23-Jul-2019 18:00:00 UTC
> utc_from_second_fraction(2019, 7, 23, 10, 0, 15.25, precision = -2)
[1] 23-Jul-2019 10:00:15.25 UTC
> utc_datetime(-43, 3, 15, precision = "day") # The ides of March
[1] 15-Mar-44 BCE UTC
```

`utc_from_text` and `local_from_text` read [text](#dates-in-text), such as a column of a file, and `to_iso` writes ISO 8601:

```r
> read <- utc_from_text(c("20190304 10:00 ± 5 minutes", "4-Mar-2019", NA))
> read
[1] 04-Mar-2019 10:00 ± 5 minutes UTC 04-Mar-2019 UTC
[3] <NA>
> to_iso(read)
[1] "2019-03-04T10:00Z" "2019-03-04"        NA
> utc_from_text(c("03/04/2019", "03.04.2019")) # Avoid these: 4 March and 3 April
[1] 04-Mar-2019 UTC 03-Apr-2019 UTC
> local_from_text("2019-03-04 10:00 America/New_York")
[1] 04-Mar-2019 10:00 America/New_York
> local_from_text("2019-03-04T15:00Z", "America/New_York") # Converted to the zone
[1] 04-Mar-2019 10:00 America/New_York
```

### Vectors and data frames

Use `$` for one field, and `fields` for all of them as a data frame. `NA` is allowed anywhere.

```r
> quarters <- utc_datetime(2019, c(1, 4, 7, 10), 1, precision = "day", uncertainty = 1)
> quarters
[1] 01-Jan-2019 ± 1 day UTC 01-Apr-2019 ± 1 day UTC 01-Jul-2019 ± 1 day UTC 01-Oct-2019 ± 1 day UTC
> quarters$month
[1]  1  4  7 10
> quarters[quarters > utc_datetime(2019, 5)]
[1] 01-Jul-2019 ± 1 day UTC 01-Oct-2019 ± 1 day UTC
> rev(range(quarters))
[1] 01-Oct-2019 ± 1 day UTC 01-Jan-2019 ± 1 day UTC
> local_datetime(c(2019, NA), 7, 4, zone = "Asia/Tokyo")
[1] 04-Jul-2019 00:00:00.000000000 000000000 Asia/Tokyo
[2] <NA>
> events <- data.frame(name = c("Lunch", "Call"), when = local_datetime(2019, 7, 23, c(12, 9), zone = "Europe/London", precision = "hour", uncertainty = 1))
> events[order(events$when), ]
   name                                   when
2  Call 23-Jul-2019 09h ± 1 hour Europe/London
1 Lunch 23-Jul-2019 12h ± 1 hour Europe/London
> fields(date_coords(c(1776, 2019), 7, 4))
  year month day calendar day_of_week day_of_year
1 1776     7   4        0           4         186
2 2019     7   4        0           4         185
```

### Time zones

```r
> both <- local_datetime(2019, 11, 3, 1, 30, zone = "America/New_York", occurrence = 1:2)
> both
[1] 03-Nov-2019 01:30:00.000000000 000000000 America/New_York (-)
[2] 03-Nov-2019 01:30:00.000000000 000000000 America/New_York (+)
> both[2] - both[1]
[1] 1h 0m 0.000000000 000000000s TAI
> to_frame(both, "standard")
[1] 03-Nov-2019 00:30:00.000000000 000000000 America/New_York Standard
[2] 03-Nov-2019 01:30:00.000000000 000000000 America/New_York Standard
> moscow <- local_datetime(1917, 10, 25, 21, 40, zone = "Europe/Moscow", calendar = "russia", precision = "minute", uncertainty = 5)
> moscow
[1] 25-Oct-1917 21:40 ± 5 minutes Europe/Moscow Julian
> as_utc(moscow)
[1] 07-Nov-1917 18:08 ± 5 minutes UTC
> utc_offset_of(moscow)
[1] 3h 31m 19.000000000 000000000s TAI
```

Find [when the clocks change](#the-next-clock-change). The result is `NA` if they don't:

```r
> summer <- local_datetime(2026, 7, 4, zone = c("America/New_York", "Asia/Tokyo"))
> to_iso(next_clock_change(summer))
[1] "2026-11-01T01:00:00-05:00" NA
> to_iso(previous_clock_change(summer))
[1] "2026-03-08T03:00:00-04:00" "1951-09-09T00:00:00+09:00"
```

### Lengths of time

```r
> -3 * tai_rel_datetime(hours = 1)
[1] -3h 0m 0.000000000 000000000s TAI
> tai_rel_datetime(days = 1, minutes = -1, precision = "minute")
[1] 23h 59m ± 30 seconds TAI
> tai_rel_datetime(hours = 3) / tai_rel_datetime(hours = 2)
[1] 1.500 000 000 000 000 ± 6 x 10⁻¹⁶
> rel_from_seconds(2.5, precision = -1)$total_seconds
[1] 2.5
> cal_coords(2019, 1, 31) + rel_cal_coords(months = 1:3)
[1] 28-Feb-2019 00:00:00.000000000 000000000 31-Mar-2019 00:00:00.000000000 000000000
[3] 30-Apr-2019 00:00:00.000000000 000000000
> cal_coords(2019, 1, 31) + rel_cal_coords(months = 1, end_of_month = "NDONM")
[1] 03-Mar-2019 00:00:00.000000000 000000000
> cal_coords(2019, 7, 23) - cal_coords(1776, 7, 4)
[1] 243 years 19 days
```

### Rounding, other counts, and uncertain times together

See [Lengths of time in text](#lengths-of-time-in-text), [Other counts of time](#other-counts-of-time), [Rounding](#rounding), [Do uncertain times agree?](#do-uncertain-times-agree) and [How likely is one time before another?](#how-likely-is-one-time-before-another) for what these mean.

```r
> rel_from_text(c("3d 4h ± 5 minutes", "90 min"))
[1] 3d 4h 0m ± 5 minutes TAI          1h 30m 0.000000000 000000000s TAI
> rel_cal_from_text("P1Y2M")
[1] 1 year 2 months
> t <- local_from_text("2019-07-23 10:07:30 America/New_York")
> c(to_iso(round_to(t, "minute", 15)), to_iso(round_down(t, "day")), zone_abbreviation(t))
[1] "2019-07-23T10:15:00-04:00" "2019-07-23T00:00:00-04:00" "EDT"
> c(to_unix(t), to_unix(t, "millisecond")) == c(1563890850, 1563890850000)
[1] TRUE TRUE
> to_gps(t)
  week seconds
1 2063  223668
> to_iso(c(utc_from_unix(1563890850), utc_from_julian_date(2451545), utc_from_gps(2063)))
[1] "2019-07-23T14:07:30Z" "2000-01-01T12:00:00Z" "2019-07-20T23:59:42Z"
> saw <- utc_from_text(c("2019-07-23 10:00 ± 10 minutes", "2019-07-23 10:15 ± 10 minutes"))
> to_iso(common_range(saw))
[1] "2019-07-23T10:05:00Z" "2019-07-23T10:10:00Z"
> probability_before(saw[1], saw[2])
[1] 0.96875
```

`round_up` rounds up, and `to_julian_date` gives a Julian date. `common_range` combines all of the values that you give it into two, which are `NA` if they do not agree. The unit of a Unix time can be `"second"`, `"millisecond"` or `"microsecond"`, as a number in R does not have enough digits for nanoseconds.

### Calendars and conversions

| You want | Use |
|---|---|
| Another zone or frame | `to_zone(x, "Asia/Tokyo")`, `to_frame(x, "standard")` |
| UTC | `as_utc(x)` |
| R's own types | `as_utc(t)` from a `POSIXct`, `as.POSIXct(x)`, `as_date_coords(d)` from a `Date`, `as.Date(d)`, `as_difftime(r)` |
| A calendar value | `as_cal_coords(x)`, `as_date_coords(x)` |
| Another calendar | `to_julian(d)`, `to_gregorian(d)`, `to_calendar(d, "britain")` |
| The difference from UTC | `utc_offset_of(x)` |
| The computer's clock | `utc_now()`, `local_now(zone)` |
| All the time zones | `time_zones()` |

```r
> to_julian(date_coords(1776, 7, 4))
[1] 23-Jun-1776 Julian
> to_gregorian(date_coords(1917, 10, 25, calendar = "julian"))
[1] 07-Nov-1917
> date_from_weekday_rule(2017:2020, 11, 4, "thursday") # Thanksgiving
[1] 23-Nov-2017 22-Nov-2018 28-Nov-2019 26-Nov-2020
> date_from_weekday_rule(2019, 5, "last", "monday") # Memorial Day
[1] 27-May-2019
> as.POSIXct(utc_datetime(2019, 7, 23, 10, 30))
[1] "2019-07-23 10:30:00 UTC"
```

R's types have no uncertainty, and a `POSIXct` is accurate to about a microsecond. They use the Gregorian calendar for all dates, so only dates from 15 October 1582 can be converted.

### Comparisons

`==` is true if the instant and the uncertainty are both the same, whatever the time zone. This is different from Julia, where it means "must be equal". `<`, `<=`, `>` and `>=` mean "must be". The 20 comparisons are functions named after those in [C](#8-comparisons), with underscores.

```r
> a <- utc_datetime(2019, 7, 23, 10, 0, precision = "minute", uncertainty = 5)
> b <- utc_datetime(2019, 7, 23, 10, 8, precision = "minute", uncertainty = 5)
> c(a < b, can_be_less(a, b), can_equal(a, b))
[1] FALSE  TRUE  TRUE
> c(a == a, must_equal(a, a), a == to_zone(a, "Asia/Tokyo"))
[1]  TRUE FALSE  TRUE
> a %in% c(b, a)
[1] TRUE
```

`sort` and `order` use the midpoints. `unique`, `duplicated`, `match` and `%in%` use the same meaning as `==`.

### Uncertain numbers

```r
> length_ <- uncertain(10, precision = 1, uncertainty = 2)
> length_ * 3 + 1
[1] 31 ± 6
> length_ / uncertain(5, 0.1, 3)
[1] 2.0 ± 0.5
> length_$error
[1] 2
```

### Errors

Errors have the class `datetime_error`. Three have a class of their own as well: `skipped_time_error`, `repeated_time_error` and `date_range_error`.

```r
> utc_datetime(2019, 2, 29)
Error: Invalid day of the month
> local_datetime(2019, 3, 10, 2, 30, zone = "America/New_York")
Error: The clocks went forward and skipped this local time
> tryCatch(local_datetime(2019, 11, 3, 1, 30, zone = "America/New_York"), repeated_time_error = function(e) "Which one?")
[1] "Which one?"
> local_datetime(2019, 11, 3, 1, 30, zone = "America/New_York", occurrence = 1:2)
[1] 03-Nov-2019 01:30:00.000000000 000000000 America/New_York (-)
[2] 03-Nov-2019 01:30:00.000000000 000000000 America/New_York (+)
```

### Save values

Use `saveRDS` and `readRDS`, as for any R object. Then call `adjust(x)` if the library has been updated: see [Saving values](#9-saving-values-and-updating-the-library).

### Troubleshooting

- **"compilation failed" when you install.** Install the tools listed in [Install it](#install-it-5), then try again.
- **"cannot open file '../../LocalDatetimeDLL/LocalDatetime.h'".** The package can only be installed from the project folder, since it uses the C files there.
- **`occurrence`.** For times you read from a file, give `occurrence = 1` for all of them. It only matters for the repeated ones.

---

## 17. PostgreSQL

The extension in `postgres/` adds these dates, times and numbers to PostgreSQL 16 or later, as types that can be stored, indexed and searched. It does not need any of the other languages. Your programs send and receive the values as text.

### Install it

You need to be an administrator of the server. Most hosted databases only allow the extensions on their own list.

**Windows, ready to use.** Releases from 1.1.0 have `...-PostgreSQL-Windows-x64.zip`, for PostgreSQL 16, 17 and 18. Extract it, right-click `install.bat`, and select **Run as administrator**.

**Windows, from the source.** With Visual Studio 2022, in a command prompt that was run as administrator:

```bat
postgres\build.bat "C:\Program Files\PostgreSQL\18" install
```

**Linux and macOS.** With a C compiler and PostgreSQL's files for developers, such as `postgresql-server-dev-18` on Debian and Ubuntu:

```sh
cd postgres
make
sudo make install
```

If you have several versions of PostgreSQL, add `PG_CONFIG=/path/to/pg_config` to both commands.

Then, in each database that needs it, run this as a superuser:

```sql
CREATE EXTENSION ultimate_datetime;
```

If the database has an earlier version, install the new files, then run `ALTER EXTENSION ultimate_datetime UPDATE;` instead.

### A quick tour

```sql
CREATE TABLE readings (t tai_datetime PRIMARY KEY, value uncertain_double);
INSERT INTO readings VALUES
  ('2016-12-31 23:59:59.5', '20.1 +/- 0.2'),
  ('2016-12-31 23:59:60.5', '20.3 +/- 0.2'), -- A leap second
  ('2017-01-01 00:00:00.5', '20.6 +/- 0.2');
SELECT t, t - lag(t) OVER (ORDER BY t) AS gap, value FROM readings;
```

Output:

```text
           t            | gap |    value
------------------------+-----+--------------
 2016-12-31 23:59:59.5Z |     | 20.1 +/- 0.2
 2016-12-31 23:59:60.5Z | 1s  | 20.3 +/- 0.2
 2017-01-01 00:00:00.5Z | 1s  | 20.6 +/- 0.2
(3 rows)
```

```sql
CREATE TABLE sightings (what text, t local_datetime);
INSERT INTO sightings VALUES
  ('Bright light', '2019-07-23 22:00 America/New_York +/- 5 minutes'),
  ('Loud noise', '2019-07-24 03:05 Europe/London +/- 1 minute');
SELECT a.what, b.what, can_equal(a.t, b.t) AS same_time, a.t - b.t AS seconds
  FROM sightings AS a, sightings AS b WHERE a.what < b.what;
```

Output:

```text
     what     |    what    | same_time |   seconds
--------------+------------+-----------+--------------
 Bright light | Loud noise | t         | -300 +/- 360
(1 row)
```

### Which type should you use?

| Type | For | Bytes |
|---|---|---|
| `tai_datetime` | An exact instant | 16 |
| `utc_datetime` | A time in UTC with an uncertainty | 24 |
| `local_datetime` | A time in a time zone, exact or with an uncertainty | 32 |
| `uncertain_double` | A number with an uncertainty | 16 |
| `tai_duration` | An exact length of time, positive or negative | 16 |
| `tai_range` | A period between two instants | |

PostgreSQL's own `timestamptz` has 8 bytes. It is a good choice if you don't need leap seconds, uncertainty, less than a microsecond, or dates outside 4713 BC to 294276.

**For a large time series, store what is the same only once.** If every reading from a sensor has the same time zone and uncertainty, keep them in the table of sensors, and a `tai_datetime` in each reading. Then put them together when you need to:

```sql
CREATE TABLE sensors (id integer PRIMARY KEY, zone text, uncertainty text);
INSERT INTO sensors VALUES (1, 'Asia/Tokyo', '0.005 seconds');
SELECT local_datetime('2020-01-01 03:00:00.25', zone, uncertainty) FROM sensors WHERE id = 1;
```

Output:

```text
                      local_datetime
-----------------------------------------------------------
 2020-01-01 12:00:00.25+09:00 Asia/Tokyo +/- 0.005 seconds
(1 row)
```

### Dates and times

| Part | How to write it |
|---|---|
| Date | `2019-07-23`. End the date and time with `BC` for years before 1. |
| Time | `10:00`, `10:00:15` or `10:00:15.123456789012345678`. Without a time, it is midnight. |
| Offset from UTC | `Z`, `-04` or `+05:30`, right after the time. It is optional. |
| Time zone | `America/New_York`, for a `local_datetime` only |
| Uncertainty | `+/- 5 minutes`. `±` also works. It is not for a `tai_datetime`. |
| Whole unit | `to the day`, for [the whole day](#whole-units). Also for a second, minute, hour, month or year. |
| Options | In parentheses at the end, such as `(keep instant)` |

```sql
SELECT '2019-07-23 10:00:15.25 +/- 0.01 seconds'::utc_datetime AS a, '2019 +/- 2 years'::utc_datetime AS b;
SELECT '4540000000 BC +/- 50000000 years'::utc_datetime AS age_of_the_earth;
```

Output:

```text
                    a                     |                b
------------------------------------------+----------------------------------
 2019-07-23 10:00:15.25Z +/- 0.01 seconds | 2019-01-01 00:00:00Z +/- 2 years
(1 row)

                 age_of_the_earth
--------------------------------------------------
 4540000000-01-01 00:00:00Z BC +/- 50000000 years
(1 row)
```

PostgreSQL also reads [the text of the other languages](#dates-in-text):

```sql
SELECT '23-Jul-2019 10:00 ± 5 minutes UTC'::utc_datetime AS a, '20190723 10:00 America/New_York'::local_datetime AS b;
SELECT '20190723'::utc_datetime AS midnight, '20190723 to the day'::utc_datetime AS whole_day;
```

Output:

```text
                 a                  |                     b
------------------------------------+--------------------------------------------
 2019-07-23 10:00:00Z +/- 5 minutes | 2019-07-23 10:00:00-04:00 America/New_York
(1 row)

       midnight       |            whole_day
----------------------+---------------------------------
 2019-07-23 00:00:00Z | 2019-07-23 00:00:00Z to the day
(1 row)
```

**Without an uncertainty, a time here is exact.** So `20190723` and `2019-07-23` are midnight. In the other languages they are the whole day, for which you add `to the day` here. Eight digits are always a date, so write the year 20,190,723 as `20190723-01-01`. Avoid `07/23/2019` and `23.07.2019`, as everywhere.

The number and its unit give both the [precision and the uncertainty](#3-precision-and-uncertainty). `0.01 seconds` is a precision of 0.01 second and an uncertainty of 1. So the number can only have one digit that is not 0, or two for minutes, hours, days, months, and seconds up to 59. Half a unit is written with both units, such as `+/- 30 seconds to the minute`.

**The time is not cut to its precision.** In the other languages, 10:32 with a precision of hours becomes 10:00. Here it stays 10:32, and the uncertainty is on each side of the time that you wrote. A whole unit also begins at that time, so write its start.

```sql
SELECT t, can_equal(t, '2019-07-23 to the day') AS to_the_day, can_equal(t, '2019-07-23 +/- 12 hours') AS plus_or_minus
  FROM unnest(ARRAY['2019-07-22 15:00', '2019-07-23 09:00', '2019-07-23 15:00']::utc_datetime[]) AS t;
SELECT '2019-07-23 to the day'::utc_datetime + '24h' AS a, '2019-07-23 to the day'::utc_datetime + '1h' AS b;
```

Output:

```text
          t           | to_the_day | plus_or_minus
----------------------+------------+---------------
 2019-07-22 15:00:00Z | f          | t
 2019-07-23 09:00:00Z | t          | t
 2019-07-23 15:00:00Z | t          | f
(3 rows)

                a                |                 b
---------------------------------+-----------------------------------
 2019-07-24 00:00:00Z to the day | 2019-07-23 13:00:00Z +/- 12 hours
(1 row)
```

These read and convert the values:

```sql
SELECT uncertainty(t), uncertainty_seconds(t), earliest(t), latest(t), tai_part('hour', t)
  FROM (SELECT '2019-07-23 10:00 +/- 5 minutes'::utc_datetime AS t) AS example;
SELECT '2019-07-23 10:00:15.123456789'::tai_datetime::timestamptz, now()::tai_datetime > '2026-01-01' AS after_2026;
```

Output:

```text
 uncertainty | uncertainty_seconds |       earliest       |        latest        | tai_part
-------------+---------------------+----------------------+----------------------+----------
 5 minutes   |                 300 | 2019-07-23 09:55:00Z | 2019-07-23 10:05:00Z |       10
(1 row)

          timestamptz          | after_2026
-------------------------------+------------
 2019-07-23 10:00:15.123456+00 | t
(1 row)
```

Every type can be changed to `tai_datetime` and to PostgreSQL's `timestamptz`, by way of `tai_datetime`. That removes the uncertainty and the time zone. A `timestamptz` rounds down to a microsecond, and a leap second becomes the first second of the next day.

### Time zones

A `local_datetime` is shown with its offset from UTC. `to_zone` gives the same instant somewhere else:

```sql
SELECT t, to_zone(t, 'Asia/Kathmandu'), t::utc_datetime FROM (SELECT '2019-07-23 10:00 America/New_York'::local_datetime AS t) AS example;
```

Output:

```text
                     t                      |                 to_zone                  |          t
--------------------------------------------+------------------------------------------+----------------------
 2019-07-23 10:00:00-04:00 America/New_York | 2019-07-23 19:45:00+05:45 Asia/Kathmandu | 2019-07-23 14:00:00Z
(1 row)
```

When the clocks go back, an hour is repeated, so the offset is needed to say which:

```sql
SELECT '2019-11-03 01:30 America/New_York'::local_datetime;
SELECT '2019-11-03 01:30-04 America/New_York'::local_datetime AS first, '2019-11-03 01:30-05 America/New_York'::local_datetime AS second;
```

Output:

```text
ERROR:  the clocks went back, so this local time occurred twice: "2019-11-03 01:30 America/New_York" at character 8
                   first                    |                   second
--------------------------------------------+--------------------------------------------
 2019-11-03 01:30:00-04:00 America/New_York | 2019-11-03 01:30:00-05:00 America/New_York
(1 row)
```

If you give an offset that is wrong for the zone by 3 hours or less, the instant is what counts, and the value [needs to be adjusted](#save-values-6). More than that is an error.

### Lengths and periods

A `tai_duration` is a number of seconds, or a length such as `1d 2h 3m 4.5s`, `90 min` or `10:30:00`: see [Lengths of time in text](#lengths-of-time-in-text). It is exact, so it cannot have an uncertainty. A day is always 86,400 seconds.

```sql
SELECT '2017-01-01'::tai_datetime - '2016-12-31'::tai_datetime AS a_day_with_a_leap_second;
SELECT '2019-11-02 12:00 America/New_York'::local_datetime + '1d'::tai_duration AS exactly_24_hours_later;
SELECT '2019-07-23 10:00 +/- 5 minutes'::utc_datetime - '2019-07-23 09:00 +/- 1 minute' AS seconds;
SELECT '[2020-01-01, 2020-02-01)'::tai_range @> '2020-01-15'::tai_datetime AS in_january;
```

Output:

```text
 a_day_with_a_leap_second
--------------------------
 1d 0h 0m 1s
(1 row)

           exactly_24_hours_later
--------------------------------------------
 2019-11-03 11:00:00-05:00 America/New_York
(1 row)

   seconds
--------------
 3600 +/- 360
(1 row)

 in_january
------------
 t
(1 row)
```

- **The difference between two exact times** of type `tai_datetime` is a `tai_duration`. Between two of the other types, it is an `uncertain_double`, in seconds.
- **To add calendar months**, use `timestamptz` and PostgreSQL's `interval`, or one of the other languages.

### Rounding, other counts, and uncertain times together

These are in version 1.1 of the extension. In a database that has version 1.0, run `ALTER EXTENSION ultimate_datetime UPDATE;` first.

```sql
SELECT round_to('minute', t, 15), round_down('day', t), zone_abbreviation(t) FROM (SELECT '2019-07-23 10:07:30 America/New_York'::local_datetime AS t) AS s;
SELECT to_unix(t), to_julian_date(t), gps_week(t), gps_seconds(t) FROM (SELECT '2019-07-23 14:07:30'::tai_datetime AS t) AS s;
SELECT from_unix(1563890850), from_julian_date(2451545), from_gps(2063);
SELECT tai_range(saw) * tai_range(heard) AS common, probability_before(saw, heard)
	FROM (SELECT '2019-07-23 10:00 +/- 10 minutes'::utc_datetime AS saw, '2019-07-23 10:15 +/- 10 minutes'::utc_datetime AS heard) AS s;
```

Output:

```text
                  round_to                  |                 round_down                 | zone_abbreviation
--------------------------------------------+--------------------------------------------+-------------------
 2019-07-23 10:15:00-04:00 America/New_York | 2019-07-23 00:00:00-04:00 America/New_York | EDT
(1 row)

  to_unix   |   to_julian_date   | gps_week | gps_seconds
------------+--------------------+----------+-------------
 1563890850 | 2458688.0885416665 |     2063 |      223668
(1 row)

      from_unix       |   from_julian_date   |       from_gps
----------------------+----------------------+----------------------
 2019-07-23 14:07:30Z | 2000-01-01 12:00:00Z | 2019-07-20 23:59:42Z
(1 row)

                     common                      | probability_before
-------------------------------------------------+--------------------
 ["2019-07-23 10:05:00Z","2019-07-23 10:10:00Z"] |            0.96875
(1 row)
```

- **The common range** of two times is where their ranges overlap, which `*` gives. It is `empty` if they do not agree. For a column, use `range_intersect_agg(tai_range(t))`.
- **Unix times in milliseconds** must be divided by 1,000: `from_unix(ms / 1000.0)`.

See [Other counts of time](#other-counts-of-time), [Rounding](#rounding), [Do uncertain times agree?](#do-uncertain-times-agree) and [How likely is one time before another?](#how-likely-is-one-time-before-another) for what these mean.

### Calendars

Dates are Gregorian from 15 October 1582 and Julian before, as in the rest of the library. PostgreSQL's own dates are Gregorian for all years, so the same day has another date there. The casts allow for this.

A `local_datetime` can be on another [calendar](#4-calendars):

```sql
SELECT '1752-09-02 12:00 Europe/London (Julian to 1752-09-02)'::local_datetime + '1d'::tai_duration AS the_next_day;
```

Output:

```text
                           the_next_day
-------------------------------------------------------------------
 1752-09-14 12:00:00-00:01:15 Europe/London (Julian to 1752-09-02)
(1 row)
```

The calendars are `(Julian)`, `(Swedish)` and `(Julian to 1752-09-02)`, with the last Julian date.

### Comparisons

**`<` and `=` are for sorting and indexes, and do not have the same meaning as in the other languages.** A database needs an order for all values. So `<` compares the midpoints, and then the uncertainties. `=` means the same instant and the same uncertainty.

To ask what can or must be true, use the functions, which have the [same names as in Python](#8-comparisons):

```sql
SELECT a < b AS midpoint_is_less, must_be_less(a, b), can_be_less(a, b), can_equal(a, b)
  FROM (SELECT '2019-07-23 10:00 +/- 5 minutes'::utc_datetime AS a, '2019-07-23 10:04'::utc_datetime AS b) AS example;
```

Output:

```text
 midpoint_is_less | must_be_less | can_be_less | can_equal
------------------+--------------+-------------+-----------
 t                | f            | t           | t
(1 row)
```

### Uncertain numbers

Write an `uncertain_double` as `9.81 +/- 0.05`. Arithmetic, `sum` and `avg` keep the uncertainty:

```sql
SELECT '9.81 +/- 0.05'::uncertain_double * 2 AS twice, '1.10 +/- 0.01'::uncertain_double + '2.5 +/- 0.1' AS total;
SELECT avg(value), sum(value), uncertainty(avg(value)) FROM readings;
```

Output:

```text
    twice     |    total
--------------+--------------
 19.6 +/- 0.1 | 3.6 +/- 0.11
(1 row)

     avg      |     sum      | uncertainty
--------------+--------------+-------------
 20.3 +/- 0.2 | 61.0 +/- 0.6 |         0.2
(1 row)
```

- **`sum` adds the uncertainties**, and `avg` is the sum divided by the count, so the uncertainty of an average does not get smaller with more readings. That is right if they can all be wrong in the same direction, such as from a sensor that is not calibrated. If the errors are independent, calculate it from the uncertainties: `sqrt(sum(uncertainty(value) ^ 2)) / count(*)`.
- **The value keeps every digit** that it is stored with, and the uncertainty has about 7 digits.
- **`uncertain_double(value, uncertainty)`** makes one from two numbers, and `value::float8` removes the uncertainty.

### Grouping by time

`tai_trunc` gives the start of the year, month, week, day, hour, minute or second. For a `local_datetime`, that is by the local clock:

```sql
CREATE TABLE hourly AS SELECT '2019-03-09'::tai_datetime + '1h'::tai_duration * n AS t, n AS value FROM generate_series(0, 71) AS n;
SELECT tai_trunc('day', local_datetime(t, 'America/New_York')) AS day, count(*), avg(value) FROM hourly GROUP BY 1 ORDER BY 1;
```

Output:

```text
                    day                     | count |         avg
--------------------------------------------+-------+---------------------
 2019-03-08 00:00:00-05:00 America/New_York |     5 |  2.0000000000000000
 2019-03-09 00:00:00-05:00 America/New_York |    24 | 16.5000000000000000
 2019-03-10 00:00:00-05:00 America/New_York |    23 | 40.0000000000000000
 2019-03-11 00:00:00-04:00 America/New_York |    20 | 61.5000000000000000
(4 rows)
```

10 March had only 23 hours in New York.

`tai_bucket` is for other intervals. They all have exactly the same length, so they move away from the clock by 1 second at each leap second. To follow the clock, count from midnight:

```sql
SELECT tai_bucket('6h', t, tai_trunc('day', t)) AS start, count(*) FROM hourly GROUP BY 1 ORDER BY 1 LIMIT 2;
```

Output:

```text
        start         | count
----------------------+-------
 2019-03-09 00:00:00Z |     6
 2019-03-09 06:00:00Z |     6
(2 rows)
```

A leap second is then an interval by itself, on the 27 days that had one.

### Fast searches

An ordinary index works for every type, and is all that exact times need. For *all the times that could be in a period*, index the earliest and latest times:

```sql
CREATE TABLE events AS SELECT utc_datetime('2020-01-01'::tai_datetime + '1m'::tai_duration * n, '2 minutes') AS t FROM generate_series(0, 9999) AS n;
CREATE INDEX ON events (t);
CREATE INDEX ON events USING brin (earliest(t), latest(t));
SELECT count(*) FROM events WHERE t >= '2020-01-02 06:00' AND t < '2020-01-02 07:00'; -- By midpoint
SELECT count(*) FROM events WHERE earliest(t) < '2020-01-02 07:00' AND latest(t) >= '2020-01-02 06:00'; -- Can be in this hour
```

Output:

```text
 count
-------
    60
(1 row)

 count
-------
    64
(1 row)
```

- **If the rows are added in order of time**, use `brin`, as above. The index is tiny. With a million rows, it had 24 kB, and a search took 20 milliseconds instead of 640.
- **If they are in any other order**, use `CREATE INDEX ON events USING gist (tai_range(t))`, and search with `tai_range(t) && '[2020-01-02 06:00, 2020-01-02 07:00)'`.
- **The functions such as `can_equal` do not use an index.** Use one of these conditions too, so that they only look at a few rows.

### TimescaleDB

`tai_seconds` divides a table into chunks, with a length in seconds. Add an index on the time too:

```text
SELECT create_hypertable('readings', by_range('t', 86400,
  partition_func => 'tai_seconds(tai_datetime)'::regprocedure::oid::regproc));
CREATE INDEX ON readings (t);
```

- **For another type**, write `tai_seconds(utc_datetime)` or `tai_seconds(local_datetime)`. The type must be there: with only the name, the error is `more than one function named "tai_seconds"`.
- **If the table already has rows**, add `migrate_data => true` after `by_range(...)`.
- **If the time is the primary key**, it has an index already, so leave out `CREATE INDEX`.

Queries skip the chunks that they do not need, and compression works. This was tried with TimescaleDB 2.32.3. TimescaleDB's own functions for time, such as `time_bucket`, do not accept these types.

### Errors

A mistake stops the statement, as for any other type. The hint often says what to write:

```sql
SELECT '2015-12-31 23:59:60'::tai_datetime; -- There was no leap second
SELECT '2019-03-10 02:30 America/New_York'::local_datetime;
SELECT pg_input_is_valid('2019-07-23 10:00 +/- 1.5 minutes', 'utc_datetime') AS is_valid;
```

Output:

```text
ERROR:  invalid date or time: "2015-12-31 23:59:60" at character 8
ERROR:  the clocks went forward and skipped this local time: "2019-03-10 02:30 America/New_York" at character 8
 is_valid
----------
 f
(1 row)
```

### Save values

Backups with `pg_dump` have the values as text, and restore exactly.

**After you install a version with a new leap second or new time zone rules**, some future times can be out of date. They keep the date and time that they had, until you decide to adjust them. This is what would happen if New York no longer had daylight saving time when this meeting was stored:

```sql
CREATE TABLE meetings (t local_datetime);
INSERT INTO meetings VALUES ('2030-07-23 10:00-05:00 America/New_York'), ('2030-12-23 10:00-05:00 America/New_York');
SELECT t, needs_adjust(t) FROM meetings;
UPDATE meetings SET t = adjust(t) WHERE needs_adjust(t);
SELECT t FROM meetings ORDER BY t;
```

Output:

```text
                     t                      | needs_adjust
--------------------------------------------+--------------
 2030-07-23 10:00:00-05:00 America/New_York | t
 2030-12-23 10:00:00-05:00 America/New_York | f
(2 rows)

                     t
--------------------------------------------
 2030-07-23 10:00:00-04:00 America/New_York
 2030-12-23 10:00:00-05:00 America/New_York
(2 rows)
```

`adjust` keeps the date and time, so the instant changes. For an eclipse or a satellite, add `(keep instant)` to the value, and it keeps the instant instead. A `tai_datetime` always keeps the instant, so it never needs to be adjusted.

Indexes on the column are updated by the `UPDATE`. A new version can also change what `tai_trunc` or `tai_part` give for future local times, so after installing one, run `REINDEX` on any index that uses them.

### Troubleshooting

| Problem | Solution |
|---|---|
| `extension "ultimate_datetime" is not available` | The files are not in this PostgreSQL's folders. Check which one `install.bat` or `make install` used. |
| `permission denied to create extension` | Run `CREATE EXTENSION` as a superuser, such as `postgres` |
| `could not load library` on Windows | The files are for another version of PostgreSQL. `install.bat` chooses the right one. |
| `install.bat` could not write | Run it as administrator. If you are replacing an earlier version, stop the PostgreSQL service first. |
| `function ... is not unique` | Give the type of a value in quotes, such as `'2019-07-23'::utc_datetime` |
| A 15-minute interval starts at 10:14:55 | See [Grouping by time](#grouping-by-time) |

---

## 18. JavaScript

The JavaScript package has the same types as the other languages. It works in browsers, and in Node 18 or later, and has types for TypeScript. The C library is inside it, compiled as WebAssembly, so there is nothing else to install. It is about 265 KB when compressed.

### Install it

```sh
npm install ultimate-datetime
```

```js
import { UTCDatetime, LocalDatetime, TAIRelDatetime, RelCalCoords, DateCoords, CalCoords, UncertainDouble, timeZones } from 'ultimate-datetime';
```

To use it on a web page without `npm`, copy the files of `javascript/src` next to the page, and import `./index.js`. Use `<script type="module">`. In a copy of the project, `javascript/build.sh` makes one of those files, `library.js`, and needs [Emscripten](https://emscripten.org) and Node.

For a demonstration with clocks, calendars and a timeline, run `python demos/make_site.py build/site --open`. It is one web page, with no other program behind it.

### What is different from the other languages

| | JavaScript |
|---|---|
| Arguments | Always an object with names: `{ year: 2019, month: 7, day: 23 }`. A name that does not exist is a `TypeError`. |
| Operators | JavaScript has none for objects. Use `add`, `subtract`, `multiply`, `divide` and `negate`. `a < b` is a `TypeError`, and not a wrong answer. |
| `equals` | The same value: the same instant and the same uncertainty |
| Precisions, calendars and others | Names as text, such as `'minute'` and `'julian'`. The numbers in the rest of this manual work too. |
| Months | From 1 to 12, unlike those of `Date`. Days of the week are from 0 for Sunday, like those of `Date`. |
| Very large numbers | A `BigInt`, such as `x.tai` |
| Errors | Exceptions: `DatetimeError`, and its `SkippedTimeError`, `RepeatedTimeError` and `DateRangeError` |

### A quick tour

The comment after each line is the value, as text.

```js
const meet = new LocalDatetime({ zone: 'America/New_York', year: 2019, month: 7, day: 23, hour: 10, precision: 'minute', uncertainty: 1 });
meet;                                              // 23-Jul-2019 10:00 ± 1 minute America/New_York
meet.toZone('Asia/Kathmandu');                     // 23-Jul-2019 19:45 ± 1 minute Asia/Kathmandu
meet.toUtc();                                      // 23-Jul-2019 14:00 ± 1 minute UTC
new UTCDatetime({ year: 2017 }).subtract(new UTCDatetime({ year: 2016, month: 12, day: 31 })); // 1d 0h 0m 1.000000000 000000000s TAI
const noon = new LocalDatetime({ zone: 'America/New_York', year: 2019, month: 11, day: 2, hour: 12, precision: 'minute', uncertainty: 1 });
noon.add(new TAIRelDatetime({ days: 1 }));         // 03-Nov-2019 11:00 ± 1 minute America/New_York
noon.add(new RelCalCoords({ days: 1 }));           // 03-Nov-2019 12:00 ± 1 minute America/New_York
new UTCDatetime({ year: -4_539_999_999, precision: 12, uncertainty: 5 }); // 4,540,000,000 BCE ± 50 megayears UTC
```

To show a value, use `` `${meet}` `` or `meet.toString()`.

### Dates and times

`new UTCDatetime({ ... })` needs a `year`. The others are:

| Name | Meaning | Default |
|---|---|---|
| `month`, `day` | | 1 |
| `hour`, `minute`, `second`, `nanosecond`, `attosecond` | | 0 |
| `precision`, `uncertainty` | See [Precision and uncertainty](#3-precision-and-uncertainty) | `'exact'`, 0 |
| `calendar` | `'gregorian'`, `'julian'`, `'swedish'`, `'britain'`, `'russia'`, `'greece'`, or a country's last Julian date such as `17520902` | `'gregorian'` |
| `futureAdjust` | What [`adjust`](#9-saving-values-and-updating-the-library) keeps: `'keepTime'` or `'keepInstant'` | `'keepTime'` |

`new LocalDatetime({ ... })` also needs a `zone`, and has:

| Name | Meaning | Default |
|---|---|---|
| `occurrence` | `'first'` or `'second'` of two repeated times | `'none'` |
| `frame` | `'wall'`, `'standard'` or `'universal'` | `'wall'` |

```js
const x = new UTCDatetime({ year: 2019, month: 7, day: 23, hour: 10, minute: 30, second: 15, nanosecond: 123456789, precision: 'millisecond', uncertainty: 2 });
x;                     // 23-Jul-2019 10:30:15.123 ± 2 milliseconds UTC
x.nanosecond;          // 123000000
x.precision;           // millisecond
x.uncertaintySeconds;  // 0.002
```

| Convert | With |
|---|---|
| To another zone | `x.toZone('Asia/Tokyo')` |
| To standard or universal time | `x.toFrame('standard')` |
| Between UTC and a zone | `x.toUtc()`, `u.toZone('Asia/Tokyo')` |
| To a `CalCoords` or `DateCoords` | `x.calCoords`, `x.date` for a `LocalDatetime` |
| To a TAI count, and back | `u.tai`, `UTCDatetime.fromTai(n)`. It is a `BigInt` of attoseconds. |
| To and from `Date` | `x.toDate()`, `UTCDatetime.fromDate(date, { precision: 'millisecond', uncertainty: 5 })` |
| To text | `` `${x}` ``, or `u.toString('julian')` for a `UTCDatetime` on another calendar |

`UTCDatetime.now()` and `LocalDatetime.now(zone)` give the time of the computer's clock. Without a zone, `LocalDatetime.now()` uses the computer's. `timeZones()` lists the zones, and `timeZones({ olderNames: true })` adds older names such as `US/Eastern`.

`fromText` reads [text](#dates-in-text), and `toIso` writes ISO 8601:

```js
const read = UTCDatetime.fromText('20190304 10:00 ± 5 minutes');
read;                                  // 04-Mar-2019 10:00 ± 5 minutes UTC
read.toIso();                          // 2019-03-04T10:00Z
UTCDatetime.fromText('03/04/2019');    // 04-Mar-2019 UTC
UTCDatetime.fromText('03.04.2019');    // 03-Apr-2019 UTC
LocalDatetime.fromText('2019-03-04 10:00 America/New_York');        // 04-Mar-2019 10:00 America/New_York
LocalDatetime.fromText('2019-03-04T15:00Z', 'America/New_York');    // 04-Mar-2019 10:00 America/New_York
```

Avoid the two forms with slashes and dots. In the last line, the text is in UTC, so it is converted to the zone.

### Time zones

```js
const first = new LocalDatetime({ zone: 'America/New_York', year: 2019, month: 11, day: 3, hour: 1, minute: 30, occurrence: 'first' });
const second = new LocalDatetime({ zone: 'America/New_York', year: 2019, month: 11, day: 3, hour: 1, minute: 30, occurrence: 'second' });
second.subtract(first);        // 1h 0m 0.000000000 000000000s TAI
const moscow = new LocalDatetime({ zone: 'Europe/Moscow', year: 1917, month: 10, day: 25, hour: 21, minute: 40, calendar: 'russia', precision: 'minute', uncertainty: 5 });
moscow;                        // 25-Oct-1917 21:40 ± 5 minutes Europe/Moscow Julian
moscow.toUtc();                // 07-Nov-1917 18:08 ± 5 minutes UTC
moscow.utcOffset;              // 3h 31m 19.000000000 000000000s TAI
moscow.daylightSavingMinutes;  // 60
```

Find [when the clocks change](#the-next-clock-change). The result is `null` if they don't:

```js
const summer = new LocalDatetime({ zone: 'America/New_York', year: 2026, month: 7, day: 4 });
summer.nextClockChange().toIso();                  // 2026-11-01T01:00:00-05:00
summer.previousClockChange().toIso();              // 2026-03-08T03:00:00-04:00
summer.toZone('Asia/Tokyo').nextClockChange() === null; // true
```

`libraryVersion`, `timeZoneVersion` and `lastLeapSecond` are what the library has, such as `2.3.0`, `2026f` and a `DateCoords`.

### Lengths of time

`TAIRelDatetime` is an exact length, and `RelCalCoords` is one on the calendar. Their parts can be larger than the next unit, such as 36 hours.

```js
const jan31 = new UTCDatetime({ year: 2019, month: 1, day: 31, precision: 'day' });
jan31.add(new RelCalCoords({ months: 1 }));                       // 28-Feb-2019 UTC
jan31.add(new RelCalCoords({ months: 1, endOfMonth: 'NDONM' }));  // 03-Mar-2019 UTC
const flight = new TAIRelDatetime({ hours: 7, minutes: 5, precision: 'minute', uncertainty: 10 });
flight.multiply(2);                                               // 14h 10m ± 20 minutes TAI
flight.totalSeconds;                                              // 25500
TAIRelDatetime.fromSeconds(90.5, { precision: -1 });              // 1m 30.5s ± 50 milliseconds TAI
new UTCDatetime({ year: 2020, month: 3, day: 15 }).calendarDifference(new UTCDatetime({ year: 2019, month: 1, day: 10 })); // 1 year 2 months 5 days
```

### Rounding, other counts, and uncertain times together

See [Lengths of time in text](#lengths-of-time-in-text), [Other counts of time](#other-counts-of-time), [Rounding](#rounding), [Do uncertain times agree?](#do-uncertain-times-agree) and [How likely is one time before another?](#how-likely-is-one-time-before-another) for what these mean.

```js
TAIRelDatetime.fromText('3d 4h ± 5 minutes');                     // 3d 4h 0m ± 5 minutes TAI
RelCalCoords.fromText('P1Y2M');                                   // 1 year 2 months
const exact = LocalDatetime.fromText('2019-07-23 10:07:30 America/New_York');
exact.roundTo('minute', 15).toIso();                              // 2019-07-23T10:15:00-04:00
exact.zoneAbbreviation;                                           // EDT
exact.toUnix();                                                   // 1563890850
exact.toUnix('millisecond');                                      // 1563890850000
exact.toGps().week;                                               // 2063
UTCDatetime.fromUnix(1563890850).toIso();                         // 2019-07-23T14:07:30Z
UTCDatetime.fromJulianDate(2451545).toIso();                      // 2000-01-01T12:00:00Z
const saw = UTCDatetime.fromText('2019-07-23 10:00 ± 10 minutes');
const heard = UTCDatetime.fromText('2019-07-23 10:15 ± 10 minutes');
commonRange(saw, heard).earliest.toIso();                         // 2019-07-23T10:05:00Z
saw.probabilityBefore(heard);                                     // 0.96875
```

`roundDown` and `roundUp` are like `roundTo`. In microseconds or nanoseconds, a Unix time is a `BigInt`. `commonRange` takes any number of times, and is `null` if they do not agree.

### Calendars

```js
const independence = new DateCoords({ year: 1776, month: 7, day: 4 });
independence.toCalendar('julian');                                           // 23-Jun-1776 Julian
independence.dayOfWeek;                                                      // 4
independence.dayOfYear;                                                      // 186
DateCoords.fromWeekdayRule({ year: 2019, month: 11, week: 4, weekday: 4 });  // 28-Nov-2019
DateCoords.fromWeekdayRule({ year: 2019, month: 5, week: 'last', weekday: 1 }); // 27-May-2019
new CalCoords({ year: 1752, month: 9, day: 2, calendar: 'britain' }).add(new RelCalCoords({ days: 1 })); // 14-Sep-1752 00:00:00.000000000 000000000
```

### Comparisons

These consider the uncertainty, as [Comparisons](#8-comparisons) explains. `UTCDatetime`, `LocalDatetime` and `UncertainDouble` have all of them, and the first two can be compared with each other.

| | Certain | Possible | Middle of the range |
|---|---|---|---|
| = | `mustEqual` | `canEqual` | `isEqualMidpoint` |
| ≠ | `cannotEqual` | `mayNotEqual` | `isNotEqualMidpoint` |
| < | `mustBeLess` | `canBeLess` | `isLessMidpoint` |
| > | `mustBeGreater` | `canBeGreater` | `isGreaterMidpoint` |
| ≤ | `mustBeLessOrEqual` | `mayBeLessOrEqual` | `isLessOrEqualMidpoint` |
| ≥ | `mustBeGreaterOrEqual` | `mayBeGreaterOrEqual` | `isGreaterOrEqualMidpoint` |

`isEqualRange` and `isNotEqualRange` compare the whole range, as `equals` does. `compareTo` gives -1, 0 or 1 from the middle of each range, to sort:

```js
const a = new UTCDatetime({ year: 2019, month: 7, day: 23, hour: 10, precision: 'minute', uncertainty: 5 });
const b = new UTCDatetime({ year: 2019, month: 7, day: 23, hour: 10, minute: 8, precision: 'minute', uncertainty: 5 });
a.mustBeLess(b);                                // false
a.canBeLess(b);                                 // true
a.equals(a.toZone('Asia/Tokyo'));               // true
[b, a].sort((p, q) => p.compareTo(q))[0] === a; // true
```

### Errors

```js
new LocalDatetime({ zone: 'America/New_York', year: 2019, month: 3, day: 10, hour: 2, minute: 30 }); // SkippedTimeError: The clocks went forward and skipped this local time
new UTCDatetime({ year: 2019, minutes: 5 }).minute;  // TypeError: UTCDatetime has no minutes.  It has year, month, day, hour, minute, second, nanosecond, attosecond, precision, uncertainty, calendar, futureAdjust.
```

A `DatetimeError` has a `code`, which [Appendix G](#appendix-g-error-codes) lists, and is a `RangeError`.

### Uncertain numbers

```js
const speed = new UncertainDouble(100, 1, 2); // 100 ± 2
const hours = new UncertainDouble(3, 0.1, 1); // 3.0 ± 0.1
speed.multiply(hours).value;                  // 300
speed.canEqual(101.5);                        // true
```

### Save values

`x.toBytes()` gives a `Uint8Array`, and `LocalDatetime.fromBytes(bytes)` makes the value again. The other languages use the same bytes. `JSON.stringify` writes the text, which `fromText` can read. That keeps the uncertainty and the time zone, but not `futureAdjust: 'keepInstant'`.

# Part 3. Reference

## Appendix A. C reference

This lists every exported function. For the types and fields, see the comments in the two header files.

Notes on the arguments:

- `gigayear` is billions of years, and is 0 for ordinary dates.
- `precision` and `uncertainty` are 99 and 0 for an exact value.
- `futureAdjust` is 1, unless you want to keep the instant.
- `frame` is `'w'`, `'s'` or `'u'`, and `bOrA` is `' '`, `'b'` or `'a'`.
- Text buffers are at least 130 characters.

### UTCDatetime

```c
UTCDatetime createUTCDatetime(int8_t gigayear, int32_t year, uint8_t month, uint8_t dayOfMonth,
	uint8_t hour, uint8_t minute, uint8_t second, uint32_t nanosecond, uint32_t attosecond,
	int8_t precision, int8_t uncertainty, uint32_t calendar, uint8_t futureAdjust);
UTCDatetime createUTCDatetimeFromDayFrac(int8_t gigayear, int32_t year, uint8_t month, uint8_t dayOfMonth,
	double dayFrac, int8_t precision, int8_t uncertainty, uint32_t calendar, uint8_t futureAdjust);
UTCDatetime createUTCDatetimeFromSecondFrac(int8_t gigayear, int32_t year, uint8_t month, uint8_t dayOfMonth,
	uint8_t hour, uint8_t minute, double secondPlusFrac,
	int8_t precision, int8_t uncertainty, uint32_t calendar, uint8_t futureAdjust);
UTCDatetime createUTCDatetimeFromCalCoords(CalCoords cc, int8_t precision, int8_t uncertainty, uint8_t futureAdjust);
UTCDatetime deriveUTCDatetime(TAITicks t1, int8_t precision, int8_t uncertainty, uint8_t futureAdjust);
```

| Function | Purpose |
|---|---|
| `readUTCDatetime(text, futureAdjust)` | Create it from [text](#dates-in-text). The error is `UnreadableText` if it is not a date. |
| `unixTimeOfUTCDatetime(u)` | Its [Unix time](#other-counts-of-time), as a `UnixTime` with `seconds`, `nanosecond`, `attosecond` and the error code `init` |
| `createUTCDatetimeFromUnixTime(seconds, nanosecond, attosecond, precision, uncertainty, futureAdjust)` | Create it from a Unix time |
| `julianDateOfUTCDatetime(u)` | Its Julian date, as a `JulianDate` with `day`, `fraction` and `init` |
| `createUTCDatetimeFromJulianDate(day, fraction, precision, uncertainty, futureAdjust)` | Create it from a Julian date, to the nearest nanosecond. The fraction can be any size. |
| `gpsTimeOfUTCDatetime(u)` | Its GPS time, as a `GPSTime` with `week`, `second`, `nanosecond`, `attosecond` and `init` |
| `createUTCDatetimeFromGPSTime(week, second, nanosecond, attosecond, precision, uncertainty, futureAdjust)` | Create it from a GPS time |
| `roundUTCDatetime(u, precision, count, mode)` | [Round](#rounding) it to `count` units of a precision from -18 to 5. The mode is `RoundNearest`, `RoundDown` or `RoundUp`. |
| `commonRangeUTCDatetimes(times, count, &earliest, &latest)` | [The earliest and latest times](#do-uncertain-times-agree) that an array has in common. It is 1, or 0 if there are none. |
| `probabilityLessUTCDatetimes(a, b)` | [The probability](#how-likely-is-one-time-before-another) that `a` is before `b` |
| `asISOUTCDatetime(u, buffer)` | Format it as ISO 8601 |
| `asStringUTCDatetime(u, buffer, calendar)` | Format it on a calendar |
| `getUTCNanosecond(u)`, `getUTCAttosecond(u)` | Its fraction of a second |
| `diffUTCDatetimes(a, b)` | `a - b` |
| `calendarDifferenceUTCDatetimes(a, b)` | `a - b` [on the calendar](#the-time-between-two-dates-on-the-calendar), as a `RelCalCoords` |
| `addRelToUTCDatetime(u, r, futureAdjust)`, `subtractRelFromUTCDatetime(...)` | Add or subtract a `TAIRelDatetime` |
| `addRelCalToUTCDatetime(u, c, futureAdjust)`, `subtractRelCalFromUTCDatetime(...)` | Add or subtract a `RelCalCoords` |
| `adjustUTCDatetime(u)` | Update a saved value |
| `doubleSecondsUTCDatetime(u)` | Seconds since the Big Bang, as a double |
| `rangeOfUTCDatetime(u)` | Its earliest and latest TAI counts, as a `TickRange` |
| `midpointOfUTCDatetime(u)` | The TAI count of its midpoint, to sort by |
| `isWholeUnit(precision, uncertainty)` | 1 if these mean a [whole unit](#whole-units), such as a day |
| `uncertaintyRange(ticks, precision, uncertainty)` | The same as `rangeOfUTCDatetime`, for a time that is not a whole unit |
| `checkDatetimeElements(...)` | The error code the fields would give, with the arguments of `createUTCDatetime` |
| `reportUTCConstructionError(code, buffer, size, 0)` | Describe an error. Use a buffer of 800. |
| `isBeforeBackwardJump(u)` | 1 if it is just before a backward jump of 1961 or 1968 |
| `deriveUTCDatetimeNearJump(t, precision, uncertainty, futureAdjust, beforeJump)` | As `deriveUTCDatetime`, choosing the side of a jump |
| `addRelTicksAcrossJump(t, r, &beforeJump)` | Add ticks near a jump |
| `isSumBeforeCreation(t, r)` | 1 if adding ticks gives a time before the Big Bang |
| `calcTicks(u, nanosecond, attosecond)` | Calculate the TAI count from the fields. The create functions do this. |
| `adjustUTCDatetimeElements(...)` | Cut fields to their precision. The create functions do this. |

### LocalDatetime

```c
LocalDatetime createLocalDatetime(int8_t gigayear, int32_t year, uint8_t month, uint8_t dayOfMonth,
	uint8_t hour, uint8_t minute, uint8_t second, uint32_t nanosecond, uint32_t attosecond,
	int8_t precision, int8_t uncertainty, uint32_t calendar, const char timezone[], uint8_t frame,
	uint8_t bOrA, uint8_t futureAdjust);
LocalDatetime createLocalDatetimeFromUTCDatetime(UTCDatetime utc, const char timezone[], uint8_t frame,
	uint32_t calendar, uint8_t futureAdjust);
LocalDatetime createLocalDatetimeFromLocalCalCoordsDT(LocalCalCoordsDT cc, int8_t precision, int8_t uncertainty);
UTCDatetime createUTCDatetimeFromLocalDatetime(LocalDatetime ldt);
```

| Function | Purpose |
|---|---|
| `readLocalDatetime(text, zone, futureAdjust)` | Create it from [text](#dates-in-text). `zone` is for text that has no time zone, and can be blank. |
| `asISOLocalDatetime(x, buffer)` | Format it as ISO 8601, with its offset from UTC |
| `nextClockChange(x)`, `previousClockChange(x)` | When the clocks [next change](#the-next-clock-change), or last changed. If they don't, the error is `TimeGtMax` or `NegativeTime`. |
| `getTimeZoneAbbreviation(x, buffer)` | [What the clocks are called](#abbreviations), such as `EST`. Use a buffer of 20. |
| `roundLocalDatetime(x, precision, count, mode)` | [Round](#rounding) it in its time zone. See `roundUTCDatetime`. |
| `commonRangeLocalDatetimes(times, count, &earliest, &latest)`, `probabilityLessLocalDatetimes(a, b)` | The same as for a `UTCDatetime`. The results are in the time zone of the first time. |
| `asStringLocalDatetime(x, buffer)` | Format it |
| `translateLocalDatetime(x, zone, frame)` | Change its zone or frame |
| `getLDTTimeZoneName(x)` | Its zone |
| `getTimeZoneName(zoneIndex, nameIndex)` | List the zones, counting from 0. Name 0 is the current name, and the others are older ones. Blank at the end of each list. |
| `getLDTNanoSecond(x)`, `getLDTAttosecond(x)` | Its fraction of a second |
| `rangeOfLocalDatetime(x)`, `midpointOfLocalDatetime(x)` | As `rangeOfUTCDatetime` and `midpointOfUTCDatetime` |
| `diffLocalDatetimes(a, b)` | `a - b` |
| `calendarDifferenceLocalDatetimes(a, b)` | The same on the calendar, as a `RelCalCoords` |
| `utcOffsetOfLocalDatetime(x)` | The difference from UTC, as a `TAIRelDatetime` |
| `addRelToLocalDatetime(x, r, futureAdjust)`, `subtractRelFromLocalDatetime(...)` | Add or subtract a `TAIRelDatetime` |
| `addRelCalToLocalDatetime(x, c, futureAdjust)`, `subtractRelCalFromLocalDatetime(...)` | Add or subtract a `RelCalCoords` |
| `adjustLocalDatetime(x)` | Update a saved value |

`tzFields` holds the zone and other values packed together. Read them with `getTimeZone`, `getTZPeriod`, `getFrame`, `getAmbigS`, `getAmbigW`, `getBeforeFlag`, `getBOrA`, `getFutureAdjust` and `getFracOffset`, such as `getFrame(x.tzFields)`, or all at once with `unpackTimeZoneFields(x.tzFields)`.

### Comparisons that consider uncertainty

Join a name on the left to a type on the right, such as `canEqualLocalDatetimes(a, b)`. Each returns 1 or 0. For their meanings, see [Comparisons](#8-comparisons).

| Beginning | Ending |
|---|---|
| `mustEqual`, `mayNotEqual`, `isEqualMidpoint`, `isNotEqualMidpoint`, `canEqual`, `cannotEqual`, `isEqualRange`, `isNotEqualRange`, `mustBeGreater`, `mayBeLessOrEqual`, `isGreaterMidpoint`, `isLessOrEqualMidpoint`, `canBeGreater`, `mustBeLessOrEqual`, `mustBeLess`, `mayBeGreaterOrEqual`, `isLessMidpoint`, `isGreaterOrEqualMidpoint`, `canBeLess`, `mustBeGreaterOrEqual` | `UTCDatetimes`, `LocalDatetimes`, `UncertainDoubles` |

### Ordinary comparisons

| Beginning | Ending |
|---|---|
| `isEqual`, `isGreater`, `isLess`, `isNotEqual`, `isGreaterOrEqual`, `isLessOrEqual` | `RelDatetimes`, `CalCoords`, `DateCoords`, `TimeCoords`, `LocalCalCoordsDT`, `LocalCalCoords`, `UTCOffsets`, `Ticks`, `RelTicks`, `DateCoords_NC`, `LDTLCC`, `UncertainDoubles` |

- `DateCoords_NC` compares the year, month and day and ignores the calendar.
- `LDTLCC` compares a `LocalCalCoordsDT` with a `LocalCalCoords`.
- The six for `UncertainDoubles` are marked in the header to be withdrawn. Use the 20 above.
- `compareCalCoords`, `compareDateCoords`, `compareDateCoords_NC`, `compareTimeCoords`, `compareLocalCalCoordsDT`, `compareLocalCalCoords`, `compareUTCOffsets` and `compareLDTLCC` do all six at once, for the functions above.

**Comparing two `LocalCalCoords` in different time zones or frames stops the program.** So does comparing a `LocalCalCoords` with a `LocalCalCoordsDT` in another zone or frame. A `LocalCalCoords` does not store its offset from universal time, so the two cannot be put in order, and the functions call `abort()` rather than give a wrong answer. Use `LocalCalCoordsDT` or `LocalDatetime` instead, which can be compared in any zones. Check the error field before you call `compareLocalCalCoordsDT`, which also stops the program for a value that is not valid.

### DateCoords, TimeCoords and CalCoords

```c
DateCoords createDateCoords(int8_t gigayear, int32_t year, uint8_t month, uint8_t dayOfMonth, uint32_t calendar);
DateCoords createDateCoordsFromDayOfYear(int8_t gigayear, int32_t year, uint32_t dayOfYear, uint32_t calendar);
DateCoords createDateCoordsFromWeekdayRule(int8_t gigayear, int32_t year, uint8_t month, uint8_t afterDayOfMonth,
	uint8_t weekNumber, uint8_t dayOfWeek, uint32_t calendar);
TimeCoords createTimeCoords(uint8_t hour, uint8_t minute, uint8_t second, uint32_t nanosecond, uint32_t attosecond);
CalCoords createCalCoords(int8_t gigayear, int32_t year, uint8_t month, uint8_t dayOfMonth, uint8_t hour,
	uint8_t minute, uint8_t second, uint32_t nanosecond, uint32_t attosecond, uint32_t calendar);
CalCoords createCalCoordsFromDayOfYear(int8_t gigayear, int32_t year, uint32_t dayOfYear, uint8_t hour,
	uint8_t minute, uint8_t second, uint32_t nanosecond, uint32_t attosecond, uint32_t calendar);
CalCoords createCalCoordsFromWeekdayRule(int8_t gigayear, int32_t year, uint8_t month, uint8_t afterDayOfMonth,
	uint8_t weekNumber, uint8_t dayOfWeek, uint8_t hour, uint8_t minute, uint8_t second,
	uint32_t nanosecond, uint32_t attosecond, uint32_t calendar);
uint8_t dayOfMonthFromWeekdayRule(int8_t gigayear, int32_t year, uint8_t month, uint8_t onOrAfterDayOfMonth,
	uint8_t weekNumber, uint8_t dayOfTheWeek, uint32_t calendar);
```

| Function | Purpose |
|---|---|
| `asStringDateCoords(d, buffer)`, `asStringCalCoords(c, buffer)` | Format them |
| `convertToUTCGregorian(d)`, `convertToJulian(d)`, `convertToCalendar(d, calendar)` | Change the calendar of a date |
| `isValidCalendar(calendar)` | 1 if the number is a calendar: 0, 1, 2 or a real last Julian date from 15821004 to 41000228 |
| `convertCalToUTCGregorian(c)`, `convertCalToJulian(c)`, `convertCalToCalendar(c, calendar)` | The same for a `CalCoords` |
| `convertFromUTCGregorian(d, calendar)`, `julianToUTCGregorian(d)`, `uTCGregorianToJulian(d)` | Convert when you know the starting calendar |
| `dayOfTheWeek(d)` | 0 = Sunday to 6 = Saturday. 8 or more is an error. |
| `dayOfYearFromDate(d)` | Day of the year |
| `numDaysInYear(gigayear, year, calendar)`, `numLeapDays(gigayear, year, calendar)` | Days, and leap days, in a year |
| `isLeapSecondDay(gigayear, year, month, day)` | 1 if a UTC date ends with a leap second |
| `isSkipped(year, month, day, calendar)` | 1 if a calendar change skipped this date |
| `lastJulianDate(calendar)`, `firstGregorianDate(calendar)`, `numDaysToSkip(calendar)` | The change from Julian to Gregorian |
| `addRelCalToCalCoords(c, r)`, `subtractRelCalFromCalCoords(c, r)` | Add or subtract a `RelCalCoords` |
| `diffCalCoords(a, b)` | `a - b`, as a `RelCalCoords` |
| `diffUncertainCalCoords(a, b, uncertainty1, uncertainty2)` | The same with uncertainties in seconds |
| `offsetCalCoords(c, offset)` | Add a `UTCOffset` |
| `checkDateCoordsElements(...)`, `checkTimeCoordsElements(...)`, `checkCalCoordsElements(...)` | The error code the fields would give |
| `adjustCalCoords(c, precision)` | Cut to a precision |
| `skipGregorianDays(n, d)`, `dayOfYearToMonthDay(day, leapDays)`, `monthDayToDayOfYear(month, day, leapDays)` | Used inside the library |

### TAIRelDatetime and RelCalCoords

```c
TAIRelDatetime createTAIRelDatetime(uint16_t gigaSIdays, uint32_t sIdays, uint8_t sIhours, uint8_t sIminutes,
	uint8_t seconds, uint32_t nanoseconds, uint32_t attoseconds, int isNegative,
	int8_t precision, int8_t uncertainty);
TAIRelDatetime createTAIRelDatetimeFromDayFrac(double daysPlusFrac, int8_t precision, int8_t uncertainty);
TAIRelDatetime createTAIRelDatetimeFromSecondFrac(double secondsPlusFrac, int8_t precision, int8_t uncertainty);
RelCalCoords createRelCalCoords(uint8_t gigayears, uint32_t years, uint32_t months, uint32_t days,
	uint32_t hours, uint32_t minutes, uint32_t seconds, uint32_t nanoseconds, uint32_t attoseconds,
	uint8_t isNegative, int8_t precision, int8_t uncertainty, uint8_t endOfMonth);
```

| Function | Purpose |
|---|---|
| `asStringTAIRelDatetime(r, buffer)`, `asStringRelCalCoords(c, buffer)` | Format them |
| `readTAIRelDatetime(text)`, `readRelCalCoords(text)` | Create them from [text](#lengths-of-time-in-text). The error is `UnreadableLength` if it is not a length. |
| `addRelDatetimes(a, b)`, `subtractRelDatetimes(a, b)` | Add or subtract lengths |
| `negateRelDatetime(r)`, `negateRelCalCoords(c)` | Change the sign |
| `intMultRelDatetime(n, r)` | Multiply by an integer |
| `doubleMultRelDatetime(d, r)` | Multiply by an `UncertainDouble` |
| `ratioRelDatetimes(a, b)` | Divide, giving an `UncertainDouble` |
| `doubleSecondsRelDatetime(r)` | The length in seconds, as a double |
| `deriveTAIRelDatetime(ticks, precision, uncertainty)` | Create from `TAIRelTicks` |
| `reportTAIRelConstructionError(code, buffer, size, 0)` | Describe an error. Use a buffer of 800. |
| `checkRelDatetimeElements(...)`, `adjustRelDatetimeElements(...)` | Check fields, or cut them to their precision |

### UncertainDouble

| Function | Purpose |
|---|---|
| `createUncertainDouble(value, precision, uncertainty)` | Create one. Use 0 and 0 for the default. |
| `asStringUncertainDouble(a)` | Format it, in a [reused buffer](#troubleshooting) |
| `addUncertainDoubles(a, b)`, `subtractUncertainDoubles(a, b)`, `multiplyUncertainDoubles(a, b)`, `divideUncertainDoubles(a, b)` | Arithmetic |
| `negateUncertainDouble(a)` | Change the sign |

### LocalCalCoordsDT and LocalCalCoords

```c
LocalCalCoordsDT createLocalCalCoordsDT(int8_t gigayear, int32_t year, uint8_t month, uint8_t dayOfMonth,
	uint8_t hour, uint8_t minute, uint8_t second, uint32_t nanosecond, uint32_t attosecond,
	uint32_t calendar, const char timezone[], uint8_t frame, uint8_t bOrA, uint8_t futureAdjust);
LocalCalCoordsDT createLocalCalCoordsDTFromCalCoords(CalCoords cc, const char timezone[],
	uint8_t frame, uint8_t bOrA, uint8_t futureAdjust);
LocalCalCoordsDT createLocalCalCoordsDTFromUTCDatetime(UTCDatetime utc, const char timezone[],
	uint8_t frame, uint32_t calendar, uint8_t futureAdjust);
LocalCalCoordsDT createLocalCalCoordsDTFromLocalDatetime(LocalDatetime ldt);
UTCDatetime createUTCDatetimeFromLocalCalCoordsDT(LocalCalCoordsDT cc, int8_t precision, int8_t uncertainty);
```

`createLocalCalCoordsDTFromDayOfYear` and `createLocalCalCoordsDTFromWeekdayRule` take the arguments of the matching `CalCoords` functions, then `timezone`, `frame`, `bOrA` and `futureAdjust`.

| Function | Purpose |
|---|---|
| `asStringLocalCalCoordsDT(x, buffer)` | Format it |
| `translateLocalCalCoordsDT(x, zone, frame)` | Change its zone and frame |
| `translateFrame(x, frame)` | Change its frame |
| `translateToUniversal(x)`, `translateFromUniversal(x, zone, frame)` | To and from universal time |
| `diffLocalCalCoordsDTs(a, b)` | `a - b` |
| `addRelToLocalCalCoordsDT(x, r, futureAdjust)`, `subtractRelFromLocalCalCoordsDT(...)` | Add or subtract a `TAIRelDatetime` |
| `addRelCalToLocalCalCoordsDT(x, c, futureAdjust)`, `subtractRelCalFromLocalCalCoordsDT(...)` | Add or subtract a `RelCalCoords` |
| `offsetLocalCalCoordsDT(x, offset)` | Add a `UTCOffset` |

`LocalCalCoords` has a zone and frame but is not checked against the zone's rules. The library uses it for the limits of zone periods. Its functions are `createLocalCalCoords`, `createLocalCalCoordsFromCalCoords`, `createLocalCalCoordsFromDayOfYear`, `createLocalCalCoordsFromWeekdayRule`, `asStringLocalCalCoords` and `offsetLocalCalCoords`.

### UTCOffset

| Function | Purpose |
|---|---|
| `createUTCOffset(isNegative, days, hours, minutes, seconds, hundredths, type)` | Create one. The type is text: `"u-s"` for universal to standard time, `"s-w"` for standard to wall, `"u-w"` for universal to wall, or the opposite of one, such as `"s-u"`. The others, such as `"sp1"`, are jumps between two periods of a zone. |
| `asStringUTCOffset(x)` | Format it, in a reused buffer |
| `addUTCOffsets(a, b)`, `subtractUTCOffsets(a, b)`, `negateUTCOffset(x)`, `absValueUTCOffset(x)` | Arithmetic |
| `checkUTCOffsetElements(...)`, `reportUTCOffsetConstructionError(code, buffer, size, 0)` | Check fields, and describe an error |

### Ticks

`TAITicks` is a count of seconds and attoseconds since the Big Bang, and `TAIRelTicks` is a difference between two. Don't use the fields of a `TAIRelTicks` directly, because negative values are encoded.

| Function | Purpose |
|---|---|
| `createTicks(gigaseconds, seconds, nanoseconds, attoseconds)`, `createRelTicks(..., isNegative)` | Create them |
| `asStringTAITicks(t)`, `asStringTAIRelTicks(r)` | Format them, in a reused buffer |
| `diffTicks(a, b)`, `addRelTicksToTicks(t, r)`, `subtractRelTicksFromTicks(t, r)` | Arithmetic with ticks |
| `addRelTicks(a, b)`, `subtractRelTicks(a, b)`, `negateRelTicks(r)`, `isNegativeRelTicks(r)` | Arithmetic with relative ticks |
| `intMultTAIRelTicks(n, r)`, `smallIntMultTAIRelTicks(n, r)` | Multiply by an integer, or by 1, 2, 3 or 4 |
| `getNanosecond(t)`, `getAttosecond(t)` | The fraction of a TAI count. For a `UTCDatetime`, use `getUTCNanosecond`. |
| `getGigaseconds(r)`, `getSeconds(r)`, `getNanoseconds(r)`, `getAttoseconds(r)`, `doubleSeconds(r)` | The parts of a relative count |
| `getTickBits()` | 64, or 32 if it was built with 32-bit ticks |

The functions for ticks also have versions ending in `64` and `32`, for one size of tick: `createTicks64`, `createTicks32`, and so on.

### Precision and uncertainty

| Function | Purpose |
|---|---|
| `isValidUncertainty(uncertainty, precision, isRelDatetime)` | Check a pair. The last argument is 1 for a `TAIRelDatetime` and 0 for the others. |
| `secondsUncertainty(uncertainty, precision, isRelDatetime)` | The uncertainty in seconds |
| `defaultUncertainty(uncertainty, precision)` | The uncertainty that a date and time stores |
| `precisionFromSecondsUncertainty(seconds, isRelDatetime)` | The pair that suits an uncertainty in seconds |
| `addPrecisionUncertainty(...)`, `adjustZeroUncertainty(...)`, `boundedSecondsUncertainty(...)`, `subSecondPrecision(...)` | Used inside the library |

### Versions

| Function | Purpose |
|---|---|
| `getLibraryVersion()` | The version of the library, such as `2.3.0` |
| `getTimeZoneDataVersion()` | The release of the IANA time zones, such as `2026f` |
| `getLastLeapSecond()` | The date of the last leap second that it knows, as a `DateCoords` |

### Used inside the library

You are unlikely to need these.

- **Leap seconds and drift:** `cumLeapSecondsUnadj`, `cumLeapSecondsAdj`, `adjustRelTicks`, `unAdjustRelTicks`.
- **Text:** `parseDatetimeText`, `createUTCDatetimeFromText`, `asISODatetime`.
- **Rounding and probability:** `isValidRounding`, `startOfUnits`, `nextUnits`, `probabilityLessUncertainTimes`.
- **Formatting:** `asStringDatetime`, `readableNumberString`, `sprintfComma`, `sprintfDoubleComma`, `sprintfUncertaintyUTCDatetime`, `sprintfUncertaintyTAIRelDatetime`, `sprintfYear`, `sprintfDays`, `rightTrim`, `underscoreToBlank`.
- **Whole units and comparisons:** `nextUnit`, `endOfUnit`, `createUncertainTime`, `uncertainTimeOfUTCDatetime`, `uncertainTimeOfLocalDatetime`, `compareUncertainTimes`, `diffUncertainTimes`, `halfLengthInSeconds`, `secondsMoved`, `isUTCSumBeforeCreation`
- **Zone tables:** `outputTimeZonePeriods`, `findRuleIndex`, `findRuleSetIndex`, `lastApplicableYearBeforeUntil`, `setPeriodFieldsNoDSTR`, `setPeriodBeginFieldsWithPrevPeriod`, `setPeriodBeginFieldsWithoutPrevPeriod`, `getUntilYear`, `createAtLocalCalCoords`, `pBegNoPeriodTZArray`, `createBracketingSegments`, `computeTZFields`, `julianUntilCoords`, `gregorianFromCoords`, `getMaxTZNameLength`.
- **Arithmetic:** `max`, `min`, `power`, `uInt32Mult`.

---

## Appendix B. C++ reference

Everything is in the namespace `ultimate_datetime`.

`options` is `Options()` with any of `.precision(unit, uncertainty)`, `.calendar(c)`, `.futureAdjust(f)`, `.occurrence(o)` and `.frame(f)`. It can be left out. A date and time in braces is a `Fields`, and the parts of a length in braces are its `Parts`.

### Create a `UTCDatetime`

| Use | What it does |
|---|---|
| `UTCDatetime({ 2019, 7, 23 }, options)` | Create from the year, month, day, hour, minute, second, nanosecond and attosecond |
| `UTCDatetime::fromText(text, futureAdjust)` | Create from [text](#dates-in-text) |
| `UTCDatetime::fromUnix(value, unit, options)` | Create from a [Unix time](#other-counts-of-time). The unit is `Precision::Second`, `Millisecond`, `Microsecond` or `Nanosecond`. |
| `UTCDatetime::fromJulianDate(date, options)`, `fromJulianDate(day, fraction, options)` | Create from a Julian date, to the nearest millisecond, or nanosecond in two parts |
| `UTCDatetime::fromGps(week, seconds, options)` | Create from a GPS time |
| `UTCDatetime::fromDayFraction(year, month, day, fraction, options)` | Create from a fraction of a day |
| `UTCDatetime::fromSecondFraction(year, month, day, hour, minute, seconds, options)` | Create from seconds with a fraction |
| `UTCDatetime(cal, options)` | Create from a `CalCoords`, as a time in UTC |
| `UTCDatetime::fromTai(ticks, options)` | Create from a TAI count |
| `UTCDatetime::fromTimePoint(t, options)` | Create from a `std::chrono::system_clock::time_point` |
| `UTCDatetime::now(precision, uncertainty)` | The computer's clock |

### Create a `LocalDatetime`

| Use | What it does |
|---|---|
| `LocalDatetime({ 2019, 7, 23, 10 }, zone, options)` | Create from a date and time in a zone |
| `LocalDatetime::fromText(text, zone, futureAdjust)` | Create from [text](#dates-in-text). `zone` is for text that has no time zone. |
| `u.toZone(zone, frame, calendar)` | Create from a `UTCDatetime` |
| `LocalDatetime::now(zone, precision, uncertainty)` | The computer's clock |

### Read a `UTCDatetime` or `LocalDatetime`

| Use | What it does |
|---|---|
| `x.year()`, `x.month()`, `x.day()`, `x.hour()`, `x.minute()`, `x.second()`, `x.nanosecond()`, `x.attosecond()` | Date and time |
| `x.precision()`, `x.uncertainty()`, `x.uncertaintySeconds()` | Precision, uncertainty in units of it, and uncertainty in seconds |
| `x.futureAdjust()` | What adjusting keeps |
| `x.tai()` | TAI count since the Big Bang |
| `x.zone()`, `x.frame()` | Time zone and frame (`LocalDatetime`) |
| `x.calendar()` | Calendar (`LocalDatetime`) |
| `x.occurrence()` | Which of two repeated times it is (`LocalDatetime`) |
| `x.daylightSavingMinutes()` | Minutes of daylight saving (`LocalDatetime`) |
| `x.utcOffset()` | Difference from UTC (`LocalDatetime`) |

### Convert a `UTCDatetime` or `LocalDatetime`

| Use | What it does |
|---|---|
| `x.toZone(zone)`, `x.toZone(zone, frame)` | Another time zone |
| `x.toFrame(frame)` | Another frame |
| `x.toUtc()` | UTC |
| `x.calCoords()` | The date and time without the zone |
| `x.date()` | The date (`LocalDatetime`) |
| `u.toTimePoint()` | A `std::chrono::system_clock::time_point` |
| `x.toIso()` | ISO 8601 text |
| `x.nextClockChange()`, `x.previousClockChange()` | When the clocks [next change](#the-next-clock-change), or last changed, as a `std::optional` (`LocalDatetime`) |
| `x.zoneAbbreviation()` | [What the clocks are called](#abbreviations), such as `EST` (`LocalDatetime`) |
| `x.toUnix(unit)`, `x.toJulianDate()`, `x.toGps()` | [Other counts of time](#other-counts-of-time). `toGps` gives a `GPSTime` with `week` and `seconds`. |
| `x.roundTo(unit, count)`, `x.roundDown(unit, count)`, `x.roundUp(unit, count)` | [Round](#rounding) to a unit, such as `Precision::Hour` |
| `x.adjust()` | Update a saved value |

### `TAIRelDatetime`

| Use | What it does |
|---|---|
| `TAIRelDatetime({ days, hours, ... }, precision, uncertainty)` | Create from days, hours, minutes, seconds, nanoseconds and attoseconds |
| `TAIRelDatetime::days(n)`, `hours(n)`, `minutes(n)`, `seconds(n)`, `nanoseconds(n)` | Create from one whole number |
| `TAIRelDatetime::fromSeconds(n, ...)`, `fromDays(n, ...)` | Create from seconds or days with a fraction |
| `TAIRelDatetime::fromText(text)` | Create from [text](#lengths-of-time-in-text) |
| `TAIRelDatetime::fromDuration(d)` | Create from a `std::chrono::duration` |
| `r.toDuration()` | Convert to a `std::chrono::duration` |
| `r.totalSeconds()` | Seconds, as a floating point number |
| `r.isNegative()`, `r.wholeSeconds()`, `r.attosecondsOfSecond()` | The exact length |
| `r.precision()`, `r.uncertainty()`, `r.uncertaintySeconds()` | Precision and uncertainty |
| `r.abs()` | Absolute value |

### `RelCalCoords`

| Use | What it does |
|---|---|
| `RelCalCoords({ years, months, ... }, endOfMonth, precision, uncertainty)` | Create from years, months, days, hours, minutes, seconds, nanoseconds and attoseconds |
| `RelCalCoords::ofYears(n)`, `ofMonths(n, endOfMonth)`, `ofDays(n)` | Create from one whole number |
| `RelCalCoords::fromText(text)` | Create from [text](#lengths-of-time-in-text) |
| `c.years()`, `c.months()`, `c.days()`, `c.hours()`, `c.minutes()`, `c.seconds()`, `c.nanoseconds()`, `c.attoseconds()`, `c.precision()`, `c.uncertainty()`, `c.endOfMonth()` | Read it |

### `DateCoords` and `CalCoords`

| Use | What it does |
|---|---|
| `DateCoords(year, month, day, calendar)` | Create a `DateCoords` |
| `DateCoords::fromDayOfYear(year, day, calendar)` | Create from the day of the year |
| `DateCoords::fromWeekdayRule(year, month, week, weekday, after, calendar)` | Create from a [weekday rule](#weekday-rules) |
| `CalCoords({ 2019, 7, 23, 10 }, calendar)` | Create a `CalCoords` |
| `d.year()`, `d.month()`, `d.day()`, `d.calendar()`, `d.dayOfWeek()`, `d.dayOfYear()` | Read a `DateCoords` |
| `c.date()`, `c.calendar()` | Read a `CalCoords`: the same as a `UTCDatetime`, and |
| `x.toCalendar(calendar)`, `x.toGregorian()`, `x.toJulian()` | The same day on another calendar |

### `LocalCalCoordsDT` and `UTCOffset`

| Use | What it does |
|---|---|
| `LocalCalCoordsDT({ 2019, 7, 23, 10 }, zone, options)`, `LocalCalCoordsDT(cal, zone, options)` | Create a `LocalCalCoordsDT` |
| `x.toLocalCalCoords()`, `l.toLocalDatetime(precision, uncertainty)` | Convert to and from a `LocalDatetime` |
| `UTCOffset(hours, minutes, seconds, hundredths, kind)` | Create a `UTCOffset`. The kinds are `u-s`, `s-w`, `u-w` and their opposites. |
| `o.totalSeconds()`, `o.kind()` | Read a `UTCOffset` |

### Uncertain numbers

| Use | What it does |
|---|---|
| `UncertainDouble(value, precision, uncertainty)` | Create one |
| `u.value()`, `u.precision()`, `u.uncertainty()`, `u.error()` | Read it. The error is the uncertainty as a number. |

### Operators and comparisons

The operators are `+`, `-`, `*`, `/`, `==`, `!=`, `<`, `<=`, `>`, `>=` and `<<` to a stream: see [Arithmetic](#7-arithmetic) and [What == means](#what--means).

The 20 [comparisons](#8-comparisons) are used like `a.canEqual(b)`:

`mustEqual`, `mayNotEqual`, `isEqualMidpoint`, `isNotEqualMidpoint`, `canEqual`, `cannotEqual`, `isEqualRange`, `isNotEqualRange`, `mustBeGreater`, `isGreaterMidpoint`, `canBeGreater`, `mustBeLess`, `isLessMidpoint`, `canBeLess`, `mustBeGreaterOrEqual`, `isGreaterOrEqualMidpoint`, `mayBeGreaterOrEqual`, `mustBeLessOrEqual`, `isLessOrEqualMidpoint`, `mayBeLessOrEqual`.

### Names for numbers

| Name | Values |
|---|---|
| `Precision` | `Exact`, `Gigayear`, `Megayear`, `Millennium`, `Century`, `Decade`, `Year`, `Month`, `Day`, `Hour`, `Minute`, `Second`, `Millisecond`, `Microsecond`, `Nanosecond`, `Picosecond`, `Femtosecond`, `Attosecond`, or a number such as `Precision(12)` |
| `Calendar` | `Gregorian`, `Julian`, `Swedish`, `Britain`, `Russia`, `Greece`, or `Calendar(yyyymmdd)` |
| `Frame` | `Universal`, `Standard`, `Wall` |
| `Occurrence` | `None`, `First`, `Second` |
| `FutureAdjust` | `None`, `KeepTime`, `KeepInstant` |
| `EndOfMonth` | `LDOM`, `NDONM`, `Error` |
| `Weekday` | `Sunday` to `Saturday`. `LastWeek` is the last week, in a weekday rule. |

### Everything else

| Use | What it does |
|---|---|
| `x.str()`, `u.str(calendar)` | Text. A `UTCDatetime` can be shown on any calendar. |
| `x.native()` | The C structure, to save or to pass to the C library. To create a value from one, pass it to the constructor. |
| `ByMidpoint()` | Compares two instants or uncertain numbers by midpoint, to sort |
| `calendarDifference(a, b)` | `a - b` [on the calendar](#the-time-between-two-dates-on-the-calendar), as a `RelCalCoords`. Either can be a `UTCDatetime` or a `LocalDatetime`. |
| `commonRange(a, b)`, `commonRange(vector)` | [The earliest and latest times](#do-uncertain-times-agree) that they have in common, as a `std::optional` of a `std::pair` |
| `a.probabilityBefore(b)` | [The probability](#how-likely-is-one-time-before-another) that `a` is before `b` |
| `timeZones(olderNames)` | The names of the time zones |
| `libraryVersion()`, `timeZoneVersion()`, `lastLeapSecond()` | What the C library has, such as `2.3.0`, `2026f` and a `DateCoords` |
| `e.code()` | The [error code](#appendix-g-error-codes) of a `DatetimeError`. The names are in `ErrorCode`. |
| `SkippedTimeError`, `RepeatedTimeError`, `DateRangeError` | Kinds of `DatetimeError` |

---

## Appendix C. C# reference

Everything is in the namespace `UltimateDatetime`. In place of `...`, name any of the arguments in [Dates and times](#dates-and-times-2).

### Create a `UTCDatetime`

| Use | What it does |
|---|---|
| `new UTCDatetime(2019, 7, 23, ...)` | Create from the year, month, day, hour, minute, second, nanosecond and attosecond |
| `UTCDatetime.Parse(text, futureAdjust)` | Create from [text](#dates-in-text) |
| `UTCDatetime.FromUnix(value, unit, ...)` | Create from a [Unix time](#other-counts-of-time). The unit is `Precision.Second`, `Millisecond`, `Microsecond` or `Nanosecond`. |
| `UTCDatetime.FromJulianDate(date, ...)`, `FromJulianDate(day, fraction, ...)` | Create from a Julian date, to the nearest millisecond, or nanosecond in two parts |
| `UTCDatetime.FromGps(week, seconds, ...)` | Create from a GPS time |
| `UTCDatetime.FromDayFraction(year, month, day, fraction, ...)` | Create from a fraction of a day |
| `UTCDatetime.FromSecondFraction(year, month, day, hour, minute, seconds, ...)` | Create from seconds with a fraction |
| `new UTCDatetime(cal, ...)` | Create from a `CalCoords`, as a time in UTC |
| `UTCDatetime.FromTai(attoseconds, ...)` | Create from a TAI count |
| `UTCDatetime.FromDateTimeOffset(t, ...)` | Create from a `DateTimeOffset` |
| `UTCDatetime.Now(precision, uncertainty)` | The computer's clock |

### Create a `LocalDatetime`

| Use | What it does |
|---|---|
| `new LocalDatetime(zone, 2019, 7, 23, 10, ...)` | Create from a date and time in a zone |
| `LocalDatetime.Parse(text, zone, futureAdjust)` | Create from [text](#dates-in-text). `zone` is for text that has no time zone. |
| `u.ToZone(zone, frame, calendar)` | Create from a `UTCDatetime` |
| `LocalDatetime.FromDateTime(zone, t, ...)` | Create from a `DateTime` |
| `LocalDatetime.Now(zone, precision, uncertainty)` | The computer's clock |

### Read a `UTCDatetime` or `LocalDatetime`

| Use | What it does |
|---|---|
| `x.Year`, `x.Month`, `x.Day`, `x.Hour`, `x.Minute`, `x.Second`, `x.Nanosecond`, `x.Attosecond` | Date and time |
| `x.Precision`, `x.Uncertainty`, `x.UncertaintySeconds` | Precision, uncertainty in units of it, and uncertainty in seconds |
| `x.FutureAdjust` | What adjusting keeps |
| `x.Tai` | TAI count since the Big Bang |
| `x.Zone`, `x.Frame` | Time zone and frame (`LocalDatetime`) |
| `x.Calendar` | Calendar (`LocalDatetime`) |
| `x.Occurrence` | Which of two repeated times it is (`LocalDatetime`) |
| `x.DaylightSavingMinutes` | Minutes of daylight saving (`LocalDatetime`) |
| `x.UtcOffset` | Difference from UTC (`LocalDatetime`) |

### Convert a `UTCDatetime` or `LocalDatetime`

| Use | What it does |
|---|---|
| `x.ToZone(zone)`, `x.ToZone(zone, frame)` | Another time zone |
| `x.ToFrame(frame)` | Another frame |
| `x.ToUtc()` | UTC |
| `x.CalCoords` | The date and time without the zone |
| `x.Date` | The date (`LocalDatetime`) |
| `x.ToDateTimeOffset()` | A `DateTimeOffset` |
| `x.ToIso()` | ISO 8601 text |
| `x.NextClockChange()`, `x.PreviousClockChange()` | When the clocks [next change](#the-next-clock-change), or last changed, or `null` (`LocalDatetime`) |
| `x.ZoneAbbreviation` | [What the clocks are called](#abbreviations), such as `EST` (`LocalDatetime`) |
| `x.ToUnix(unit)`, `x.ToJulianDate()`, `x.ToGps()` | [Other counts of time](#other-counts-of-time). `ToGps` gives a tuple with `Week` and `Seconds`. |
| `x.RoundTo(unit, count)`, `x.RoundDown(unit, count)`, `x.RoundUp(unit, count)` | [Round](#rounding) to a unit, such as `Precision.Hour` |
| `x.Adjust()` | Update a saved value |

### `TAIRelDatetime`

| Use | What it does |
|---|---|
| `new TAIRelDatetime(days, hours, ..., precision, uncertainty)` | Create from days, hours, minutes, seconds, nanoseconds and attoseconds |
| `TAIRelDatetime.FromSeconds(n, ...)`, `FromDays(n, ...)` | Create from seconds or days with a fraction |
| `TAIRelDatetime.Parse(text)` | Create from [text](#lengths-of-time-in-text) |
| `TAIRelDatetime.FromAttoseconds(n, ...)` | Create from an exact number of attoseconds |
| `TAIRelDatetime.FromTimeSpan(t, ...)` | Create from a `TimeSpan` |
| `r.ToTimeSpan()` | Convert to a `TimeSpan` |
| `r.TotalSeconds` | Seconds, as a floating point number |
| `r.TotalAttoseconds` | The exact length |
| `r.Precision`, `r.Uncertainty`, `r.UncertaintySeconds` | Precision and uncertainty |
| `r.Abs()` | Absolute value |

### `RelCalCoords`

| Use | What it does |
|---|---|
| `new RelCalCoords(years, months, ..., endOfMonth, precision, uncertainty)` | Create from years, months, days, hours, minutes, seconds, nanoseconds and attoseconds |
| `RelCalCoords.Parse(text)` | Create from [text](#lengths-of-time-in-text) |
| `c.Years`, `c.Months`, `c.Days`, `c.Hours`, `c.Minutes`, `c.Seconds`, `c.Nanoseconds`, `c.Attoseconds`, `c.Precision`, `c.Uncertainty`, `c.EndOfMonth` | Read it |

### `DateCoords` and `CalCoords`

| Use | What it does |
|---|---|
| `new DateCoords(year, month, day, calendar)` | Create a `DateCoords` |
| `DateCoords.FromDayOfYear(year, day, calendar)` | Create from the day of the year |
| `DateCoords.FromWeekdayRule(year, month, week, weekday, after, calendar)` | Create from a [weekday rule](#weekday-rules) |
| `new CalCoords(2019, 7, 23, 10, ..., calendar)` | Create a `CalCoords` |
| `d.Year`, `d.Month`, `d.Day`, `d.Calendar`, `d.DayOfWeek`, `d.DayOfYear` | Read a `DateCoords` |
| `c.Date`, `c.Calendar` | Read a `CalCoords`: the same as a `UTCDatetime`, and |
| `x.ToCalendar(calendar)`, `x.ToGregorian()`, `x.ToJulian()` | The same day on another calendar |

### `LocalCalCoordsDT` and `UTCOffset`

| Use | What it does |
|---|---|
| `new LocalCalCoordsDT(zone, cal, occurrence, frame, futureAdjust)` | Create a `LocalCalCoordsDT` |
| `x.ToLocalCalCoords()`, `l.ToLocalDatetime(precision, uncertainty)` | Convert to and from a `LocalDatetime` |
| `new UTCOffset(hours, minutes, seconds, hundredths, kind)` | Create a `UTCOffset`. The kinds are `u-s`, `s-w`, `u-w` and their opposites. |
| `o.TotalSeconds`, `o.Kind` | Read a `UTCOffset` |

### Uncertain numbers

| Use | What it does |
|---|---|
| `new UncertainDouble(value, precision, uncertainty)` | Create one |
| `u.Value`, `u.Precision`, `u.Uncertainty`, `u.Error` | Read it. The error is the uncertainty as a number. |

### Operators and comparisons

The operators are `+`, `-`, `*`, `/`, `==`, `!=`, `<`, `<=`, `>` and `>=`: see [Arithmetic](#7-arithmetic) and [What == means](#what--means).

The 20 [comparisons](#8-comparisons) are used like `a.CanEqual(b)`:

`MustEqual`, `MayNotEqual`, `IsEqualMidpoint`, `IsNotEqualMidpoint`, `CanEqual`, `CannotEqual`, `IsEqualRange`, `IsNotEqualRange`, `MustBeGreater`, `IsGreaterMidpoint`, `CanBeGreater`, `MustBeLess`, `IsLessMidpoint`, `CanBeLess`, `MustBeGreaterOrEqual`, `IsGreaterOrEqualMidpoint`, `MayBeGreaterOrEqual`, `MustBeLessOrEqual`, `IsLessOrEqualMidpoint`, `MayBeLessOrEqual`.

### Names for numbers

| Name | Values |
|---|---|
| `Precision` | `Exact`, `Gigayear`, `Megayear`, `Millennium`, `Century`, `Decade`, `Year`, `Month`, `Day`, `Hour`, `Minute`, `Second`, `Millisecond`, `Microsecond`, `Nanosecond`, `Picosecond`, `Femtosecond`, `Attosecond`, or a number such as `(Precision)12` |
| `Calendar` | `Gregorian`, `Julian`, `Swedish`, `Britain`, `Russia`, `Greece`, or `(Calendar)yyyymmdd` |
| `Frame` | `Universal`, `Standard`, `Wall` |
| `Occurrence` | `None`, `First`, `Second` |
| `FutureAdjust` | `None`, `KeepTime`, `KeepInstant` |
| `EndOfMonth` | `LDOM`, `NDONM`, `Error` |
| `DayOfWeek` | From .NET: `Sunday` to `Saturday`. `DateCoords.LastWeek` is the last week, in a weekday rule. |

### Everything else

| Use | What it does |
|---|---|
| `x.ToString()`, `u.ToString(calendar)` | Text. A `UTCDatetime` can be shown on any calendar. |
| `x.ToBytes()`, `LocalDatetime.FromBytes(bytes)` | Save and load. Every type has these except `UncertainDouble`, `UTCOffset` and `LocalCalCoordsDT`. |
| `x.Equals(y)`, `x.GetHashCode()` | The same meaning as `==` |
| `x.CompareTo(y)` | Compares by midpoint, for `Sort` and `OrderBy` |
| `a.CalendarDifference(b)` | `a - b` [on the calendar](#the-time-between-two-dates-on-the-calendar), as a `RelCalCoords`. Either can be a `UTCDatetime` or a `LocalDatetime`. |
| `UTCDatetime.CommonRange(a, b, ...)`, `LocalDatetime.CommonRange(a, b, ...)` | [The earliest and latest times](#do-uncertain-times-agree) that they have in common, as a tuple with `Earliest` and `Latest`, or `null` |
| `a.ProbabilityBefore(b)` | [The probability](#how-likely-is-one-time-before-another) that `a` is before `b` |
| `TimeZones.Names(olderNames)` | The names of the time zones |
| `Library.Version`, `Library.TimeZoneVersion`, `Library.LastLeapSecond` | What the C library has, such as `2.3.0`, `2026f` and a `DateCoords` |
| `e.Code` | The [error code](#appendix-g-error-codes) of a `DatetimeException`, as an `ErrorCode` |
| `SkippedTimeException`, `RepeatedTimeException`, `DateRangeException` | Kinds of `DatetimeException` |

---

## Appendix D. Julia reference

### Constructors

Square brackets mark arguments you can leave out, shown with their defaults. Most also have a long name, such as `year` for `y`: see [Dates and times](#dates-and-times-3) and [Lengths of time](#lengths-of-time-3). `cal` is also `calendar`, `ba` is `occurrence`, `fa` and `f` are `futureAdjust`, and `eom` is `endOfMonth`.

```julia
UTCDatetime([gy=0, y=0, m=1, d=1, h=0, min=0, s=0, ns=0, as=0, dfrac=0.0, splusfrac=0.0, p=99, u=0, c=0, f=1])
UTCDatetime(ticks::TAITicks; [p=99, u=0, f=1])
UTCDatetime(x::LocalDatetime)
UTCDatetime(text; [fa=1])                                               # From text, such as "20190304 10:00"

LocalDatetime(month, day, year, zone, [frame=2]; [cal=0, gy=0, h=0, min=0, s=0, ns=0, as=0, p=99, u=0, ba=0, fa=1])
LocalDatetime(x::UTCDatetime, zone, [frame=2]; [cal=0, fa=1])
LocalDatetime(x::LocalCalCoordsDT; [p=99, u=0])
LocalDatetime(text, [zone=""]; [fa=1])                                  # The zone is for text that has none

UTCDatetime(x::Union{DateTime, Date}; [options])                        # From Dates.  A Date is the whole day.
LocalDatetime(x::Union{DateTime, Date}, zone; [options])
now(UTCDatetime; [p=-6, u=0]), now(LocalDatetime, zone; [p=-6, u=0])

LocalCalCoordsDT(month, day, year, zone, frame; [cal=0, gy=0, h=0, min=0, s=0, ns=0, as=0, ba=0, fa=2])
LocalCalCoordsDT(x::LocalDatetime)

DateCoords(month, day, year; [cal=0, gy=0])
DateCoords(day_of_year, year; [cal=0, gy=0])
DateCoords(year, month, week, weekday; [after=1, cal=0, gy=0])
DateCoords(x)                                                           # The date of any of the types, or of a Date

CalCoords(month, day, year; [cal=0, gy=0, h=0, min=0, s=0, ns=0, as=0])
CalCoords(day_of_year, year; [the same])
CalCoords(year, month, week, weekday; [after=1, the same])
CalCoords(x::LocalDatetime)

TAIRelDatetime([gd=0, d=0, h=0, m=0, s=0, ns=0, as=0, dfrac=0.0, splusfrac=0.0, isneg=false, p=99, u=0])
RelCalCoords([gy=0, y=0, m=0, d=0, h=0, min=0, s=0, ns=0, as=0, isneg=false, p=99, u=0, eom=LDOM])
TAIRelDatetime(text), RelCalCoords(text)                                # From text, such as "3d 4h" or "1 year 2 months"
TAIRelDatetime(x), RelCalCoords(x)                                      # From a period of Dates, such as Hour(36) or Month(1)

UTCOffset([isneg=0, d=0, h=0, m=0, s=0, hnd=0, typ="u-s"])              # hnd is hundredths of a second
UncertainFloat64(value; [p=0.0, u=0.0])

TAITicks([gs=0, s=0, ns=0, as=0])                                       # gs is billions of seconds
TAIRelTicks([gs=0, s=0, ns=0, as=0, isneg=false])
```

### Functions

| Function | Purpose |
|---|---|
| `translate(x; [tz, f])` | Change the zone or frame of a `LocalDatetime` or `LocalCalCoordsDT`. What you leave out is unchanged. |
| `calendarDifference(a, b)` | `a - b` [on the calendar](#the-time-between-two-dates-on-the-calendar), as a `RelCalCoords`. Both must be the same type. |
| `translateToUniversal(x)` | Change a `LocalCalCoordsDT` to universal time |
| `timeZoneName(x)` | The zone of a `LocalDatetime` |
| `utcOffset(x)` | The difference from UTC of a `LocalDatetime` |
| `nextClockChange(x)`, `previousClockChange(x)` | When the clocks [next change](#the-next-clock-change), or last changed, or `nothing`, for a `LocalDatetime` |
| `zoneAbbreviation(x)` | [What the clocks are called](#abbreviations), such as `EST`, for a `LocalDatetime` |
| `toUnix(x, unit)`, `fromUnix(value, unit)` | To and from [Unix time](#other-counts-of-time). The unit is `:second`, `:millisecond`, `:microsecond` or `:nanosecond`. |
| `toJulianDate(x)`, `fromJulianDate(date)`, `fromJulianDate(day, fraction)` | To and from a Julian date |
| `toGps(x)`, `fromGps(week, seconds)` | To and from a GPS time, as `(week, seconds)` |
| `roundTo(x, unit, count)`, `roundDown(x, unit, count)`, `roundUp(x, unit, count)` | [Round](#rounding) to a unit, such as `:hour` |
| `commonRange(a, b, ...)` | [The earliest and latest times](#do-uncertain-times-agree) that they have in common, as `(earliest, latest)`, or `nothing` |
| `probabilityBefore(a, b)` | [The probability](#how-likely-is-one-time-before-another) that `a` is before `b` |
| `adjust(x)` | Update a saved `UTCDatetime` or `LocalDatetime` |
| `asGregorian(x)`, `asJulian(x)`, `asCalendar(x, cal)` | Change the calendar of a `DateCoords` or `CalCoords` |
| `showDatetime(m, d, y; ...)` | Format fields as text, without checking them. The frame `f` is a character: `'u'`, `'s'` or `'w'`. |
| `string(x)`, `print(x)` | Format any of the types |
| `isoString(x)` | ISO 8601 text of a `UTCDatetime` or `LocalDatetime` |
| `totalSeconds(x)` | The seconds in a `TAIRelDatetime`, as a `Float64` |
| `uncertaintySeconds(x)` | The seconds of uncertainty on each side of a `UTCDatetime` or `LocalDatetime` |
| `year(x)`, `month(x)`, `day(x)`, `hour(x)`, `minute(x)`, `second(x)`, `dayofweek(x)`, `dayname(x)`, `monthname(x)`, `dayofyear(x)` | The parts of a date or time, with `using Dates`. Monday is 1. |
| `DateTime(x)`, `Date(x)` | Convert to the types of `Dates` |
| `a:step:b` | A range of times. The step is a `TAIRelDatetime` or a `RelCalCoords`. |
| `abs(x)` | The absolute value of a `TAIRelDatetime` or `UTCOffset` |
| `DatetimeError`, `InvalidDatetimeError`, `SkippedTimeError`, `RepeatedTimeError`, `DateRangeError` | The [exceptions](#errors-3) |
| `LDOM`, `NDONM`, `EOMError` | The end of month conventions |
| `libraryVersion()`, `timeZoneVersion()`, `lastLeapSecond()` | What the C library has, such as `2.3.0`, `2026f` and a `DateCoords` |

These are not exported, so write `UltimateDatetime.` before them:

| Function | Purpose |
|---|---|
| `getNano(x)`, `getAtto(x)` | Nanoseconds and attoseconds of a `UTCDatetime` or `LocalDatetime` |
| `dayOfYear(x)` | Day of the year of a `DateCoords` |
| `showWithCalendar(x, UInt32(cal))` | Print a `UTCDatetime` on a calendar |
| `checkDatetimeElements(; ...)` | The [error code](#appendix-g-error-codes) that these fields would give, or 0. It takes the arguments of `UTCDatetime`. |
| `translateFromUniversal(x, zone, frame)` | Change a `LocalCalCoordsDT` from universal time |
| `julianUntil(cal, zone_index, frame)`, `gregorianFrom(cal, zone_index, frame)` | When a zone's Julian dates end and Gregorian dates begin. These are for the library's own use. |

### Operators

| Operators | For |
|---|---|
| `+`, `-` | Dates and times, lengths of time, `RelCalCoords` and `UTCOffset`: see [Arithmetic](#7-arithmetic) |
| `*`, `/` | `TAIRelDatetime` and `UncertainFloat64`. Also a whole number times a `RelCalCoords`. |
| `==`, `!=`, `<`, `<=`, `>`, `>=`, alone or with `′` or `″`, and `==‴`, `!=‴` | The 20 [comparisons](#8-comparisons), for `UTCDatetime`, `LocalDatetime` and `UncertainFloat64` |
| `==`, `!=`, `<`, `<=`, `>`, `>=` | Ordinary comparisons, for the other types |

---

## Appendix E. Python reference

`implementation` is `"compiled"` or `"ctypes"`: see [The two versions](#the-two-versions).

In place of `...`, name any of the arguments in [Dates and times](#dates-and-times-4). `help(UTCDatetime)` also shows them.

### Create a `UTCDatetime`

| Use | What it does |
|---|---|
| `UTCDatetime(2019, 7, 23, ...)` | Create from the year, month, day, hour, minute, second, nanosecond and attosecond |
| `UTCDatetime.from_text(text, future_adjust=...)` | Create from [text](#dates-in-text) |
| `UTCDatetime.from_unix(value, unit=Precision.SECOND, ...)` | Create from a [Unix time](#other-counts-of-time). The unit can also be `MILLISECOND`, `MICROSECOND` or `NANOSECOND`. |
| `UTCDatetime.from_julian_date(date, fraction=None, ...)` | Create from a Julian date, to the nearest millisecond, or nanosecond with a fraction to add |
| `UTCDatetime.from_gps(week, seconds=0, ...)` | Create from a GPS time |
| `UTCDatetime.from_day_fraction(year, month, day, fraction, ...)` | Create from a fraction of a day |
| `UTCDatetime.from_second_fraction(year, month, day, hour, minute, seconds, ...)` | Create from seconds with a fraction |
| `UTCDatetime.from_cal_coords(cal, ...)` | Create from a `CalCoords`, as a time in UTC |
| `UTCDatetime.from_tai(attoseconds, ...)` | Create from a TAI count |
| `UTCDatetime.from_datetime(t, ...)` | Create from a `datetime.datetime` |
| `UTCDatetime.now(precision=..., uncertainty=...)` | The computer's clock |

### Create a `LocalDatetime`

| Use | What it does |
|---|---|
| `LocalDatetime(2019, 7, 23, 10, zone=zone, ...)` | Create from a date and time in a zone |
| `LocalDatetime.from_text(text, zone=None, future_adjust=...)` | Create from [text](#dates-in-text). `zone` is for text that has no time zone. |
| `u.to_zone(zone, frame=..., calendar=..., future_adjust=...)` | Create from a `UTCDatetime` |
| `LocalDatetime.from_datetime(t, zone=zone, ...)` | Create from a `datetime.datetime` |
| `LocalDatetime.now(zone, ...)` | The computer's clock |

### Read a `UTCDatetime` or `LocalDatetime`

| Use | What it does |
|---|---|
| `x.year`, `x.month`, `x.day`, `x.hour`, `x.minute`, `x.second`, `x.nanosecond`, `x.attosecond` | Date and time |
| `x.precision`, `x.uncertainty`, `x.uncertainty_seconds()` | Precision, uncertainty in units of it, and uncertainty in seconds |
| `x.future_adjust` | What adjusting keeps |
| `x.tai` | TAI count since the Big Bang |
| `x.zone`, `x.frame` | Time zone and frame (`LocalDatetime`) |
| `x.calendar` | Calendar (`LocalDatetime`) |
| `x.occurrence` | Which of two repeated times it is (`LocalDatetime`) |
| `x.daylight_saving_minutes` | Minutes of daylight saving (`LocalDatetime`) |
| `x.utc_offset` | Difference from UTC (`LocalDatetime`) |

### Convert a `UTCDatetime` or `LocalDatetime`

| Use | What it does |
|---|---|
| `x.to_zone(zone, frame=None)` | Another time zone |
| `x.to_frame(frame)` | Another frame |
| `x.to_utc()` | UTC |
| `x.cal_coords` | The date and time without the zone |
| `x.date` | The date (`LocalDatetime`) |
| `x.to_datetime()` | A `datetime.datetime` |
| `x.to_iso()` | ISO 8601 text |
| `x.next_clock_change()`, `x.previous_clock_change()` | When the clocks [next change](#the-next-clock-change), or last changed, or `None` (`LocalDatetime`) |
| `x.zone_abbreviation` | [What the clocks are called](#abbreviations), such as `EST` (`LocalDatetime`) |
| `x.to_unix(unit=Precision.SECOND)`, `x.to_julian_date()`, `x.to_gps()` | [Other counts of time](#other-counts-of-time). `to_gps` gives the week and the seconds. |
| `x.round_to(unit, count=1)`, `x.round_down(unit, count=1)`, `x.round_up(unit, count=1)` | [Round](#rounding) to a unit, such as `Precision.HOUR` |
| `x.adjust()` | Update a saved value |

### `TAIRelDatetime`

| Use | What it does |
|---|---|
| `TAIRelDatetime(days, hours, ..., precision=..., uncertainty=...)` | Create from days, hours, minutes, seconds, nanoseconds and attoseconds |
| `TAIRelDatetime.from_seconds(n, ...)`, `from_days(n, ...)` | Create from seconds or days with a fraction |
| `TAIRelDatetime.from_text(text)` | Create from [text](#lengths-of-time-in-text) |
| `TAIRelDatetime.from_timedelta(d, ...)` | Create from a `datetime.timedelta` |
| `r.to_timedelta()` | Convert to a `datetime.timedelta` |
| `r.total_seconds()` | Seconds, as a floating point number |
| `r.total_attoseconds` | The exact length |
| `r.precision`, `r.uncertainty`, `r.uncertainty_seconds()` | Precision and uncertainty |
| `abs(r)` | Absolute value |

### `RelCalCoords`

| Use | What it does |
|---|---|
| `RelCalCoords(years, months, ..., precision=..., uncertainty=..., end_of_month=...)` | Create from years, months, days, hours, minutes, seconds, nanoseconds and attoseconds |
| `RelCalCoords.from_text(text)` | Create from [text](#lengths-of-time-in-text) |
| `c.years`, `c.months`, `c.days`, `c.hours`, `c.minutes`, `c.seconds`, `c.nanoseconds`, `c.attoseconds`, `c.precision`, `c.uncertainty`, `c.end_of_month` | Read it |

### `DateCoords` and `CalCoords`

| Use | What it does |
|---|---|
| `DateCoords(year, month, day, calendar=...)` | Create a `DateCoords` |
| `DateCoords.from_day_of_year(year, day, calendar=...)` | Create from the day of the year |
| `DateCoords.from_weekday_rule(year, month, week, weekday, after=1, calendar=...)` | Create from a [weekday rule](#weekday-rules) |
| `DateCoords.from_date(d)` | Create from a `datetime.date` |
| `CalCoords(2019, 7, 23, 10, ..., calendar=...)`, `CalCoords.from_date(date, hour, ...)` | Create a `CalCoords` |
| `d.year`, `d.month`, `d.day`, `d.calendar`, `d.day_of_week`, `d.day_of_year` | Read a `DateCoords` |
| `c.date`, `c.calendar` | Read a `CalCoords`: the same as a `UTCDatetime`, and |
| `x.to_calendar(calendar)`, `x.to_gregorian()`, `x.to_julian()` | The same day on another calendar |
| `d.to_date()` | Convert to a `datetime.date` |

### `LocalCalCoordsDT` and `UTCOffset`

| Use | What it does |
|---|---|
| `LocalCalCoordsDT(2019, 7, 23, 10, zone=zone, ...)`, `LocalCalCoordsDT.from_cal_coords(cal, zone=zone, ...)` | Create a `LocalCalCoordsDT` |
| `x.to_local_cal_coords()`, `l.to_local_datetime(precision=..., uncertainty=...)` | Convert to and from a `LocalDatetime` |
| `UTCOffset(hours, minutes, seconds, hundredths, kind=...)` | Create a `UTCOffset`. The kinds are `u-s`, `s-w`, `u-w` and their opposites. |
| `o.total_seconds()`, `o.kind` | Read a `UTCOffset` |

### Uncertain numbers

| Use | What it does |
|---|---|
| `UncertainFloat(value, precision=..., uncertainty=...)` | Create one |
| `u.value`, `u.precision`, `u.uncertainty`, `u.error` | Read it. The error is the uncertainty as a number. |

### Operators and comparisons

The operators are `+`, `-`, `*`, `/`, `==`, `!=`, `<`, `<=`, `>` and `>=`: see [Arithmetic](#7-arithmetic) and [What == means](#what--means).

The 20 [comparisons](#8-comparisons) are used like `a.can_equal(b)`:

`must_equal`, `may_not_equal`, `is_equal_midpoint`, `is_not_equal_midpoint`, `can_equal`, `cannot_equal`, `is_equal_range`, `is_not_equal_range`, `must_be_greater`, `is_greater_midpoint`, `can_be_greater`, `must_be_less`, `is_less_midpoint`, `can_be_less`, `must_be_greater_or_equal`, `is_greater_or_equal_midpoint`, `may_be_greater_or_equal`, `must_be_less_or_equal`, `is_less_or_equal_midpoint`, `may_be_less_or_equal`.

### Names for numbers

| Name | Values |
|---|---|
| `Precision` | `EXACT`, `GIGAYEAR`, `MEGAYEAR`, `MILLENNIUM`, `CENTURY`, `DECADE`, `YEAR`, `MONTH`, `DAY`, `HOUR`, `MINUTE`, `SECOND`, `MILLISECOND`, `MICROSECOND`, `NANOSECOND`, `PICOSECOND`, `FEMTOSECOND`, `ATTOSECOND`, or a number |
| `Calendar` | `GREGORIAN`, `JULIAN`, `SWEDISH`, `BRITAIN`, `RUSSIA`, `GREECE`, or a number such as `17520902` |
| `Frame` | `UNIVERSAL`, `STANDARD`, `WALL` |
| `Occurrence` | `FIRST`, `SECOND` |
| `FutureAdjust` | `KEEP_TIME`, `KEEP_INSTANT` |
| `EndOfMonth` | `LDOM`, `NDONM`, `ERROR`. `LDOM` and `NDONM` can be used alone. |
| `Weekday` | `SUNDAY` to `SATURDAY`. `LAST` is the last week, in a weekday rule. |

### Everything else

| Use | What it does |
|---|---|
| `str(x)`, `u.format(calendar)` | Text. A `UTCDatetime` can be shown on any calendar. |
| `x.to_bytes()`, `LocalDatetime.from_bytes(data)` | Save and load. `pickle` works too. |
| `library_version`, `time_zone_version`, `last_leap_second` | What the C library has, such as `2.3.0`, `2026f` and a `DateCoords` |
| `x.sort_key` | Sorts by midpoint: `sorted(times, key=lambda t: t.sort_key)` |
| `a.calendar_difference(b)` | `a - b` [on the calendar](#the-time-between-two-dates-on-the-calendar), as a `RelCalCoords`. Either can be a `UTCDatetime` or a `LocalDatetime`. |
| `common_range(a, b, ...)` | [The earliest and latest times](#do-uncertain-times-agree) that they have in common, or `None` |
| `a.probability_before(b)` | [The probability](#how-likely-is-one-time-before-another) that `a` is before `b` |
| `time_zones(older_names=False)` | The names of the time zones |
| `error.code` | The [error code](#appendix-g-error-codes) of a `DatetimeError`, as an `ErrorCode` |
| `SkippedTimeError`, `RepeatedTimeError`, `DateRangeError` | Kinds of `DatetimeError` |

### Arrays

These are in `ultimate_datetime.arrays`: see [NumPy arrays](#numpy-arrays).

| Array | Of |
|---|---|
| `UTCDatetimeArray` | `UTCDatetime` |
| `LocalDatetimeArray` | `LocalDatetime` |
| `TAIRelDatetimeArray` | `TAIRelDatetime` |
| `RelCalCoordsArray` | `RelCalCoords` |

They have most of the members above, with the same names, arguments and operators. They do not have `tai`, `future_adjust`, `utc_offset`, `cal_coords`, `format`, `sort_key` or `now`, and a `RelCalCoordsArray` only has a precision and an uncertainty to read. Use `a[i]` for a single value that has everything. These are only for arrays:

| Use | What it does |
|---|---|
| `UTCDatetimeArray.from_datetime64(values, ...)` | Create from NumPy's dates, which are in UTC |
| `LocalDatetimeArray.from_datetime64(values, zone=zone, ...)` | Create from NumPy's dates, which are local times |
| `a.to_datetime64(unit="us")` | NumPy's dates. For a `LocalDatetimeArray`, the local times. |
| `TAIRelDatetimeArray.from_timedelta64(values, ...)`, `a.to_timedelta64(unit="us")` | NumPy's lengths of time |
| `UTCDatetimeArray.from_values(values)` | Create from a list of single values |
| `a.to_strings()` | The text of each value |
| `a.argsort()` | The positions that sort by midpoint |
| `a.calendar_difference(b)` | A `RelCalCoordsArray`. `b` can be an array or one value. |
| `a.shape`, `a.size`, `a.reshape(shape)`, `len(a)`, `a[i]` | As in NumPy |
| `a.data`, `UTCDatetimeArray.from_data(data)` | The C structures, to save or join |
| `error.positions` | Which elements are not valid, counting from 0 through the whole array |

---

## Appendix F. R reference

Every function works on vectors. In place of `...`, name any of the arguments in [Dates and times](#dates-and-times-5).

### Create a `utc_datetime`

| Use | What it does |
|---|---|
| `utc_datetime(2019, 7, 23, ...)` | Create from the year, month, day, hour, minute, second, nanosecond and attosecond |
| `utc_from_text(text, future_adjust)` | Create from [text](#dates-in-text) |
| `utc_from_unix(value, unit, ...)` | Create from a [Unix time](#other-counts-of-time). The unit is `"second"`, `"millisecond"` or `"microsecond"`. |
| `utc_from_julian_date(date, fraction, ...)` | Create from a Julian date, to the nearest millisecond, or nanosecond with a fraction to add |
| `utc_from_gps(week, seconds, ...)` | Create from a GPS time |
| `utc_from_day_fraction(year, month, day, fraction, ...)` | Create from a fraction of a day |
| `utc_from_second_fraction(year, month, day, hour, minute, second, ...)` | Create from seconds with a fraction |
| `as_utc(cal, precision, uncertainty)` | Create from a `cal_coords`, as a time in UTC |
| `as_utc(t, precision, uncertainty)` | Create from a `POSIXct` |
| `utc_now(precision, uncertainty)` | The computer's clock |

### Create a `local_datetime`

| Use | What it does |
|---|---|
| `local_datetime(2019, 7, 23, 10, zone = zone, ...)` | Create from a date and time in a zone |
| `local_from_text(text, zone, future_adjust)` | Create from [text](#dates-in-text). `zone` is for text that has no time zone. |
| `to_zone(u, zone, frame, calendar)` | Create from a `utc_datetime` |
| `local_now(zone, precision, uncertainty)` | The computer's clock |

### Read a `utc_datetime` or `local_datetime`

| Use | What it does |
|---|---|
| `x$year`, `x$month`, `x$day`, `x$hour`, `x$minute`, `x$second`, `x$nanosecond`, `x$attosecond` | Date and time |
| `x$precision`, `x$uncertainty`, `x$uncertainty_seconds` | Precision, uncertainty in units of it, and uncertainty in seconds |
| `x$future_adjust` | What adjusting keeps |
| `x$tai_gigaseconds`, `x$tai_seconds`, `x$tai_nanoseconds`, `x$tai_attoseconds` | TAI count since the Big Bang |
| `x$zone`, `x$frame` | Time zone and frame (`local_datetime`) |
| `x$calendar` | Calendar (`local_datetime`) |
| `x$occurrence` | Which of two repeated times it is (`local_datetime`) |
| `x$daylight_saving_minutes` | Minutes of daylight saving (`local_datetime`) |
| `utc_offset_of(x)` | Difference from UTC (`local_datetime`) |
| `fields(x)` | Every field, as a data frame |

### Convert a `utc_datetime` or `local_datetime`

| Use | What it does |
|---|---|
| `to_zone(x, zone, frame)` | Another time zone |
| `to_frame(x, frame)` | Another frame |
| `as_utc(x)` | UTC |
| `as_cal_coords(x)` | The date and time without the zone |
| `as_date_coords(x)` | The date (`local_datetime`) |
| `as.POSIXct(x)` | A `POSIXct` |
| `to_iso(x)` | ISO 8601 text |
| `next_clock_change(x)`, `previous_clock_change(x)` | When the clocks [next change](#the-next-clock-change), or last changed, or `NA` (`local_datetime`) |
| `zone_abbreviation(x)` | [What the clocks are called](#abbreviations), such as `EST` (`local_datetime`) |
| `to_unix(x, unit)`, `to_julian_date(x)`, `to_gps(x)` | [Other counts of time](#other-counts-of-time). `to_gps` gives a data frame with `week` and `seconds`. |
| `round_to(x, unit, count)`, `round_down(x, unit, count)`, `round_up(x, unit, count)` | [Round](#rounding) to a unit, such as `"hour"` |
| `adjust(x)` | Update a saved value |

### `tai_rel_datetime`

| Use | What it does |
|---|---|
| `tai_rel_datetime(days, hours, ..., precision, uncertainty)` | Create from days, hours, minutes, seconds, nanoseconds and attoseconds |
| `rel_from_seconds(n, ...)`, `rel_from_days(n, ...)` | Create from seconds or days with a fraction |
| `rel_from_text(text)` | Create from [text](#lengths-of-time-in-text) |
| `as_difftime(r)` | Convert to a `difftime` |
| `r$total_seconds` | Seconds, as a floating point number |
| `r$is_negative`, `r$gigaseconds`, `r$seconds`, `r$nanoseconds`, `r$attoseconds` | The exact length |
| `r$precision`, `r$uncertainty`, `r$uncertainty_seconds` | Precision and uncertainty |
| `abs(r)` | Absolute value |

### `rel_cal_coords`

| Use | What it does |
|---|---|
| `rel_cal_coords(years, months, ..., precision, uncertainty, end_of_month)` | Create from years, months, days, hours, minutes, seconds, nanoseconds and attoseconds |
| `rel_cal_from_text(text)` | Create from [text](#lengths-of-time-in-text) |
| `c$years`, `c$months`, `c$days`, `c$hours`, `c$minutes`, `c$seconds`, `c$nanoseconds`, `c$attoseconds`, `c$precision`, `c$uncertainty`, `c$end_of_month` | Read it |

### `date_coords` and `cal_coords`

| Use | What it does |
|---|---|
| `date_coords(year, month, day, calendar)` | Create a `date_coords` |
| `date_from_day_of_year(year, day, calendar)` | Create from the day of the year |
| `date_from_weekday_rule(year, month, week, weekday, after, calendar)` | Create from a [weekday rule](#weekday-rules) |
| `as_date_coords(d)` | Create from a `Date` |
| `cal_coords(2019, 7, 23, 10, ..., calendar)` | Create a `cal_coords` |
| `d$year`, `d$month`, `d$day`, `d$calendar`, `d$day_of_week`, `d$day_of_year` | Read a `date_coords` |
| `as_date_coords(c)`, `c$calendar` | Read a `cal_coords`: the same as a `utc_datetime`, and |
| `to_calendar(x, calendar)`, `to_gregorian(x)`, `to_julian(x)` | The same day on another calendar |
| `as.Date(d)` | Convert to a `Date` |

### `local_cal_coords` and `utc_offset`

| Use | What it does |
|---|---|
| `local_cal_coords(2019, 7, 23, 10, zone = zone, ...)` | Create a `local_cal_coords` |
| `as_local_cal_coords(x)`, `as_local_datetime(l, precision, uncertainty)` | Convert to and from a `local_datetime` |
| `utc_offset(hours, minutes, seconds, hundredths, kind)` | Create a `utc_offset`. The kinds are `u-s`, `s-w`, `u-w` and their opposites. |
| `o$total_seconds` | Read a `utc_offset` |

### Uncertain numbers

| Use | What it does |
|---|---|
| `uncertain(value, precision, uncertainty)` | Create one |
| `u$value`, `u$precision`, `u$uncertainty`, `u$error` | Read it. The error is the uncertainty as a number. |

### Operators and comparisons

The operators are `+`, `-`, `*`, `/`, `==`, `!=`, `<`, `<=`, `>` and `>=`: see [Arithmetic](#7-arithmetic) and [What == means](#what--means).

`calendar_difference(a, b)` is `a - b` [on the calendar](#the-time-between-two-dates-on-the-calendar), as a `rel_cal_coords`.

The 20 [comparisons](#8-comparisons) are used like `can_equal(a, b)`:

`must_equal`, `may_not_equal`, `is_equal_midpoint`, `is_not_equal_midpoint`, `can_equal`, `cannot_equal`, `is_equal_range`, `is_not_equal_range`, `must_be_greater`, `is_greater_midpoint`, `can_be_greater`, `must_be_less`, `is_less_midpoint`, `can_be_less`, `must_be_greater_or_equal`, `is_greater_or_equal_midpoint`, `may_be_greater_or_equal`, `must_be_less_or_equal`, `is_less_or_equal_midpoint`, `may_be_less_or_equal`.

### Names for numbers

| Argument | Values |
|---|---|
| `precision` | `"exact"`, `"gigayear"`, `"megayear"`, `"millennium"`, `"century"`, `"decade"`, `"year"`, `"month"`, `"day"`, `"hour"`, `"minute"`, `"second"`, `"millisecond"`, `"microsecond"`, `"nanosecond"`, `"picosecond"`, `"femtosecond"`, `"attosecond"`, or a number |
| `calendar` | `"gregorian"`, `"julian"`, `"swedish"`, `"britain"`, `"russia"`, `"greece"`, or a number such as 17520902 |
| `frame` | `"universal"`, `"standard"`, `"wall"` |
| `future_adjust` | `"time"`, `"instant"` |
| `end_of_month` | `"LDOM"`, `"NDONM"`, `"error"` |
| `weekday`, `week` | `"sunday"` to `"saturday"`, or 0 to 6. The week is 1 to 5, or `"last"`. |

### Everything else

| Use | What it does |
|---|---|
| `format(x)`, `format(u, calendar = "julian")` | Text. A `utc_datetime` can be shown on any calendar. |
| `sort(x)`, `order(x)`, `min(x)`, `max(x)`, `range(x)` | Use the midpoints |
| `common_range(...)` | [The earliest and latest times](#do-uncertain-times-agree) that all of the values have in common, or `NA` |
| `probability_before(x, y)` | [The probability](#how-likely-is-one-time-before-another) that `x` is before `y` |
| `unique(x)`, `duplicated(x)`, `match(x, y)`, `x %in% y` | The same meaning as `==` |
| `x[i]`, `x[i] <- y`, `c(x, y)`, `rep(x, n)`, `rev(x)`, `is.na(x)`, `head(x)`, `length(x)`, `data.frame(x)` | As for any vector |
| `time_zones(older_names = FALSE)` | The names of the time zones |
| `library_version()`, `time_zone_version()`, `last_leap_second()` | What the C library has, such as `2.3.0`, `2026f` and a `date_coords` |
| `e$code` | The [error code](#appendix-g-error-codes) of a `datetime_error` |

---

## Appendix G. Error codes

These are the same in every language. C, C++, C# and Python have names for them, and R gives the number. Julia prints the reason instead. To get the number in Julia, for the fields of a `UTCDatetime`, use `UltimateDatetime.checkDatetimeElements`: with `y=2019, m=13`, it gives `0x0008`.

In C, they are the values of `taiInit`, `ldtInit`, `lccInit`, `ccInit`, `dateInit` and `timeInit`. More than one can be set.

| Code | C name | Usual cause |
|---|---|---|
| `0x0001` | `NegativeTime` | Before the Big Bang |
| `0x0002` | `TimeGtMax` | After the year 99,999,999,999 |
| `0x0003` | `UnreadableText` | [Text](#dates-in-text) that is not a date and time. A date can't have both of the errors above. |
| `0x0004` | `InvalidYear` | A year of a billion or more, or `gigayear` and `year` with different signs |
| `0x0008` | `InvalidMonth` | Not 1 to 12 |
| `0x0010` | `InvalidDayOfMonth` | No such day, or skipped by a calendar change |
| `0x0020` | `InvalidCalendar` | Not 0, 1, 2 or a real date from 15821004 to 41000228 |
| `0x0040` | `HourMinSecGtMax` | Hour over 23, minute over 59 or second over 60 |
| `0x0080` | `NanoGtMax` | 10⁹ or more nanoseconds |
| `0x0100` | `AttoGtMax` | 10⁹ or more attoseconds |
| `0x0200` | `NotALeapSecond` | Second 60 where there was no leap second |
| `0x0400` | `InvalidPrecision` | A precision or uncertainty outside the [table](#the-numbers) |
| `0x0800` | `InvalidFutureAdjust` | `futureAdjust` over 2, or 0 for a date after 2016 |
| `0x1000` | `InvalidTimeZone` | The zone name is unknown or blank |
| `0x2000` | `InvalidTimeFrame` | Not 0, 1 or 2 |
| `0x4000` | `InvalidDatetime` | The clocks skipped this time |
| `0x8000` | `MissingBOrA` | The time was repeated, and you didn't say which |

For `relInit` and `rccInit`:

| Code | C name | Usual cause |
|---|---|---|
| `0x01` | `RelTimeGtMax` | Longer than the whole range of dates, or a difference between invalid values |
| `0x02` | `DaysGtMax` | 10⁹ or more days |
| `0x03` | `UnreadableLength` | [Text](#lengths-of-time-in-text) that is not a length of time. In the other languages, this has the same name as for a date. |
| `0x04`, `0x08`, `0x10` | `HoursGtMax`, `MinutesGtMax`, `SecondsGtMax` | Over 23, 59 or 59 |
| `0x20` | `NanosGtMax` | 10⁹ or more nanoseconds |
| `0x40` | `AttosGtMax` | 10⁹ or more attoseconds |
| `0x40` | `InvalidEndOfMonth` | For a `RelCalCoords`: not `LDOM`, `NDONM` or `EOMError` |
| `0x80` | `InvalidRelPrecision` | A precision or uncertainty outside the table |

For `uOffInit`: `0x01` `OffInvalidIsNegative`, `0x02` `OffDaysGtMax`, `0x04` `OffHoursGtMax`, `0x08` `OffMinutesGtMax`, `0x10` `OffSecondsGtMax`, `0x20` `OffHundredthsGtMax`, `0x40` `OffInvalidType`, and `0x80` `OffInvalidOperation`, for adding offsets that don't connect.

---

## Appendix H. PostgreSQL reference

*t* is a `utc_datetime` or a `local_datetime`, unless it says otherwise.

### Types

| Type | Such as | Bytes |
|---|---|---|
| `tai_datetime` | `2016-12-31 23:59:60.5` | 16 |
| `utc_datetime` | `2019-07-23 10:00 +/- 5 minutes (keep instant)` | 24 |
| `local_datetime` | `2019-07-23 10:00-04:00 America/New_York +/- 5 minutes (standard, Julian to 1752-09-02, keep instant)` | 32 |
| `uncertain_double` | `9.81 +/- 0.05` | 16 |
| `tai_duration` | `90061.5` or `1d 1h 1m 1.5s` | 16 |
| `tai_range` | `[2020-01-01, 2020-02-01)` | |

The options of a `local_datetime` are `keep instant`, a calendar (`Julian`, `Swedish`, or `Julian to` a date), and a [frame](#frames-of-reference) if it is not the wall clock (`standard` or `universal`).

### Create and convert

| Use | What it does |
|---|---|
| `utc_datetime(tai, uncertainty, keep_instant)` | Create from a `tai_datetime`. The uncertainty is text, such as `'5 minutes'`, and `'exact'` if you leave it out. `keep_instant` is true or false. |
| `local_datetime(tai, zone, uncertainty, options)` | The same in a time zone. The options are text, such as `'keep instant, Julian'`. |
| `uncertain_double(value, uncertainty)` | Create from two numbers |
| `to_zone(t, zone)` | The same instant and uncertainty in another time zone |
| `t::tai_datetime`, `t::utc_datetime` | Without the uncertainty, or without the time zone |
| `tai::utc_datetime`, `stamp::tai_datetime`, `tai::timestamptz` | Between instants. *stamp* is a `timestamptz`. |
| `interval::tai_duration`, `number::tai_duration`, `length::numeric`, `length::float8` | Lengths and numbers of seconds. An interval with months or years is an error. |
| `number::uncertain_double`, `x::float8` | Add or remove an uncertainty |
| `from_unix(seconds)`, `from_julian_date(date)`, `from_gps(week, seconds)` | A `tai_datetime` from [another count of time](#other-counts-of-time) |

### Read

| Use | What it gives |
|---|---|
| `tai_part(unit, t)` | The `year`, `month`, `day`, `hour`, `minute` or `second`, as a `numeric`. Also for a `tai_datetime`. The year is negative BC. |
| `time_zone(t)` | The name of the zone of a `local_datetime` |
| `zone_abbreviation(t)` | [What the clocks are called](#abbreviations), such as `EST`, for a `local_datetime` |
| `to_unix(t)`, `to_julian_date(t)`, `gps_week(t)`, `gps_seconds(t)` | [Other counts of time](#other-counts-of-time), also for a `tai_datetime` |
| `uncertainty(t)`, `uncertainty_seconds(t)` | The uncertainty as text, such as `5 minutes`, and as a number |
| `uncertainty(x)` | The uncertainty of an `uncertain_double` |
| `earliest(t)`, `latest(t)` | The limits, as a `tai_datetime` |
| `tai_range(t)` | Both limits, as a `tai_range` that includes them |
| `tai_range(start, end)` | A period from two instants, which does not include the end |
| `probability_before(a, b)` | [The probability](#how-likely-is-one-time-before-another) that `a` is before `b`, which must be the same type |

### Group by time

| Use | What it gives |
|---|---|
| `tai_trunc(unit, t)` | The start of the `year`, `month`, `week`, `day`, `hour`, `minute` or `second`. For a `tai_datetime`, in UTC, or a `local_datetime`, in its zone. |
| `round_to(unit, t, count)`, `round_down(unit, t, count)`, `round_up(unit, t, count)` | [Round](#rounding) to a unit, or to several, such as 15 minutes. Also for a `tai_datetime`. There is no `week`. |
| `tai_bucket(width, t, origin)` | The start of the interval of this length that has the `tai_datetime` in it, counting from the origin, or from 2000 if you leave it out |
| `tai_seconds(t)` | The whole number of TAI seconds since the Big Bang, for TimescaleDB. Also for a `tai_datetime`. |
| `min`, `max` | For every type except `tai_range` |
| `sum` | For `tai_duration` and `uncertain_double` |
| `avg` | For `uncertain_double` |

### Operators

| Operator | For |
|---|---|
| `<`, `<=`, `=`, `>=`, `>`, `<>` | Two values of the same type, by midpoint and then uncertainty |
| time `-` time | A `tai_duration` for two of type `tai_datetime`, or an `uncertain_double`, in seconds, for the others |
| time `+` length, time `-` length | Every type of time and a `tai_duration` |
| `+`, `-` | Two of type `tai_duration`, or a minus sign before one |
| length `*` whole number, length `/` length | A `tai_duration`, or a `float8` |
| `+`, `-`, `*`, `/` | An `uncertain_double` and another, or an ordinary number |
| `@>`, `&&` and [the others for ranges](https://www.postgresql.org/docs/current/functions-range.html) | A `tai_range` contains an instant, or overlaps another |

### Comparisons that consider uncertainty

These are for two of type `utc_datetime`, `local_datetime` or `uncertain_double`, and their meanings are in [Comparisons](#8-comparisons): `must_equal`, `may_not_equal`, `can_equal`, `cannot_equal`, `is_equal_midpoint`, `is_not_equal_midpoint`, `is_equal_range`, `is_not_equal_range`, `must_be_less`, `must_be_less_or_equal`, `must_be_greater`, `must_be_greater_or_equal`, `can_be_less`, `may_be_less_or_equal`, `can_be_greater`, `may_be_greater_or_equal`, `is_less_midpoint`, `is_less_or_equal_midpoint`, `is_greater_midpoint` and `is_greater_or_equal_midpoint`.

### Update stored values

| Use | What it does |
|---|---|
| `needs_adjust(t)` | Whether leap seconds or time zone rules have changed since the value was stored, in a way that matters to it |
| `adjust(t)` | The value for the new rules, with the same date and time, or with `(keep instant)` the same instant |
