# Ultimate Datetime User Manual

Ultimate Datetime represents any instant from the Big Bang to the end of the year 99,999,999,999, to a resolution of one attosecond (10⁻¹⁸ second). It is a C library with interfaces for Julia, Python, C++, C# and R. Chapters 1 to 15 cover C and Julia equally, and explain the ideas that all six languages share. The others each have a chapter: [Python](#16-python), [C++](#17-c), [C#](#18-c) and [R](#19-r).

Every example was run on 30 December 2026 on Windows, with the library's IANA 2026f time zones and 27 leap seconds, and Julia 1.13.6. The results shown are the program's own.

## Contents

1. [Getting started](#1-getting-started)
2. [A quick tour](#2-a-quick-tour)
3. [The main ideas](#3-the-main-ideas)
4. [UTC dates and times](#4-utc-dates-and-times)
5. [Dates and calendars](#5-dates-and-calendars)
6. [Exact lengths of time](#6-exact-lengths-of-time)
7. [Calendar periods: years, months and days](#7-calendar-periods-years-months-and-days)
8. [Local times and time zones](#8-local-times-and-time-zones)
9. [Arithmetic](#9-arithmetic)
10. [Comparisons](#10-comparisons)
11. [Uncertain numbers](#11-uncertain-numbers)
12. [Saving values, and updating the library](#12-saving-values-and-updating-the-library)
13. [Errors](#13-errors)
14. [Limits](#14-limits)
15. [Troubleshooting](#15-troubleshooting)
16. [Python](#16-python)
17. [C++](#17-c)
18. [C#](#18-c)
19. [R](#19-r)
- [Appendix A. Julia reference](#appendix-a-julia-reference)
- [Appendix B. C reference](#appendix-b-c-reference)

---

## 1. Getting started

### Build the library

**Windows.** Open `Ultimate Datetime.sln` in Visual Studio 2022 and build the **Release, x64** configuration. The libraries go into `x64\Release`. A **Debug** build goes into `x64\Debug` and is several times slower.

**Linux and macOS.** With a C compiler installed, run this in the project folder:

```sh
sh build.sh test
```

It builds the libraries in `build/` and runs the C tests.

### Use it from Julia

It works with Julia 1.10 and 1.13. Install two packages once:

```julia
using Pkg
Pkg.add(["Nullables", "UnicodePlots"])
```

`Nullables` is required. `UnicodePlots` is only for the demonstration. Then, in each session, from the project folder:

```julia
include("Julia Integration/UltimateDT.jl")
```

This loads the library and runs its tests, which print their results. The file finds the C libraries in the project folder. On Windows it uses the Release build, unless the Debug build is newer.

For a guided tour, run `julia "Julia Integration/JuliaCon 2019 Demonstration.jl"` and press Enter to move through each step.

While a Julia session has the library open, Windows locks the DLLs, so close it before you rebuild.

### Use it from C

Include one header, `LocalDatetimeDLL/LocalDatetime.h`. It includes everything else.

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

`UltimateDatetimeDLL.dll` and `LocalDatetimeDLL.dll` must be in the same folder as your program, or on the `PATH`.

**Linux and macOS.** From the project folder:

```sh
cc -std=gnu11 -O2 -I. myprogram.c -o myprogram -Lbuild -lLocalDatetimeDLL -lUltimateDatetimeDLL "-Wl,-rpath,$PWD/build" -lm
```

If you only need UTC, you can include `UltimateDatetimeDLL/UltimateDatetime.h` and link only `UltimateDatetimeDLL`. You can include either header in as many files of your program as you like.

### Conventions in the examples

- In C examples, `s` is a buffer declared as `char s[130]`. Error checks are left out to save space. Your code should have them: see [Errors](#13-errors).
- In Julia examples, the text after `#>` is what Julia displays. A line ending in `;` displays nothing.
- `000000000 000000000` in a time is its nanoseconds and attoseconds.

---

## 2. A quick tour

### Julia

```julia
# A date and time in UTC, exactly, then to the nearest minute, give or take 5 minutes
UTCDatetime(y=2019, m=7, d=23, h=10, min=30)  #> 23-Jul-2019 10:30:00.000000000 000000000 UTC
UTCDatetime(y=2019, m=7, d=23, h=10, min=30, p=1, u=5)  #> 23-Jul-2019 10:30 ± 5 minutes UTC

# A local time, then the same instant somewhere else
meet = LocalDatetime(7, 23, 2019, "America/New_York"; h=10, p=1, u=1)
#> 23-Jul-2019 10:00 ± 1 minute America/New_York
translate(meet, tz="Asia/Kathmandu")      #> 23-Jul-2019 19:45 ± 1 minute Asia/Kathmandu
UTCDatetime(meet)                         #> 23-Jul-2019 14:00 ± 1 minute UTC

# The last day of 2016 had a leap second
UTCDatetime(y=2017, m=1, d=1) - UTCDatetime(y=2016, m=12, d=31)  #> 1d 0h 0m 1.000000000 000000000s TAI

# Two kinds of "one day later", on the night the clocks go back
noon = LocalDatetime(11, 2, 2019, "America/New_York"; h=12, p=1, u=1);
noon + TAIRelDatetime(d=1)                #> 03-Nov-2019 11:00 ± 1 minute America/New_York
noon + RelCalCoords(d=1)                  #> 03-Nov-2019 12:00 ± 1 minute America/New_York

# An uncertain comparison: must they be equal?  Can they be?
day = LocalDatetime(7, 4, 2019, "America/New_York"; p=3, u=1);
moment = LocalDatetime(7, 4, 2019, "Europe/Paris"; h=15, p=0, u=1);
day == moment                             #> false
day ==″ moment                            #> true

# The age of the Earth
UTCDatetime(gy=-4, y=-540000000, p=12, u=5)  #> 4,540,000,000 BCE ± 50 megayears UTC
```

### C

```c
	// A date and time in UTC, exactly, then to the nearest minute, give or take 5 minutes
	UTCDatetime u = createUTCDatetime(0, 2019, 7, 23, 10, 30, 0, 0, 0, 99, 0, 0, 1);
	printf("%s\n", asStringUTCDatetime(u, s, 0));
	u = createUTCDatetime(0, 2019, 7, 23, 10, 30, 0, 0, 0, 1, 5, 0, 1);
	printf("%s\n", asStringUTCDatetime(u, s, 0));

	// A local time, then the same instant somewhere else
	LocalDatetime meet = createLocalDatetime(0, 2019, 7, 23, 10, 0, 0, 0, 0, 1, 1, 0,
		"America/New_York", 'w', ' ', 1);
	printf("%s\n", asStringLocalDatetime(translateLocalDatetime(meet, "Asia/Kathmandu", 'w'), s));
	printf("%s\n", asStringUTCDatetime(createUTCDatetimeFromLocalDatetime(meet), s, 0));

	// The last day of 2016 had a leap second
	UTCDatetime a = createUTCDatetime(0, 2016, 12, 31, 0, 0, 0, 0, 0, 99, 0, 0, 1);
	UTCDatetime b = createUTCDatetime(0, 2017, 1, 1, 0, 0, 0, 0, 0, 99, 0, 0, 1);
	printf("%s\n", asStringTAIRelDatetime(diffUTCDatetimes(b, a), s));

	// Two kinds of "one day later", on the night the clocks go back
	LocalDatetime noon = createLocalDatetime(0, 2019, 11, 2, 12, 0, 0, 0, 0, 1, 1, 0,
		"America/New_York", 'w', ' ', 1);
	TAIRelDatetime hours24 = createTAIRelDatetime(0, 1, 0, 0, 0, 0, 0, 0, 99, 0);
	RelCalCoords oneDay = createRelCalCoords(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 99, 0, LDOM);
	printf("%s\n", asStringLocalDatetime(addRelToLocalDatetime(noon, hours24, 1), s));
	printf("%s\n", asStringLocalDatetime(addRelCalToLocalDatetime(noon, oneDay, 1), s));

	// An uncertain comparison: must they be equal?  Can they be?
	LocalDatetime day = createLocalDatetime(0, 2019, 7, 4, 0, 0, 0, 0, 0, 3, 1, 0,
		"America/New_York", 'w', ' ', 1);
	LocalDatetime moment = createLocalDatetime(0, 2019, 7, 4, 15, 0, 0, 0, 0, 0, 1, 0,
		"Europe/Paris", 'w', ' ', 1);
	printf("%d %d\n", mustEqualLocalDatetimes(day, moment), canEqualLocalDatetimes(day, moment));
```

Output:

```text
23-Jul-2019 10:30:00.000000000 000000000 UTC
23-Jul-2019 10:30 +/- 5 minutes UTC
23-Jul-2019 19:45 +/- 1 minute Asia/Kathmandu
23-Jul-2019 14:00 +/- 1 minute UTC
1d 0h 0m 1.000000000 000000000s TAI
03-Nov-2019 11:00 +/- 1 minute America/New_York
03-Nov-2019 12:00 +/- 1 minute America/New_York
0 1
```

---

## 3. The main ideas

### The types

Both languages use the same types and names, except for uncertain numbers.

| Type | What it is | Example |
|---|---|---|
| `UTCDatetime` | An instant in UTC, with its precision and uncertainty | 23-Jul-2019 14:00 ± 1 minute UTC |
| `LocalDatetime` | An instant in a time zone, with its precision and uncertainty | 23-Jul-2019 10:00 ± 1 minute America/New_York |
| `TAIRelDatetime` | An exact length of time, in seconds | 1d 0h 0m 1s |
| `RelCalCoords` | A period on a calendar, whose length depends on where it starts | 1 year 2 months |
| `DateCoords` | A date on a calendar | 14 September 1752 |
| `CalCoords` | A date and time on a calendar, with no time zone | 14 September 1752 09:00 |
| `LocalCalCoordsDT` | A `CalCoords` with a time zone, but no precision | 23-Jul-2019 10:00 America/New_York |
| `UTCOffset` | The difference between two clocks | -05:00 |
| `UncertainFloat64` (Julia), `UncertainDouble` (C) | A number with an uncertainty | 10 ± 2 |
| `TAITicks`, `TAIRelTicks` | The count of seconds underneath | 436320212430637852.000000000 |

**Which should you use?** `LocalDatetime` for times that belong to a place, and `UTCDatetime` for the rest. Use `RelCalCoords` to add months or "the same time tomorrow", and `TAIRelDatetime` to add an exact number of hours or seconds.

### TAI, UTC and local time

- **TAI** (International Atomic Time) is a steady count of seconds. The library counts them from an epoch it treats as the Big Bang, noon on 25 December 13,826,151,189 BCE. Every `UTCDatetime` and `LocalDatetime` holds this count in its `tai` field, which identifies the instant.
- **UTC** follows the calendar and the Earth's rotation, so leap seconds are added to it. The library knows when each one occurred.
- **Local time** is UTC plus an offset that depends on the place and date.

Because each datetime carries its TAI count, differences are exact: they include leap seconds, daylight saving and time zone changes.

### Years

Years have no gap at zero: 2019 is `2019`, 1 BCE is `0`, 2 BCE is `-1`, and 44 BCE is `-43`.

Billions of years are held separately, in `gigayear` (`gy` in Julia). 4,540,000,000 BCE is a `gigayear` of -4 and a year of -540,000,000. Both must have the same sign. For ordinary dates, use 0.

### Precision and uncertainty

Datetimes and lengths of time can say how accurately they are known.

- **Precision** is the unit the value is given in.
- **Uncertainty** is how many of those units it may be off by, either way.

| Precision | Datetime or `RelCalCoords` | `TAIRelDatetime` | Largest uncertainty |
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

A `TAIRelDatetime` can also have a precision of 16, for 10¹³ days.

Four things to know:

- **The default is 99**, an exact value with no uncertainty.
- **An uncertainty of 0 means half a unit** when there is a precision. A time to the nearest minute displays as "± 30 seconds".
- **A negative uncertainty counts the next smaller unit**, and must be at least half of the larger one. With a precision of seconds, -8 is 0.8 second.
- **Creating a value cuts it to its precision.** The uncertainty is then measured from the *start* of that unit.

The last point can surprise you. 23 July with a precision of days is stored as midnight, so "± 12 hours" reaches back to noon on the 22nd, and does not include the evening of the 23rd:

```julia
aday = UTCDatetime(y=2019, m=7, d=23, h=18, p=3)  #> 23-Jul-2019 ± 12 hours UTC
aday.hour                                 #> 0x00
aday ==″ UTCDatetime(y=2019, m=7, d=22, h=18)       # Can it be 18:00 on the 22nd?
#> true
aday ==″ UTCDatetime(y=2019, m=7, d=23, h=18)       # Can it be 18:00 on the 23rd?
#> false
UTCDatetime(y=2019, m=7, d=23, p=3, u=1) ==″ UTCDatetime(y=2019, m=7, d=23, h=18)  #> true
```

If you mean "some time on 23 July", use an uncertainty of 1 day, or noon with an uncertainty of 12 hours (`h=12, p=2, u=12`).

### Calendars

A calendar is a number. It is the same in both languages: the `calendar` argument in C, and `cal` in Julia (`c` for a `UTCDatetime`).

| Value | Calendar |
|---|---|
| 0 | Gregorian. It is Julian up to 4 October 1582, and the next day is 15 October 1582. |
| 1 | Julian, for all dates |
| 2 | Swedish, including its 30 February 1712 |
| `yyyymmdd` | Julian up to and including this date, then Gregorian. From 15821004 to 41000228. |

Some countries' last Julian dates, to use as the calendar:

| Country | Calendar |
|---|---|
| Italy, Spain, Portugal, Poland | 0 |
| Britain and its colonies | 17520902 |
| Russia | 19180131 |
| Greece | 19230215 |

### Leap seconds in the future: futureAdjust

Leap seconds are announced only a few months ahead, and governments change time zones. If the library is updated later, a saved future time and its TAI count may no longer agree. `futureAdjust` (`f` or `fa` in Julia) says which one you want to keep:

| Value | Keep | Use it for |
|---|---|---|
| 1 | The date and time as written | A meeting at 10:00 |
| 2 | The instant | An eclipse, or a satellite launch window |
| 0 | Not needed | Only allowed up to the end of 2016, when the last leap second was added |

If you are not sure, use 1. It only matters when you [update saved values](#12-saving-values-and-updating-the-library).

---

## 4. UTC dates and times

### Create one

**Julia.** `UTCDatetime` takes only named arguments. Leave out what you don't need.

```julia
UTCDatetime(y=2019, m=7, d=23)            #> 23-Jul-2019 00:00:00.000000000 000000000 UTC
UTCDatetime(y=2019, m=7, d=23, p=3, u=1)  #> 23-Jul-2019 ± 1 day UTC
UTCDatetime(y=2019, m=7, d=23, h=10, min=30, s=15, ns=123456789, as=987654321)
#> 23-Jul-2019 10:30:15.123456789 987654321 UTC
UTCDatetime(y=2019, m=7, d=23, h=10, min=30, s=15, ns=123456789, p=-3, u=2)
#> 23-Jul-2019 10:30:15.123 ± 2 milliseconds UTC
UTCDatetime(y=2019, m=7, d=23, dfrac=0.75, p=0)                   # A fraction of a day
#> 23-Jul-2019 18:00:00 ± 500 milliseconds UTC
UTCDatetime(y=2019, m=7, d=23, h=10, splusfrac=15.25, p=-2)       # Seconds with a fraction
#> 23-Jul-2019 10:00:15.25 ± 5 milliseconds UTC
UTCDatetime(y=-43, m=3, d=15, p=3)                                # 44 BCE
#> 15-Mar-44 BCE ± 12 hours UTC
UTCDatetime(y=2019, m=7, p=4)             #> Jul-2019 ± 15 days UTC
UTCDatetime(y=2019, p=5)                  #> 2019 ± 6 months UTC
UTCDatetime(gy=-13, y=-800000000, p=12, u=2)  #> 13,800,000,000 BCE ± 20 megayears UTC
```

| Argument | Meaning | Default |
|---|---|---|
| `gy` | Billions of years | 0 |
| `y`, `m`, `d` | Year, month, day | 0, 1, 1 |
| `h`, `min`, `s` | Hour, minute, second | 0 |
| `ns`, `as` | Nanoseconds, attoseconds | 0 |
| `dfrac` | Fraction of a day, instead of the time | 0.0 |
| `splusfrac` | Seconds and a fraction, instead of `s`, `ns` and `as` | 0.0 |
| `p`, `u` | Precision, uncertainty | 99, 0 |
| `c` | Calendar of the date given | 0 |
| `f` | `futureAdjust` | 1 |

The year defaults to 0, which is 1 BCE, so don't forget it.

**C.** All the arguments are required. Use 99 and 0 for the precision and uncertainty of an exact value.

```c
UTCDatetime createUTCDatetime(int8_t gigayear, int32_t year, uint8_t month, uint8_t dayOfMonth,
	uint8_t hour, uint8_t minute, uint8_t second, uint32_t nanosecond, uint32_t attosecond,
	int8_t precision, int8_t uncertainty, uint32_t calendar, uint8_t futureAdjust);
```

```c
	UTCDatetime u = createUTCDatetime(0, 2019, 7, 23, 10, 30, 15, 123456789, 0, -3, 2, 0, 1);
	printf("%s\n", asStringUTCDatetime(u, s, 0));
	// 0.75 of a day, to the second
	u = createUTCDatetimeFromDayFrac(0, 2019, 7, 23, 0.75, 0, 0, 0, 1);
	printf("%s\n", asStringUTCDatetime(u, s, 0));
	// 10:00 and 15.25 seconds, to the hundredth of a second
	u = createUTCDatetimeFromSecondFrac(0, 2019, 7, 23, 10, 0, 15.25, -2, 0, 0, 1);
	printf("%s\n", asStringUTCDatetime(u, s, 0));
	// The ides of March, 44 BCE
	u = createUTCDatetime(0, -43, 3, 15, 0, 0, 0, 0, 0, 3, 0, 0, 1);
	printf("%s\n", asStringUTCDatetime(u, s, 0));
```

Output:

```text
23-Jul-2019 10:30:15.123 +/- 2 milliseconds UTC
23-Jul-2019 18:00:00 +/- 500 milliseconds UTC
23-Jul-2019 10:00:15.25 +/- 5 milliseconds UTC
15-Mar-44 BCE +/- 12 hours UTC
```

### Dates on another calendar

Give the calendar the date was written in. The value is stored on the Gregorian calendar, so that is how it is displayed.

```julia
UTCDatetime(y=1752, m=9, d=2, c=17520902, p=3, u=1)      # 2 September in Britain
#> 13-Sep-1752 ± 1 day UTC
```

In C, `asStringUTCDatetime` can also display it on any calendar:

```c
	UTCDatetime u = createUTCDatetime(0, 1752, 9, 2, 0, 0, 0, 0, 0, 3, 1, 17520902, 1);
	printf("%s\n", asStringUTCDatetime(u, s, 0));
	printf("%s\n", asStringUTCDatetime(u, s, 17520902));
```

Output:

```text
13-Sep-1752 +/- 1 day UTC
02-Sep-1752 +/- 1 day Universal Julian
```

### Read one

| You want | Julia | C |
|---|---|---|
| Text | `string(x)` | `asStringUTCDatetime(x, s, calendar)` |
| Year, month, day | `x.year`, `x.month`, `x.dayOfMonth` | The same |
| Billions of years | `x.gigayear` | The same |
| Hour, minute, second | `x.hour`, `x.minute`, `x.second` | The same |
| Nanoseconds | `UltimateDatetime.getNano(x)` | `getUTCNanosecond(x)` |
| Attoseconds | `UltimateDatetime.getAtto(x)` | `getUTCAttosecond(x)` |
| Precision, uncertainty | `x.precision`, `x.uncertainty` | The same |
| TAI count | `x.tai` | The same |

Treat the fields as read-only in C. To change a value, create a new one: otherwise the fields and the TAI count will disagree.

Small fields are unsigned bytes in Julia, so they display in hexadecimal. Use `Int`:

```julia
x = UTCDatetime(y=2019, m=7, d=23, h=10, min=30, s=15, ns=5);
x.hour                                    #> 0x0a
Int(x.hour), Int(x.minute), Int(x.second), Int(UltimateDatetime.getNano(x))  #> (10, 30, 15, 5)
x.tai                                     #> 436320212430637852.000000005000000000
UTCDatetime(x.tai, p=0, u=1)                 # From a TAI count
#> 23-Jul-2019 10:30:15 ± 1 second UTC
```

```c
	UTCDatetime x = createUTCDatetime(0, 2019, 7, 23, 10, 30, 15, 5, 0, 99, 0, 0, 1);
	printf("%d-%02d-%02d %02d:%02d:%02d.%09u\n", (int)x.year, x.month, x.dayOfMonth,
		x.hour, x.minute, x.second, getUTCNanosecond(x));
	printf("%s\n", asStringTAITicks(x.tai));
	// From a TAI count: precision, uncertainty, futureAdjust
	printf("%s\n", asStringUTCDatetime(deriveUTCDatetime(x.tai, 0, 1, 1), s, 0));
```

Output:

```text
2019-07-23 10:30:15.000000005
436320212430637852.000000005000000000
23-Jul-2019 10:30:15 +/- 1 second UTC
```

### Leap seconds

A leap second is written as second 60. It is only accepted when there was one:

```julia
UTCDatetime(y=2016, m=12, d=31, h=23, min=59, s=60)  #> 31-Dec-2016 23:59:60.000000000 000000000 UTC
UTCDatetime(y=2015, m=12, d=31, h=23, min=59, s=60)
#> FAILED Second equals 60, but this is not a leap second
#> Nullable{UTCDatetime}()
UTCDatetime(y=2016, m=12, d=31, h=23, min=59, s=59) + TAIRelDatetime(s=1)
#> 31-Dec-2016 23:59:60.000000000 000000000 UTC
```

### UTC before 1972

| Period | What the library does |
|---|---|
| Before 1958 | Days of exactly 86,400 seconds |
| 1958 to 1960 | There was no official UTC. The 1.422818 s that atomic time gained is spread evenly. |
| 1961 to 1971 | The official formula, in which seconds were slightly longer and there were small jumps |
| From 1972 | Ordinary seconds, and leap seconds |
| From 2400 | No more leap seconds |

So a difference that crosses 1958 to 1971 includes fractions of a second:

```julia
UTCDatetime(y=2019, m=7, d=20) - UTCDatetime(y=1969, m=7, d=20)
#> 18,262d 0h 0m 29.427598000 000000000s TAI
```

The clock went *back* twice, by 0.05 s on 1 August 1961 and 0.1 s on 1 February 1968. Times just before and just after share a TAI count. The library remembers which side each is on, so comparisons stay in the right order. A sum that crosses one of these jumps can be off by the size of the jump.

---

## 5. Dates and calendars

`DateCoords` is a date on a calendar. `CalCoords` is a date and time on a calendar. Neither has a time zone or a TAI count, although they display with "UTC" or "Universal". Use them for calendar arithmetic, for converting between calendars, and for finding dates such as "the fourth Thursday".

### Create one

**Julia.** The order is month, day, year.

```julia
DateCoords(7, 4, 1776)                    #> 04-Jul-1776 00:00:00.000000000 000000000 UTC
DateCoords(10, 25, 1917, cal=1)              # On the Julian calendar
#> 25-Oct-1917 00:00:00.000000000 000000000 Universal Julian
DateCoords(185, 2019)                        # The 185th day of 2019
#> 04-Jul-2019 00:00:00.000000000 000000000 UTC
CalCoords(7, 23, 2019, h=10, min=30)      #> 23-Jul-2019 10:30:00.000000000 000000000 UTC
DateCoords(2, 30, 1712, cal=2)               # Only in Sweden
#> 30-Feb-1712 00:00:00.000000000 000000000 Universal Swedish
DateCoords(9, 5, 1752, cal=17520902)         # Skipped in Britain
#> FAILED Invalid day of the month
#> Nullable{DateCoords}()
```

**C.** The order is billions of years, year, month, day.

```c
	DateCoords d = createDateCoords(0, 1917, 10, 25, 1);
	printf("%s\n", asStringDateCoords(d, s));
	d = createDateCoordsFromDayOfYear(0, 2019, 185, 0);
	printf("%d-%02d-%02d\n", (int)d.year, d.month, d.dayOfMonth);
	CalCoords c = createCalCoords(0, 2019, 7, 23, 10, 30, 0, 0, 0, 0);
	printf("%s\n", asStringCalCoords(c, s));
```

Output:

```text
25-Oct-1917 00:00:00.000000000 000000000 Universal Julian
2019-07-04
23-Jul-2019 10:30:00.000000000 000000000 UTC
```

### Find a date by its weekday

The arguments are the year, month, week number (1 to 5, or 6 for the last), and weekday (0 = Sunday to 6 = Saturday). `after` is the earliest day of the month to consider, and is 1 unless you give it.

```julia
DateCoords(2019, 11, 4, 4)                   # Thanksgiving: the 4th Thursday in November
#> 28-Nov-2019 00:00:00.000000000 000000000 UTC
DateCoords(2019, 5, 6, 1)                    # Memorial Day: the last Monday in May
#> 27-May-2019 00:00:00.000000000 000000000 UTC
DateCoords(2020, 11, 1, 2, after=2)          # US election day: the 1st Tuesday from 2 November
#> 03-Nov-2020 00:00:00.000000000 000000000 UTC
CalCoords(2019, 11, 4, 4, h=16)              # With a time
#> 28-Nov-2019 16:00:00.000000000 000000000 UTC
DateCoords(2019, 11, 5, 1)                   # There is no 5th Monday
#> FAILED Invalid day of the month
#> Nullable{DateCoords}()
```

In C, `createDateCoordsFromWeekdayRule` and `createCalCoordsFromWeekdayRule` take the same values. `dayOfMonthFromWeekdayRule` returns only the day, or 0 if there is no such date:

```c
	// Billions of years, year, month, on or after day, week number, weekday, calendar
	uint8_t day = dayOfMonthFromWeekdayRule(0, 2019, 11, 1, 4, 4, 0);
	printf("4th Thursday in November 2019: %d\n", day);
	printf("5th Monday in November 2019: %d\n", dayOfMonthFromWeekdayRule(0, 2019, 11, 1, 5, 1, 0));
	printf("%s\n", asStringDateCoords(createDateCoordsFromWeekdayRule(0, 2019, 11, 1, 4, 4, 0), s));
	// The other way: the weekday of a date.  0 is Sunday, and 8 or more is an error.
	printf("Weekday of 4 July 1776: %d\n", dayOfTheWeek(createDateCoords(0, 1776, 7, 4, 0)));
```

Output:

```text
4th Thursday in November 2019: 28
5th Monday in November 2019: 0
28-Nov-2019 00:00:00.000000000 000000000 UTC
Weekday of 4 July 1776: 4
```

`dayOfTheWeek` has no Julia version.

### Convert between calendars

```julia
asJulian(DateCoords(7, 4, 1776))          #> 23-Jun-1776 00:00:00.000000000 000000000 Universal Julian
asGregorian(DateCoords(10, 25, 1917, cal=1))          # Russia's October Revolution
#> 07-Nov-1917 00:00:00.000000000 000000000 UTC
asCalendar(DateCoords(9, 13, 1752), 17520902)  #> 02-Sep-1752 00:00:00.000000000 000000000 Universal Julian
DateCoords(7, 4, 1776) == DateCoords(6, 23, 1776, cal=1)  #> true
```

```c
	DateCoords d = createDateCoords(0, 1917, 10, 25, 1);
	DateCoords g = convertToUTCGregorian(d);
	printf("%s\n", asStringDateCoords(g, s));
	printf("%s\n", asStringDateCoords(convertToJulian(g), s));
	printf("%s\n", asStringDateCoords(convertToCalendar(g, 19180131), s));
	printf("The same day: %d\n", isEqualDateCoords(d, g));
```

Output:

```text
07-Nov-1917 00:00:00.000000000 000000000 UTC
25-Oct-1917 00:00:00.000000000 000000000 Universal Julian
25-Oct-1917 00:00:00.000000000 000000000 Universal Julian
The same day: 1
```

For a `CalCoords`, use the same functions in Julia, and `convertCalToUTCGregorian`, `convertCalToJulian` and `convertCalToCalendar` in C.

### Make it an instant

In C, `createUTCDatetimeFromCalCoords(cc, precision, uncertainty, futureAdjust)` treats a `CalCoords` as UTC, and `createLocalCalCoordsDTFromCalCoords(cc, zone, frame, bOrA, futureAdjust)` puts it in a time zone. In Julia, create a `UTCDatetime` or `LocalDatetime` from its fields.

---

## 6. Exact lengths of time

A `TAIRelDatetime` is a fixed number of seconds. Here a day is always 86,400 seconds, an hour 3,600 and a minute 60. It can be negative.

```julia
TAIRelDatetime(d=1, h=2, m=30)               # m is minutes here
#> 1d 2h 30m 0.000000000 000000000s TAI
TAIRelDatetime(h=2, p=2, u=1)             #> 2h +/- 1 hour TAI
TAIRelDatetime(splusfrac=2.5, p=-1)       #> 2.5s +/- 50 milliseconds TAI
TAIRelDatetime(dfrac=1.5, p=1)            #> 1d 12h 0m +/- 30 seconds TAI
TAIRelDatetime(h=1, isneg=true)           #> -1h 0m 0.000000000 000000000s TAI
TAIRelDatetime(h=36)
#> FAILED Hours greater than 23
#> Nullable{TAIRelDatetime}()
```

```c
	// Billions of days, days, hours, minutes, seconds, ns, as, isNegative, precision, uncertainty
	TAIRelDatetime r = createTAIRelDatetime(0, 1, 2, 30, 0, 0, 0, 0, 99, 0);
	printf("%s\n", asStringTAIRelDatetime(r, s));
	r = createTAIRelDatetimeFromSecondFrac(2.5, -1, 0);
	printf("%s\n", asStringTAIRelDatetime(r, s));
	r = createTAIRelDatetimeFromDayFrac(1.5, 1, 0);
	printf("%s = %.1f seconds\n", asStringTAIRelDatetime(r, s), doubleSecondsRelDatetime(r));
```

Output:

```text
1d 2h 30m 0.000000000 000000000s TAI
2.5s +/- 50 milliseconds TAI
1d 12h 0m +/- 30 seconds TAI = 129600.0 seconds
```

| Julia argument | Meaning | Limit |
|---|---|---|
| `gd` | Billions of days | |
| `d` | Days | Under 10⁹ |
| `h`, `m`, `s` | Hours, **minutes**, seconds | 23, 59, 59 |
| `ns`, `as` | Nanoseconds, attoseconds | Under 10⁹ |
| `dfrac` | Days and a fraction, instead of the others | |
| `splusfrac` | Seconds and a fraction, instead of the others | |
| `isneg` | `true` for a negative length | |
| `p`, `u` | Precision, uncertainty | |

- **The parts are not carried over.** 36 hours is an error: use 1 day and 12 hours, or `dfrac=1.5`.
- **`dfrac` and `splusfrac` are used alone.** Combining them with days, hours or the other parts is an error. For a negative length, add `isneg=true` or give a negative number.
- **A fraction has the precision of a double**, about 16 digits. Without `p`, it displays with that small uncertainty.

---

## 7. Calendar periods: years, months and days

A `RelCalCoords` is a period such as "1 year and 2 months". Its length in seconds depends on where it starts. The parts can be any size, and are carried over, except that days never become months.

```julia
RelCalCoords(y=1, m=2, d=3)               #> 1 year 2 months 3 days
RelCalCoords(m=14, h=30)                  #> 1 year 2 months 1 day 6h
RelCalCoords(d=1, isneg=true)             #> -1 day
```

```c
	// Billions of years, years, months, days, hours, minutes, seconds, ns, as,
	//	isNegative, precision, uncertainty, end of month convention
	RelCalCoords r = createRelCalCoords(0, 0, 14, 0, 30, 0, 0, 0, 0, 0, 99, 0, LDOM);
	printf("%s\n", asStringRelCalCoords(r, s));
```

Output:

```text
1 year 2 months 1 day 6h
```

The Julia arguments are `gy`, `y`, `m` (months), `d`, `h`, `min`, `s`, `ns`, `as`, `isneg`, `p`, `u` and `eom`.

### Adding months: the end of the month

What is one month after 31 January? There is no 31 February, so you choose:

| Convention | Meaning | 31 Jan 2019 + 1 month |
|---|---|---|
| `LDOM` (default) | The last day of the month | 28 February |
| `NDONM` | Continue the missing days in the next month | 3 March |
| `EOMError` | Report an error | Error |

```julia
jan31 = CalCoords(1, 31, 2019);
jan31 + RelCalCoords(m=1)                 #> 28-Feb-2019 00:00:00.000000000 000000000 UTC
jan31 + RelCalCoords(m=1, eom=NDONM)      #> 03-Mar-2019 00:00:00.000000000 000000000 UTC
jan31 + RelCalCoords(m=1, eom=EOMError)
#> FAILED Invalid day of the month
#> Nullable{CalCoords}()
```

```c
	CalCoords jan31 = createCalCoords(0, 2019, 1, 31, 0, 0, 0, 0, 0, 0);
	RelCalCoords month = createRelCalCoords(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 99, 0, NDONM);
	printf("%s\n", asStringCalCoords(addRelCalToCalCoords(jan31, month), s));
```

Output:

```text
03-Mar-2019 00:00:00.000000000 000000000 UTC
```

### How the arithmetic works

- **Years and months are added first**, then days, then the time. The convention applies after the years and months.
- **Subtracting returns to the start**, unless a convention was needed: 31 January + 1 month - 1 month is 28 January with `LDOM`.
- **Days are counted on the calendar**, so skipped dates are jumped over.
- **Leap seconds are ignored.** Every calendar day counts as 24 hours.

```julia
jan31 + RelCalCoords(m=1) - RelCalCoords(m=1)  #> 28-Jan-2019 00:00:00.000000000 000000000 UTC
CalCoords(9, 2, 1752, cal=17520902) + RelCalCoords(d=1)        # In Britain
#> 14-Sep-1752 00:00:00.000000000 000000000 UTC
CalCoords(7, 23, 2019) - CalCoords(7, 4, 1776)  #> 243 years 19 days
CalCoords(3, 30, 2019) - CalCoords(1, 31, 2019)  #> 58 days
```

A difference has as many whole months as possible, then days. The last example is 58 days, because one month after 31 January would be 31 February.

Two `RelCalCoords` cannot be added to each other. Add them to the date one at a time.

---

## 8. Local times and time zones

A `LocalDatetime` has a date and time, a time zone, a precision and uncertainty, and a TAI count, in 48 bytes.

### Create one

**Julia.** The order is month, day, year, zone. The rest are named.

```julia
LocalDatetime(7, 23, 2019, "America/New_York"; h=10, p=1, u=1)
#> 23-Jul-2019 10:00 ± 1 minute America/New_York
LocalDatetime(7, 23, 2019, "Asia/Tokyo")  #> 23-Jul-2019 00:00:00.000000000 000000000 Asia/Tokyo
LocalDatetime(UTCDatetime(y=2019, m=7, d=23, h=14, p=1, u=1), "Asia/Kolkata")
#> 23-Jul-2019 19:30 ± 1 minute Asia/Kolkata
```

| Argument | Meaning | Default |
|---|---|---|
| Fifth, unnamed | Frame: 2 = wall clock, 1 = standard time, 0 = universal | 2 |
| `gy`, `h`, `min`, `s`, `ns`, `as` | As for a `UTCDatetime` | 0 |
| `p`, `u` | Precision, uncertainty | 99, 0 |
| `cal` | Calendar | 0 |
| `ba` | Which of two repeated times: `'b'` or 1 is the first, `'a'` or 2 is the second | 0 |
| `fa` | `futureAdjust` | 1 |

**C.**

```c
LocalDatetime createLocalDatetime(int8_t gigayear, int32_t year, uint8_t month, uint8_t dayOfMonth,
	uint8_t hour, uint8_t minute, uint8_t second, uint32_t nanosecond, uint32_t attosecond,
	int8_t precision, int8_t uncertainty, uint32_t calendar, const char timezone[], uint8_t frame,
	uint8_t bOrA, uint8_t futureAdjust);
```

`frame` is `'w'`, `'s'` or `'u'` (or 2, 1 or 0). `bOrA` is `' '`, `'b'` or `'a'` (or 0, 1 or 2).

```c
	LocalDatetime t = createLocalDatetime(0, 2019, 7, 23, 10, 0, 0, 0, 0, 1, 1, 0,
		"America/New_York", 'w', ' ', 1);
	printf("%s\n", asStringLocalDatetime(t, s));
	UTCDatetime u = createUTCDatetime(0, 2019, 7, 23, 14, 0, 0, 0, 0, 1, 1, 0, 1);
	// Zone, frame, calendar, futureAdjust
	printf("%s\n", asStringLocalDatetime(createLocalDatetimeFromUTCDatetime(u, "Asia/Kolkata", 'w', 0, 1), s));
```

Output:

```text
23-Jul-2019 10:00 +/- 1 minute America/New_York
23-Jul-2019 19:30 +/- 1 minute Asia/Kolkata
```

### Zone names

Use names from the IANA database, such as `Europe/London`, with the same capital letters. The library has 440 zones and their older names. An older name works, but the current one is displayed:

```julia
LocalDatetime(7, 23, 2019, "US/Eastern")  #> 23-Jul-2019 00:00:00.000000000 000000000 America/New_York
timeZoneName(LocalDatetime(7, 23, 2019, "US/Eastern"))  #> "America/New_York"
LocalDatetime(7, 23, 2019, "America/Boston")
#> FAILED Invalid timezone
#> Nullable{LocalDatetime}()
```

- For UTC, use `"UTC"`. It displays as `Etc/UTC`.
- Prefer a city to an abbreviation. `"EST"` is accepted, but it is an old name for `America/Panama`, which has no daylight saving.
- The names are listed in `TZ Database/zone-numbers.txt`.

### Frames of reference

Each time is in one of three frames. Wall time is what clocks show, and is the default. Standard time leaves out daylight saving.

```julia
meet = LocalDatetime(7, 23, 2019, "America/New_York"; h=10, p=1, u=1);
translate(meet, f=1)                      #> 23-Jul-2019 09:00 ± 1 minute America/New_York Standard
translate(meet, f=0)                      #> 23-Jul-2019 14:00 ± 1 minute UTC
```

### Translate to another zone or frame

| | Julia | C |
|---|---|---|
| Another zone | `translate(x, tz="Europe/London")` | `translateLocalDatetime(x, "Europe/London", 'w')` |
| Another frame | `translate(x, f=1)` | `translateLocalDatetime(x, getLDTTimeZoneName(x), 's')` |
| To UTC | `UTCDatetime(x)` | `createUTCDatetimeFromLocalDatetime(x)` |
| From UTC | `LocalDatetime(u, "Europe/London")` | `createLocalDatetimeFromUTCDatetime(u, "Europe/London", 'w', 0, 1)` |

These keep the exact instant, and do not round again. That matters for a precision of days. The 4th of July in Tokyo starts at midnight there, which is still the 3rd in New York:

```julia
tokyo = LocalDatetime(7, 4, 2019, "Asia/Tokyo"; p=3, u=1)  #> 04-Jul-2019 ± 1 day Asia/Tokyo
translate(tokyo, tz="America/New_York")   #> 03-Jul-2019 ± 1 day America/New_York
translate(translate(tokyo, tz="America/New_York"), tz="Asia/Tokyo")  #> 04-Jul-2019 ± 1 day Asia/Tokyo
```

### When the clocks go forward: skipped times

On 10 March 2019, New York clocks went from 02:00 to 03:00. 02:30 did not happen, so it is an error:

```julia
LocalDatetime(3, 10, 2019, "America/New_York"; h=2, min=30)
#> FAILED Datetime is within a skipped period created by a daylight savings time or GMT offset transition
#> Nullable{LocalDatetime}()
```

### When the clocks go back: repeated times

On 3 November 2019, 01:30 happened twice, so you must say which one. The first displays with `(-)` and the second with `(+)`.

```julia
LocalDatetime(11, 3, 2019, "America/New_York"; h=1, min=30)
#> FAILED Before / after specification invalid or missing during an ambiguous period created by a daylight savings time or GMT offset transition
#> Nullable{LocalDatetime}()
first130 = LocalDatetime(11, 3, 2019, "America/New_York"; h=1, min=30, ba='b')
#> 03-Nov-2019 01:30:00.000000000 000000000 America/New_York (-)
second130 = LocalDatetime(11, 3, 2019, "America/New_York"; h=1, min=30, ba='a')
#> 03-Nov-2019 01:30:00.000000000 000000000 America/New_York (+)
second130 - first130                      #> 1h 0m 0.000000000 000000000s TAI
```

```c
	LocalDatetime t = createLocalDatetime(0, 2019, 11, 3, 1, 30, 0, 0, 0, 99, 0, 0,
		"America/New_York", 'w', ' ', 1);
	if (t.ldtInit & MissingBOrA) // It happened twice, so choose the first
		t = createLocalDatetime(0, 2019, 11, 3, 1, 30, 0, 0, 0, 99, 0, 0,
			"America/New_York", 'w', 'b', 1);
	printf("%s\n", asStringLocalDatetime(t, s));
```

Output:

```text
03-Nov-2019 01:30:00.000000000 000000000 America/New_York (-)
```

You can always give `ba`. It is ignored if the time was not repeated.

### Read one

The fields `year`, `month`, `dayOfMonth`, `hour`, `minute`, `second`, `gigayear`, `precision`, `uncertainty`, `calendar` and `tai` are as for a `UTCDatetime`. `sToWMinutes` is the daylight saving in minutes.

| You want | Julia | C |
|---|---|---|
| Text | `string(x)` | `asStringLocalDatetime(x, s)` |
| Zone name | `timeZoneName(x)` | `getLDTTimeZoneName(x)` |
| Nanoseconds | `UltimateDatetime.getNano(x)` | `getLDTNanoSecond(x)` |
| Attoseconds | `UltimateDatetime.getAtto(x)` | `getLDTAttosecond(x)` |

### Historical local times

The library has each zone's full history, including local mean time before standard time began. You can combine a zone with a country's calendar:

```julia
moscow = LocalDatetime(10, 25, 1917, "Europe/Moscow"; cal=19180131, h=21, min=40, p=1, u=5)
#> 25-Oct-1917 21:40 ± 5 minutes Europe/Moscow Julian
UTCDatetime(moscow)                       #> 07-Nov-1917 18:08 ± 5 minutes UTC
UTCDatetime(LocalDatetime(1, 1, 1850, "America/New_York"; h=12))
#> 01-Jan-1850 16:56:01.600000000 000000000 UTC
```

A zone doesn't choose a calendar by itself. Without `cal`, a date is Gregorian.

### LocalCalCoordsDT

This is an earlier, larger type, without a precision or TAI count. Use it if you want calendar fields with nanoseconds stored directly, or exact plain comparisons across zones. Otherwise use `LocalDatetime`. In Julia the zone and frame are required, and `fa` is 2 unless you give it.

```julia
lcc = LocalCalCoordsDT(7, 23, 2019, "America/New_York", 2; h=10)
#> 23-Jul-2019 10:00:00.00 America/New_York
translate(lcc, tz="Europe/London")        #> 23-Jul-2019 15:00:00.00 Europe/London
translateToUniversal(lcc)                 #> 23-Jul-2019 14:00:00.00 UTC
LocalDatetime(lcc, p=1, u=1)              #> 23-Jul-2019 10:00 ± 1 minute America/New_York
LocalCalCoordsDT(meet)                    #> 23-Jul-2019 10:00:00.00 America/New_York
```

### UTCOffset

A `UTCOffset` is the difference between two frames. You rarely need one, because the zones handle offsets for you. Its type says what it converts:

| Type | From, to | | Type | From, to |
|---|---|---|---|---|
| `"u-s"` | Universal to standard | | `"s-u"` | Standard to universal |
| `"s-w"` | Standard to wall | | `"w-s"` | Wall to standard |
| `"u-w"` | Universal to wall | | `"w-u"` | Wall to universal |

```julia
est = UTCOffset(isneg=1, h=5, typ="u-s")  #> -05:00 u-s
est + UTCOffset(h=1, typ="s-w")           #> -04:00 u-w
CalCoords(7, 23, 2019, h=2) + est         #> 22-Jul-2019 21:00:00.000000000 000000000 UTC
```

Two offsets can only be added if the first ends where the second begins. `"sp1"`, `"dp1"`, `"wp1"` and `"sm1"`, `"dm1"`, `"wm1"` are jumps between two periods of a zone, and are for the library's own use.

---

## 9. Arithmetic

### What you can combine

In Julia, use `+`, `-`, `*` and `/`:

| Operation | Result |
|---|---|
| `UTCDatetime - UTCDatetime` | `TAIRelDatetime` |
| `LocalDatetime - LocalDatetime`, in any zones | `TAIRelDatetime` |
| `CalCoords - CalCoords` | `RelCalCoords` |
| `UTCDatetime` or `LocalDatetime` `± TAIRelDatetime` | The same type of datetime |
| `UTCDatetime`, `LocalDatetime` or `CalCoords` `± RelCalCoords` | The same type |
| `TAIRelDatetime ± TAIRelDatetime` | `TAIRelDatetime` |
| Number `* TAIRelDatetime` | `TAIRelDatetime` |
| `TAIRelDatetime / TAIRelDatetime` | `UncertainFloat64` |
| `-TAIRelDatetime`, `-RelCalCoords` | The same type |

`LocalCalCoordsDT` works like `LocalDatetime`. To subtract a `UTCDatetime` from a `LocalDatetime`, convert one of them first. To find the days between two dates, use `CalCoords` or `UTCDatetime`, as `DateCoords` has no arithmetic.

In C, each has a function. The last argument, where there is one, is the `futureAdjust` of the result.

| Operation | UTC | Local |
|---|---|---|
| Datetime - datetime | `diffUTCDatetimes(a, b)` | `diffLocalDatetimes(a, b)` |
| Datetime + exact length | `addRelToUTCDatetime(a, r, 1)` | `addRelToLocalDatetime(a, r, 1)` |
| Datetime - exact length | `subtractRelFromUTCDatetime(a, r, 1)` | `subtractRelFromLocalDatetime(a, r, 1)` |
| Datetime + calendar period | `addRelCalToUTCDatetime(a, c, 1)` | `addRelCalToLocalDatetime(a, c, 1)` |
| Datetime - calendar period | `subtractRelCalFromUTCDatetime(a, c, 1)` | `subtractRelCalFromLocalDatetime(a, c, 1)` |

| Operation | C function |
|---|---|
| `CalCoords ± RelCalCoords` | `addRelCalToCalCoords(a, c)`, `subtractRelCalFromCalCoords(a, c)` |
| `CalCoords - CalCoords` | `diffCalCoords(a, b)` |
| Length ± length | `addRelDatetimes(r, q)`, `subtractRelDatetimes(r, q)` |
| -length | `negateRelDatetime(r)`, `negateRelCalCoords(c)` |
| Integer × length | `intMultRelDatetime(3, r)` |
| Number × length | `doubleMultRelDatetime(createUncertainDouble(2.5, 0, 0), r)` |
| Length ÷ length | `ratioRelDatetimes(r, q)` |

```julia
LocalDatetime(7, 23, 2019, "Asia/Tokyo"; h=9) - LocalDatetime(7, 22, 2019, "America/New_York"; h=9)
#> 11h 0m 0.000000000 000000000s TAI
TAIRelDatetime(h=1, p=1, u=1) + TAIRelDatetime(m=30, p=1, u=2)  #> 1h 30m +/- 3 minutes TAI
3 * TAIRelDatetime(h=10, m=30, p=1, u=2)  #> 1d 7h 30m +/- 6 minutes TAI
-2.5 * TAIRelDatetime(h=1, p=1, u=1)      #> -2h 30m +/- 3 minutes TAI
TAIRelDatetime(h=3) / TAIRelDatetime(h=2)  #> 1.500 000 000 000 000 ± 6 x 10⁻¹⁶
```

### One day later: exact or calendar?

This is the most important choice in local arithmetic.

- **`TAIRelDatetime(d=1)`** is exactly 86,400 seconds. The clock may show a different time of day.
- **`RelCalCoords(d=1)`** is the next date at the same time of day.

```julia
noon = LocalDatetime(11, 2, 2019, "America/New_York"; h=12, p=1, u=1);
noon + TAIRelDatetime(d=1)                #> 03-Nov-2019 11:00 ± 1 minute America/New_York
noon + RelCalCoords(d=1)                  #> 03-Nov-2019 12:00 ± 1 minute America/New_York
```

When you add a `RelCalCoords` to a local time:

- If the clocks **skip** the resulting time, it is an error.
- If the resulting time is **repeated**, it is the same occurrence as the original, or the first if the original was not repeated.

```julia
LocalDatetime(3, 9, 2019, "America/New_York"; h=2, min=30) + RelCalCoords(d=1)
#> FAILED Datetime is within a skipped period created by a daylight savings time or GMT offset transition
#> Nullable{LocalDatetime}()
```

### Leap seconds

`TAIRelDatetime` arithmetic counts them. `RelCalCoords` arithmetic does not.

```julia
before = UTCDatetime(y=2016, m=12, d=31, h=12);
before + TAIRelDatetime(d=1)              #> 01-Jan-2017 11:59:59.000000000 000000000 UTC
before + RelCalCoords(d=1)                #> 01-Jan-2017 12:00:00.000000000 000000000 UTC
```

### Uncertainty

The uncertainties are added, and the result is rounded to the coarser of the two precisions. An exact value adds nothing. Multiplying by an exact number multiplies the uncertainty.

```julia
UTCDatetime(y=2019, m=7, d=23, h=10, p=1, u=5) - UTCDatetime(y=2019, m=7, d=23, h=9, p=1, u=2)
#> 1h 0m +/- 7 minutes TAI
UTCDatetime(y=2019, m=7, d=23, h=10, p=1, u=5) + TAIRelDatetime(h=1, p=2, u=1)
#> 23-Jul-2019 11h ± 1 hour UTC
```

---

## 10. Comparisons

Two uncertain times are ranges, so "is A before B?" has several answers. The library lets you ask the exact question you mean.

### The operators

These work for `UTCDatetime`, `LocalDatetime` and uncertain numbers.

| Question | Julia | C name begins with |
|---|---|---|
| Must they be equal? | `==` | `mustEqual` |
| Might they differ? | `!=` | `mayNotEqual` |
| Are the midpoints equal? | `==′` | `isEqualMidpoint` |
| Are the midpoints different? | `!=′` | `isNotEqualMidpoint` |
| Can they be equal? (The ranges overlap) | `==″` | `canEqual` |
| Is it impossible for them to be equal? | `!=″` | `cannotEqual` |
| Are the ranges the same? | `==‴` | `isEqualRange` |
| Are the ranges different? | `!=‴` | `isNotEqualRange` |
| Must A be greater? | `>` | `mustBeGreater` |
| Is A's midpoint greater? | `>′` | `isGreaterMidpoint` |
| Can A be greater? | `>″` | `canBeGreater` |
| Must A be less? | `<` | `mustBeLess` |
| Is A's midpoint less? | `<′` | `isLessMidpoint` |
| Can A be less? | `<″` | `canBeLess` |
| Must A be greater or equal? | `>=` | `mustBeGreaterOrEqual` |
| Is A's midpoint greater or equal? | `>=′` | `isGreaterOrEqualMidpoint` |
| Can A be greater or equal? | `>=″` | `mayBeGreaterOrEqual` |
| Must A be less or equal? | `<=` | `mustBeLessOrEqual` |
| Is A's midpoint less or equal? | `<=′` | `isLessOrEqualMidpoint` |
| Can A be less or equal? | `<=″` | `mayBeLessOrEqual` |

In short: **plain means "must"**, one mark means midpoints, two marks mean "can", and three marks compare whole ranges.

To make the C name, add `UTCDatetimes`, `LocalDatetimes` or `UncertainDoubles`: `mustEqualUTCDatetimes(a, b)`.

To type the Julia operators, enter `\prime`, `\pprime` or `\ppprime` after `==`, then press Tab.

### Examples

```julia
a = UTCDatetime(y=2019, m=7, d=23, h=10, p=1, u=5);
b = UTCDatetime(y=2019, m=7, d=23, h=10, min=8, p=1, u=5);
a < b               # Must a be earlier?  No: the ranges overlap
#> false
a <′ b              # Is it more likely earlier?  Yes
#> true
a ==″ b             # Can they be the same?  Yes
#> true
a == a              # Must a be equal to another time known as poorly?  No
#> false
a ==‴ a                                   #> true
```

```c
	UTCDatetime a = createUTCDatetime(0, 2019, 7, 23, 10, 0, 0, 0, 0, 1, 5, 0, 1);
	UTCDatetime b = createUTCDatetime(0, 2019, 7, 23, 10, 8, 0, 0, 0, 1, 5, 0, 1);
	printf("must be less %d, midpoint less %d, can be equal %d\n", mustBeLessUTCDatetimes(a, b),
		isLessMidpointUTCDatetimes(a, b), canEqualUTCDatetimes(a, b));
```

Output:

```text
must be less 0, midpoint less 1, can be equal 1
```

**`a == a` is false if `a` has an uncertainty.** This is intended: two events both "about 10:00" need not be simultaneous. Use `==‴` to ask whether two values are the same.

### Other types

`TAIRelDatetime`, `CalCoords`, `DateCoords`, `LocalCalCoordsDT`, `UTCOffset` and the tick types have only the six ordinary comparisons. They ignore uncertainty. Dates on different calendars, and local times in different zones, are compared correctly.

In C these are `isEqual...`, `isNotEqual...`, `isGreater...`, `isGreaterOrEqual...`, `isLess...` and `isLessOrEqual...`, such as `isLessCalCoords`, `isLessRelDatetimes` and `isLessLocalCalCoordsDT`.

### Sorting

Sort by midpoints. In Julia, give `sort` the operator. In C, use `isLessMidpointUTCDatetimes` or `isLessMidpointLocalDatetimes` in your comparison function.

```julia
sort([UTCDatetime(y=2019, p=5), UTCDatetime(y=1969, p=5)], lt = <′)
#> UTCDatetime[1969 ± 6 months UTC, 2019 ± 6 months UTC]
```

---

## 11. Uncertain numbers

An uncertain number is a value with a precision and an uncertainty, as for datetimes, except that the precision is the unit itself: 0.1, not -1. Dividing two lengths of time gives one.

```julia
length1 = UncertainFloat64(10, p=1, u=2)  #> 10 ± 2
width1 = UncertainFloat64(5, p=0.1, u=3)  #> 5.0 ± 0.3
length1 + width1                          #> 15 ± 2
length1 * width1                          #> 50 ± 10
length1 / width1                          #> 2.0 ± 0.5
length1 * 3                               #> 30 ± 6
UncertainFloat64(3)                       #> 3
UncertainFloat64(1005.25)                 #> 1,005.250 000 000 000 ± 0.000 000 000 000 2
length1 ==″ UncertainFloat64(12)          #> true
width1 * TAIRelDatetime(h=1)              #> 5h 0m +/- 18 minutes TAI
```

```c
	UncertainDouble a = createUncertainDouble(10, 1, 2);     // Value, precision, uncertainty
	UncertainDouble b = createUncertainDouble(5, 0.1, 3);
	printf("%s\n", asStringUncertainDouble(a));
	printf("%s\n", asStringUncertainDouble(addUncertainDoubles(a, b)));
	printf("%s\n", asStringUncertainDouble(multiplyUncertainDoubles(a, b)));
	printf("%s\n", asStringUncertainDouble(divideUncertainDoubles(a, b)));
```

Output:

```text
10 +/- 2
15 +/- 2
50 +/- 10
2.0 +/- 0.5
```

- **A whole number** up to 2⁵³ with no uncertainty is exact.
- **Any other number** gets the uncertainty of a double, about 16 digits.
- **The precision** is reduced to a power of 10.
- All 20 comparisons work. In Julia, compare with another `UncertainFloat64`, as `length1 > 7` is an error.

---

## 12. Saving values, and updating the library

### Save and load

`UTCDatetime` (40 bytes) and `LocalDatetime` (48 bytes) contain no pointers, so you can save them as they are and load them with the same kind of computer and library.

```julia
io = IOBuffer();
write(io, Ref(LocalDatetime(7, 4, 2030, "Europe/London"; h=10, p=1, u=1)));
seekstart(io);
saved = Ref{LocalDatetime}();
read!(io, saved);
saved[]                                   #> 04-Jul-2030 10:00 ± 1 minute Europe/London
```

In C, use `fwrite(&x, sizeof(x), 1, file)` and `fread`.

A saved `LocalDatetime` holds a permanent zone number, so it still means the same place after the zones are updated.

To exchange dates with other programs, write the separate fields. The library formats dates as text but cannot read text.

### After a new leap second or time zone change

Call `adjust` once on each saved value, before you use it. In C, use `adjustUTCDatetime` or `adjustLocalDatetime`.

```julia
x = adjust(x)
```

If the date and the instant still agree, nothing changes. If not, `futureAdjust` decides which is kept: 1 keeps the date and time, and 2 keeps the instant. If a kept local time is now skipped by the clocks, it moves later by the size of the change.

Values for 1958 to 1971 saved by a version of the library from before December 2026 have less accurate counts, and `adjust` does not correct them. Create them again.

### Add a leap second

In `UltimateDatetimeDLL/UltimateDatetime.h`, increase `numLeapSeconds`, and add the date to `UTCLeapDates` and the count to `leapTicks`. All three must change together. Then rebuild and run the tests.

### Update the time zones

The zones come from the IANA database, and are generated by `Julia Integration/TZFileReader.jl`. The steps are in section 6 of `codebase-analysis-docs/CODEBASE_KNOWLEDGE.md`, under "Time zone data". Do not edit `rules.h`, `timezones.h` or existing lines of `zone-numbers.txt` by hand.

---

## 13. Errors

### In Julia

A constructor that fails prints the reason and returns an empty `Nullable`. It does not throw an exception. Test for it with `isnull`:

```julia
using Nullables
bad = UTCDatetime(y=2019, m=2, d=29)
#> FAILED Invalid day of the month
#> Nullable{UTCDatetime}()
isnull(bad)                               #> true
isnull(UTCDatetime(y=2019, m=2, d=28))    #> false
```

If you use the empty value in arithmetic, you get a `MethodError`.

Arithmetic works the same way. If a result is outside the range of dates, for example, it prints the reason and returns an empty value.

### In C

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

Arithmetic and conversions pass an error on to their result, so you can check once at the end. An invalid datetime is never equal to, greater than or less than another.

### What the codes mean

These apply to `taiInit`, `ldtInit`, `lccInit`, `ccInit`, `dateInit` and `timeInit`. More than one can be set.

| Code | C name | Usual cause |
|---|---|---|
| `0x0001` | `NegativeTime` | Before the Big Bang |
| `0x0002` | `TimeGtMax` | After the year 99,999,999,999 |
| `0x0004` | `InvalidYear` | A year of a billion or more, or `gigayear` and `year` with different signs |
| `0x0008` | `InvalidMonth` | Not 1 to 12 |
| `0x0010` | `InvalidDayOfMonth` | No such day, or skipped by a calendar change |
| `0x0020` | `InvalidCalendar` | Not 0, 1, 2 or a date from 15821004 to 41000228 |
| `0x0040` | `HourMinSecGtMax` | Hour over 23, minute over 59 or second over 60 |
| `0x0080` | `NanoGtMax` | 10⁹ or more nanoseconds |
| `0x0100` | `AttoGtMax` | 10⁹ or more attoseconds |
| `0x0200` | `NotALeapSecond` | Second 60 where there was no leap second |
| `0x0400` | `InvalidPrecision` | A precision or uncertainty outside the [table](#precision-and-uncertainty) |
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
| `0x04`, `0x08`, `0x10` | `HoursGtMax`, `MinutesGtMax`, `SecondsGtMax` | Over 23, 59 or 59 |
| `0x20` | `NanosGtMax` | 10⁹ or more nanoseconds |
| `0x40` | `AttosGtMax` | 10⁹ or more attoseconds |
| `0x40` | `InvalidEndOfMonth` | For a `RelCalCoords`: not `LDOM`, `NDONM` or `EOMError` |
| `0x80` | `InvalidRelPrecision` | A precision or uncertainty outside the table |

For `uOffInit`: `0x01` `OffInvalidIsNegative`, `0x02` `OffDaysGtMax`, `0x04` `OffHoursGtMax`, `0x08` `OffMinutesGtMax`, `0x10` `OffSecondsGtMax`, `0x20` `OffHundredthsGtMax`, `0x40` `OffInvalidType`, and `0x80` `OffInvalidOperation`, for adding offsets that don't connect.

---

## 14. Limits

### Range and data

| | |
|---|---|
| Earliest instant | 25 December 13,826,151,189 BCE, 12:00 |
| Latest instant | 31 December 99,999,999,999, 23:59:59.999999999999999999 |
| Resolution | 1 attosecond |
| Leap seconds known | 27, the last on 31 December 2016 |
| Time zones | 440, from IANA 2026f |
| Longest zone name | 32 characters |

- Future leap seconds are unknown, so the time *between* now and a distant date can change when they are announced.
- Times in the far past use today's day length. The Earth turned faster then, and the library does not model it.
- The Xcode projects and the 32-bit tick option have not been tested recently. Use `build.sh` on a Mac.

### Threads

Several threads can use the library at the same time, as long as they don't change the same variable. This applies to C, and to Julia with `Threads.@threads` or `Threads.@spawn`. The printing of error messages by Julia constructors is not coordinated, so messages from different threads can be mixed together.

### Text returned by C functions

`asStringUTCDatetime` and others that take a buffer return your buffer. Those that don't, such as `asStringTAITicks`, `asStringUncertainDouble`, `asStringUTCOffset` and the `sprintf...` functions, return a buffer that the function uses again. Each thread has its own. Copy the text before you call the function again. Two calls in the same `printf` will print the same text twice.

---

## 15. Troubleshooting

**"The C libraries were not found."** Build them first: the Release x64 configuration on Windows, or `sh build.sh` on Linux and macOS.

**The build says it cannot open a DLL for writing.** A Julia session or the demonstration has it open. Close it.

**"Package Nullables not found."** Run `using Pkg; Pkg.add("Nullables")`.

**`isnull` is not defined.** Run `using Nullables`.

**A year is 1 BCE.** You left out `y`.

**`TAIRelDatetime(min=30)` is an error.** Minutes are `m` in a `TAIRelDatetime` or `UTCOffset`, and `min` in the other types.

**The month and day are the wrong way round.** Julia's `DateCoords`, `CalCoords` and `LocalDatetime` take month, day, year. C takes year, month, day.

**A time is an hour off.** Check whether you added `TAIRelDatetime(d=1)` where you meant `RelCalCoords(d=1)`.

**`==` is false for two values that look the same.** They have an uncertainty. Use `==‴`.

**The program starts but cannot find `UltimateDatetimeDLL.dll`.** Copy both DLLs to your program's folder.

**A C program prints a date that makes no sense.** The value is probably invalid. Check its error field.

---

## 16. Python

The Python package has the same types as Julia and C, used in the way Python programmers expect. It needs 64-bit Python 3.9 or later, and no compiler.

### Install it

Build the C libraries first, as in [Getting started](#build-the-library). Then, in the project folder:

```sh
pip install ./python
```

This copies the libraries into the installed package. While you are changing the library itself, use `pip install -e ./python` instead, which uses the project folder directly.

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
| `precision`, `uncertainty` | See [Precision and uncertainty](#precision-and-uncertainty) | `Precision.EXACT`, 0 |
| `calendar` | A `Calendar`, or a country's last Julian date such as `17520902` | `Calendar.GREGORIAN` |
| `future_adjust` | What [`adjust`](#12-saving-values-and-updating-the-library) keeps: `FutureAdjust.KEEP_TIME` or `KEEP_INSTANT` | `KEEP_TIME` |

`LocalDatetime` takes the same arguments, and:

| Argument | Meaning | Default |
|---|---|---|
| `zone` | The time zone. This is required. | |
| `occurrence` | 1 or 2, for the first or second of two repeated times | `None` |
| `frame` | `Frame.WALL`, `STANDARD` or `UNIVERSAL` | `Frame.WALL` |

```python
>>> t = LocalDatetime(1917, 10, 25, 21, 40, zone="Europe/Moscow", calendar=Calendar.RUSSIA, precision=1, uncertainty=5)
>>> print(t)
25-Oct-1917 21:40 ± 5 minutes Europe/Moscow Julian
>>> print(t.to_utc())
07-Nov-1917 18:08 ± 5 minutes UTC
>>> t.year, t.month, t.day, t.hour, t.minute, t.zone
(1917, 10, 25, 21, 40, 'Europe/Moscow')
>>> t.precision, t.uncertainty, t.uncertainty_seconds()
(<Precision.MINUTE: 1>, 5, 300.0)
>>> t.utc_offset
<TAIRelDatetime 3h 31m 19.000000000 000000000s TAI>
>>> UTCDatetime(2019, 7, 23, 10, 30, 15, 123456789).nanosecond
123456789
>>> UTCDatetime.from_day_fraction(2019, 7, 23, 0.75, precision=Precision.SECOND)
<UTCDatetime 23-Jul-2019 18:00:00 ± 500 milliseconds UTC>
>>> UTCDatetime.from_second_fraction(2019, 7, 23, 10, 0, 15.25, precision=-2)
<UTCDatetime 23-Jul-2019 10:00:15.25 ± 5 milliseconds UTC>
```

| Convert | With |
|---|---|
| To another zone | `x.to_zone("Asia/Tokyo")` |
| To standard or universal time | `x.to_frame(Frame.STANDARD)` |
| Between UTC and a zone | `x.to_utc()`, `u.to_zone("Asia/Tokyo")` |
| To a `CalCoords` or `DateCoords` | `x.cal_coords`, `x.date` for a `LocalDatetime` |
| To a TAI count, and back | `u.tai`, `UTCDatetime.from_tai(n)`. It is an integer number of attoseconds. |
| To text | `str(x)`, or `u.format(Calendar.JULIAN)` for a `UTCDatetime` on another calendar |

On Windows, very small uncertainties such as 10⁻¹⁷ can stop with a `UnicodeEncodeError` when you send the output to a file. To avoid this, run `$env:PYTHONUTF8=1` in PowerShell, or `set PYTHONUTF8=1` in a Command Prompt, before you start Python.

`UTCDatetime.now()` and `LocalDatetime.now(zone)` give the time of the computer's clock. `time_zones()` lists the zones, and `time_zones(older_names=True)` adds older names such as `US/Eastern`.

### Python's own datetime

`from_datetime` and `to_datetime` convert to and from Python's `datetime`, and `from_timedelta` and `to_timedelta` do the same for lengths of time. `DateCoords` has `from_date` and `to_date`.

```python
>>> import datetime
>>> standard = datetime.datetime(2019, 7, 23, 10, 0, tzinfo=datetime.timezone.utc)
>>> UTCDatetime.from_datetime(standard, precision=Precision.MINUTE)
<UTCDatetime 23-Jul-2019 10:00 ± 30 seconds UTC>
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

Use `sort_key` to sort by midpoint. The methods are named after the C functions in [Comparisons](#the-operators), with underscores: `mustEqual` is `must_equal`, and `isLessMidpoint` is `is_less_midpoint`.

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

### Names in Python and C

| Python | C |
|---|---|
| `UTCDatetime`, `LocalDatetime`, `TAIRelDatetime`, `RelCalCoords`, `DateCoords`, `CalCoords`, `LocalCalCoordsDT`, `UTCOffset` | The same |
| `UncertainFloat` | `UncertainDouble` |
| `x.tai`, `r.total_attoseconds` | `TAITicks`, `TAIRelTicks` |
| `x.day` | `dayOfMonth` |
| `occurrence` | `bOrA` |
| `to_zone`, `to_frame` | `translateLocalDatetime` |
| `Precision.EXACT` | 99 |

`help(LocalDatetime)` shows everything a type can do.

---

## 17. C++

The C++ wrapper is one header file, `cpp/ultimate_datetime.hpp`, for C++17 or later. It works with Visual C++, GCC and Clang. Everything is in the namespace `ultimate_datetime`.

### Build a program

Build the C libraries first, as in [Getting started](#build-the-library). Include only `ultimate_datetime.hpp`, not the C headers.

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
| `.precision(unit, uncertainty)` | See [Precision and uncertainty](#precision-and-uncertainty) | `Precision::Exact`, 0 |
| `.calendar(c)` | `Calendar::Gregorian`, `Julian`, `Swedish`, `Britain`, `Russia`, `Greece`, or `Calendar(yyyymmdd)` | `Gregorian` |
| `.futureAdjust(f)` | What `adjust` keeps: `FutureAdjust::KeepTime` or `KeepInstant` | `KeepTime` |
| `.occurrence(o)` | `Occurrence::First` or `Second`, for local times that were repeated | `None` |
| `.frame(f)` | `Frame::Wall`, `Standard` or `Universal`, for local times | `Wall` |

```cpp
LocalDatetime moscow({ 1917, 10, 25, 21, 40 }, "Europe/Moscow", Options().calendar(Calendar::Russia).precision(Precision::Minute, 5));
std::cout << moscow << "\n" << moscow.toUtc() << "\n" << moscow.utcOffset() << "\n";
std::cout << moscow.year() << " " << moscow.month() << " " << moscow.day() << " " << moscow.zone() << "\n";
std::cout << UTCDatetime::fromDayFraction(2019, 7, 23, 0.75, Options().precision(Precision::Second)) << "\n";
```

Output:

```text
25-Oct-1917 21:40 +/- 5 minutes Europe/Moscow Julian
07-Nov-1917 18:08 +/- 5 minutes UTC
3h 31m 19.000000000 000000000s TAI
1917 10 25 Europe/Moscow
23-Jul-2019 18:00:00 +/- 500 milliseconds UTC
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

`==` is true if the instant and the uncertainty are both the same, whatever the time zone. This is different from Julia, where it means "must be equal". `<`, `<=`, `>` and `>=` mean "must be". The 20 comparisons have the same names as in [C](#the-operators), without the type at the end.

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

`x.native()` is the C structure, which you can write to a file as it is. To load it, read a `c::LocalDatetime` or `c::UTCDatetime`, and pass it to the constructor. Then call `adjust()` if the library has been updated: see [Saving values](#12-saving-values-and-updating-the-library).

---

## 18. C#

The C# library, `csharp/UltimateDatetime`, works with .NET 5 or later, .NET Core 2.0 or later, and .NET Framework 4.6.1 or later, in 64-bit programs. It can also be used from F# and Visual Basic.

### Use it in a project

Build the C libraries first, as in [Getting started](#build-the-library). Then add a reference to the project:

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

### Dates and times

The order is year, month, day, hour, minute, second, nanosecond, attosecond. For a `LocalDatetime`, the time zone comes first. Name the rest:

| Argument | Meaning | Default |
|---|---|---|
| `precision`, `uncertainty` | See [Precision and uncertainty](#precision-and-uncertainty) | `Precision.Exact`, 0 |
| `calendar` | `Calendar.Gregorian`, `Julian`, `Swedish`, `Britain`, `Russia`, `Greece`, or `(Calendar)yyyymmdd` | `Gregorian` |
| `futureAdjust` | What `Adjust` keeps: `FutureAdjust.KeepTime` or `KeepInstant` | `KeepTime` |
| `occurrence` | `Occurrence.First` or `Second`, for local times that were repeated | `None` |
| `frame` | `Frame.Wall`, `Standard` or `Universal`, for local times | `Wall` |

```csharp
var moscow = new LocalDatetime("Europe/Moscow", 1917, 10, 25, 21, 40, calendar: Calendar.Russia, precision: Precision.Minute, uncertainty: 5);
Console.WriteLine(moscow);
Console.WriteLine(moscow.ToUtc());
Console.WriteLine(moscow.UtcOffset);
Console.WriteLine($"{moscow.Year} {moscow.Month} {moscow.Day} {moscow.Zone}");
Console.WriteLine(UTCDatetime.FromDayFraction(2019, 7, 23, 0.75, Precision.Second));
```

Output:

```text
25-Oct-1917 21:40 ± 5 minutes Europe/Moscow Julian
07-Nov-1917 18:08 ± 5 minutes UTC
3h 31m 19.000000000 000000000s TAI
1917 10 25 Europe/Moscow
23-Jul-2019 18:00:00 ± 500 milliseconds UTC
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

`==` and `Equals` are true if the instant and the uncertainty are both the same, whatever the time zone. This is different from Julia, where `==` means "must be equal". `<`, `<=`, `>` and `>=` mean "must be". The 20 comparisons have the same names as in [C](#the-operators), with a capital letter and without the type at the end.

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

Values cannot be changed, so they are safe to share between threads. Save them with `ToBytes()`, and load them with `FromBytes(bytes)` on the same kind of computer. Then call `Adjust()` if the library has been updated: see [Saving values](#12-saving-values-and-updating-the-library).

---

## 19. R

The R package, `r/`, needs R 4.2 or later. Everything in it works on whole vectors, so a column of a data frame can hold these dates and times.

### Install it

The package compiles the C library itself, so you don't need to build that first. R needs its usual tools for compiling packages: [Rtools](https://cran.r-project.org/bin/windows/Rtools/) on Windows, Xcode's command line tools on macOS, or `r-base-dev` on Debian and Ubuntu. Then, in R, with the project folder as the working directory:

```r
install.packages("./r", repos = NULL, type = "source")
```

### A quick tour

```r
> library(ultimatedatetime)
> meet <- local_datetime(2019, 7, 23, 10, zone = "America/New_York", precision = "minute", uncertainty = 1)
> meet
[1] 23-Jul-2019 10:00 ± 1 minute America/New_York
> to_zone(meet, c("Asia/Kathmandu", "Europe/London"))
[1] 23-Jul-2019 19:45 ± 1 minute Asia/Kathmandu
[2] 23-Jul-2019 15:00 ± 1 minute Europe/London 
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

### The functions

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
| `precision`, `uncertainty` | A name such as `"minute"`, or a number: see [Precision and uncertainty](#precision-and-uncertainty) | `"exact"`, 0 |
| `calendar` | `"gregorian"`, `"julian"`, `"swedish"`, `"britain"`, `"russia"`, `"greece"`, or a number such as 17520902 | `"gregorian"` |
| `future_adjust` | What `adjust` keeps: `"time"` or `"instant"` | `"time"` |
| `occurrence` | 1 or 2, for local times that were repeated | 0 |
| `frame` | `"wall"`, `"standard"` or `"universal"`, for local times | `"wall"` |

### Vectors and data frames

Use `$` for one field, and `fields` for all of them as a data frame. `NA` is allowed anywhere.

```r
> quarters <- utc_datetime(2019, c(1, 4, 7, 10), 1, precision = "day", uncertainty = 1)
> quarters
[1] 01-Jan-2019 ± 1 day UTC 01-Apr-2019 ± 1 day UTC 01-Jul-2019 ± 1 day UTC
[4] 01-Oct-2019 ± 1 day UTC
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
[1] 28-Feb-2019 00:00:00.000000000 000000000
[2] 31-Mar-2019 00:00:00.000000000 000000000
[3] 30-Apr-2019 00:00:00.000000000 000000000
> cal_coords(2019, 1, 31) + rel_cal_coords(months = 1, end_of_month = "NDONM")
[1] 03-Mar-2019 00:00:00.000000000 000000000
> cal_coords(2019, 7, 23) - cal_coords(1776, 7, 4)
[1] 243 years 19 days
```

### Conversions and calendars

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

`==` is true if the instant and the uncertainty are both the same, whatever the time zone. This is different from Julia, where it means "must be equal". `<`, `<=`, `>` and `>=` mean "must be". The 20 comparisons are functions named after those in [C](#the-operators), with underscores.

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

Use `saveRDS` and `readRDS`, as for any R object. Then call `adjust(x)` if the library has been updated: see [Saving values](#12-saving-values-and-updating-the-library).

---

## Appendix A. Julia reference

### Constructors

Square brackets mark arguments you can leave out, shown with their defaults.

```julia
UTCDatetime([gy=0, y=0, m=1, d=1, h=0, min=0, s=0, ns=0, as=0, dfrac=0.0, splusfrac=0.0, p=99, u=0, c=0, f=1])
UTCDatetime(ticks::TAITicks; [p=99, u=0, f=1])
UTCDatetime(x::LocalDatetime)

LocalDatetime(month, day, year, zone, [frame=2]; [cal=0, gy=0, h=0, min=0, s=0, ns=0, as=0, p=99, u=0, ba=0, fa=1])
LocalDatetime(x::UTCDatetime, zone, [frame=2]; [cal=0, fa=1])
LocalDatetime(x::LocalCalCoordsDT; [p=99, u=0])

LocalCalCoordsDT(month, day, year, zone, frame; [cal=0, gy=0, h=0, min=0, s=0, ns=0, as=0, ba=0, fa=2])
LocalCalCoordsDT(x::LocalDatetime)

DateCoords(month, day, year; [cal=0, gy=0])
DateCoords(day_of_year, year; [cal=0, gy=0])
DateCoords(year, month, week, weekday; [after=1, cal=0, gy=0])

CalCoords(month, day, year; [cal=0, gy=0, h=0, min=0, s=0, ns=0, as=0])
CalCoords(day_of_year, year; [the same])
CalCoords(year, month, week, weekday; [after=1, the same])

TAIRelDatetime([gd=0, d=0, h=0, m=0, s=0, ns=0, as=0, dfrac=0.0, splusfrac=0.0, isneg=false, p=99, u=0])
RelCalCoords([gy=0, y=0, m=0, d=0, h=0, min=0, s=0, ns=0, as=0, isneg=false, p=99, u=0, eom=LDOM])

UTCOffset([isneg=0, d=0, h=0, m=0, s=0, hnd=0, typ="u-s"])              # hnd is hundredths of a second
UncertainFloat64(value; [p=0.0, u=0.0])

TAITicks([gs=0, s=0, ns=0, as=0])                                       # gs is billions of seconds
TAIRelTicks([gs=0, s=0, ns=0, as=0, isneg=false])
```

### Functions

| Function | Purpose |
|---|---|
| `translate(x; [tz, f])` | Change the zone or frame of a `LocalDatetime` or `LocalCalCoordsDT`. What you leave out is unchanged. |
| `translateToUniversal(x)` | Change a `LocalCalCoordsDT` to universal time |
| `timeZoneName(x)` | The zone of a `LocalDatetime` |
| `adjust(x)` | Update a saved `UTCDatetime` or `LocalDatetime` |
| `asGregorian(x)`, `asJulian(x)`, `asCalendar(x, cal)` | Change the calendar of a `DateCoords` or `CalCoords` |
| `showDatetime(m, d, y; ...)` | Format fields as text, without checking them. The frame `f` is a character: `'u'`, `'s'` or `'w'`. |
| `string(x)`, `print(x)` | Format any of the types |
| `abs(x)` | The absolute value of a `UTCOffset` |
| `LDOM`, `NDONM`, `EOMError` | The end of month conventions |

These are not exported, so write `UltimateDatetime.` before them:

| Function | Purpose |
|---|---|
| `getNano(x)`, `getAtto(x)` | Nanoseconds and attoseconds of a `UTCDatetime` or `LocalDatetime` |
| `dayOfYear(x)` | Day of the year of a `DateCoords` |
| `showWithCalendar(x, UInt32(cal))` | Print a `UTCDatetime` on a calendar |
| `checkDatetimeElements(; ...)` | The [error code](#what-the-codes-mean) that these fields would give, or 0. It takes the arguments of `UTCDatetime`. |
| `translateFromUniversal(x, zone, frame)` | Change a `LocalCalCoordsDT` from universal time |
| `julianUntil(cal, zone_index, frame)`, `gregorianFrom(cal, zone_index, frame)` | When a zone's Julian dates end and Gregorian dates begin. These are for the library's own use. |

```julia
UltimateDatetime.dayOfYear(DateCoords(7, 4, 2019))  #> 185
UltimateDatetime.showWithCalendar(UTCDatetime(y=1776, m=7, d=4, p=3, u=1), UInt32(1))
#> 23-Jun-1776 ± 1 day Universal Julian
UltimateDatetime.checkDatetimeElements(y=2019, m=13)  #> 0x0008
```

---

## Appendix B. C reference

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
| `asStringUTCDatetime(u, buffer, calendar)` | Format it on a calendar |
| `getUTCNanosecond(u)`, `getUTCAttosecond(u)` | Its fraction of a second |
| `diffUTCDatetimes(a, b)` | `a - b` |
| `addRelToUTCDatetime(u, r, futureAdjust)`, `subtractRelFromUTCDatetime(...)` | Add or subtract a `TAIRelDatetime` |
| `addRelCalToUTCDatetime(u, c, futureAdjust)`, `subtractRelCalFromUTCDatetime(...)` | Add or subtract a `RelCalCoords` |
| `adjustUTCDatetime(u)` | Update a saved value |
| `doubleSecondsUTCDatetime(u)` | Seconds since the Big Bang, as a double |
| `uncertaintyRange(ticks, precision, uncertainty)` | Its earliest and latest TAI counts, as a `TickRange` |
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
| `asStringLocalDatetime(x, buffer)` | Format it |
| `translateLocalDatetime(x, zone, frame)` | Change its zone or frame |
| `getLDTTimeZoneName(x)` | Its zone |
| `getTimeZoneName(zoneIndex, nameIndex)` | List the zones, counting from 0. Name 0 is the current name, and the others are older ones. Blank at the end of each list. |
| `getLDTNanoSecond(x)`, `getLDTAttosecond(x)` | Its fraction of a second |
| `diffLocalDatetimes(a, b)` | `a - b` |
| `addRelToLocalDatetime(x, r, futureAdjust)`, `subtractRelFromLocalDatetime(...)` | Add or subtract a `TAIRelDatetime` |
| `addRelCalToLocalDatetime(x, c, futureAdjust)`, `subtractRelCalFromLocalDatetime(...)` | Add or subtract a `RelCalCoords` |
| `adjustLocalDatetime(x)` | Update a saved value |

`tzFields` holds the zone and other values packed together. Read them with `getTimeZone`, `getTZPeriod`, `getFrame`, `getAmbigS`, `getAmbigW`, `getBeforeFlag`, `getBOrA`, `getFutureAdjust` and `getFracOffset`, such as `getFrame(x.tzFields)`, or all at once with `unpackTimeZoneFields(x.tzFields)`.

### Comparisons that consider uncertainty

Join a name on the left to a type on the right, such as `canEqualLocalDatetimes(a, b)`. Each returns 1 or 0. For their meanings, see [Comparisons](#the-operators).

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
| `asStringUncertainDouble(a)` | Format it, in a [reused buffer](#text-returned-by-c-functions) |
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
| `createUTCOffset(isNegative, days, hours, minutes, seconds, hundredths, type)` | Create one. The [types](#utcoffset) are text, such as `"u-s"`. |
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
| `precisionFromSecondsUncertainty(seconds, isRelDatetime)` | The pair that suits an uncertainty in seconds |
| `addPrecisionUncertainty(...)`, `adjustPrecisionUncertainty(...)`, `adjustZeroUncertainty(...)`, `boundedSecondsUncertainty(...)`, `subSecondPrecision(...)` | Used inside the library |

### Used inside the library

You are unlikely to need these.

- **Leap seconds and drift:** `cumLeapSecondsUnadj`, `cumLeapSecondsAdj`, `adjustRelTicks`, `unAdjustRelTicks`.
- **Formatting:** `asStringDatetime`, `readableNumberString`, `sprintfComma`, `sprintfDoubleComma`, `sprintfUncertaintyUTCDatetime`, `sprintfUncertaintyTAIRelDatetime`, `sprintfYear`, `sprintfDays`, `rightTrim`, `underscoreToBlank`.
- **Zone tables:** `outputTimeZonePeriods`, `findRuleIndex`, `findRuleSetIndex`, `lastApplicableYearBeforeUntil`, `setPeriodFieldsNoDSTR`, `setPeriodBeginFieldsWithPrevPeriod`, `setPeriodBeginFieldsWithoutPrevPeriod`, `getUntilYear`, `createAtLocalCalCoords`, `pBegNoPeriodTZArray`, `createBracketingSegments`, `computeTZFields`, `julianUntilCoords`, `gregorianFromCoords`, `getMaxTZNameLength`.
- **Arithmetic:** `max`, `min`, `power`, `uInt32Mult`.
- **Earlier versions:** `offsetLocalCalCoords_old`, `offsetLocalCalCoordsDT_old`.
