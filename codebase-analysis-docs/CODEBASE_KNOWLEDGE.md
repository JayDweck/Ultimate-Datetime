# Ultimate Datetime: Codebase Knowledge

Written 2026-12-29 from the Git repository `Ultimate-Datetime`, branch `master`, commit `21fbeaa` (29 Nov 2019). Paths and line numbers refer to that commit. This replaces the earlier analysis of the September 2018 zip.

**Status, 2026-12-29:** defects 5.0 to 5.7, 5.13, 5.14 and 5.18 to 5.21 are fixed on `fix-date-conversions` and the DLLs in `x64/Debug` are rebuilt from it. They are committed on the local branch `fix-date-conversions`, not pushed. The descriptions below record commit `21fbeaa` as it was.

**Confirmed** means reproduced by running the C code (VS 2022) or the Julia code (Julia 1.13.6). **From reading** means it was not run.

## 1. Summary

A C library with a Julia front end for representing any instant from the Big Bang to the year 99,999,999,999 at attosecond (10^-18 s) resolution. It handles leap seconds, the Julian-to-Gregorian changeover, IANA time zones and measurement uncertainty. MIT licensed.

| Area | State |
|---|---|
| Date to ticks, Gregorian input | Correct in every case checked |
| Ticks to date | Two bugs (5.1, 5.2), fixed on `fix-date-conversions` |
| Julian/Gregorian conversion | Two bugs (5.3, 5.4), fixed on `fix-date-conversions` |
| Uncertainty comparisons for `UTCDatetime` | New since 2018; correct in the cases checked |
| Leap seconds with a fraction | Fixed in July 2019; all 27 confirmed |
| **Julia `UTCDatetime` constructor** | **Often returns wrong values (5.0)**; fix applied on `fix-date-conversions` |
| Local time zones and local arithmetic | Works in the cases tried, apart from 5.3 and 5.5; zone data is from 2014 |
| 1961-1971 UTC | Approximate, up to about 0.93 s from USNO; improvement designed, not coded |
| Packed `LocalDatetime` | Unfinished |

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
  IANA["IANA tz source files, 2014j (not in this repo)"] --> GEN["TZFileReader.jl (code generator)"]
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
| `Julia Integration/UltimateDT.jl` | 1,873 | Julia types, operators, inline tests |
| `Julia Integration/TZFileReader.jl` | 1,189 | Generates the two zone headers |
| `Documents/` | | Design notes and task lists |

`UltimateDT - Saved.jl`, `JuliaCon 2019 Demonstration - Saved.jl` and `LocalDatetimeSave.*` look like backup copies that Git makes unnecessary.

## 4. Core concepts

- **Ticks.** `TAITicks` holds seconds and attoseconds from an epoch 5.05 x 10^12 days before the Julian Day epoch, so trailing digits match Julian Day numbers. `#define Ticks64` in the header selects 64-bit fields.
- **Relative ticks.** Same layout, with negatives encoded by adding 10^18 to the attoseconds. Never compare the raw fields.
- **Years.** Year 0 is 1 BCE. Billions are held separately in `gigayear`.
- **Calendar code.** 0 = standard Gregorian, 1 = Julian, 2 = Swedish, `yyyymmdd` = last Julian date for a country. Adding 1e9 or 2e9 marks a one-day allowance used in zone translation.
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
  D --> F["calcTicks: elapsed seconds, 1958-1971 drift, leap seconds"]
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

The fix is `assets/julia-calendar-type.patch` (five lines). **Applied to the working copy on 2026-12-29.** Line numbers above refer to commit `21fbeaa`.

### C date conversions

All of 5.1 to 5.4 also exist in the September 2018 code. **Fixed in the working copy on 2026-12-29.** The same changes are in `assets/suggested-fixes.patch`.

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

**5.8 Zone data is from November 2014 (confirmed).** Noon in Istanbul in January 2018 converts to 10:00 UTC; it should be 09:00. The IANA source files that `TZFileReader.jl` reads are not in this repository.

**5.23 (open) European clock changes are off by one or two hours (confirmed).** `TZFileReader.jl` compares `rulesArray[i,7[end]]` with `'u'`, where `rulesArray[i,7][end]` is needed, so the test never succeeds. Every rule stated in universal time, including the EU rules, is stored in `rules.h` as wall time. Paris 01:30 on 31 March 2013 is rejected, and 02:30, which did not exist, is accepted. About 80 rule versions are affected.

**5.24 (open) `TZFileReader.jl` cannot read current IANA files (confirmed with release 2026f).** See section 6.

**5.9 Aliases (confirmed).** `US/Eastern` is rejected. `Asia/Istanbul` works when creating a local time but fails with `translateLocalCalCoordsDT`.

