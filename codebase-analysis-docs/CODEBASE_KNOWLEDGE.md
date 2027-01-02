# Ultimate Datetime: Codebase Knowledge

To learn how the code works, start with [DEVELOPER_GUIDE.md](../DEVELOPER_GUIDE.md). This is the history of its defects, fixes and measurements.

Written 2026-12-29 from the Git repository `Ultimate-Datetime`, branch `master`, commit `21fbeaa` (29 Nov 2019). Paths and line numbers refer to that commit. This replaces the earlier analysis of the September 2018 zip.

**Status, 2026-12-30:** every defect in section 5 marked fixed, and the time zone and Julia speed work, is in `master` on GitHub (pull requests #2 and #3). The descriptions below record commit `21fbeaa` as it was.

**Confirmed** means reproduced by running the C code (VS 2022) or the Julia code (Julia 1.13.6). **From reading** means it was not run.

## 1. Summary

A C library with a Julia front end for representing any instant from the Big Bang to the year 99,999,999,999 at attosecond (10^-18 s) resolution. It handles leap seconds, the Julian-to-Gregorian changeover, IANA time zones and measurement uncertainty. MIT licensed.

| Area | State |
|---|---|
| Date to ticks, Gregorian input | Correct in every case checked |
| Ticks to date | Two bugs (5.1, 5.2), fixed |
| Julian/Gregorian conversion | Two bugs (5.3, 5.4), fixed |
| Uncertainty comparisons for `UTCDatetime` | New since 2018; correct in the cases checked |
| Leap seconds with a fraction | Fixed in July 2019; all 27 confirmed |
| **Julia `UTCDatetime` constructor** | Often returned wrong values (5.0); fixed |
| Local time zones and local arithmetic | Fixed and updated to IANA 2026f; matches IANA's rules at every change checked |
| 1961-1971 UTC | Exact USNO formula, including the jumps (5.12) |
| Packed `LocalDatetime` | Works in C and Julia, including adjusting stored values after new leap seconds or zone rules (section 6) |

## 2. What changed after the September 2018 zip

| Change | Where |
|---|---|
| 20 uncertainty comparisons (`==`, `==″`, `>`, `>″`...) now implemented | `UltimateDatetime.c`, `UltimateDT.jl` |
| Fractional leap seconds: 23:59:60.5 gave wrong ticks and did not round-trip for all 27 leap seconds in the 2018 code; all correct now | `UltimateDatetime.c` |
| Local time minus local time; local time plus or minus a duration | `LocalDatetime.c:2009-2070` |
| `UTCDatetime` to and from local coordinates | `LocalDatetime.c:610`, `:5583` |
| 8-bit loop indexes widened to 32-bit. A zone round-trip check that crashed on the 2018 build runs cleanly now | `translateToUniversal` |
| IANA headers moved in, so a clone builds by itself | `Ultimate Datetime/private.h`, `tzfile.h` |
| JuliaCon 2019 slides and demo, licence, negative-jump design | `Documents/`, `Julia Integration/` |

The last code change was 2 Aug 2019. Later commits are documents and the licence.

## 3. Structure

```mermaid
flowchart TD
  IANA["TZ Database/tzdata-2026f-rearguard.zi"] --> GEN["TZFileReader.jl (code generator)"]
  GEN --> HDR["rules.h / timezones.h"]
  HDR --> LOC["LocalDatetimeDLL: offsets, zones, local times"]
  LOC --> UDT["UltimateDatetimeDLL: ticks, UTC, calendars, uncertainty"]
  JL["UltimateDT.jl (Julia API)"] --> LOC
  JL --> UDT
  TEST["main.c (test driver)"] --> LOC
  TEST --> UDT
  TEST --> TZL["TZ Localtime DLL (IANA localtime.c)"]
```

| Path | Lines | Role |
|---|---|---|
| `UltimateDatetimeDLL/UltimateDatetime.c` | 11,468 | Core library |
| `UltimateDatetimeDLL/UltimateDatetime.h` | 1,407 | Types, constants, leap-second table, design comment |
| `LocalDatetimeDLL/LocalDatetime.c` | 6,505 | Offsets, zones, local times |
| `LocalDatetimeDLL/rules.h`, `timezones.h` | 6,528 | **Generated**; do not edit by hand |
| `Ultimate Datetime/main.c` | 1,558 | Test driver, fed by `datetimetest.input` |
| `julia/` | 1,900 | The Julia package. It was `Julia Integration/UltimateDT.jl` until 2027, which the rest of this document describes. |
| `Julia Integration/TZFileReader.jl` | 1,189 | Generates the two zone headers |
| `Documents/` | | Design notes and task lists |

The backup copies `UltimateDT - Saved.jl`, `JuliaCon 2019 Demonstration - Saved.jl` and `LocalDatetimeSave.*` were removed on 2026-12-30. They are still in the Git history.

## 4. Core concepts

- **Ticks.** `TAITicks` holds seconds and attoseconds from an epoch 5.05 x 10^12 days before the Julian Day epoch, so trailing digits match Julian Day numbers. `#define Ticks64` in the header selects 64-bit fields.
- **Relative ticks.** Same layout, with negatives encoded by adding 10^18 to the attoseconds. Never compare the raw fields.
- **Years.** Year 0 is 1 BCE. Billions are held separately in `gigayear`.
- **Calendar code.** 0 = standard Gregorian, 1 = Julian, 2 = Swedish, `yyyymmdd` = last Julian date for a country.
- **Precision and uncertainty.** `precision` is a scale (0 = second, 3 = day, 5 = year, -n = 10^-n s, 99 = unspecified) and `uncertainty` multiplies it. A negative uncertainty counts units one step finer.
- **Comparisons.** Plain operators mean "must be"; `′` compares midpoints; `″` means "can be"; `‴` compares ranges. So `==` is false for two identical values that have a precision, because they might differ.
- **futureAdjust.** What to keep if leap seconds are added later: 1 = calendar time, 2 = tick count. Mandatory after 31 Dec 2016; 0 returns `0x0800`.
- **Frames.** 0/u universal, 1/s standard, 2/w wall clock. `bOrA` resolves the repeated autumn hour.
- **Errors.** Nothing throws. Each struct has a bit field (`taiInit`, `lccInit`...) where 0 means valid. **Check it before using the value**; see 5.5.

### Local time to ticks

```mermaid
flowchart TD
  A["createLocalCalCoordsDT: fields, zone, frame, before/after flag"] --> B["computeTZFields: find period, then DST segment"]
  B -->|"in a skipped hour"| E1["InvalidDatetime 0x4000"]
  B -->|"repeated hour, no flag"| E2["MissingBOrA 0x8000"]
  B --> C["translateFrame: wall to standard to universal"]
  C --> D["createUTCDatetime: validate, convert to Gregorian, round to precision"]
  D --> F["calcTicks: elapsed seconds, 1958-1971 drift and jumps, leap seconds"]
  F --> G["TAITicks"]
  G --> H["deriveUTCDatetime: ticks back to a date"]
```

`addRelToLocalCalCoordsDT` goes down this path, adds the ticks, and comes back up through `createLocalCalCoordsDTFromUTCDatetime`.

## 5. Known defects

### Most urgent

**5.0 Julia: `UTCDatetime` is unreliable (confirmed).** `UltimateDT.jl:227`, `:237`, `:243`, `:248` and `:289` declare the calendar argument as `UInt8`, but C expects `uint32_t`. C therefore reads three bytes of leftover memory as part of the calendar code.

- Building two far-past and far-future values in a loop gave 39,762 wrong results out of 40,000. With `UInt32` there were none.
- **Ordinary recent dates are affected too.** 23 July 2019, as the first date created in a session, came back as year 0 in 2 of 3 runs. In those runs 3 of 912 later dates entered one at a time were also wrong. A compiled loop over 25,536 dates from 1950 to 2025 had no errors. Extreme dates and the 1582 changeover are the most exposed. The JuliaCon demo accepts 5 Oct 1582, which should be rejected.
- The inline tests failed 1 to 3 assertions in most runs and none in others. With the fix, all passed every time.
- Country calendars such as 19180131 cannot be passed at all; they raise `InexactError`.
- Defect 5.6 hides the problem, because it lets the garbage calendar code through.

The fix is `assets/julia-calendar-type.patch` (five lines). **Applied on 2026-12-29.** Line numbers above refer to commit `21fbeaa`.

### C date conversions

All of 5.1 to 5.4 also exist in the September 2018 code. **Fixed on 2026-12-29.** The same changes are in `assets/suggested-fixes.patch`.

### Wrong dates, silently

**5.1 Ticks to date: 31 December in leap years before 1582 (confirmed).** `UltimateDatetime.c:8540`. Noon on 31 Dec 1500 becomes 1 Jan 1501.

**5.2 Ticks to date: after each 400-year boundary from 2800 (confirmed).** `UltimateDatetime.c:9086`. Dates come back three days early for a stretch of years, about 12 after 2800. 1 Jan 2796 + 1461 days gives 29 Dec 2799.

**5.3 Julian to Gregorian: late December from 1600 on (confirmed).** `julianToUTCGregorian`, `UltimateDatetime.c:10439`.
- **31 December of every year is a year or so late.** Julian 31 Dec 1916 gives 14 Jan 1918; the answer is 13 Jan 1917. Line 10511 counts an extra year for that date.
- **In nearly all Julian leap years, one day in mid-to-late December is one day late.** Julian 20 Dec 1600 gives 31 Dec instead of 30 Dec. Lines 10589-10600 treat day 365 of a leap year as a full year.

This affects any date entered on the Julian calendar, or on a country calendar before its changeover: 31 Dec 1900 with Russia's calendar (19180131) gives 14 Jan 1902. It also affects local times that pass through that date: adding zero hours to 00:30 on 1 Jan 1850 (Julian, Tokyo) gives 1851.

**5.4 Gregorian to Julian: 1583 to 10 Jan 1600 (confirmed).** `uTCGregorianToJulian`, `UltimateDatetime.c:10679`. The first ten days of a month give impossible days: 5 Mar 1590 becomes "1590-3-251". An unsigned byte is tested for being below zero.

### Invalid values

**5.5 Using a rejected value is unsafe (confirmed; now fixed).** Arithmetic and conversion now return the error code. Invalid values compare like a floating-point NaN: equal to nothing, and every ordering is false. An invalid operand in a subtraction is reported as `RelTimeGtMax`, because `relInit` has no spare bit. Before the fix:
- Converting a local time with a rejected zone (`US/Eastern`, for example) to UTC, adding to it, or subtracting it **crashes the program** (0xC0000409).
- An invalid `UTCDatetime` still compares: month 13 of 2019 came back as "less than" 1 Jan 2019.

The conversion's comment says it assumes valid input, but the new arithmetic functions call it without checking. In Julia the constructor returns an empty value instead, and arithmetic on it raises a `MethodError` (confirmed), so the crash concerns C callers.

**5.6 Invalid calendars accepted (confirmed; now fixed).** `UltimateDatetime.c:5160` has `calendar || 2` where `calendar == 2` was meant.

**5.7 UTC uncertainty limits use the wrong table (confirmed; now fixed).** `isValidUncertainty` (`:5859`) rejects 11 months and 29 days.

### Time zones and local types

**5.8 Zone data is from November 2014 (confirmed; now fixed, updated to 2026f).** Noon in Istanbul in January 2018 converts to 10:00 UTC; it should be 09:00. The IANA source files that `TZFileReader.jl` reads are not in this repository.

**5.23 (fixed) European clock changes are off by one or two hours (confirmed).** `TZFileReader.jl` compares `rulesArray[i,7[end]]` with `'u'`, where `rulesArray[i,7][end]` is needed, so the test never succeeds. Every rule stated in universal time, including the EU rules, is stored in `rules.h` as wall time. Paris 01:30 on 31 March 2013 is rejected, and 02:30, which did not exist, is accepted. About 80 rule versions are affected.

**5.24 (fixed) `TZFileReader.jl` could not read current IANA files.** See section 6.

**5.25 (fixed) Some historical local times were wrong (confirmed).** The period builder in `LocalDatetime.c` differed from IANA's definitions:
- Before a zone's first rule, it applied the last rule of that year from 1 January, such as summer time in Sydney in January 1971.
- In years without rules, it dropped daylight saving instead of continuing it, such as Chile in 2015.
- Rules could take effect again in the January after they ended.
- Times of 24:00, and an offset change at the same moment as a rule change, were handled wrongly.

The generator now adds explicit 1 January entries for the first two; the rest is fixed in C.

**5.26 (fixed) Repeated local times at a calendar changeover were not marked (confirmed).** The marker for the first or second occurrence was missing, so the time could not be converted back. The check for repeated times added the zone's offset on the country calendar, which could land on a skipped day; it now uses the Gregorian calendar. It affected Alaska in October 1867, which changed calendar and crossed the date line together: 10 of the translations tried there.

**5.9 Aliases (confirmed; now fixed).** `US/Eastern` is rejected. `Asia/Istanbul` works when creating a local time but fails with `translateLocalCalCoordsDT`.

**5.10 `createLocalDatetimeFromLocalCalCoordsDT` loses the zone (confirmed; now fixed).** `LocalDatetime.c:5522`. New York is packed as zone 511, period 0, frame 0 instead of 271, 18, 2. Listed as unfinished in `Tasks.docx`.

**5.11 `getLDTNanoSecond` (now fixed).** `LocalDatetime.c:6308` adds hundredths of a second as if they were nanoseconds.

### Found while fixing 5.5 to 5.7

**5.18 Comparing local times in different zones is wrong (confirmed; now fixed).** `compareLocalCalCoordsDT` never converted its second value from standard to universal time: after converting it from wall time it tested `lcc2.frame == 2` where `== 1` is needed, in two places. Checked against tick order, 83,079 of 1,350,000 comparisons were wrong before the fix and none after. Before the fix: New York 12:00 equals London 17:00 on 4 July 2018, but London 17:00 does not equal New York 12:00, and New York 12:00 does not equal Tokyo 01:00 the next day. The repeated autumn hour is also ordered backwards. Subtraction is not affected.

**5.19 (fixed) Some valid local times near a calendar changeover are rejected (confirmed).** When the wall date is the last Julian day but the universal date falls in the skipped days, conversion to `UTCDatetime` returns `InvalidDayOfMonth`. Example: 23:30 on 4 Oct 1582 in New York.

**5.20 (fixed) Uncertainty can round past its limit (confirmed).** Adding values can give an uncertainty such as 10 where 9 is the maximum, so the result is reported invalid. This happened in 134 of 31,668 combinations tried (757 of 29,952 before 5.7 was fixed).

**5.21 (fixed) Country calendars were mishandled in conversions (confirmed).** Found while fixing 5.19, for calendar codes 2 and `yyyymmdd`:
- `convertToJulian` returned date 0-0-0 for dates after the country's changeover: 508,250 of 830,072 conversions tried.
- `convertFromUTCGregorian` labelled dates before the changeover as calendar 1 instead of the country's calendar: 300,207 of 830,072.
- 1 March 1753 and the next few days came back as skipped February dates on the Swedish calendar.
- Comparing or translating local times right at a changeover used skipped dates as if they were real.

**5.22 (fixed) Conversions between the Julian calendar and a country calendar were wrong after March 4100 (confirmed).** The code treated all calendars as the same after the last allowed changeover, but the Julian calendar still differs: Julian 1 Jan 5000 is 5 Feb 5000. This also caused the wrong results for calendar 41000228 at its own changeover. `check_far_calendars.c` compares every pair of 12 calendars with an independent day count: 378,315 of 4,048,248 conversions were wrong before, and none after.

**5.28 (fixed) `translateLocalCalCoordsDT` could be an hour off at a calendar changeover (confirmed).** If the universal time fell on a day skipped by the calendar, daylight saving was looked up for the wrong time of year. For calendar 20240228, 21:00 in New York on 28 February became 16:00 in Juneau instead of 17:00. It was found with invented changeovers; no real one tested was affected. `LocalDatetime` was not affected, as it converts through UTC.

**5.27 (fixed) `UTCDatetime` comparisons with month or year uncertainty were wrong (confirmed).** The limits of each range were rounded to the precision, so May 2018 +/- 1 month was said to be before 20 May 2018. The earlier check of these comparisons used only seconds.

### 1961-1971

**5.12 (fixed) UTC in this period was approximate.** The library used a smooth drift that was up to 0.93 s from real UTC. It now uses the USNO TAI-UTC formula for each of the 13 periods (`EarlyUTCPeriods` in `UltimateDatetime.c`), following `USNO Tai - UTC 2.xlsx`, `Negative Jump Algorithm.docx` and `Negative Jump Detailed Cases.xlsx`.

- **Drift** is continuous within each second, as in the spreadsheet.
- **Forward jumps** (7 of 0.1 s, and 0.107758 s at the start of 1972). A TAI time inside one becomes the UTC time just after it.
- **Backward jumps** on 1 Aug 1961 (0.05 s) and 1 Feb 1968 (0.1 s). Two UTC times share each TAI time. For example, 31 Jul 1961 23:59:59.97 and 1 Aug 00:00:00.02.
  - The seconds field of a `UTCDatetime`, and bit 30 of `tzFields` in a `LocalDatetime`, record which one it is. Use `getUTCNanosecond(utc)`, not `getNanosecond(utc.tai)`.
  - `deriveUTCDatetime`, which has only ticks, returns the time after the jump. `deriveUTCDatetimeNearJump` allows either.
  - Differences follow the "third approach" table: if one time is in the ambiguous region and the other is across the jump, the jump is ignored. Comparisons use the same correction, so a later UTC time is always greater.
  - Sums follow the matching table. A time from outside the region stays on its own side of the jump. So for A before the region and C just after the jump, `A + (C - A)` is later than C by the size of the jump. The design cannot avoid this, because two results need the same duration.
- **1958-1960** had no official UTC, so the 1.422818 s that TAI gained is spread evenly. It used to add 15 ns at the end of each second, leaving a jump of 2.402 ms at the start of 1961. It now uses the exact rate, 15,025,365,808 1208/3699 attoseconds per second, so there is no jump. 240,000 times were within 3 attoseconds of an exact calculation, and all converted back exactly. `adjustRelTicks` and `unAdjustRelTicks` are no longer used, except by their own tests.
- **Values saved by earlier versions** for 1958-1971 have the old ticks, and `adjust` does not correct them. Create them again.

Checked with 240,000 times, half close to the jumps: all were within 1 attosecond of a separate calculation using exact fractions. Round trips, order, opposite signs, time zones and local arithmetic had no errors in 240,000 pairs. About 4% of sums hit the case above.

### Interface and portability

- **5.13 (fixed: declarations removed)** `isEqualUTCDatetimes`, `isGreaterUTCDatetimes` and four similar functions are still declared (`UltimateDatetime.h:1089-1094`) but now commented out, so C code that calls them will not link. Use the `...Midpoint...` versions, which do the same comparison (from reading).
- **5.14 (fixed: `offsetCalCoords` added, `Base.abs` imported)** `UltimateDT.jl:1049` calls `offsetCalCoords`, which the DLL does not export, so `CalCoords + UTCOffset` fails (confirmed). It is the only missing function. `abs(UTCOffset)` also fails, because the module does not import `Base.abs` (confirmed).
- **5.15 (fixed)** Julia files had hard-coded paths. `UltimateDT.jl` now looks for the libraries in its own project folder first: on Windows, `x64/Release`, or `x64/Debug` if it is newer or the only one; on Linux and macOS, `build`. The demo loads the `UltimateDT.jl` beside it. The code still depends on the `Nullables` package, and there is no `Project.toml`.
- **5.16 (fixed)** The Linux and macOS build did not compile: `__attribute__` was misspelled in an invalid declaration, and `strcpy_s` and `strnlen_s` only exist on Windows. There was also no build file for Linux.
- **5.29 (fixed)** `sprintfDays` told `sprintf_s` that its 19-byte buffer had 20 bytes. The text always fit, so results were right, but Ubuntu and macOS check the size and stopped the program whenever a `TAIRelDatetime` was formatted. Found by the first run on GitHub.

### Found while writing the manual (all confirmed and fixed, 2026-12-30)

- **5.30 Dates were wrong when several threads used the library.** `dayOfYearToMonthDay` returned a shared static buffer, which every conversion from ticks to a date, and between calendars, uses. With 8 threads adding an hour to different dates, 61,190 of 24,000,000 results had the wrong date. Buffers and tables that change are now separate for each thread.
- **5.31 Multiplying a duration by a negative integer lost the sign**, so -3 x 1 hour was +3 hours.
- **5.32 Multiplying a duration by a decimal was sometimes 4.29 seconds wrong**, about once in several thousand multiplications, such as 603,384 s x 143.75. A slightly negative remainder became a large unsigned number. The same calculation in the constructors that take a fraction could be wrong by about 4 ns. `splitSeconds` now uses exact remainders: 0 errors in 400,000 products.
- **5.33 A weekday rule with no matching date called `abort()`.** It now returns `InvalidDayOfMonth`. An earliest day of 0, which was the default in Julia, read past the valid days; a day skipped by the calendar did too. Both now mean the next day that exists. A calendar change that skipped the 26th made every rule in that month fail.
- **5.34 A `LocalDatetime` with a precision and an uncertainty of 0 was treated as exact by `==`.** It now means half a unit, as for a `UTCDatetime`. So do the functions that derive values from ticks. `adjust` corrects saved values.
- **5.35 `LocalDatetime` rejected most dates more than a billion years away**, as "within a skipped period". Daylight saving segments were created without the gigayear. `nearbyYear` now uses an equivalent year, since the calendar repeats every 400 years.
- **5.36 Results outside the range of dates.** Subtracting past the Big Bang returned the Big Bang; it is now `NegativeTime`. Julia showed nonsense after the last date, and now reports an error.
- **5.37 The C headers could only be included in one file.** They now have include guards and `static inline` functions.
- **5.38 Smaller ones.** `&= !Flag` cleared every error instead of one, in 6 places. Zero could be negative, so it was not equal to zero. An `UncertainDouble` of 1.5 became 1.5000000000000002. A ratio with a denominator of 0 displayed as "I x 10F", now "Infinity". Julia's `TAIRelDatetime` ignored the days when `dfrac` or `splusfrac` was given, and now reports an error.
- **5.39 To the nearest 10 billion years, 1 to 4 billion BCE was not rounded to 0** (found on 2027-01-01 by reading text back). It kept its value, and 2 to 4 billion BCE was written as "0,000,000,000 BCE". The rounded number of billions was only used if it was not 0. Values saved by 2.1.0 keep their ticks.

For 120,000 random cases, dates, local times, comparisons and weekday results are identical before and after these fixes; only the last digits of decimal calculations changed.
- **5.17 (fixed)** The Visual Studio solution maps the x64 **Release** configuration to **Debug**, so a Release build produces Debug DLLs (from reading).

## 6. Building and testing

Open `Ultimate Datetime.sln` in Visual Studio, or run:

    msbuild "Ultimate Datetime.sln" -p:Configuration=Debug -p:Platform=x64

The projects use whichever Visual Studio compiler and Windows 10/11 SDK is installed; tested with Visual Studio 2022. Debug goes to `x64/Debug` and Release to `x64/Release`. `UltimateDT.jl` uses Release, which is 4 to 9 times faster for time zones, unless Debug is newer. Choosing Win32 also builds x64, as Julia needs 64-bit DLLs.

A failed check in a Debug build shows a dialog box and waits, which can look like a hang when run from a script.

Run the test program from a folder containing `datetimetest.input`. It overwrites `datetimetest.output` and `timezoneperiods.output`.

| Check | Original | With patch |
|---|---|---|
| Project suite | 691/691 | 823/823, with 132 tests added |
| Date to ticks, 1,880,047 dates | 0 wrong | 0 wrong |
| Ticks to date, same dates | 36,459 wrong | 0 wrong |
| Gregorian to Julian, 298,403 days, 1583-2399 | 1,845 wrong | 0 wrong |
| Julian to Gregorian, 298,409 days, 1583-2399 | 994 wrong | 0 wrong |
| Local time + 0 h, 362,840 cases, 10 zones, 3 calendars | 516 changed | 0 changed |
| Uncertainty comparisons, 22,500 pairs | 0 wrong | 0 wrong |

### Julia

Run with Julia 1.13.6 on a scratch copy whose DLL paths pointed at freshly built DLLs, with `Nullables` 1.0.0 and `UnicodePlots` 3.9.0.

| Check | Original | With `julia-calendar-type.patch` |
|---|---|---|
| Inline tests, 5 runs | 1 to 3 failures in each | 0 failures in each |
| JuliaCon 2019 demo | Runs, two wrong outputs | Runs, both correct |

The inline tests also passed in 5 runs with both patches together. A failing test set stops the rest of the script, so these runs used a small runner that continues.

### Speed

Time per operation on an Intel i7-11700, optimized build, for dates from 1975 to 2034 (`assets/benchmark.c`):

| Operation | Time |
|---|---|
| Compare two `UTCDatetime` midpoints | 8 ns |
| Create a `UTCDatetime`, or convert from ticks | 100-150 ns |
| Compare with uncertainty | 170-200 ns |
| Create or translate a `LocalDatetime` | 0.25-0.45 us (was 35-70 us) |
| Add 1 month to a `LocalDatetime` | 0.8 us (was 110-120 us) |

Calling from Julia adds about 10 ns (`assets/benchmark.jl`). `UltimateDT.jl` uses `ccall((:name, UDTPath), ...)`, which finds each function once. `UDTPath` and `LocPath` must stay constants. Looking the functions up with `Libdl.dlsym` in every call, as it did before, added 100-200 ns.

Time zones use three tables in `LocalDatetime.c`:
- `TimeZoneHash` finds a zone by name. It is built when the library loads.
- `ConvertedCoords` holds the start and end of every period in standard and universal time. It is built when the library loads.
- `SavedSegmentLists` holds the daylight saving segments of a zone for a year, from 1900 to 2099. Each is computed the first time it is needed, in all 3 frames of reference, then kept. Threads can share it, as entries are added atomically and never changed. A zone needs roughly 200 KB for 100 years.

The period and segment searches compare dates with `isBeforeCoords`, which requires both to be on the Gregorian calendar and in the same zone and frame. Use `isLessLDTLCC` anywhere else.

`compare_time_zone_versions.c` writes results that must not change between two builds. It gave the same output before and after each step of this work for 3,960,000 cases in all 440 zones. `check_time_zone_threads.c` found no differences with 16 threads, but its threads all do the same work in the same order, so it missed 5.30. `check_threads_dates.c` gives each thread a different date.

### Automatic tests

`.github/workflows/test.yml` runs on GitHub after every push, on Windows x64, Linux x64 and ARM, and macOS Intel and Apple silicon. Each one builds the library, then runs the C tests, `assets/run_checks.sh`, the Julia tests and the JuliaCon demo. A last job requires the check results to be the same on every platform. A push that only changes `.md` files or `Documents/` does not start any of the workflows, so run `assets/check_manual.py` yourself after you change an example in the manual. A tag always starts them.

To run the Windows part on your own computer, close any Julia session that uses the library, then:

    codebase-analysis-docs\assets\test_windows.bat build\checks.txt

On Linux or macOS, run `sh build.sh test`, then `sh codebase-analysis-docs/assets/run_checks.sh build/checks.txt`.

On 2026-12-30 the Windows steps passed on a local computer: 791 C tests, all 7 check programs, 358 Julia tests and the demo. The first run on GitHub passed on Windows and found defect 5.29 on Linux and macOS. With that fixed, commit `159e484` passed everything on all five platforms, with Julia 1.13.6 (and 1.10.14 on Linux x64), and the check results were identical.

### Linux and macOS

`sh build.sh` builds the libraries and the test program in `build/`, and `sh build.sh test` also runs the C tests. It needs only a C compiler. The Julia scripts then find the libraries there.

| Platform | Checked |
|---|---|
| Linux x64 (Debian 12, gcc 12.2, in an emulator) | Built with `build.sh`; 777 of 777 C tests pass, with output identical to Windows; all 351 Julia tests pass and the JuliaCon demo runs (Julia 1.10.4) |
| Linux x64 and ARM (Ubuntu 24.04), macOS 26 Intel and Apple silicon | On GitHub, 2026-12-30: 791 of 791 C tests, all 7 check programs, all 358 Julia tests and the JuliaCon demo pass |

The Xcode projects were not changed or tried. They use the same source files, so the compile errors above are fixed for them too.

### Notes on the C checks

From 1958 to 2399 the date-to-ticks check allows a range for drift and leap seconds. The local check exercises only conversion and return, not whether zone rules are right.

**Why the suite misses these bugs.**
- At commit `21fbeaa`, no test covers time zones, local times or the new comparisons. 100 tests were added since, including some for zone rules.
- Line 668 of `datetimetest.input` is the 31 December bug. It is marked `Fail`, meaning "pass if the answer differs from 2436204". The library answers 2436582, the correct answer is 2436217, and both count as a pass. The test now expects 2436217, and `datetimetest.output` is updated to match.
- The stored `timezoneperiods.output` was out of date at that commit. It now matches, and the automatic tests compare it.

### Time zone data

`TZ Database/tzdata-2026f-rearguard.zi` holds IANA release 2026f: 440 zones and 158 links. It is in "rearguard" form, because the generator does not support negative daylight saving or `%z` abbreviations. It includes the older history that IANA leaves out by default, which also keeps zones such as `Europe/Amsterdam` separate.

To update it, follow [the steps in the developer guide](../DEVELOPER_GUIDE.md#update-the-time-zones). The library checks its own zone tables when it loads, and calls `abort()` if they are inconsistent.

`maxTimeZonePeriods` is now 127, the most that `LocalDatetime` can pack. Gaza uses the most periods, over 100, because its rules are predicted to 2086.

| Check of the 2026f data | Result |
|---|---|
| 287,328 points: 1 and 90 minutes either side of every change, and twice a year, 1840-2040, in 440 zones | 0 wrong |
| The same points converted back to UTC | 0 wrong |
| Wall times skipped by a change (13,218) | All rejected |
| Wall times repeated by a change (13,113) | All flagged |

The expected offsets come from `assets/zone_expected_offsets.py`, a separate implementation of IANA's rules. It agreed with Julia's `TimeZones` package on 79,894 of 79,930 points since 1970; in the other 36, the IANA source supports the script. Before these changes, 5.9% of samples since 1970 were wrong and 47 of 340 zones were missing.

`Europe/Zaporozhye` is now a link to `Europe/Kyiv`, as IANA merged them, so its times display as Kyiv.

### LocalDatetime

A 48-byte local date and time with its zone, precision, uncertainty and ticks.

| Function | Purpose |
|---|---|
| `createLocalDatetime`, `...FromLocalCalCoordsDT`, `...FromUTCDatetime` | Create one |
| `createUTCDatetimeFromLocalDatetime`, `createLocalCalCoordsDTFromLocalDatetime` | Convert it |
| `translateLocalDatetime` | Change its time zone or frame |
| `asStringLocalDatetime`, `getLDTTimeZoneName`, `getLDTNanoSecond`, `getLDTAttosecond` | Read it |
| `mustEqualLocalDatetimes` and 19 others | Compare, with the same meanings as for `UTCDatetime` |
| `adjustLocalDatetime` | Update a stored value after the library changes |
| `diffLocalDatetimes`, `addRelToLocalDatetime`, `subtractRelFromLocalDatetime` | Arithmetic with `TAIRelDatetime` |

- **Permanent zone numbers.** The zone is stored as a number from `TZ Database/zone-numbers.txt`, so stored values still mean the same zone after the zone data changes. Never edit or remove a line in that file; the generator adds new zones at the end. If IANA merges a zone into another, its number refers to the replacement. 440 of 511 numbers are used.
- **The rule period is not permanent.** It is stored, but the functions above use the ticks and zone instead.
- **Rounding.** Creating one from local fields rounds to the precision in local time, so a day starts at local midnight, or when the clocks change if there is no midnight. Converting, translating and arithmetic keep the exact instant and do not round again. 4 July in Tokyo with a precision of days therefore shows as 3 July in New York, and as 4 July again when translated back.
- **futureAdjust** is kept as specified.
- **Comparisons** are between instants, so the time zones, frames and calendars can differ.
- **Julia.** `LocalDatetime(m, d, y, tz)` has the same operators as `UTCDatetime`, plus `translate`, `timeZoneName`, and conversions `UTCDatetime(x)`, `LocalCalCoordsDT(x)` and `LocalDatetime(x, tz)`. The Julia struct must match the C struct.

Checked for all 440 zones around every clock change: 95,773 values and 383,092 roundings, with no errors. Comparisons and arithmetic were checked against separate calculations for 239,976 pairs in random zones, also with no errors.

#### Stored values

After adding a leap second or new zone data, call `adjustLocalDatetime` (Julia: `adjust`) once for each stored value. If its local time and ticks still agree, neither changes. If not, `futureAdjust` decides:

| futureAdjust | Kept | Example |
|---|---|---|
| 1 | Local time; the ticks change | A 10:00 meeting stays at 10:00 |
| 2 | Ticks; the local time changes | An eclipse stays at the same instant |
| 0 | Local time | Corrected zone history; no other change is expected |

- A kept time that the clocks now skip moves later by the size of the jump, e.g. 02:30 to 03:30.
- A kept time that is now repeated uses the occurrence it had, or the first if it was not repeated before.
- `futureAdjust` is not reset, so the value can be adjusted again after the next update.
- Adjust before converting or comparing. Those use the ticks, so an unadjusted value with `futureAdjust` 1 gives the old instant.
- Rounding is not repeated. If a day began at 01:00 because the clocks skipped midnight, and new rules restore midnight, it still begins at 01:00.
- `adjustUTCDatetime` (Julia: `adjust`) does the same for a `UTCDatetime`, which only leap seconds affect. It sets `futureAdjust` to 0 once no more leap seconds can be added before the value.
- From the year 2400 a `UTCDatetime` always has a `futureAdjust` of 0, even if 2 was requested, but its ticks include every known leap second. Its calendar fields are therefore kept and its ticks change. A `LocalDatetime` keeps the 2.

Checked with two builds: the current library saved 307,808 values, and a copy with a leap second in June 2027 and six changed rules or zones adjusted them. Compared with a separate calculation, 0 were wrong, including 592 skipped and 527 repeated times. Adjusting 287,328 values from 1840 to 2044 with no change to the library left all of them the same. The same test of 300,000 `UTCDatetime` values from 1600 to 2999, concentrated around leap seconds, also had 0 errors.

### RelCalCoords

A period on a calendar, such as 1 year, 2 months and 3 days. Unlike `TAIRelDatetime`, which is a fixed number of seconds, its length depends on where it is added.

| Function | Purpose |
|---|---|
| `createRelCalCoords`, `asStringRelCalCoords`, `negateRelCalCoords` | Create, format, change sign |
| `addRelCalToCalCoords`, `...UTCDatetime`, `...LocalCalCoordsDT`, `...LocalDatetime`, and the `subtractRelCalFrom...` versions | Arithmetic |
| `diffCalCoords` | Subtract two `CalCoords` |

In Julia: `RelCalCoords(y=1, m=2, d=3)` with `+` and `-`.

- **Order.** Years and months are added first, then days, then the time. Subtracting reverses the order, so if `cc1 + rcc = cc2`, then `cc2 - rcc = cc1`, as the header requires, unless an end of month convention was needed.
- **End of month conventions** apply when the resulting month does not have the day. The convention is stored in the `RelCalCoords` (Julia: `eom=`):

  | Convention | 31 Jan 2019 + 1 month | 31 Jan 2020 + 1 month |
  |---|---|---|
  | `LDOM`, the default: last day of the month | 28 Feb | 29 Feb |
  | `NDONM`: continue the missing days in the next month | 3 Mar | 2 Mar |
  | `EOMError`: report `InvalidDayOfMonth` | Error | Error |

  - Years and months are added together before a convention applies, so 29 Feb 1964 plus 1 year and 1 month is 29 Mar 1965. Any days are added after it.
  - Subtraction uses the same rule for the resulting month: 31 May 2019 minus 1 month is 30 April with `LDOM` and 1 May with `NDONM`.
  - Subtracting does not always return to the original date: 31 Jan + 1 month - 1 month is 28 Jan with `LDOM`.
  - For days skipped by a calendar change, `LDOM` is the last day before the gap and `NDONM` counts on from there. If the month begins with skipped days, `LDOM` is the first day that exists.
- **Days** are counted on the calendar, so 2 Sep 1752 plus 1 day is 14 Sep on the British calendar.
- **Leap seconds.** Every calendar day counts as 24 hours. A time of 23:59:60 keeps its 60 if only years, months and days are added, and is an error if there is no leap second there. If hours, minutes or seconds are added, it counts as the next midnight, which is the one case that does not reverse.
- **Local times** keep the time of day when the clocks change. A skipped result is an error (`InvalidDatetime`). A repeated result is the same occurrence as the original, or the first.
- **Differences** have as many whole months as possible, then days: 30 Mar 2019 minus 31 Jan 2019 is 58 days, as there is no 31 February.
- `createRelCalCoords` existed before but did not store the sign, precision or uncertainty, and never reported an invalid precision. Those are fixed.

Checked with random values from the Big Bang to the year 87 billion on 6 calendars: 879,011 sums and 858,448 differences, with no errors in reversing them. 136,747 sums after 1582 matched Python's calendar. 235,787 `UTCDatetime` and 229,836 `LocalDatetime` sums were also correct. In a later run, 801 uses of `LDOM` and `NDONM` matched a separate calculation.

### Python

`python/ultimate_datetime` calls the C libraries with `ctypes`, so it needs no compiler. `_native.py` has the structures, which must match the C headers, and `_core.py` has the public types. `==` compares ranges (`isEqualRange...`), not `mustEqual...` as in Julia, so that values work in lists, sets and dictionaries. The C++, C# and R wrappers do the same.

`python -m unittest discover python/tests` runs the tests. They compare recent local times with Python's `zoneinfo`, and dates with its `datetime`.

`_compiled.c` is an optional extension that makes the package about 4 times faster. `pip install` builds it if there is a C compiler.

- It replaces the most used functions of `_core.py`: see `_accelerate()`. Each one only handles the usual cases that succeed. For anything else it calls the Python function, which does the work again and raises any error. So the error messages are only in `_core.py`.
- New functions need only be added to `_core.py`. Add them to `_compiled.c` too if speed matters.
- A change to how a function in `_core.py` behaves must also be made in `_compiled.c`, if it is there. `tests/test_implementations.py` compares the two with random arguments, including wrong ones. Set `SAME_ANSWERS_COUNT` and `SAME_ANSWERS_SEED` for a longer run.
- It takes the structures from the C headers, and does not link with the libraries: `_native.py` gives it the addresses of the functions.

`arrays.py` has NumPy arrays of four of the types. NumPy is optional, and only this file imports it.

- Each array holds the C structures in `data`, a NumPy structured array. `_apply()` calls one C function for every element: with `loop()` in `_compiled.c`, or in Python with `ctypes`. A new function needs a line in `LOOPS` in `_compiled.c`.
- `loop()` releases Python's lock, so `_apply()` divides arrays of 20,000 or more between up to 8 threads. Most of the time is in the C library, so threads make most of the difference.
- The functions that convert arguments, such as `_date()`, match those with the same names in `_core.py`. A change to one must be made in both.
- The errors are those of `_core.py`, with the positions of the elements added.
- `argsort()` sorts by TAI, then uses the midpoint comparison from 1960 to 1972, when UTC was set back several times.
- `tests/test_arrays.py` compares every operation with the same one on single values.

### C++, C# and R

All follow the design of the Python package.

`packaging` makes the downloads for a release: see its README. On Windows, the libraries include the part of the C runtime that is not in Windows itself, but share the rest (`ucrt`) with the program, since `outputTimeZonePeriods` is given a `FILE *`.

`demos` has demonstrations in C, C++, C#, Python, R and Julia, which share the pages in `demos/web`. Each program is a small web server that only answers this computer. It calculates every date with its own library, and returns JSON. The names of the questions are in `ANSWERS` in `python_demo.py`, and are the same in each. None needs a package beyond the library.

- `demos/test_demos.py` asks every language the same random questions, compares the answers, then opens each page in a browser and presses its buttons. A change to an answer must be made in all six.
- The words of the tour are in `web/text.json`, and the code for each step is in each program, in the same order.
- `launcher.py` shows them all in one window. It starts each program when its language is first chosen, builds those in C, C++ and C# if their source has changed, and passes on the questions.
- `server.h` is the web server for C and C++. They include the C++ runtime, since a first version that read files with `std::ifstream` crashed on the Windows computers of GitHub, probably because an older runtime was installed there.
- The Python one imports the package twice, compiled and `ctypes`, as separate modules.
- R uses the web server of its help pages, `tools:::.httpd.handlers.env`, since its own sockets would listen to other computers.
- The page tells the program when it closes, and the program then stops after 3 seconds.

`csharp/Demo` is a WPF program for Windows. `UltimateDatetimeDemo.exe --pictures FOLDER` presses every button and saves a picture of each result, without showing a window; GitHub runs this. In `Tour.cs`, the compiler supplies the text of each step's code, so the text always matches what runs.

| Language | Files | Structures | Tests |
|---|---|---|---|
| C++ | `cpp/ultimate_datetime.hpp` | Declared again in namespace `c`, so that no C macros reach the user's program. The tests check every field against the C headers: see `tests/layout.inc`. | `cpp/tests`, with CMake |
| C# | `csharp/UltimateDatetime`: `Native.cs` calls C, `Types.cs` has the public types, and `Comparisons.cs` has the 20 comparisons | Declared again in `Native.cs` | `dotnet run --project csharp/Tests` |
| R | `r/R/values.R` and `r/src/glue.c` | From the C headers. The package compiles the C source files itself, so it can only be installed from the project folder. A vector is a list of the bytes of the C structures, or no bytes for `NA`. | `r/tests/test.R` |

### PostgreSQL

`postgres/` is an extension, described in chapter 17 of the manual. Its two C files are compiled together with `UltimateDatetime.c` and `LocalDatetime.c`, so it does not need the DLLs.

- `tai_datetime` stores only the ticks, as two 64-bit integers. Arithmetic is done on the ticks, and the library converts them to and from UTC.
- **1958-1971.** Several ticks can have the same UTC time, to an attosecond, and the forward jumps have ticks with no UTC time. `makeInstant` converts these to UTC and back, as the library does. Otherwise a backup, which is text, would not restore the same value. Every `tai_datetime` that is calculated must be made by `makeInstant`.
- **`utc_datetime` and `local_datetime`** begin with the same 20 bytes, so most functions are the same for both. Calendar fields are not stored. To adjust a value after an update, it has the number of leap seconds that the library knew, and a local time also has its offset from UTC. That is why `local_datetime` has 32 bytes and not 24. Until it is adjusted, a value is displayed with its original date and time, which also makes its text restore exactly.
- **`uncertain_double`** has the value as 8 bytes, the uncertainty as 4 and the exponent of the precision as 2. The precision is always a power of 10. `createUncertainDouble` does not always return the same value for its own result, so `packNumber` repeats it until it does.
- **SQL functions in the script** must use `RETURN`, or be in C. The operators in the text of a function in quotes are not found by `ANALYZE` and index builds from PostgreSQL 17, which use a safe search path. `tai_range_subdiff` had this fault before it was released.
- `<` is the order for indexes, by midpoint and then uncertainty. It is not "must be less", as in the other languages. Around the backward jumps of 1961 and 1968, it is the order of the UTC times.
- `check_whole_units.py` compares whole units, such as `2019-07-23 to the day`, with the Python package.
- `check_random.py` and `check_uncertain.py` compare it with the Python package. 300,000 random exact times and 120,000 random values of the other types agreed. In about 1 of 40,000 sums, a number has one digit less, because an uncertainty that was not given, about 1e-16, was rounded.
- The input and output functions are declared IMMUTABLE, although a new leap second or time zone rule changes some results. The manual says to run `adjust` and REINDEX.
- The Windows download is made by `packaging/make_downloads.py postgres` and tested by `test_postgres.py`.

### The manual

`MANUAL.md` has the ideas in part 1, a chapter for each language in part 2, with the same sections in the same order, and a reference for each language in part 3. `assets/check_manual.py` runs the examples of all six languages, and of PostgreSQL if you name it, and checks that each reference lists every public function and that the links work. After changing an example, run it with `--update` to put the new output in the manual.

### Memory checks

The "Memory checks" job on GitHub builds the libraries and the Python extension with GCC's AddressSanitizer and UndefinedBehaviorSanitizer, then runs `python/tests/same_answers.py`. It found writes before the start of the text buffers in `asStringUTCDatetime` and `asStringTAIRelDatetime`, reads past the ends of `TZRuleVersionSets` and the precision tables, and a division of 0 by 0 in `doubleMultRelDatetime`. All are fixed.

## 7. Before changing the code

- Any static buffer that is changed must be `THREAD_LOCAL`, as in 5.30.
- Do not trust `dateInit` alone: a program can set the fields of a `DateCoords` without it. To find uses of values that were never set, build with `-ftrivial-auto-var-init=pattern` and run the C tests.
- A new leap second means updating `numLeapSeconds`, `UTCLeapDates` and `leapTicks` together.
- Changing a C struct means changing the matching Julia `struct`, and those in `python/ultimate_datetime/_native.py`, `cpp/ultimate_datetime.hpp` and `csharp/UltimateDatetime/Native.cs`.
- New zone data may exceed `maxTimeZonePeriods` (127), and may use syntax the generator does not support; it stops with an error for the cases known.
- Dormant: `alignmentInstant` is 3,000 days too late but unused.

## 8. Recommended order

1. Update the time zone data when IANA makes a release that matters to you (section 6).

## 9. Limits

The Xcode projects were not tried. The 32-bit tick build (`Ticks32` instead of `Ticks64` in `UltimateDatetime.h`) passed all 809 C tests on Windows on 2026-12-30. GitHub does not test it, by choice. Formatting was only skimmed.

On 2026-12-31 the results were compared with independent sources: IANA's `zic`, Joda-Time, Java, ERFA, and the tables of the US Naval Observatory and the IERS. See `independent/README.md`. Dates, times, time zones and comparisons had no unexpected differences. Two faults were found and fixed:

- A weekday rule for the last week ignored the earliest day to consider.
- An uncertain number below its precision always became 0, instead of the nearest: 91 with a precision of 100 is now 100.

The uncertainty of a quotient is only an estimate if the relative uncertainties are large. The manual says so.

## Assets

- `architecture.mmd`, `local-to-ticks.mmd`: diagram sources
- `suggested-fixes.patch`: fixes 5.1 to 5.4 and the dormant sign bug; apply with `git apply`
- `julia-calendar-type.patch`: fix for 5.0; apply with `git apply`
- `check_ticks_roundtrip.c`, `check_julian_gregorian.c`, `check_2019_features.c`, `check_local_comparisons.c`, `check_calendar_changeovers.c`, `check_country_calendars.c`, `check_zone_offsets.c`, `check_zone_gaps.c`, `check_local_datetime.c`, `check_local_datetime_math.c`, `check_adjust_save.c`, `check_adjust_load.c`, `check_adjust_expected.py`, `check_adjust_utc_save.c`, `check_adjust_utc_load.c`, `check_adjust_utc_expected.py`, `check_relcal.c`, `check_relcal_expected.py`, `check_relcal_datetimes.c`, `check_early_utc.c`, `check_early_utc_expected.py`, `check_early_atomic.c`, `check_early_atomic_expected.py`, `check_far_calendars.c`, `compare_time_zone_versions.c`, `check_time_zone_threads.c`, `benchmark.c`, `benchmark.jl`: the checks above. `check_threads_dates.c` and `check_edge_cases.c` cover defects 5.30 to 5.38. `run_checks.sh` runs the nine that need no other files, and `test_windows.bat` builds and tests on Windows. For each set of three `adjust` checks, build the first with the current library and the second with a changed copy. Compile from the repository root and link the first two libraries
