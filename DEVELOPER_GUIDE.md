# Ultimate Datetime Developer Guide

This guide explains how Ultimate Datetime works inside, for people who will change it. To use the library, read [MANUAL.md](MANUAL.md) instead.

To get the project, and everything to build and test it with, use the [setup for developers](MANUAL.md#set-it-up-from-the-source).

It describes version 2.3.0. It names functions and files, not line numbers, so that it stays correct for longer. The Python examples and the names are checked by a script: see [Keep this guide correct](#keep-this-guide-correct).

| Document | What it is for |
|---|---|
| `MANUAL.md` | How to use the library, with a reference for each language |
| `DEVELOPER_GUIDE.md` | How it works, why, and how to change it |
| `codebase-analysis-docs/CODEBASE_KNOWLEDGE.md` | The history of defects, fixes and measurements |
| `codebase-analysis-docs/independent/README.md` | How results are compared with other software |
| `packaging/README.md` | How to make a release |
| `Documents/` | The original design notes |

## Contents

1. [Structure](#1-structure)
2. [How values are stored](#2-how-values-are-stored)
3. [The scale of time](#3-the-scale-of-time)
4. [Calendars](#4-calendars)
5. [From a date to ticks](#5-from-a-date-to-ticks)
6. [From ticks to a date](#6-from-ticks-to-a-date)
7. [Leap seconds](#7-leap-seconds)
8. [1958 to 1971](#8-1958-to-1971)
9. [Precision and uncertainty](#9-precision-and-uncertainty)
10. [Arithmetic](#10-arithmetic)
11. [Time zones](#11-time-zones)
12. [The time zone generator](#12-the-time-zone-generator)
13. [Language interfaces](#13-language-interfaces)
14. [PostgreSQL](#14-postgresql)
15. [Tests and checks](#15-tests-and-checks)
16. [Common tasks](#16-common-tasks)
17. [Limits and traps](#17-limits-and-traps)

## 1. Structure

Two C libraries do all of the calculations. Every language interface calls them, so a date has the same answer in every language.

**What calls what, when a program runs:**

```mermaid
flowchart TD
  A["Python, C++, C#, Julia"] -->|call the DLLs| LIB
  B["R, PostgreSQL"] -->|call their own copy| LIB
  subgraph LIB["The C library"]
    LOC["LocalDatetime.c<br>time zones and local times"] -->|calls| UDT["UltimateDatetime.c<br>ticks, UTC, calendars, uncertainty"]
  end
```

Every language calls functions in both files. Python, C++, C# and Julia call them in the two DLLs, `LocalDatetimeDLL` and `UltimateDatetimeDLL`. R and PostgreSQL compile the same C source into their own package, and call them there.

**Where the time zones come from, when the library is built:**

```mermaid
flowchart LR
  IANA["IANA time zone file"] -.->|is read by| GEN["TZFileReader.jl"]
  GEN -.->|writes| HDR["rules.h<br>timezones.h"]
  HDR -.->|are compiled into| LOC["LocalDatetime.c"]
```

The generator only runs when IANA changes the time zones, so the two headers are kept in Git. No program reads them, or the IANA file, when it runs.

| Path | What it has |
|---|---|
| `UltimateDatetimeDLL/` | The core: ticks, UTC, calendars, leap seconds, precision, uncertain numbers |
| `LocalDatetimeDLL/` | Time zones and local times. `rules.h` and `timezones.h` are generated, so never edit them. |
| `TZ Database/` | The IANA data, and the permanent number of each time zone |
| `julia/` | The Julia package |
| `Julia Integration/` | The time zone generator and the JuliaCon demonstration |
| `python/`, `cpp/`, `csharp/`, `r/` | The other language interfaces |
| `postgres/` | The PostgreSQL extension |
| `demos/` | Demonstrations that share one set of web pages |
| `Ultimate Datetime/` | The C test program, `main.c`, its input and its expected output |
| `codebase-analysis-docs/` | Checks, comparisons and notes |
| `packaging/` | Scripts that make the downloads and the PDF of the manual |
| `.github/workflows/` | The automatic tests |

**Build order.** `LocalDatetimeDLL` uses `UltimateDatetimeDLL`, so the core must be built first, and loaded first. `Ultimate Datetime.sln` does this on Windows, and puts the result in `x64/Release`. `sh build.sh` does it on Linux and macOS, and puts it in `build`.

**Style of the C interface.** Functions take structures by value and return new ones. Nothing is allocated for the caller to free, and nothing is changed in place. Two kinds of function are different: those that format text write into a buffer that the caller supplies, or return a buffer that belongs to the thread.

**Errors.** C has no exceptions, so each structure has a field for errors, such as `taiInit` or `ldtInit`. Zero means valid. Otherwise each bit is a reason, listed beside `ccInit` in `UltimateDatetime.h`. Most functions return an invalid input unchanged, so an error passes through a chain of calls to the end.

## 2. How values are stored

Sizes are those of the normal build, which has 64-bit ticks.

| Type | Bytes | What it is |
|---|---|---|
| `TAITicks` | 16 | A count of time since the start of the scale |
| `TAIRelTicks` | 16 | A difference between two counts |
| `UTCDatetime` | 40 | Calendar fields, precision, uncertainty and ticks |
| `LocalDatetime` | 48 | The same in a time zone, on any calendar |
| `TAIRelDatetime` | 40 | A length of time in days, hours, minutes and seconds, with its ticks |
| `RelCalCoords` | 32 | A calendar period, such as 1 year and 2 months |
| `DateCoords` | 20 | A date on a calendar |
| `CalCoords` | 40 | A date and time of day, without ticks |
| `LocalCalCoordsDT` | 88 | A `CalCoords` in a time zone, with the results of the zone lookup |
| `UTCOffset` | 8 | An offset between universal, standard and wall clock time |
| `UncertainDouble` | 24 | A number with a precision and an uncertainty |

### Ticks

A tick is an attosecond, 10^-18 second. `TAITicks` has two 64-bit integers: whole `seconds`, and `attoseconds` from 0 to 10^18 - 1. Splitting them keeps the arithmetic simple, since one 64-bit number can't count attoseconds for more than about 18 seconds.

If `Ticks64` is not defined in `UltimateDatetime.h`, ticks are four 32-bit integers: gigaseconds, seconds, nanoseconds and attoseconds. Most functions on ticks have a version for each, such as `diffTicks64` and `diffTicks32`, and one without a number that calls the right one. Always call the one without a number. The language interfaces except Julia's only work with 64 bits.

### Negative differences

`TAIRelTicks` has the same unsigned fields, so it has no place for a sign. A negative value has 10^18 added to its attoseconds:

| Value | `seconds` | `attoseconds` |
|---|---|---|
| +0.5 s | 0 | 500,000,000,000,000,000 |
| -0.5 s | 0 | 1,500,000,000,000,000,000 |

This needs no extra byte, and 64 bits have room for it. It also means that **you must never compare or add the raw fields**. Use `isLessRelTicks`, `addRelTicks` and the others, which allow for the sign. `isNegativeRelTicks` tests it, and `negateRelTicks` changes it. Zero is never negative, so that there is only one zero.

```python
>>> from ultimate_datetime import *
>>> half = TAIRelDatetime.from_seconds(-0.5)
>>> half._c.relTicks.seconds, half._c.relTicks.attoseconds
(0, 1500000000000000000)
```

### Years

`year` has 32 bits, which is not enough for 100 billion, so billions of years are in `gigayear`. Both parts have the same sign. Year 0 is 1 BCE and year -1 is 2 BCE, which makes the leap year rules work without a special case.

### `UTCDatetime`

It has both the calendar fields and the ticks. Keeping both makes the common operations fast: comparing and subtracting only use the ticks, and displaying uses the fields. Nanoseconds and attoseconds are not stored as fields, since they are easy to get from the ticks with `getUTCNanosecond` and `getUTCAttosecond`.

The fields and ticks can disagree in one case: when a leap second is added to the library after a value was saved. `adjustUTCDatetime` repairs it. See [Leap seconds](#7-leap-seconds).

### `LocalDatetime`

This adds the calendar, the minutes of daylight saving, and `tzFields`, which packs the rest into 32 bits:

| Bits | Contents |
|---|---|
| 0-8 | Permanent number of the time zone. 511 means none. |
| 9-15 | Index of the time zone period |
| 16-17 | Frame: 0 universal, 1 standard, 2 wall clock |
| 18 | The time is repeated in standard time |
| 19 | The time is repeated in wall clock time |
| 20 | It is the first of the two |
| 21-22 | `futureAdjust`: what to keep after an update |
| 23-29 | Hundredths of a second in the offset from UTC |
| 30 | Just before UTC was set back in 1961 or 1968 |
| 31 | Not used |

Two of these are easy to misuse:

- **The zone number is permanent, and the period index is not.** Updating the time zones can change the periods. So the functions find the local time again from the ticks and the zone number, and do not trust a stored period.
- **The limits are real.** Nine bits allow 511 time zones, and 440 numbers are used. Seven bits allow 128 periods, and Gaza already needs more than 100.

```python
>>> t = LocalDatetime(2024, 11, 3, 1, 30, zone="America/New_York", occurrence=1)
>>> fields = t._c.tzFields
>>> {"zone": fields & 511, "period": fields >> 9 & 127, "frame": fields >> 16 & 3, "repeated": fields >> 19 & 1, "first": fields >> 20 & 1}
{'zone': 150, 'period': 18, 'frame': 2, 'repeated': 1, 'first': 1}
```

## 3. The scale of time

Everything is measured on one scale: International Atomic Time (TAI), extended back to the Big Bang. TAI has no leap seconds and no gaps, so a difference is a simple subtraction.

### Where it starts

Nobody knows the age of the universe to the second, so the start is chosen for convenience, within the range that was accepted in 2014. Tick 0 is exactly 5.05 x 10^12 days before the start of the Julian Day count. That number has few digits that are not zero, so **the last digits of a count match the Julian Day number**, which is easy to check by hand.

For any time, ignoring leap seconds and the changes of 1958 to 1971:

```text
seconds = 436,320,000,000,000,000 + 86,400 x Julian Day
```

For example, noon on 1 January 2000 is Julian Day 2,451,545. TAI was 32 seconds ahead of UTC.

```python
>>> noon = UTCDatetime(2000, 1, 1, 12)
>>> noon._c.tai.seconds
436320211813488032
>>> 436_320_000_000_000_000 + 86_400 * 2_451_545 + 32
436320211813488032
```

Use this to check any result that looks wrong. It needs none of the library's code.

### The periods

The relation between UTC and TAI has changed over time, so the code divides history into periods. Their boundaries are constants in `UltimateDatetime.h`.

| Period | Constant at its start | How UTC is found |
|---|---|---|
| From noon on 25 December 13,826,151,189 BCE | `Creation` | 86,400 seconds in a day, for the 6.5 days to the end of that year |
| To 4713 BCE | `Prehistoric` | Julian calendar, 86,400 seconds in a day |
| To 4 October 1582 | `Julian` | The same |
| From 15 October 1582 | `Gregorian` | Gregorian calendar, 86,400 seconds in a day |
| From 1958 | `EarlyAtomic` | A slightly longer second. There was no official UTC. |
| From 1961 | `EarlyUTCAdj` | The published formula, with jumps |
| From 1972 | `LeapSecond` | SI seconds, with leap seconds |
| From 2400 | `PostLeapSecond` | SI seconds. No leap seconds after the last known one. |

`Julian` is midnight on 1 January 4713 BCE. `EarlyUTC` is the start of 1961 before the offset of 1.422818 seconds is added, and `EarlyUTCAdj` is after.

**Why 2400?** The Gregorian calendar repeats every 400 years. The calculation is simpler for whole cycles without leap seconds, and nobody will know of a leap second in 2400 for a long time.

**The end.** `EndOfTime` is the last attosecond of the year 99,999,999,999. A calculation that goes past it returns `EndOfTimePlus`, which the next function reports as `TimeGtMax`. Going before the start gives tick 0 from `addRelTicksToTicks`, so functions that return a date first call `isSumBeforeCreation`, and report `NegativeTime`.

## 4. Calendars

### Calendar codes

| Code | Calendar |
|---|---|
| 0 | Julian to 4 October 1582, then Gregorian from 15 October. UTC uses this. |
| 1 | Julian forever |
| 2 | Swedish |
| `yyyymmdd` | Julian until this date, then Gregorian. Britain is 17520902. |

Any date from 4 October 1582 to 28 February 4100 can be the last Julian date. `lastJulianDate` reads it from the code, `numDaysToSkip` gives the days that were skipped, and `firstGregorianDate` the date after the gap. The number skipped is 10, and grows by one in each century year that is not a leap year in the Gregorian calendar: 11 from March 1700, 12 from March 1800, and 13 from March 1900.

### Leap years

`numLeapDays` returns the number of leap days in a year, not just yes or no, because Sweden had two in 1712, with a 30 February. The rules in order are:

1. Before 1700, or on the Julian calendar: every fourth year. No calendar differs before 1700, as that is the first century year after 1582 that the Gregorian calendar skipped.
2. Calendar 0 from 1700, or any calendar after the last possible change: the Gregorian rule.
3. Sweden: none in 1700, two in 1712, and otherwise as shown in the code.
4. Other countries: the Julian rule before the year of the change and the Gregorian rule after it. In the year itself, it depends on whether the change came before or after the leap day.

### Conversion

Most conversions go through the code 0 calendar, which is called UTC Gregorian here.

```mermaid
flowchart LR
  A["Any calendar"] -->|convertToUTCGregorian| G["UTC Gregorian"]
  G -->|convertFromUTCGregorian| B["Any calendar"]
  J["Julian"] -->|julianToUTCGregorian| G
  G -->|uTCGregorianToJulian| J
```

Up to 4 October 1582, both calendars have the same date, so nothing changes. From then to the end of 1599 (Julian), the difference is always 10 days. Later dates are counted:

1. Count the days since the end of 1599 on the calendar that the date is on.
2. Turn the count back into a date on the other calendar: 400-year cycles of 146,097 days, then centuries, then 4-year cycles of 1,461 days, then years.

Billions of years have too many days for 32 bits. So `julianToUTCGregorian` counts only the *extra* days for the largest units. A million Julian years are 7,500 days longer than a million Gregorian ones, and a billion are 7,500,000 days longer.

**Sweden** had its own calendar from 1 March 1700 to 30 February 1712, one day ahead of the Julian. The code moves the date by one day and treats it as Julian.

**Limits.** A Julian date falls behind the Gregorian by about 7.5 days in every 1,000 years. So the last Julian date, `MaxJulianDate`, is in the year 99,997,946,611. It is 1 January 100,000,000,000 on the Gregorian calendar, one day after the last UTC date. Local dates are allowed that extra day, since a local time can be ahead of UTC.

```python
>>> last = DateCoords(1752, 9, 2, calendar=Calendar.BRITAIN)
>>> print(last.to_gregorian())
13-Sep-1752
>>> print(DateCoords(1752, 9, 14, calendar=Calendar.BRITAIN).to_gregorian())
14-Sep-1752
```

### Days of the week

`dayOfTheWeek` converts the date to the Julian calendar, where nothing is skipped and the days of the week repeat every 28 years. It finds the year's place in that cycle, then the weekday of 1 January, then adds the day of the year. Billions of years are reduced to a few by working with groups of 10 or 100 years, so that the numbers fit in 32 bits.

For example, 1 January 2027 is 19 December 2026 on the Julian calendar:

1. 2026 is year 10 of its 28-year cycle, as 2026 = 72 x 28 + 10.
2. 1 January of year 0 was a Thursday, which is 4. Ten years add 10 days, and 3 more for leap years: 4 + 10 + 3 = 17, which is 3, a Wednesday.
3. 19 December is day 353. 352 days later, 352 + 3 = 355, which is 5: a Friday.

```python
>>> print(DateCoords(2027, 1, 1).to_julian())
19-Dec-2026 Julian
>>> DateCoords(2027, 1, 1).day_of_week
<Weekday.FRIDAY: 5>
```

`dayOfMonthFromWeekdayRule` finds a date such as the second Sunday on or after the 8th. It lists the days of the month that exist, since a change of calendar can skip some. Week 6 means the last one in the month. It returns 0 if there is no such day.

## 5. From a date to ticks

`createUTCDatetime` does this in four steps:

1. `checkDatetimeElements` checks every field, and returns the bits for any errors.
2. `convertToUTCGregorian` changes the calendar, if it is not 0.
3. `adjustUTCDatetimeElements` removes the parts smaller than the precision. See [Rounding](#rounding).
4. `calcTicks` calculates the ticks.

`calcTicks` first finds the period, then counts the time since the start of that period with the longest units that are all the same length:

| Period | Units, from the largest |
|---|---|
| Before 1582 | Billions, thousands and hundreds of years, then 4-year cycles, years, days |
| 1583 to 1599 | 4-year cycles, years, days |
| 1600 to 2399 | Centuries, corrected by a day for those that are a day short, then 4-year cycles, years, days |
| From 2400 | Billions, 1,200 years, centuries, 4-year cycles, years, days |

**Why the odd units?** The code was designed to work with 32-bit integers, to support the widest range of processors, and the seconds in a century do not fit in those. The length of each unit is held as gigaseconds, megaseconds and kiloseconds, which are multiplied separately and then carried. The same idea explains 1,200 years: a unit must be a multiple of 400 years to have a constant length on the Gregorian calendar, and 1,200 is the smallest over 1,000.

There is a useful coincidence: **a billion years has as many gigaseconds as a year has seconds.** So 31,557,600 is used for both on the Julian calendar, and 31,556,952 on the Gregorian.

The result has 86,400 seconds in every day. Three functions then correct it for the years when that was not so:

- `earlyAtomicToTicks` for 1958 to 1960
- `earlyUTCToTicks` for 1961 to 1971
- `cumLeapSecondsUnadj` for 1972 to 2399

In the code, **unadjusted** ticks are those before this correction, and **adjusted** ticks are real TAI.

## 6. From ticks to a date

`deriveUTCDatetime` is the reverse. It finds the period from the ticks, undoes the correction, and divides by the same units.

For very long periods it uses the coincidence above. It divides the gigaseconds by 31,557,600 to get billions of years, multiplies the remainder by 100, and divides by the same number to get tens of millions of years, and so on. Each step stays within 32 bits. It is long division, two digits at a time.

Two things are easy to get wrong here, and both were once faults:

- **The last day of a 4-year cycle is day 1460.** Dividing that by 365 gives 4 full years, but it is 31 December of the leap year, so the quotient must be limited to 3.
- **The seconds left over from the gigaseconds can complete another cycle.** The code after 2400 therefore removes 400-year cycles in a loop.

`deriveUTCDatetimeNearJump` has one more argument, for the two moments when UTC was set back and a count has two possible dates. `deriveUTCDatetime` calls it and always chooses the later. See [1958 to 1971](#8-1958-to-1971).

## 7. Leap seconds

### The tables

There are two, in `UltimateDatetime.h`, with one row for each leap second:

- `UTCLeapDates` has the date, to check that second 60 is allowed.
- `leapTicks` has the **unadjusted** ticks at the end of that day.

The real TAI of a leap second is its unadjusted ticks, plus 10 seconds for the offset in 1972, plus the number of leap seconds before it. `cumLeapSecondsAdj` adds these.

### Two times with the same unadjusted count

With 86,400 seconds in a day, 23:59:60 and 00:00:00 on the next day have the same unadjusted count. So `calcTicks` tells `cumLeapSecondsUnadj` whether the second was 60. The return value has to say several things at once:

| Value | Meaning |
|---|---|
| n | There were n leap seconds before this |
| -n | This is leap second number n. It starts at 1, as there is no -0. |
| n + 10^9 | Second 60 was given, but this is not a leap second |
| n + 2 x 10^9 | After the last known leap second, so more might be added before it |

```python
>>> for args in [(2016, 12, 31, 23, 59, 59), (2016, 12, 31, 23, 59, 60), (2017, 1, 1)]:
...     print(UTCDatetime(*args)._c.tai.seconds)
436320212349988835
436320212349988836
436320212349988837
```

### Future times

A time after the last known leap second is a problem. If you save a meeting at 10:00 in 2040 and a leap second is added before then, either the date or the count must change. The library can't know which you want, so you must choose, with `futureAdjust`:

| `futureAdjust` | `adjustUTCDatetime` keeps | For |
|---|---|---|
| 1 | The date and time | A meeting |
| 2 | The ticks | An eclipse |

It is an error, `InvalidFutureAdjust`, to leave it out for such a time. Nothing is adjusted until `adjustUTCDatetime` or `adjustLocalDatetime` is called.

**Negative leap seconds are not supported.** None has ever been used, but the rules allow them. The tables assume that each row adds one second, and `cumLeapSecondsAdj` adds the index of the row. Supporting one would need a sign for each row, and a change to every function in this chapter.

## 8. 1958 to 1971

UTC did not use SI seconds until 1972. It followed the rotation of the Earth with slightly longer seconds, and with small jumps.

### 1958 to 1960

There was no UTC, so this is an approximation. TAI gained 1.422818 seconds over the three years, and the library spreads that evenly over 94,694,400 seconds. The exact rate is 15,025,365,808 1208/3699 attoseconds in each second. Keeping the fraction means there is no jump at the start of 1961.

### 1961 to 1971

The US Naval Observatory publishes TAI - UTC for 13 periods, which are in `EarlyUTCPeriods` in `UltimateDatetime.c`. Within a period:

```text
TAI - UTC = offset at the start + rate x UTC seconds since the start
```

For example, the period from 1 July 1965 starts with 3.974706 seconds and gains 15 nanoseconds in each second. At 12:00:00.5, 43,200.5 seconds later, the difference is 3.974706 + 0.0006480075 = 3.9753540075 seconds.

```python
>>> t = UTCDatetime(1965, 7, 1, 12, 0, 0, 500_000_000)
>>> t._c.tai.attoseconds
475354007500000000
```

That is the 0.5 second, plus the 0.9753540075, without the whole second.

The drift is continuous, so it also applies within a second. `earlyUTCToTicks` adds it. `earlyUTCFromTicks` removes it: it estimates the answer with a division, then corrects it with two short loops until it is the largest fraction whose count is not after the ticks. This makes the two functions exact inverses, whatever the rounding.

### Jumps forward

UTC jumped forward at the start of seven of the periods, and at the start of 1972. Some TAI times then have no UTC time. They become the first moment after the jump. If the sum of a whole unit and a period is one of these, its uncertainty grows by the distance it moved (`secondsMoved`), so that it still includes the true sum.

### Jumps back

UTC was set back twice, by 0.05 second on 1 August 1961 and by 0.1 second on 1 February 1968. For a short time on each side, **two UTC times have the same TAI time**. The code calls this the ambiguous region. It is the last 0.05 second of July 1961 and the first 0.05 second of August, and similarly in 1968 with 0.1 second.

The `second` field shows the side: 59 is before the jump, and 0 is after. `isBeforeBackwardJump` tests this. A `LocalDatetime` can't use its seconds, because its time zone could have an offset with seconds, so bit 30 of `tzFields` has the answer.

**Comparing and subtracting.** With only the ticks, a later UTC time could appear to be earlier. `comparableTicks` corrects this:

- If one time is in the region and the other is on the opposite side of the jump, the jump is ignored.
- If neither is in the region, nothing is corrected, so the difference is the true number of TAI seconds.

**Adding.** `addRelTicksAcrossJump` follows the matching rule. A time from outside the region stays on its own side of the jump.

```python
>>> before = UTCDatetime(1961, 7, 31, 23, 59, 59, 970_000_000)
>>> after = UTCDatetime(1961, 8, 1, 0, 0, 0, 20_000_000)
>>> before < after
True
>>> print(after - before)
0.050000000 750000000s TAI
>>> print(UTCDatetime(1961, 8, 1, 12) - UTCDatetime(1961, 7, 31, 12))
23h 59m 59.951296000 000000000s TAI
```

The last difference is a day of 86,400 seconds, plus a drift of 0.001296, less the jump of 0.05.

The reasons are in `Documents/Negative Jump Algorithm.docx`, which compares three approaches. This is the third. It is a compromise, because the same duration sometimes has to give two different results. So `A + (C - A)` is not always C if A is before the region and C is just after the jump.

## 9. Precision and uncertainty

### How they are stored

`precision` is a unit, and `uncertainty` is a number of those units.

| `precision` | Unit | Largest `uncertainty` |
|---|---|---|
| 99 | None: the value is exact | 0 |
| 6 to 15 | 10 to 10^10 years | 9 |
| 5 | Year | 9 |
| 4 | Month | 11 |
| 3 | Day | 29 |
| 2 | Hour | 23 |
| 1 | Minute | 59 |
| 0 | Second | 59 |
| -1 to -18 | 0.1 second to an attosecond | 9 |

From 4 up, the units of a `TAIRelDatetime` are different: 10 days, 100 days, and so on. A length of time has no months or years, as those vary. Its largest uncertainty in days is 9. Many functions have an `isRelDatetime` argument to choose the table, and passing the wrong one gives a wrong answer without an error.

**Negative uncertainties** count the next smaller unit. An uncertainty of -30 with a precision of minutes is 30 seconds. This is how half a unit is stored, which is the smallest uncertainty that makes sense: 10:32, to the minute, is 10:32 ± 30 seconds.

**Zero** means that no uncertainty was given. What that is depends on the precision:

| `precision` | An uncertainty of 0 is | Stored as |
|---|---|---|
| 99 | Exact | 0 |
| Up to 5, a year | The whole unit: see [Whole units](#whole-units) | 0 |
| From 6, 10 years | Half a unit on each side | -5, by `defaultUncertainty` |

So an uncertainty of 0 does not mean that a time is exact. Test for a precision of 99. In a `TAIRelDatetime`, 0 becomes half a unit at every precision, since "3 hours" is not the name of a period.

### Whole units

23 July 2019, to the day, is the whole day. 23 July ± 12 hours is from noon to noon. Until version 2.0, both were stored as -12 hours, and "23 July" could not equal 15:00 on that day:

```python
>>> day = UTCDatetime(2019, 7, 23, precision=Precision.DAY)
>>> half = UTCDatetime(2019, 7, 23, precision=Precision.DAY, uncertainty=-12)
>>> for t in (UTCDatetime(2019, 7, 22, 15), UTCDatetime(2019, 7, 23, 9), UTCDatetime(2019, 7, 23, 15)):
...     print(t.day, t.hour, day.can_equal(t), half.can_equal(t))
22 15 False True
23 9 True True
23 15 True False
```

The ticks are the start of the unit. Its end is found from the calendar when it is needed:

- `nextUnit` gives the start of the next unit on a calendar.
- `endOfUnit` does it for a `UTCDatetime`, including a leap second.
- `endOfLocalUnit` does it in a time zone. An hour or less is measured in universal time, as the clocks can repeat part of it. A day or more ends at the first local time that exists. That can be the next day: clocks in Scoresbysund go from 23:00 to midnight, and Samoa skipped all of 30 December 2011.

`UncertainTime` has what a comparison needs: the range, the midpoint and the ticks. The range of a whole unit ends one attosecond before the next unit, so neighbors do not touch. `uncertainTimeOfUTCDatetime` and `uncertainTimeOfLocalDatetime` create it.

**Sums.** `addRelTicksToWholeUnit` moves both ends. If the result starts a unit and has the length of that unit, it is a whole unit. Otherwise, it is the midpoint with half the length as its uncertainty:

```python
>>> print(day + TAIRelDatetime(hours=24))
24-Jul-2019 UTC
>>> print(day + TAIRelDatetime(hours=1))
23-Jul-2019 13h ± 12 hours UTC
>>> print(day + RelCalCoords(months=1))
23-Aug-2019 UTC
```

**Never convert a local time to UTC to compare it.** A converted value keeps its start and its unit, but a local day with 23 hours becomes a UTC day with 24. Each interface compares local times with the functions for `LocalDatetimes`. A UTC time mixed with them is first put in the zone `Etc/UTC`, which loses nothing.

**One case is not handled.** The last 0.05 second of July 1961 and 0.1 second of January 1968 have the same ticks as the start of the next day. A whole day that ends there does not include them.

### Seconds and back

To combine uncertainties, the library converts them to seconds with `secondsUncertainty`, using tables such as `precSecondsUTCDatetime`. A month is 30 days and a year is 365.25 days there. So **an uncertainty in months or years is an approximation**, but the time itself never is.

`precisionFromSecondsUncertainty` goes back. It finds the largest unit that is not more than the uncertainty, then rounds to a whole number of those units. If that is more than the unit allows, it uses 1 of the next unit: 59.7 seconds becomes 1 minute.

```python
>>> meeting = UTCDatetime(2019, 7, 23, 10, precision=Precision.MINUTE, uncertainty=5)
>>> wait = TAIRelDatetime(hours=1, precision=Precision.SECOND, uncertainty=30)
>>> print(meeting + wait)
23-Jul-2019 11:00 ± 6 minutes UTC
```

Here 300 + 30 seconds is 5.5 minutes, which rounds to 6. Uncertainties are **added**, not combined as a root mean square, as they are limits and not standard deviations. `addPrecisionUncertainty` does this for every sum and difference. If only one value is exact, the other is treated as having the smallest uncertainty, half an attosecond, which makes no difference.

### Rounding

`adjustCalCoords` removes the parts of a date that are smaller than its precision:

- **Up to a year, it cuts off and does not round.** 10:32:45 with a precision of minutes is 10:32, because the value names a minute.
- **Tens of years and more are rounded** to the nearest. BCE years are rounded as they are displayed, so 5 BCE becomes 10 BCE, although it is stored as -4.

The difference is deliberate. A minute, a day or a year is the name of a period, so 10:32:45 belongs to 10:32. A longer time generally denotes an approximate point in time, such as about 2020 or 4.54 billion years ago, as opposed to specifying a period of time. So it is rounded to the nearest. [Whole units](#whole-units) follow the same division.

Two cases need care. In the year of the Big Bang, the start of the month or year does not exist, so the next one is used. And for a `LocalDatetime`, the day must start at local midnight, or at the first moment that exists if the clocks skip midnight. So `createLocalDatetimeFromLocalCalCoordsDT` rounds the local time first, then gives the library a precision of 99 when it finds the ticks. Otherwise midnight in New York would be rounded again, to midnight UTC.

Converting or translating a value does not round it again. PostgreSQL does not round at all: see [PostgreSQL](#14-postgresql).

### Comparisons

An uncertain time is a range. So there are several useful meanings of "less". With `min` and `max` for the ends of a range and `mid` for its middle:

| Function | True if | Opposite |
|---|---|---|
| `mustEqual...` | Same instant, and both exact | `mayNotEqual...` |
| `isEqualMidpoint...` | mid = mid | `isNotEqualMidpoint...` |
| `canEqual...` | The ranges overlap or touch | `cannotEqual...` |
| `isEqualRange...` | Both ends are the same | `isNotEqualRange...` |
| `mustBeGreater...` | min1 > max2 | `mayBeLessOrEqual...` |
| `isGreaterMidpoint...` | mid1 > mid2 | `isLessOrEqualMidpoint...` |
| `canBeGreater...` | max1 > min2 | `mustBeLessOrEqual...` |
| `mustBeLess...` | max1 < min2 | `mayBeGreaterOrEqual...` |
| `isLessMidpoint...` | mid1 < mid2 | `isGreaterOrEqualMidpoint...` |
| `canBeLess...` | min1 < max2 | `mustBeGreaterOrEqual...` |

Each name ends with a type: `UTCDatetimes`, `LocalDatetimes` or `UncertainDoubles`. All of those for times call `compareUncertainTimes`, which has 7 comparisons. The rest are the same ones with the arguments in the opposite order, or the negation of one. They compare instants, so time zones don't matter.

An invalid value behaves like "not a number" in floating point. Every comparison with it is false, except the four that say "not equal".

### Uncertain numbers

`UncertainDouble` has a value, a precision that is a power of 10, and an uncertainty as a number of those units. An exact number has an uncertainty of 0. Only whole numbers up to 2^53 can be exact, as a `double` can't hold all of those beyond it.

`createUncertainDouble` makes the three parts consistent, which is most of the work:

1. Return an exact whole number as it is, and infinity for anything beyond the range of a `double`.
2. Limit the precision to 16 digits, and change it to a power of 10.
3. Keep the uncertainty between 0.5 and 10 units. If it is more, use a larger unit.
4. Round the value to the precision. Powers of 10 below 1 are not exact in binary, so it divides by their inverse instead: 1.5 must not become 1.5000000000000002.

| Operation | Uncertainty of the result |
|---|---|
| `addUncertainDoubles`, `subtractUncertainDoubles` | The sum of the two |
| `multiplyUncertainDoubles`, `divideUncertainDoubles` | The sum of the two *relative* uncertainties, times the result |

```python
>>> x = UncertainFloat(20.1, precision=0.1, uncertainty=2)
>>> y = UncertainFloat(3.0, precision=0.1, uncertainty=1)
>>> print(x + y)
23.1 ± 0.3
>>> print(x * y)
60 ± 3
```

For the product, the relative uncertainties are 0.2/20.1 and 0.1/3, or 0.00995 + 0.03333 = 0.0433. Times 60.3, that is 2.61. So the result is known to about 3, and is rounded to 60.

These rules leave out the product of the two uncertainties, so they are only accurate if both are small. Zero needs special cases, since it has no relative uncertainty. They are described in the comments of each function.

## 10. Arithmetic

There are two kinds of length, and mixing them up is the most common mistake:

| | `TAIRelDatetime` | `RelCalCoords` |
|---|---|---|
| What it is | A fixed number of SI seconds | A period on a calendar |
| A day | 86,400 seconds | The same time on the next date |
| Leap seconds | Counted | Ignored |
| Daylight saving | The local time can change | The local time stays the same |
| Calculated with | Ticks | Dates |

### Lengths of time

Sums and differences are exact, since they use the ticks.

- `intMultTAIRelTicks` multiplies by a whole number, and is exact too.
- `doubleMultRelDatetime` multiplies by a decimal number. The result is a `double`, so it has about 16 digits. `splitSeconds` divides it into the fields of the ticks, using remainders that are exact and never negative. Subtracting a quotient instead can leave a tiny negative number, which becomes a huge unsigned one.
- `ratioRelDatetimes` divides two lengths, and returns an `UncertainDouble`.

### Calendar periods

`addRelCalToCalCoords` adds the years and months, then the days, then the time. To subtract, it reverses the order. This is what makes `a + b - b` return to `a`, except when the end of month rule was used.

**Years and months** are added as one number of months, so 29 February 1964 plus 1 year and 1 month is 29 March 1965. The missing date in between does not matter.

**If the day does not exist**, such as 31 February, `applyEndOfMonth` uses the rule in the `RelCalCoords`:

| Rule | 31 January 2019 + 1 month |
|---|---|
| `LDOM`, the default | 28 February, the last day of the month |
| `NDONM` | 3 March: the 3 missing days continue in the next month |
| `EOMError` | An error |

The same rules cover days that a change of calendar skipped.

**Days** are added with a day number. `dayNumber` converts to the Julian calendar, which has no gaps, and counts from 1 March 1 BCE. Starting the year in March puts the leap day at the end, and then the start of every month has a simple formula:

```text
day number = 365 x year + floor(year / 4) + floor((153 x month + 2) / 5) + day - 1
```

`month` is 0 for March and 11 for February. `dateFromDayNumber` reverses it. This is a much simpler method than `calcTicks`, and gives a separate check of it.

**Differences.** `diffCalCoords` finds the largest whole number of months that gives a date which exists and is not too late. The rest is days and time. So 30 March minus 31 January is 58 days, not 1 month and some days, as there is no 31 February.

A `CalCoords` has nowhere to keep an uncertainty, so this is always exact. `calendarDifferenceUTCDatetimes` and `calendarDifferenceLocalDatetimes` subtract values that have one, and add the uncertainties:

```python
>>> a = UTCDatetime(2020, 3, 15, precision=Precision.DAY, uncertainty=2)
>>> b = UTCDatetime(2019, 1, 10, precision=Precision.DAY, uncertainty=1)
>>> print(a.calendar_difference(b))
1 year 2 months 5 days ± 3 days
```

With local times, the first is put on the clock and the calendar of the second.

### Reading text

`parseDatetimeText` in `UltimateDatetime.c` finds the parts of a date and time, without checking that they exist. `readUTCDatetime` and `readLocalDatetime` then create the value. Some decisions:

- **03/04/2019 has the month first, and 03.04.2019 the day first.** The project's owner chose these. Two digits for the year are refused in both.
- **Eight digits are a date.** A year that large has commas when the library writes it, so plain digits can't be mistaken for one.
- **The precision comes from the digits**, as the library doesn't write it. `10:32 +/- 30 seconds` has a precision of minutes, stored as -30, but `10:32:00 +/- 30 seconds` has one of seconds. A time with 18 decimal places is exact, so a whole attosecond is read as exact.
- **The time is not cut to the precision.** `10:32 +/- 1 hour` keeps the 32 minutes, so the value is created as exact, and then given its precision.
- **Every bit of the error code was in use.** `UnreadableText` is the two errors that can't happen together: before the first date and after the last.

**PostgreSQL** tries its own form first, in `parseClock`, because that has more: a time zone whose rules changed since a backup, and its own messages. Whatever that refuses goes to `parseDatetimeText`, by way of `parseLibraryText`. Without an uncertainty, a time in PostgreSQL stays exact in both forms, since databases already depend on that. `isCompactDate` sends 8 digits straight to the library, or `20190304 +/- 5 minutes` would be in the year 20,190,304.

Some values can't be restored from their text. A day that was converted to another zone is written without its time, and a month on the Julian calendar without the country's change of calendar.

**Lengths of time** have their own reader, `readLength`, for `readTAIRelDatetime` and `readRelCalCoords`. It adds the hours, minutes and seconds together as it goes, and the two functions divide the total again. Without an uncertainty, a length is exact, unlike a date. The error code is `UnreadableLength`.

### Rounding

`roundUTCDatetime` finds the start of the unit with `startOfUnits`, and the next one with `nextUnits`, and compares the time with both. Everything is done on the fields of the calendar, and not on ticks, so leap seconds and skipped dates need no special case.

`roundLocalDatetime` also allows for the clocks:

- **A start can happen twice.** Both are considered, and the nearest ones before and after the time are used. A day, month or year begins at the first midnight.
- **A start can be skipped.** The unit then begins at the clock change. The exact instant comes from `previousClockChange`, because before about 1930 it could be a fraction of a second before the first whole one.
- **The clocks can go back before the next start.** At 03:00 in Warsaw they go back to 02:00, so the half hour after 02:30 begins at 02:00, and not at 03:00. If the offset is different at the next start, the clock change is considered too.
- **Seconds are rounded in UTC**, if the offset is a whole number of minutes. A leap second is at 18:59:60 in New York, and the local functions only expect one at midnight.

### Uncertain times together

`probabilityLessUncertainTimes` uses the ranges that the comparisons use. For each time in the first range, the part of the second range that is after it is 1 at first, then goes down in a straight line to 0. The result is the average of that, so it needs no approximation. The project's owner chose an even spread, and not a bell curve, so that the result is 1 exactly when "must be less" is true.

`commonRangeUTCDatetimes` takes the latest start and the earliest end. It returns two exact times, because their middle and half of their distance often cannot be written as a precision and an uncertainty.

### Other counts of time

A Unix time is calculated from the fields, which is why a leap second has the same number as the second after it. A GPS time is calculated from the ticks, which have no leap seconds. A Julian date is in two parts in C, as one floating point number is only good to about 0.00004 seconds.


## 11. Time zones

### The terms

| Term | Meaning |
|---|---|
| Frame | Universal, standard, or wall clock time |
| GMT offset | Standard time minus universal time |
| Saving, or `sToW` | Wall clock time minus standard time |
| Rule | A named set of daylight saving changes, such as `US` |
| Rule version | One line of a rule, such as the second Sunday in March from 2007 |
| Rule set | The rule versions that apply in the same range of years |
| Zone version | One line of a zone: its offset and rule, until a date |
| Period | A time when the offset and the rule set do not change |
| Segment | Part of a year within a period, with one amount of saving |

The source data is in zone versions and rules. That is compact, but slow to search. So the library works out the **periods** when it loads, and the **segments** of a year when they are first needed.

```mermaid
flowchart LR
  A["Zone versions and rules"] -->|at load| B["Periods"]
  B -->|when needed| C["Segments of a year"]
  C --> D["Offset for a time"]
```

### Building the periods

`createTimeZonePeriods` runs once, when the library is loaded: from `DllMain` on Windows, and from a constructor function elsewhere. For each zone version, it starts at the end and works back in time. At each step, one of these is true:

| At the end of the period | The period starts |
|---|---|
| The version has no rule | When the previous version ended |
| It has a rule, but none of its lines apply that year | On 1 January after the last year with one, or when the previous version ended |
| A rule set applies | At the first change in the first year of that set, or on 1 January of that year if no line applied the year before, or when the previous version ended |

It works backwards because the end of a version is known, while its start depends on the version before. Each period has the wall clock time at both ends, `fromCoords` and `untilCoords`, and the jump between it and the one before, `beginJump`.

The function then checks itself. The end of each period plus the jump must equal the start of the next, and both must be the same instant in universal time. If not, **it calls `abort()`**, so a mistake in new data is found at once and can't give wrong answers.

Some zones have empty periods, which start and end at the same moment. They are harmless. [New York](#an-example-new-york) has three. The periods of every zone are in `Ultimate Datetime/timezoneperiods.output`.

### Finding the offset

`computeTZFields` takes a local time in any frame, and finds its period and segment:

1. Convert to the Gregorian calendar.
2. For a year more than about a billion years away, use a nearby year with the same calendar. The calendar repeats every 400 years, and the last rules apply forever. See `nearbyYear`.
3. Find the period with a binary search.
4. Get the segments of that year, and find the one with the time.

Which end to search by depends on the occurrence, which is `bOrA` in the code, for "before or after":

- **First occurrence, or not given:** the first period or segment that ends after the time.
- **Second occurrence:** the last one that starts at or before the time.

These only differ when the clocks go back, because then one segment ends after the next one starts. The same comparisons find the problems:

| Situation | Test | Result |
|---|---|---|
| The clocks went forward | The time is before the start of the segment found | `InvalidDatetime` |
| The clocks went back | The time is also after the start of the next one, and no occurrence was given | `MissingBOrA` |

```python
>>> LocalDatetime(2024, 3, 10, 2, 30, zone="America/New_York")
Traceback (most recent call last):
ultimate_datetime.SkippedTimeError: The clocks went forward and skipped this local time
>>> for n in (1, 2):
...     print(LocalDatetime(2024, 11, 3, 1, 30, zone="America/New_York", occurrence=n).to_utc())
03-Nov-2024 05:30:00.000000000 000000000 UTC
03-Nov-2024 06:30:00.000000000 000000000 UTC
```

It also works out whether the time *would* be repeated in the other frames. These are `ambigS`, `ambigW` and `beforeFlag`. Then `translateFrame` only has to add an offset, and never has to search again.

### Segments

`createBracketingSegments` divides a year at each change of saving. It adds 31 December of the year before and 1 January of the year after, because a time near midnight on 1 January can be in another year in another frame. A year can have up to `maxPeriodSegments` segments.

### An example: New York

This follows New York from IANA's file to the offset for one date.

**1. IANA's lines.** The zone has six versions. Each is in effect until the date at its end:

```text
Zone America/New_York	-4:56:02 -	LMT	1883 Nov 18 17:00u
			-5:00	US	E%sT	1920
			-5:00	NYC	E%sT	1942
			-5:00	US	E%sT	1946
			-5:00	NYC	E%sT	1967
			-5:00	US	E%sT
```

So New York first used its own solar time, and then followed either the national rule or its own. These are some of the lines of the two rules:

```text
Rule	US	1918	1919	-	Mar	lastSun	2:00	1:00	D
Rule	US	1918	1919	-	Oct	lastSun	2:00	0	S
Rule	US	1942	only	-	Feb	9	2:00	1:00	W # War
Rule	US	1945	only	-	Aug	14	23:00u	1:00	P # Peace
Rule	US	1945	only	-	Sep	30	2:00	0	S
Rule	US	2007	max	-	Mar	Sun>=8	2:00	1:00	D
Rule	US	2007	max	-	Nov	Sun>=1	2:00	0	S
Rule	NYC	1921	1966	-	Apr	lastSun	2:00	1:00	D
Rule	NYC	1921	1954	-	Sep	lastSun	2:00	0	S
Rule	NYC	1955	1966	-	Oct	lastSun	2:00	0	S
```

**2. The generator's output.** Each zone line becomes one row of `timezones.h`. Solar time is 4:56:01.60, not 4:56:02, because the generator [takes the exact offset from a comment](#its-steps) in the file. The last version has the year 1,000,000,000, which means that it does not end.

The lines of a rule are grouped into sets. A new set begins in each year when the lines that apply are different. So `NYC` has three: 1920, 1921 to 1954, and 1955 to 1966. `US` has ten, including one for 1943 and 1944, which comes from a [line that the generator added](#rules-for-1-january).

**3. The periods.** The six versions become 19 periods. The first column is the version, and times are wall clock times:

| Version | Period | From | Until | Lines of the set |
|---|---|---|---|---|
| 1 | 1 | The Big Bang | 18 Nov 1883 12:03:58.40 | None. Solar time |
| 2, `US` | 2 | 18 Nov 1883 12:00 | 1 Jan 1918 | None yet |
| | 3 | 1 Jan 1918 | 1 Jan 1920 | March and October |
| 3, `NYC` | 4 | 1 Jan 1920 | 1 Jan 1920 | Empty |
| | 5 | 1 Jan 1920 | 24 Apr 1921 02:00 | March and October |
| | 6 | 24 Apr 1921 03:00 | 1 Jan 1942 | April and September |
| 4, `US` | 7 | 1 Jan 1942 | 1 Jan 1942 | Empty |
| | 8 | 1 Jan 1942 | 1 Jan 1943 | January (added) and February |
| | 9 | 1 Jan 1943 | 14 Aug 1945 19:00 | January (added). Saving all year |
| | 10 | 14 Aug 1945 19:00 | 1 Jan 1946 | August and September |
| 5, `NYC` | 11 | 1 Jan 1946 | 24 Apr 1955 02:00 | April and September |
| | 12 | 24 Apr 1955 03:00 | 1 Jan 1967 | April and October |
| 6, `US` | 13 | 1 Jan 1967 | 1 Jan 1967 | Empty |
| | 14 | 1 Jan 1967 | 6 Jan 1974 02:00 | April and October |
| | 15 | 6 Jan 1974 03:00 | 23 Feb 1975 02:00 | January and October |
| | 16 | 23 Feb 1975 03:00 | 25 Apr 1976 02:00 | February and October |
| | 17 | 25 Apr 1976 03:00 | 5 Apr 1987 02:00 | Last Sunday in April, and October |
| | 18 | 5 Apr 1987 03:00 | 11 Mar 2007 02:00 | First Sunday in April, and October |
| | 19 | 11 Mar 2007 03:00 | The end of time | March and November |

Some things to see in it:

- **Most sets begin at a change of the clocks.** So one period ends at 02:00 and the next begins at 03:00, and `beginJump` is 1 hour.
- **A set begins on 1 January if no line applied the year before.** `US` has no lines for 1917, 1941 or 1966, and `NYC` has none for 1919.
- **That is why three periods are empty.** In 1920, 1942 and 1967, the set begins on 1 January, which is also when the version began. The code still adds the part of the version before the set, and nothing is left for it. In 1946 the `NYC` lines already applied the year before, so there is no empty period.
- **The first two overlap.** At noon on 18 November 1883, the clocks went back by 3 minutes and 58.4 seconds. The times between happened twice:

```python
>>> for n in (1, 2):
...     print(LocalDatetime(1883, 11, 18, 12, 2, zone="America/New_York", occurrence=n).to_utc())
18-Nov-1883 16:58:01.600000000 000000000 UTC
18-Nov-1883 17:02:00.000000000 000000000 UTC
```

**4. The offset for a date.** This finds it for 09:30 on 4 July 2026:

1. **The period.** The binary search finds the first period that ends after the time. That is 19.
2. **The segments of 2026.** Its set has two lines. The second Sunday in March is 8 March, and the first Sunday in November is 1 November:

   | From | Until | Saving |
   |---|---|---|
   | 1 January | 8 March 02:00 | 0 |
   | 8 March 03:00 | 1 November 02:00 | 1 hour |
   | 1 November 01:00 | The end of the year | 0 |

3. **The segment.** The first that ends after the time is the second. The time is after its start, so it was not skipped. It is before the start of the third, so it is not repeated.
4. **The offset.** -5 hours and 1 hour of saving is -4 hours, so universal time is 13:30:

```python
>>> t = LocalDatetime(2026, 7, 4, 9, 30, zone="America/New_York")
>>> t.daylight_saving_minutes
60
>>> print(t.to_utc())
04-Jul-2026 13:30:00.000000000 000000000 UTC
```

The same steps show that the clocks stayed forward in the winter of 1943. The time is in period 9, which has saving all year:

```python
>>> [LocalDatetime(year, 1, 15, 12, zone="America/New_York").daylight_saving_minutes for year in (1942, 1943, 1944, 1974, 2026)]
[0, 60, 60, 60, 0]
```

### Finding a clock change

`findClockChange` finds the nearest change before or after an instant. The clocks can only change at the start of a period, or of a segment within one. It considers those starts, from the period of the instant onwards, and takes the nearest at which the offset is different. Some are not changes, such as the start of an empty period.

The rules are the same in every year of a period. So two years on each side are enough to know that a period has no change, and the search goes on to the next period.

The offset is compared with the one **a second** before, not an attosecond. UTC jumped forward by up to 0.1 second on some dates until 1972, and an instant inside a jump counts as after it. Palmer Station, in Antarctica, began at such a moment, on 1 January 1965.

### Abbreviations

`getTimeZoneAbbreviation` uses `abbrevChars` of the time zone version. That can be a name, such as `BST`, two names for standard time and daylight saving, or a form such as `E%sT`, for which the rule in effect has the letters. The periods do not say which rule that is, so `ruleInEffect` finds the last one that took effect. It can be from many years before.

A zone can change its offset at the same moment as daylight saving ends, which is then at a different time under the new offset. So the rule must also save the amount of time that the period does.


A country changes its calendar at midnight **local** time. So near that moment, the UTC date can be one that the local calendar skipped. The Julian calendar skips nothing. When a translation lands on a skipped date, the code does it again on the Julian calendar, and then converts the result. Look for `isSkippedCalCoords` and `skippedOrValidToJulian`.

`offsetCalCoords`, which adds an offset to a `CalCoords`, does the same:

```python
>>> evening = CalCoords(1752, 9, 2, 23, calendar=Calendar.BRITAIN)
>>> night = evening + UTCOffset(3)
>>> night.month, night.day, night.hour
(9, 14, 2)
```

### Updating stored values

`adjustLocalDatetime` works out the local time again from the ticks. If it is the same as the stored one, nothing changes. Otherwise `futureAdjust` decides whether the time or the instant is kept, as for UTC. There are two special cases:

- **The kept time is now skipped.** It moves later by the size of the jump, so 02:30 becomes 03:30.
- **It is now repeated.** It uses the occurrence it had before, or the first.

### Speed and threads

Working out a local time without any tables took 35 to 70 microseconds. Three tables reduce that to less than 0.5:

| Table | Contents | Built |
|---|---|---|
| `TimeZoneHash` | Names, to find a zone | At load |
| `ConvertedCoords` | The ends of every period in standard and universal time | At load |
| `SavedSegmentLists` | The segments of each zone and year, from 1900 to 2099 | When first used |

The first two never change after loading. The third is shared by every thread without a lock. A thread builds a new entry, then adds it to the list with one atomic operation. If another thread got there first, it discards its own. Entries are never changed or removed, so reading needs no lock.

**Anything else that is static and changes must be `THREAD_LOCAL`.** A shared buffer once gave wrong dates in about 1 of 400 results with 8 threads.

`isBeforeCoords` is a fast comparison for these searches. It needs both times to be Gregorian, and in the same zone and frame, and it does not check. Use `isLessLDTLCC` anywhere else.

## 12. The time zone generator

`Julia Integration/TZFileReader.jl` reads the IANA data and writes the two C headers. To update the data, see [Update the time zones](#update-the-time-zones). This chapter explains what it does.

### Its input

IANA's data has three kinds of line:

```text
# Rule  NAME  FROM  TO   -  IN   ON      AT    SAVE  LETTER
Rule    US    2007  max  -  Mar  Sun>=8  2:00  1:00  D

# Zone  NAME              OFFSET    RULES  FORMAT  UNTIL
Zone    America/New_York  -4:56:02  -      LMT     1883 Nov 18 17:00u
                          -5:00     US     E%sT    1920

# Link  TARGET            NAME
Link    America/New_York  US/Eastern
```

A letter after a time gives its frame: `u`, `g` or `z` for universal, `s` for standard, and none for wall clock time.

The file in `TZ Database/` is made from IANA's data with their own script, `ziguard.awk`, with three options:

- **`DATAFORM=rearguard`** avoids two features that the generator can't read: negative daylight saving, which Ireland has in the main form, and `%z` abbreviations.
- **`PACKRATDATA=backzone`** and **`PACKRATLIST=zone.tab`** include older history that IANA leaves out by default, and keep zones such as `Europe/Amsterdam` separate.

### Its steps

1. **Find fractions of a second.** IANA's compiler only has whole seconds, but the comments give some exact offsets, such as 0:19:32.13 for Amsterdam. The script collects every number in that form from the comments. When an offset matches one after rounding, it uses the exact value.
2. **Read the rules** into `rulesArray`.
3. **Simplify the days**, in `normalizeWeekdayRules`. The C code only understands a weekday *on or after* a day, in the same month. `Sat<=30` becomes `Sat>=24`, which is the same. If the 7 days cross into another month, the rule is replaced by one with an exact date for each year.
4. **Convert each rule** to numbers. `Sun>=8` becomes week 2 from day 1, so that it still works in a month where the calendar skipped days. A rule with `max` has an end year of 1,000,000,000.
5. **Add rules for 1 January**, in `addBoundaryRules`. See below.
6. **Make the rule sets.** It goes through the years of each rule, and starts a new set whenever a line begins or ends. The lines in a set are sorted by when they take effect.
7. **Write `rules.h`.**
8. **Read the zones**, with one zone version for each line. An hour of 24 becomes the next day.
9. **Read the links**, which are other names for a zone.
10. **Assign permanent numbers** to new zones. See below.
11. **Write `timezones.h`.**

### Rules for 1 January

The C code makes two assumptions about rules that IANA does not:

| Situation | The C code assumes | IANA says |
|---|---|---|
| The start of the first year of a rule | The last line of that year was already in effect | Standard time |
| A year without any lines | Standard time | The last change stays in effect |

The first matters in the southern hemisphere, where summer time covers New Year. The second matters for countries that stayed on summer time for a whole year, as Chile did in 2015. Instead of changing the complicated C code, the generator adds lines that take effect at 0:00 on 1 January and say what IANA means. In release 2026f there are 131 of them. For example, these two are not in IANA's file. The second says that saving continued through 1943 and 1944:

```text
"US", 1942, 1942, 1, 1, 0, 7, 0, 0, 0, 0, 2, 0, 0, "S",
"US", 1943, 1944, 1, 1, 0, 7, 0, 0, 0, 0, 2, 1, 0, "W",
```

The line also has the letters of the last change, such as `S`, which only the abbreviations use.

### Its output

| Array | Header | One row for each |
|---|---|---|
| `TZRuleVersions` | `rules.h` | Rule line |
| `TZRules` | `rules.h` | Rule name |
| `TZRuleIndices` | `rules.h` | Rule: its first and last line |
| `TZRuleVersionSets` | `rules.h` | Rule set: its years and lines |
| `TZRuleSetIndices` | `rules.h` | Rule: its first and last set |
| `TimeZoneVersions` | `timezones.h` | Zone line |
| `TimeZones` | `timezones.h` | Zone: its name, then its links |
| `TimeZoneIndices` | `timezones.h` | Zone: its first and last line |
| `TimeZoneNumbers` | `timezones.h` | Zone: its permanent number |
| `TimeZoneIndexFromNumber` | `timezones.h` | Permanent number: its zone |

The sizes are in the same files, such as `numTimeZones` and `maxTZNameLength`, so the C code changes with the data.

### Permanent numbers

A zone's place in the arrays changes whenever IANA adds one, so it can't be saved. Each zone therefore has a number that never changes, in `TZ Database/zone-numbers.txt`. These are in every saved `LocalDatetime` and every `local_datetime` in a PostgreSQL database.

**Never change, reorder or remove a line in that file.** It would silently change the time zone of saved values. The generator only adds lines at the end. If IANA merges a zone into another, the number leads to the other zone.

### Messages to read

Most of what it prints is information. These need attention:

| Message | Meaning |
|---|---|
| `Potential transition issue` | A change near New Year is not in wall clock time, so it could be in another year. Two are expected, for `Aus`. |
| `First version of time zone ... has a dstr` | A zone has a rule from the start. Four are expected, such as `EST5EDT`. |
| `Duplicate effective date!` | Two lines of a rule take effect at once, so their order is not certain |
| `Time zone ... no longer exists` | Saved values with that zone can no longer be read |
| `Unsupported rule`, or any other error | The data has something that it can't represent |

### Its limits

- No negative daylight saving, and no `%z`. Use the rearguard form.
- A rule with `max` can't have a weekday that falls in another month.
- At most 127 periods for a zone and 511 zone numbers, from the bits in `LocalDatetime`.
- Abbreviations such as EST are in the headers, but the library does not use them.

## 13. Language interfaces

`MANUAL.md` lists every public function, so this chapter only has what a maintainer needs.

### What they have in common

Python, C++, C# and R follow one design. Python was first, and the others copy its decisions:

- **One object for each C structure.** It holds the bytes of the structure, and does not change after it is created.
- **Errors become exceptions.** After each call, the interface checks the error field. Skipped times, repeated times and results out of range have their own kinds of exception.
- **Arguments are limited, not cut off.** A month of 300 does not fit in 8 bits, and would become 44. So each interface changes a number that does not fit to one that is never valid, and the C library reports it.
- **One year.** Users see one number. The interface divides it into `gigayear` and `year`.
- **`==` means the same value**: `isEqualRange...`. This is needed for sets and dictionaries, where a value must equal itself. `<` means "must be less".

**Julia is different.** It came first, and its operators show all of the comparisons. Plain `==` means "must be equal", `==′` compares midpoints, `==″` means "can be equal" and `==‴` compares ranges. So two identical uncertain values are not `==` in Julia.

| | How it finds the C code | Checks that the structures match |
|---|---|---|
| Python | Loads the libraries with `ctypes` | Tick size and the length of zone names |
| C++ | Links with them | `cpp/tests/layout.inc` checks every field |
| C# | `DllImport` | Sizes, when it is first used |
| R | Compiles the C source into the package | Not needed |
| Julia | `ccall` with the path | Tick size only |
| PostgreSQL | Compiles the C source into the extension | Not needed |

### Python

| File | What it does |
|---|---|
| `python/ultimate_datetime/_native.py` | The structures, the functions, and loading the libraries |
| `python/ultimate_datetime/_core.py` | The public types |
| `python/ultimate_datetime/_compiled.c` | An optional, faster version of the most used functions |
| `python/ultimate_datetime/arrays.py` | NumPy arrays |

**Two implementations.** `ctypes` needs no compiler but is slow. `_compiled.c` is about 4 times faster. It only handles the usual cases that succeed. For anything else it calls the Python function that it replaced, which does the work again and raises the error. So the messages are only in one place. `_accelerate` at the end of `_core.py` makes the replacements.

If you change how a function in `_core.py` behaves, change `_compiled.c` too if the function is there. `python/tests/test_implementations.py` compares them with random arguments.

The extension does not link with the C libraries. `_native.py` loads them, and gives it the addresses of the functions.

**Arrays.** Each array has the C structures in a NumPy structured array. `_apply` calls one C function for every element. The compiled version releases Python's lock while it works, so large arrays use several threads.

### C++

`cpp/ultimate_datetime.hpp` is the whole interface. It declares the C structures again in the namespace `c`, instead of including the C headers. Those define macros such as `e9`, which would otherwise reach the user's program.

### C\#

`Native.cs` has the structures and functions, `Types.cs` the public types, and `Comparisons.cs` the 20 comparisons. `UltimateDatetimeDLL` must be loaded first, so the constructor of `Native` calls it first.

### R

`r/src/udt.c` and `r/src/loc.c` include the C source files, so the package can only be built from the project folder. R-universe builds it from there too, after `r/bootstrap.R` copies the C files into its own copy of the package. Everything in R is a vector, so a value is a list with the bytes of one structure in each element. An element with no bytes is `NA`. The `RESULTS` macro in `r/src/glue.c` has the loop for functions that create values.

### Julia

The package in `julia/` has one Julia `struct` for each C one, in a file for each type, and passes them by value. `read.jl` has text, clock changes and versions. `UDTPath` and `LocPath` must stay `const`, so that Julia looks up each function only once. Without that, each call took 100 to 200 nanoseconds longer.

- **Errors.** `checked` returns a value from C, or throws an exception if its error code is not 0. Every function that can fail must use it. Then Julia also knows the type of every result.
- **Loading.** Julia saves a compiled copy of the package. The sizes of the ticks and of the zone names come from the C library while it compiles, so `include_dependency` compiles it again when the DLLs change. `__init__` opens them in each session.
- **Names.** Each argument has a short name and a long one. The default of the long one is the short one, as in `y=0, year=y`, so the function only reads the long one, and it costs nothing.
- **Sorting.** `<` means "must be less", which cannot put times that overlap in order. So `isless`, which `sort` uses, has its own rule: the middle, then the larger range first. `isequal` and `hash` compare ranges, for `Dict` and `unique`.
- **Arrays.** The function `broadcastable` of Base makes each value a single one, so that `times .+ length` works.

### JavaScript

`javascript/build.sh` compiles the two C files as WebAssembly with Emscripten, and writes the result as text in `javascript/src/library.js`, which is not in git. So the package is only text, and every browser, web server and bundler can load it. `native.js` has one function, `call`, which copies structures into the memory of the library and back. C functions receive a structure, and return one, by its address. `index.js` has the types, which read the parts of a structure at fixed places in its bytes, and `index.d.ts` describes them for TypeScript. If you change a structure, change those places too.

The functions that are exported are those in `Native.cs`, so a new function for JavaScript must be there as well. The **WebAssembly** workflow runs the C tests as WebAssembly, the tests of the package, and the examples in the manual. Then it compares the demonstration's web page with the one in Python.

### Demonstrations

The programs in `demos/` are small web servers that only answer the same computer. Each works out every answer with its own language, and all share the pages in `demos/web`. `demos/test_demos.py` asks them all the same random questions and compares the answers. That makes it a good test of the interfaces too. A change to an answer must be made in all six.

## 14. PostgreSQL

`postgres/` has two C files, which are compiled together with the library, so the extension does not need the DLLs. `ultimate_datetime_pg.c` has the exact types and reads text. `ultimate_datetime_uncertain.c` has the types with an uncertainty.

### What is stored

**These layouts are in people's databases. Changing one makes their data unreadable.** To change one, make a new type.

| Type | Bytes | Contents |
|---|---|---|
| `tai_datetime` | 16 | Seconds and attoseconds, as in `TAITicks` |
| `tai_duration` | 16 | Seconds and attoseconds. Seconds are rounded down, so the attoseconds are never negative. |
| `utc_datetime` | 24 | The count, precision, uncertainty, flags, and the number of leap seconds known |
| `local_datetime` | 32 | The same 20 bytes, then the offset from UTC, calendar and zone number |
| `uncertain_double` | 16 | An 8-byte value, a 4-byte uncertainty and the exponent of the precision |

`tai_duration` does not use the library's way of storing a sign. With this one, comparing the two numbers in order is correct, which makes indexes fast.

Unused bytes must be zero, because PostgreSQL sometimes compares values byte by byte.

### Decisions

- **Calendar fields are not stored.** They come from the count. To show the original time after an update, a value has the number of leap seconds that the library knew, and a local time also has its offset. `needs_adjust` compares these with the current ones, and `adjust` updates the value.
- **Values are not rounded to their precision.** 10:32 ± 1 hour stays 10:32. A whole unit begins at the time that was written, so that the text of a converted value restores the same value.
- **The length of a whole unit can depend on its time zone.** The functions for both types of time get no type, so a whole unit in a `local_datetime` has the flag `LOCAL_UNIT`.
- **A whole unit is ordered by its start**, not its midpoint, as finding its end would make indexes slow.
- **`<` is the order of an index:** by midpoint, then by uncertainty. An index needs every pair of values to have an order, which "must be less" does not give. `must_be_less` and the others have the library's meanings.
- **Text must restore the same value**, as a backup is text. Two functions make sure of this:
  - `makeInstant` converts a count from 1958 to 1971 to UTC and back, because several counts can have the same text. **Every calculated `tai_datetime` must be made with it.**
  - `packNumber` repeats `createUncertainDouble` until the result stops changing.
- **SQL functions in the script must use `RETURN`**, or be written in C. From PostgreSQL 17, indexes and `ANALYZE` run with a safe search path. They can't find the extension's operators inside a function whose body is in quotes.
- **Sums keep the total and the uncertainty separately**, as three numbers, and round only at the end. Rounding after each row would make a long sum wrong.
- **Input functions are marked `IMMUTABLE`**, which indexes need. It is not strictly true, since a new leap second or time zone rule can change what some text means. That is why the manual says to run `adjust` and `REINDEX` after an update.

## 15. Tests and checks

| What | Command |
|---|---|
| C, Linux and macOS | `sh build.sh test` |
| C and checks, Windows | `codebase-analysis-docs\assets\test_windows.bat build\checks.txt` |
| Calendar, zone and thread checks | `sh codebase-analysis-docs/assets/run_checks.sh build/checks.txt` |
| Python | `python -m unittest discover python/tests` |
| C++ | CMake, in `cpp/` |
| C# | `dotnet run --project csharp/Tests -c Release` |
| R | `Rscript test.R`, in `r/tests` |
| Julia | `julia --project=julia -e 'using Pkg; Pkg.test()'` |
| PostgreSQL | `postgres\build.bat FOLDER test`, or `make installcheck` |
| Every language together | `python demos/test_demos.py c cpp csharp python r julia` |
| Examples in the manual | `python codebase-analysis-docs/assets/check_manual.py` |
| This guide | `python codebase-analysis-docs/assets/check_developer_guide.py` |
| Reading text, clock changes, rounding, and counts of time | `check_read_text.c`, `check_clock_changes.c` and `check_counts_rounding.c`, which `run_checks.sh` runs. Their arguments make them longer. |
| Comparison with other software | `sh codebase-analysis-docs/independent/run.sh` |

**The C test program** reads tests from `Ultimate Datetime/datetimetest.input`. Its output must match `datetimetest.output`, and the periods must match `timezoneperiods.output`. If you add a test or update the time zones, check the differences, then replace those files.

**On GitHub**, a push that changes more than documents starts these:

| Workflow | What it does |
|---|---|
| `test.yml` | Builds and tests every language on five platforms, requires the same results on all of them, and looks for memory errors |
| `postgres.yml` | Tests the extension, if it or the library changed |
| `fuzz.yml` | Calls every documented C function with random values, if the library changed |
| `downloads.yml` | Builds and tests the downloads, if what goes into them changed |

A tag starts all four. Nothing runs for a change to only `.md` files or `Documents/`, so run the two document checks yourself.

**How to test a calculation.** The most useful checks here do not repeat the library's method. They compare it with a different one: exact fractions in Python, another program, or the reverse calculation. Most of the faults listed in `CODEBASE_KNOWLEDGE.md` were found this way, and not by tests with known answers.

### Keep this guide correct

`check_developer_guide.py` runs the Python examples above and compares what they print. It also checks that the functions, files and links named here exist. Build the C libraries first. It can't check explanations, so read the chapter again when you change an algorithm.

## 16. Common tasks

### Add a leap second

The IERS announces these about six months before, in Bulletin C.

1. In `UltimateDatetime.h`, increase `numLeapSeconds` by 1.
2. Add the date to `UTCLeapDates`.
3. Add the unadjusted ticks at the end of that day to `leapTicks`, as gigaseconds and seconds. Use the formula from [The scale of time](#3-the-scale-of-time), with the Julian Day of the *next* midnight and no leap seconds. This calculates it for 31 December 2016:

   ```python
   >>> import datetime
   >>> midnight = datetime.date(2016, 12, 31).toordinal() + 1 + 1721424.5
   >>> divmod(436_320_000_000_000_000 + int(86_400 * midnight), 10**9)
   (436320212, 349988800)
   ```

4. Build, and run the C tests. `PostLeapSecond`, `EndOfTime` and the other constants change by themselves. About 14 tests fail, and should: those that count the leap seconds or go across the new one, and those whose answer is `EndOfTime`. Check that each answer is exactly one second or one leap second more, then correct the expected answers.
5. Build and test the other languages:

   | Language | What changes |
   |---|---|
   | Python, C++, C#, R | Nothing |
   | Julia | The ticks of the year 99,999,999,999 in "UTCDatetime construction with truncation" are a second more (23 tests) |
   | PostgreSQL | One line of `postgres/expected/uncertain.out`. The binary form has the number of leap seconds that the library knew, so `1b` (27) becomes `1c` (28) |

   For Python, set `PYTHONPATH=python` and `ULTIMATE_DATETIME_IMPLEMENTATION=ctypes`. Otherwise, the tests could use an installed package, which has the old leap seconds.
6. Delete `build/independent/tai-utc.dat` and `build/independent/leap-seconds.list`, if they are there, and run `sh codebase-analysis-docs/independent/run.sh`. It downloads the new tables, and `utc.py` compares every date with them.
7. Update the number of leap seconds in `MANUAL.md`, and say in the release notes that saved values after the new one need `adjust`.

**What happens to saved values.** A time after the new leap second that was saved by the old library still has the old ticks, so it is a second early. `adjust` corrects it. With the usual `futureAdjust`, 10:00 stays 10:00 and the ticks change by a second. With a `futureAdjust` of 2, the ticks stay and the time becomes 09:59:59. Times before the leap second do not change.

These steps were tried on a copy of the project, with an invented leap second at the end of June 2027.

### Update the time zones

1. Unpack a new `tzdata` release from iana.org. In that folder, run:

   ```sh
   awk -v DATAFORM=rearguard -v PACKRATDATA=backzone -v PACKRATLIST=zone.tab -f ziguard.awk africa antarctica asia australasia europe northamerica southamerica etcetera factory backward backzone > tzdata-NEW-rearguard.zi
   ```

2. Put the result in `TZ Database/`, and change `TZFile` in `TZFileReader.jl`.
3. Run `julia "Julia Integration/TZFileReader.jl" SOME_FOLDER` to review the headers, and read [its messages](#messages-to-read).
4. Run it again without a folder, to replace the headers and add new zone numbers.
5. Build. If a program stops as soon as it loads the library, the periods failed their checks.
6. Run the C tests. `timezoneperiods.output` should only differ for zones that changed in this release. Check that, then replace the stored copy.
7. Change the version in `codebase-analysis-docs/independent/run.sh` and run it. It compares every zone with IANA's own compiler.
8. Commit `zone-numbers.txt` with the headers.

**If the longest name changes**, `maxTZNameLength` does too. It is now 33. Change the size of the name in `_native.py`, `ultimate_datetime.hpp` and `Native.cs`. Python and C# refuse to start if it is wrong.

To be sure that a release changes nothing else, run `compare_time_zone_versions.c` with both builds and compare the results.

### Add a function

1. Write it in C, and declare it in the header with `DLLExport`. Return an invalid input unchanged, and describe anything surprising in a comment.
2. Add a test to `main.c` and `datetimetest.input`.
3. Add it to each interface:

   | Language | Where |
   |---|---|
   | Python | `_native.py`, then `_core.py`. Add it to `_compiled.c` only if speed matters, and to `arrays.py` and `LOOPS` for arrays. |
   | C++ | Namespace `c` in `ultimate_datetime.hpp`, then the class |
   | C# | `Native.cs`, then `Types.cs` |
   | R | `glue.c`, `values.R`, `NAMESPACE`, and the help page in `r/man` |
   | Julia | The file of its type in `julia/src`, and `export` in `UltimateDatetime.jl` |
   | JavaScript | `index.js` and `index.d.ts`. `build.sh` exports the functions that C# declares in `Native.cs`, so do C# first. |
   | PostgreSQL | Only if it is useful there. This needs a new version of the extension: see below. |

4. Add a test in each language.
5. Add it to the appendix for each language in `MANUAL.md`. `check_manual.py` reports any that are missing.

### Change a structure

Avoid this. Saved values are the bytes of the structures, so programs could no longer read their files. If you must, change all of these together: the C header, `_native.py`, `ultimate_datetime.hpp`, `Native.cs` and the files in `julia/src`.

### Change the PostgreSQL extension

After a release, never change what `ultimate_datetime--1.0.sql` creates. Databases that already have version 1.0 would not get the change.

1. Write a script with only the changes, named for the two versions, such as `ultimate_datetime--1.0--1.1.sql`.
2. Change `default_version` in the `.control` file.
3. Add the script to `DATA` in the `Makefile`, and check that `build.bat`, `install.bat` and the download include it.

Users then run `ALTER EXTENSION ultimate_datetime UPDATE`. The end of `sql/uncertain.sql` tests that, from a database with version 1.0. `CREATE EXTENSION` runs the first script and then each change, so there is no complete script for the newest version.

### Make a release

Follow `packaging/README.md`. `packaging/README.md` lists the files with the version. Tag only after the tests pass on `master`.

## 17. Limits and traps

**Limits**

- No negative leap seconds.
- UTC from 1958 to 1960 is an approximation.
- Uncertainties in months and years are converted with average lengths.
- The uncertainty of a product or quotient is only an estimate if the relative uncertainties are large.
- At most 127 periods for a time zone, and 511 time zones.
- The build with 32-bit ticks is not tested on GitHub. The Xcode projects have not been tried recently.

**Traps**

- **`e9` and `e18` are macros** for whole numbers. `e9` fits in 32 bits, so a product such as `2*e9 * 3` overflows unless one side is 64 bits.
- **`dateInit` can't be trusted alone.** A program can set the fields of a `DateCoords` itself and leave that one with any value. See `isInvalidDate`.
- **Comparing `LocalCalCoords` in different zones or frames calls `abort()`.** This is deliberate. It is an internal type, and such a comparison is always a mistake in the code.
- **`alignmentInstant` is wrong**, but nothing uses it.