**5.10 `createLocalDatetimeFromLocalCalCoordsDT` loses the zone (confirmed).** `LocalDatetime.c:5522`. New York is packed as zone 511, period 0, frame 0 instead of 271, 18, 2. Listed as unfinished in `Tasks.docx`.

**5.11 `getLDTNanoSecond` (from reading).** `LocalDatetime.c:6308` adds hundredths of a second as if they were nanoseconds.

### Found while fixing 5.5 to 5.7

**5.18 Comparing local times in different zones is wrong (confirmed; now fixed).** `compareLocalCalCoordsDT` never converted its second value from standard to universal time: after converting it from wall time it tested `lcc2.frame == 2` where `== 1` is needed, in two places. Checked against tick order, 83,079 of 1,350,000 comparisons were wrong before the fix and none after. Before the fix: New York 12:00 equals London 17:00 on 4 July 2018, but London 17:00 does not equal New York 12:00, and New York 12:00 does not equal Tokyo 01:00 the next day. The repeated autumn hour is also ordered backwards. Subtraction is not affected.

**5.19 (fixed) Some valid local times near a calendar changeover are rejected (confirmed).** When the wall date is the last Julian day but the universal date falls in the skipped days, conversion to `UTCDatetime` returns `InvalidDayOfMonth`. Example: 23:30 on 4 Oct 1582 in New York.

**5.20 (fixed) Uncertainty can round past its limit (confirmed).** Adding values can give an uncertainty such as 10 where 9 is the maximum, so the result is reported invalid. This happened in 134 of 31,668 combinations tried (757 of 29,952 before 5.7 was fixed).

**5.21 (fixed) Country calendars were mishandled in conversions (confirmed).** Found while fixing 5.19, for calendar codes 2 and `yyyymmdd`:
- `convertToJulian` returned date 0-0-0 for dates after the country's changeover: 508,250 of 830,072 conversions tried.
- `convertFromUTCGregorian` labelled dates before the changeover as calendar 1 instead of the country's calendar: 300,207 of 830,072.
- 1 March 1753 and the next few days came back as skipped February dates on the Swedish calendar.
- Comparing or translating local times right at a changeover used skipped dates as if they were real.

**5.22 (open) Calendar limits in the far future (confirmed).** Converting a Julian date after the year 4100 to a country calendar leaves it unchanged: Julian 1 Jan 5000 should become 5 Feb 5000. The largest allowed calendar code, 41000228, also gives wrong results at its own changeover. Neither affects any real country calendar before 4100.

### 1961-1971

**5.12 UTC in this period is approximate (confirmed).** The library uses a smooth drift. Real UTC had rate changes and small steps. At 18 dates checked against the USNO TAI-UTC formula, the library matched at 1 Jan 1961 and 31 Dec 1971 but was up to 0.93 s high between (1 Jan 1964).

`Negative Jump Algorithm.docx` and `Negative Jump Detailed Cases.xlsx` (Sept 2019) design the replacement. No code for it exists here, and the document still has open questions, including subtraction of durations.

### Interface and portability

