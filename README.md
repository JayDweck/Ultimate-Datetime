# Ultimate Datetime

Dates and times from the Big Bang to the year 100 billion, to a resolution of one attosecond (10⁻¹⁸ second). Written in C, with interfaces for Julia, Python, C++, C# and R.

- **Precision and uncertainty.** A date can be known to the nearest day, or a time to ± 5 minutes. Arithmetic and comparisons take this into account.
- **Leap seconds.** Differences are exact, including the leap seconds since 1972 and the rate changes and jumps in UTC from 1961 through 1971.
- **Time zones.** 440 zones from the IANA database (2026f), with their full history.
- **Calendars.** Julian, Gregorian and Swedish, and any country's change from Julian to Gregorian.

## Examples

These are in Julia. The C library has the same features.

**Time zones**

```julia
meet = LocalDatetime(7, 23, 2019, "America/New_York"; h=10, p=1, u=1)
                                         # 23-Jul-2019 10:00 ± 1 minute America/New_York
translate(meet, tz="Asia/Kathmandu")     # 23-Jul-2019 19:45 ± 1 minute Asia/Kathmandu
UTCDatetime(meet)                        # 23-Jul-2019 14:00 ± 1 minute UTC
```

`p` is the precision (3 = day, 2 = hour, 1 = minute, 0 = second, -3 = millisecond) and `u` is the uncertainty in those units.

**Two kinds of arithmetic**

```julia
# Clocks go back during the night
noon = LocalDatetime(11, 2, 2019, "America/New_York"; h=12, p=1, u=1)
noon + TAIRelDatetime(d=1)               # 03-Nov-2019 11:00: exactly 24 hours later
noon + RelCalCoords(d=1)                 # 03-Nov-2019 12:00: the next day at the same time

# A day with a leap second
UTCDatetime(y=2017, m=1, d=1) - UTCDatetime(y=2016, m=12, d=31)   # 1d 0h 0m 1.000000000 000000000s TAI

CalCoords(7, 23, 2019) - CalCoords(7, 4, 1776)                    # 243 years 19 days
```

**Adding months**

If the month does not have that day, you choose what happens:

```julia
CalCoords(1, 31, 2019) + RelCalCoords(m=1)              # 28-Feb-2019  LDOM, the default: last day of the month
CalCoords(1, 31, 2019) + RelCalCoords(m=1, eom=NDONM)   # 03-Mar-2019  NDONM: continue into the next month
```

`eom=EOMError` reports an error instead.

**Uncertain comparisons**

```julia
day  = LocalDatetime(7, 4, 2019, "America/New_York"; p=3, u=1)      # Sometime around July 4
time = LocalDatetime(7, 4, 2019, "Europe/Paris"; h=15, p=0, u=1)
day == time     # false: they do not have to be equal
day ==″ time    # true:  but they can be
```

| Operator | Meaning |
|---|---|
| `==` `<` `>` | Must be true |
| `==′` `<′` `>′` | Compare the midpoints, ignoring uncertainty |
| `==″` `<″` `>″` | Can be true |
| `==‴` | The ranges are the same |

**Historical calendars**

```julia
# In Britain, September 2, 1752 was followed by September 14
CalCoords(9, 2, 1752, cal=17520902) + RelCalCoords(d=1)   # 14-Sep-1752
asJulian(DateCoords(9, 14, 1752))                         # 03-Sep-1752 Julian
```

`cal` is 0 for Gregorian, 1 for Julian, 2 for Swedish, or a country's last Julian date as `yyyymmdd`.

**C**

```c
#include "LocalDatetimeDLL/LocalDatetime.h"

int main(void)
{
	char string[130];
	// 23 July 2019 10:00 in New York, to the nearest minute, on the Gregorian calendar (0) in wall time ('w')
	LocalDatetime meet = createLocalDatetime(0, 2019, 7, 23, 10, 0, 0, 0, 0, 1, 1, 0, "America/New_York", 'w', ' ', 1);
	if (meet.ldtInit != 0) return 1; // Not a valid date and time
	printf("%s\n", asStringLocalDatetime(translateLocalDatetime(meet, "Europe/London", 'w'), string));
	return 0; // 23-Jul-2019 15:00 +/- 1 minute Europe/London
}
```

## Download or build it

The [latest release](https://github.com/JayDweck/Ultimate-Datetime/releases/latest) has the demonstrations for Windows, the built libraries, and packages for Python and R. Or follow [Set it up from the source](MANUAL.md#set-it-up-from-the-source), which starts with `git clone` and finishes with the demonstrations.

**Windows:** run `build.bat test`, or open `Ultimate Datetime.sln` in Visual Studio 2022 and build **Release, x64**. For debugging, build **Debug, x64**, which is several times slower.

The Julia files find the libraries in the project folder, wherever you put it. They use the Release build, unless the Debug build is newer.

**Linux and macOS:** with a C compiler installed, run:

```sh
sh build.sh test
```

This builds the libraries in `build/` and runs the C tests. It is tested automatically on Linux (x64 and ARM) and macOS (Intel and Apple silicon).

## Using it from Julia

Tested with Julia 1.10 and 1.13. Add the package once, from the project folder:

```julia
using Pkg
Pkg.develop(path="julia")
```

Then, in any session:

```julia
using UltimateDatetime
```

For a guided tour, add the package `UnicodePlots`, then run `julia "Julia Integration/JuliaCon 2019 Demonstration.jl"` and press Enter to move through each step.

## Using it from Python

Run `pip install ultimate-datetime`. It needs 64-bit Python 3.9 or later. To install it from a copy of the project instead, build the library, then run `pip install ./python` in the project folder.

```python
from ultimate_datetime import *
meet = LocalDatetime(2019, 7, 23, 10, zone="America/New_York", precision=Precision.MINUTE, uncertainty=1)
print(meet.to_zone("Asia/Kathmandu"))     # 23-Jul-2019 19:45 ± 1 minute Asia/Kathmandu
```

For many dates at once, `ultimate_datetime.arrays` works on [whole NumPy arrays](MANUAL.md#numpy-arrays).

## Demonstrations

**[Try it in your browser](https://jaydweck.github.io/Ultimate-Datetime/)**, with nothing to install.

`python demos/launcher.py` shows clocks around the world, calendars with missing days, leap seconds, uncertain times and a timeline of the universe. Buttons change between C, C++, C#, Python, R and Julia. On Windows, double-click `demos\launcher.bat`. See [demos](demos/README.md).

![The time zones page, with a clock for each city](demos/picture.png)

## Using it from C++, C#, R and JavaScript

| Language | What to use | How |
|---|---|---|
| C++17 | [cpp/ultimate_datetime.hpp](cpp/README.md) | [Chapter 12](MANUAL.md#12-c) |
| C# and other .NET languages | `dotnet add package UltimateDatetime`, or [csharp/UltimateDatetime](csharp/README.md) | [Chapter 13](MANUAL.md#13-c) |
| R | `install.packages("ultimatedatetime", repos = c("https://jaydweck.r-universe.dev", "https://cloud.r-project.org"))`, or [r/](r/README.md) | [Chapter 16](MANUAL.md#16-r) |
| JavaScript and TypeScript, in browsers and Node | [javascript/](javascript/README.md) | [Chapter 18](MANUAL.md#18-javascript) |

In these and in [Python](MANUAL.md#15-python), `==` means the same value, and the uncertain comparisons are functions, such as `a.can_equal(b)`.

## Storing times in PostgreSQL

[postgres/](postgres/README.md) is an extension for PostgreSQL 16 or later. It stores exact times with leap seconds and attoseconds, and times and numbers with uncertainty, with or without a time zone. They have indexes, arithmetic and grouping for time series. See [chapter 17](MANUAL.md#17-postgresql) of the manual.

## Main types

| Type | What it is |
|---|---|
| `UTCDatetime` | A UTC date and time with its precision and uncertainty |
| `LocalDatetime` | The same, with a time zone, in 48 bytes |
| `CalCoords`, `DateCoords` | A date and time, or a date, on a calendar, with no time zone |
| `TAIRelDatetime` | An exact length of time in seconds |
| `RelCalCoords` | A length of time on a calendar, such as 1 year and 1 month |

## Good to know

- **Saved values.** After adding a leap second or updating the time zones, call `adjust` on each saved `UTCDatetime` or `LocalDatetime`. In C, use `adjustUTCDatetime` and `adjustLocalDatetime`.
- **Before 1961** there was no official UTC. The library uses Universal Time, with the known drift from 1958 through 1960 spread evenly.
- **Future leap seconds** are not known, so distant future times can change when they are announced.
- Several threads can use the library at the same time.

## More information

- [MANUAL.md](MANUAL.md): the user manual: the ideas, a chapter for each language, and every function
- `DEVELOPER_GUIDE.md`: how the code works, and how to change it, such as to add a leap second or update the time zones
- `codebase-analysis-docs/CODEBASE_KNOWLEDGE.md`: the history of defects and fixes, and how the code was checked
- `UltimateDatetimeDLL/UltimateDatetime.h`: the history of UTC and TAI, and the design
- `Documents/`: design notes and the JuliaCon 2019 presentation

## License

MIT. See [LICENSE.md](LICENSE.md). The time zone data is from the [IANA Time Zone Database](https://www.iana.org/time-zones), and the UTC values for 1961 through 1971 are from the US Naval Observatory.