- **5.13 (fixed: declarations removed)** `isEqualUTCDatetimes`, `isGreaterUTCDatetimes` and four similar functions are still declared (`UltimateDatetime.h:1089-1094`) but now commented out, so C code that calls them will not link. Use the `...Midpoint...` versions, which do the same comparison (from reading).
- **5.14 (fixed: `offsetCalCoords` added, `Base.abs` imported)** `UltimateDT.jl:1049` calls `offsetCalCoords`, which the DLL does not export, so `CalCoords + UTCOffset` fails (confirmed). It is the only missing function. `abs(UTCOffset)` also fails, because the module does not import `Base.abs` (confirmed).
- **5.15** Julia files hard-code `Z:\` and `C:\Users\jay\...` paths, and depend on the `Nullables` package. There is no `Project.toml`. `UltimateDT.jl` in the working copy was changed on 2026-12-29 to load DLLs from `D:\Ultimate-Datetime\x64\Debug` first. The two JuliaCon demo scripts were changed the same way. The two `JuliaDemo*.bat` files still use old paths. The DLLs on `Z:` are dated 25 July 2019, a day before the fractional leap-second fix was committed.
- **5.16** `LocalDatetime.c:38` misspells `__attribute__` in the non-Windows branch (from reading).
- **5.17** The Visual Studio solution maps the x64 **Release** configuration to **Debug**, so a Release build produces Debug DLLs (from reading).

## 6. Building and testing

A fresh clone builds with Visual Studio 2022 if the toolset is overridden. Without the override it fails, because the projects ask for the VS 2015 toolset (`v140`):

    msbuild "Ultimate Datetime.sln" -p:Configuration=Debug -p:Platform=x64 -p:PlatformToolset=v143

Run the test program from a folder containing `datetimetest.input`. It overwrites `datetimetest.output` and `timezoneperiods.output`.

| Check | Original | With patch |
|---|---|---|
| Project suite | 691/691 | 723/723, with 32 tests added |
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

### Notes on the C checks

From 1958 to 2399 the date-to-ticks check allows a range for drift and leap seconds. The local check exercises only conversion and return, not whether zone rules are right.

**Why the suite misses these bugs.**
- At commit `21fbeaa`, no test covers time zones, local times or the new comparisons. The branch adds 32 tests, but zone rules are still not covered.
- Line 668 of `datetimetest.input` is the 31 December bug. It is marked `Fail`, meaning "pass if the answer differs from 2436204". The library answers 2436582, the correct answer is 2436217, and both count as a pass. The working copy now expects 2436217, and `datetimetest.output` is updated to match.
- The stored `timezoneperiods.output` is out of date, but only in "+/- 10 milliseconds" text that is no longer printed.

### Updating the time zone data

Checked on 2026-12-29 in a scratch copy; nothing in the repository was changed. The generator still reproduces the existing headers from the 2014j files (same rows, different order). On 2026f it stops with a `BoundsError`. A patched prototype read everything, using IANA's "rearguard" form (made with their `ziguard.awk`), which avoids negative daylight saving and `%z` abbreviations.

Changes needed in `TZFileReader.jl`:
1. Recognise comments with no space after `#` (the cause of the `BoundsError`).
2. Fix the universal-time test (5.23), and accept `g` and `z` as well as `u`.
3. Handle `Fri<=1` and `Sat<=30`, and rules whose day can fall in the next or previous month. The C code crashes on those, so the prototype wrote them out year by year.
4. Set the week number for rules such as `Sun>=9`. Today only days 1, 8, 15 and 22 work; for others the weekday is ignored.
5. Keep permanent rules that begin after all other rules ended, such as Haiti from 2017.
6. Accept zone lines with no colon in them, and `Sun>=N` in the UNTIL column.
7. Also read `etcetera` and `backward`. Many old zones, such as `Europe/Amsterdam`, are now only aliases there.

Changes needed in C:
1. Raise `maxTimeZonePeriods` and `maxTimeZoneVersionPeriods`. Gaza needs about 105 periods; 120 worked, and the packed period field allows 127.
2. Copy all names into `PeriodTimeZones`, so aliases work as translation targets (5.9).
3. Fix `createTimeZonePeriods` for the remaining historical errors below.

Offsets were compared with Julia's `TimeZones` package, also at 2026f, for 340 zones. Samples were taken twice a month from 1970 to 2037, and hourly in clock-change weeks every fifth year from 2015, so the percentages overstate errors at other times.

| | Current data (2014j) | Prototype (2026f) |
|---|---|---|
| Zones missing | 47 of 340 | 0 |
| Wrong, all samples | 90,712 of 1,532,976 (5.9%) | 6,186 of 1,778,880 (0.35%) |
| Wrong, 2025 | 18,409 of 217,992 (8.4%) | 24 of 252,960 (0.01%) |

Most of the 6,186 are in 2015 in Chile, or in January before a zone's first southern-hemisphere summer rule, for example Sydney in January 1971.

## 7. Before changing the code

- Several string formatters share static buffers, so they are not thread-safe.
- A new leap second means updating `numLeapSeconds`, `UTCLeapDates` and `leapTicks` together.
- Changing a C struct means changing the matching Julia `struct`.
- New zone data may exceed `maxTimeZonePeriods` (54) and `maxTimeZoneVersionPeriods` (52), which were set by hand. Current IANA files may also use syntax this parser does not handle.
- Dormant: `alignmentInstant` is 3,000 days too late but unused. `adjustPrecisionUncertainty` drops a sign but is never called; the patch fixes it.

## 8. Recommended order

1. Review and merge `fix-date-conversions`.
2. Add tests for the dates in section 5, then for zones and local arithmetic.
3. Decide whether 5.22 matters.
4. Update the zone data and aliases as described in section 6. This also fixes 5.23.
5. Decide whether to finish the 1961-1971 design.
6. Finish or remove `LocalDatetime`.

## 9. Limits

`TZFileReader.jl` was not run, because its IANA input files are not in the repository. The 32-bit tick build and macOS/Linux builds were not tried. Formatting, uncertain-number arithmetic and the zone-table builder were only skimmed. Zone results were spot-checked, not compared with IANA's own code.

## Assets

- `architecture.mmd`, `local-to-ticks.mmd`: diagram sources
- `suggested-fixes.patch`: fixes 5.1 to 5.4 and the dormant sign bug; apply with `git apply`
- `julia-calendar-type.patch`: fix for 5.0; apply with `git apply`
- `check_ticks_roundtrip.c`, `check_julian_gregorian.c`, `check_2019_features.c`, `check_local_comparisons.c`, `check_calendar_changeovers.c`, `check_country_calendars.c`: the checks above. Compile from the repository root and link the first two libraries
