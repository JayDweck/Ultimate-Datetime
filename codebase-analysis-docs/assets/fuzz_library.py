"""Write a C program that calls the library with random values, for a long time, to find errors that the tests do not.

    python codebase-analysis-docs/assets/fuzz_library.py OUTPUT.c

The program calls every function in the headers that a user might, as listed in Appendix A of the manual.  It uses the
results as arguments of later calls, and checks facts that must always be true.  Compile it together with the two source
files of the library, with the checks of the compiler:

    clang -g -O1 -w -I. -DCHECKED -fsanitize=address,undefined,float-cast-overflow -fno-sanitize-recover=address OUTPUT.c
        UltimateDatetimeDLL/UltimateDatetime.c LocalDatetimeDLL/LocalDatetime.c -lm -lpthread -o fuzz

    ./fuzz SEED SECONDS          Run
    ./fuzz SEED SECONDS CALL     Print the calls just before a call number, and stop there, to look at a problem"""
import re
import sys
from pathlib import Path

PROJECT = Path(__file__).resolve().parent.parent.parent
HEADERS = ("UltimateDatetimeDLL/UltimateDatetime.h", "LocalDatetimeDLL/LocalDatetime.h")

# Used inside the library, or with conditions that the library itself always meets
INTERNAL = set("""isUTCSumBeforeCreation secondsMoved outputTimeZonePeriods findRuleIndex findRuleSetIndex lastApplicableYearBeforeUntil setPeriodFieldsNoDSTR
setPeriodBeginFieldsWithPrevPeriod setPeriodBeginFieldsWithoutPrevPeriod getUntilYear createAtLocalCalCoords pBegNoPeriodTZArray
createBracketingSegments computeTZFields asStringDatetime readableNumberString rightTrim underscoreToBlank adjustRelTicks unAdjustRelTicks
dayOfYearToMonthDay monthDayToDayOfYear skipGregorianDays sprintfComma sprintfDoubleComma sprintfUncertaintyUTCDatetime
sprintfUncertaintyTAIRelDatetime sprintfYear sprintfDays adjustUTCDatetimeElements adjustRelDatetimeElements boundedSecondsUncertainty
subSecondPrecision addPrecisionUncertainty adjustZeroUncertainty power uInt32Mult cumLeapSecondsUnadj
cumLeapSecondsAdj calcTicks julianUntilCoords gregorianFromCoords julianToUTCGregorian uTCGregorianToJulian convertFromUTCGregorian
getTickBits getMaxTZNameLength adjustCalCoords addRelTicksAcrossJump
nextUnit endOfUnit createUncertainTime uncertainTimeOfUTCDatetime uncertainTimeOfLocalDatetime compareUncertainTimes diffUncertainTimes
halfLengthInSeconds
parseDatetimeText createUTCDatetimeFromText asISODatetime
isValidRounding startOfUnits nextUnits probabilityLessUncertainTimes commonRangeUTCDatetimes commonRangeLocalDatetimes
deriveUTCDatetimeNearJump numLeapDays numDaysToSkip lastJulianDate firstGregorianDate""".split())

# These stop the program, on purpose, if the time zones or frames are different
STOPS = re.compile(r"^(compare|is\w+?)(LocalCalCoords|LDTLCC)$")

# The structures, and the field that is not 0 if one is not valid
STRUCTURES = {"UTCDatetime": "taiInit", "TAIRelDatetime": "relInit", "DateCoords": "dateInit", "TimeCoords": "timeInit", "CalCoords": "ccInit",
              "RelCalCoords": "rccInit", "UTCOffset": "uOffInit", "LocalCalCoords": "lccInit", "LocalCalCoordsDT": "lccInit", "LocalDatetime": "ldtInit",
              "UncertainDouble": None, "TAITicks": None, "TAIRelTicks": None}

# Usual values for each argument, by name.  Now and then, any value of the type is used instead.
USUAL = [
    (r"gigayear$", "chance(80) ? 0 : between(-13, 99)"), (r"^gigayears$", "chance(90) ? 0 : between(0, 255)"), (r"year$", "someYear()"), (r"^years$", "somePart(100)"),
    (r"month$", "between(1, 12)"), (r"^months$", "somePart(30)"), (r"weekNumber", "between(1, 6)"), (r"dayOfWeek|dayOfTheWeek", "between(0, 6)"),
    (r"dayOfYear", "between(1, 366)"), (r"DayOfMonth$|dayOfMonth|^day$", "between(1, 31)"), (r"gigaSIdays", "chance(80) ? 0 : between(0, 60000)"), (r"^days$", "somePart(2)"),
    (r"sIdays", "somePart(100000)"), (r"^hours$|sIhours|^hour$", "between(0, 23)"), (r"inutes?$", "between(0, 59)"), (r"^seconds?$", "chance(90) ? between(0, 59) : 60"),
    (r"hundredths", "between(0, 99)"), (r"gigaSeconds", "chance(50) ? 436320211 : between(0, 999999999)"), (r"anosec|nanoSec|ttosec", "chance(40) ? 0 : between(0, 999999999)"),
    (r"^precision$", "somePrecision()"), (r"^uncertainty$", "someUncertainty()"), (r"calendar", "someCalendar()"), (r"futureAdjust", "between(0, 2)"),
    (r"frame", "someFrame()"), (r"bOrA", "someSide()"), (r"isNegative|isRelDatetime", "between(0, 1)"), (r"endOfMonth", "between(0, 2)"), (r"timeZoneIndex", "between(0, 500)"),
    (r"nameIndex", "between(0, 12)"), (r"offsetIndex", "between(0, 12)"), (r"^week$", "chance(70) ? between(-1000, 5000) : someCount()"), (r"^count$", "chance(50) ? 1 : between(0, 30)"), (r"^mode$", "between(0, 2)"), (r"^init$", "(uint64_t)1 << between(0, 7)"), (r"^mult$", "chance(50) ? between(-5, 5) : between(-2147483647, 2147483647)"),
]
DOUBLES = [(r"dayFrac", "fraction()"), (r"secondPlusFrac", "fraction() * 61"), (r"daysPlusFrac|secondsPlusFrac", "someNumber()"), (r"iprecision", "chance(30) ? 0 : pow(10, between(-12, 12))"),
           (r"iuncertainty", "chance(30) ? 0 : (double)between(1, 99)"), (r"secondsUncertainty", "fabs(someNumber())"), (r"ivalue", "chance(20) ? 0 : (chance(50) ? 1 : -1) * fraction() * pow(10, (double)between(-20, 20))"), (r"", "someNumber()")]

START = r"""/* Written by fuzz_library.py */
#include "LocalDatetimeDLL/LocalDatetime.h"
#include <float.h>
/* With -DVALID_ONLY=1, a value that is marked invalid is never given to another function */
#ifndef VALID_ONLY
#define VALID_ONLY 0
#endif
#include <math.h>
#include <pthread.h>
#include <signal.h>
#include <time.h>
#include <unistd.h>
int createTimeZonePeriods(void);

static uint64_t state, stopAt, problems;
static volatile uint64_t calls;
static const char * volatile now = "start";
static uint64_t random64(void)
{
	uint64_t z = (state += 0x9E3779B97F4A7C15ULL);
	z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ULL;
	z = (z ^ (z >> 27)) * 0x94D049BB133111EBULL;
	return z ^ (z >> 31);
}
static int64_t between(int64_t low, int64_t high) { return low + (int64_t)(random64() % (uint64_t)(high - low + 1)); }
static int chance(int percent) { return (int)(random64() % 100) < percent; }
static double fraction(void) { return chance(5) ? 0 : (double)(random64() >> 11) / 9007199254740992.0; }
static double someNumber(void)
{
	double sign = chance(50) ? 1 : -1;
	switch (between(0, 11))
	{
	case 0: return 0;
	case 1: return sign * (double)between(1, 100);
	case 2: return sign * DBL_MAX;
	case 3: return sign * DBL_MIN;
	case 4: return sign * INFINITY;
	case 5: return NAN;
	case 6: return sign * pow(10, (double)between(-320, 308));
	default: return sign * fraction() * pow(10, (double)between(-20, 20));
	}
}
static int64_t someYear(void)
{
	static const int years[] = { 0, 1, -1, 1582, 1700, 1712, 1752, 1918, 1923, 1958, 1961, 1968, 1972, 2016, 2017, 4100, 999999999, -999999999 };
	switch (between(0, 5))
	{
	case 0: return years[between(0, 17)];
	case 1: return between(1955, 1973);
	case 2: return between(1850, 2100);
	case 3: return between(1500, 1950);
	case 4: return between(-10000, 10000);
	default: return between(-999999999, 999999999);
	}
}
static int64_t somePart(int64_t usual) { return chance(40) ? 0 : chance(80) ? between(0, usual) : between(0, 4294967295LL); }
static int64_t somePrecision(void) { return chance(40) ? 99 : between(-19, 17); }
static int64_t someUncertainty(void) { return chance(40) ? 0 : chance(70) ? between(0, 9) : between(-128, 127); }
static int64_t someCalendar(void)
{
	static const uint32_t calendars[] = { 0, 1, 2, 17520902, 19180131, 19230215, 15821004, 41000228, 15821003, 41000301, 17000228, 19000228, 3 };
	return chance(50) ? 0 : chance(90) ? calendars[between(0, 12)] : between(15821004, 41000228);
}
static int64_t someFrame(void) { return "wwwwssuuWSU\0\1\2"[between(0, 13)]; }
static int64_t someSide(void) { return "      abABb\0\1\2"[between(0, 13)]; }

/* Names that end exactly where their memory does */
static char * someText(const char * text)
{
	size_t length = strlen(text) + 1;
	char * copy = (char *)malloc(length);
	memcpy(copy, text, length);
	return copy;
}
static char * someZone(void)
{
	static const char * const other[] = { "", " ", "Nowhere", "America/", "america/new_york", "America/New_York ", "ZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZ", "ZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZZ" };
	static const char * const usual[] = { "America/New_York", "Europe/London", "Australia/Lord_Howe", "Asia/Kathmandu", "Africa/Monrovia", "Europe/Dublin", "Pacific/Apia", "America/Juneau",
		"Asia/Manila", "Etc/UTC", "Europe/Moscow", "Europe/Amsterdam", "Antarctica/Troll", "Africa/Casablanca", "America/Argentina/ComodRivadavia" };
	if (chance(4)) return someText(other[between(0, 7)]);
	if (chance(40)) return someText(usual[between(0, 14)]);
	return someText(getTimeZoneName((uint32_t)between(0, 360), chance(80) ? 0 : (uint32_t)between(0, 3)));
}
static int64_t someCount(void) { return between(0, 1) ? between(-6000000000000LL, 6000000000000LL) : (int64_t)random64(); }
static char * someLengthText(void)
{
	/* A length that the library could write, sometimes with other characters */
	static const char * parts[] = { "3d", "4h", "5m", "6.5s", "1 year", "2 months", "2 weeks", "90 min", "1.5 hours", "250 ms", "10:30", "P3DT4H30M", "-", "+/- 5 minutes", "+/- exact", "TAI", "NDONM", "1,234,567 days",
		"99999999999999 days", "99999999999999 hours", "0.000000000000000001 s", "99999999999999.999999999999999999 weeks", "P", "PT", "\xC2\xB1 3 kilodays" };
	char * text = (char *)calloc(1, 400); int n = (int)between(0, 6);
	while (n-- > 0) { strcat(text, parts[between(0, sizeof(parts) / sizeof(parts[0]) - 1)]); if (chance(90)) strcat(text, " "); }
	if (chance(15) && text[0]) text[between(0, (int64_t)strlen(text) - 1)] = (char)between(32, 126);
	return text;
}
static char * someDateText(void)
{
	static const char * const usual[] = { "2019-07-23T10:00:00.25-04:00", "20190723T100000Z", "07/23/2019 10:00", "23.07.2019", "13,826,151,189 BCE", "0 +/- 5 gigayears",
		"23-Jul-2019 10:00:00.123456789 123456789 +/- 0.5 attosecond America/New_York (+) Julian", "2018-11-04 01:30 America/New_York", "31-Dec-2016 23:59:60 UTC",
		"1752-09-02 12:00:00-00:01:15 Europe/London to the second (standard, Julian to 1752-09-02, keep instant)", "99,999,999,999 +/- 9 years", "-0043-03-15 \xC2\xB1 12 hours" };
	static const char characters[] = "0123456789 -+/:.,()TZhJulBCEto\xC2\xB1";
	char * text = someText(usual[between(0, 11)]);
	size_t length = strlen(text);
	int i;
	for (i = chance(50) ? 0 : (int)between(1, 4); i > 0; i--) text[between(0, (int64_t)length - 1)] = characters[between(0, (int64_t)sizeof(characters) - 2)];
	return text;
}
static char * someOffsetType(void)
{
	static const char * const types[] = { "u-s", "s-w", "u-w", "sp1", "dp1", "wp1", "s-u", "w-s", "w-u", "sm1", "dm1", "wm1", "", "x", "u-sx", "nonsense" };
	return someText(types[chance(90) ? between(0, 11) : between(12, 15)]);
}

static void where(void) { fprintf(stderr, "AT CALL %llu: %s\n", (unsigned long long)calls, now); }
void __ubsan_on_report(void) { where(); }
void __asan_on_error(void) { where(); }
static void crashed(int code)
{
	fprintf(stderr, "CRASHED, signal %d\n", code);
	where();
	_exit(4);
}
static void * watch(void * unused)
{
	/* Stop if one call takes more than 5 seconds */
	uint64_t last = 0;
	int same = 0;
	for (;;)
	{
		sleep(1);
		same = calls == last ? same + 1 : 0;
		last = calls;
		if (same >= 5)
		{
			fprintf(stderr, "TOO SLOW\n");
			where();
			_exit(5);
		}
	}
	return unused;
}
static void wrong(const char * what)
{
	problems++;
	if (problems <= 200) printf("WRONG at call %llu, %s: %s\n", (unsigned long long)calls, now, what);
}
static void checkText(const char * text, size_t most)
{
	size_t length;
	if (text == NULL) { wrong("no text"); return; }
	for (length = 0; length < most && text[length] != '\0'; length++)
		if (((unsigned char)text[length] < 32 && text[length] != '\n') || (unsigned char)text[length] > 126) { wrong("the text has a strange character"); return; }
	if (length == most) wrong("the text is too long");
}
/* Buffers for text.  The guard after the end finds a write that is too long.  AddressSanitizer does this better. */
#ifdef CHECKED
#define GUARD 0
#else
#define GUARD 64
#endif
static char * newBuffer(size_t size) { char * buffer = (char *)malloc(size + GUARD); memset(buffer + size, 0xAB, GUARD); return buffer; }
static void endBuffer(char * buffer, size_t size)
{
	size_t i;
	for (i = 0; i < GUARD; i++) if ((unsigned char)buffer[size + i] != 0xAB) { wrong("a write past the end of the buffer"); break; }
	free(buffer);
}
#define POOL 48
#define PRINT(...) do { if (stopAt != 0 && calls + 12 >= stopAt) { fprintf(stderr, "%llu: %s(", (unsigned long long)calls, now); fprintf(stderr, __VA_ARGS__); } } while (0)
static void bytes(const void * data, size_t size) { size_t i; if (stopAt != 0 && calls + 12 >= stopAt) for (i = 0; i < size; i++) fprintf(stderr, "%02x", ((const unsigned char *)data)[i]); }
"""

CHECKS = r"""
/* Facts that must always be true ------------------------------------------------------------------------------------- */

static int sameTicks(TAITicks a, TAITicks b) { return a.seconds == b.seconds && a.attoseconds == b.attoseconds; }
static void checkDate(DateCoords d)
{
	DateCoords g, back;
	if (d.month < 1 || d.month > 12 || d.dayOfMonth < 1 || d.dayOfMonth > 31) wrong("a valid date has an impossible month or day");
	if (dayOfTheWeek(d) > 6) wrong("a valid date has no weekday");
	g = convertToUTCGregorian(d);
	if (g.dateInit != 0) return; /* It can be before or after the range of the other calendar */
	if (!isEqualDateCoords(d, g)) wrong("a date is not equal to itself on the Gregorian calendar");
	if (dayOfTheWeek(d) != dayOfTheWeek(g)) wrong("a date has a different weekday on the Gregorian calendar");
	back = convertToCalendar(g, d.calendar % 1000000000);
	if (back.dateInit == 0 && (back.year != d.year || back.month != d.month || back.dayOfMonth != d.dayOfMonth || back.gigayear != d.gigayear)) wrong("a date changes when it is converted and back");
	if (isLessDateCoords(d, g) || isGreaterDateCoords(d, g)) wrong("a date is before or after itself");
}
static void checkUTC(UTCDatetime u)
{
	UTCDatetime same;
	if (u.month < 1 || u.month > 12 || u.dayOfMonth < 1 || u.dayOfMonth > 31 || u.hour > 23 || u.minute > 59 || u.second > 60) wrong("a valid time has an impossible field");
	if (getUTCNanosecond(u) > 999999999 || getUTCAttosecond(u) > 999999999) wrong("a valid time has an impossible fraction");
	if (!isEqualMidpointUTCDatetimes(u, u) || !isEqualRangeUTCDatetimes(u, u) || !canEqualUTCDatetimes(u, u)) wrong("a time is not equal to itself");
	same = createUTCDatetime(u.gigayear, u.year, u.month, u.dayOfMonth, u.hour, u.minute, u.second, getUTCNanosecond(u), getUTCAttosecond(u), u.precision, u.uncertainty, 0, u.futureAdjust == 0 ? 1 : u.futureAdjust);
	if (same.taiInit != 0) wrong("a valid time is not valid when it is created again from its fields");
	else if (u.precision == 99 && !sameTicks(same.tai, u.tai) && !isBeforeBackwardJump(u) && !isBeforeBackwardJump(same) && u.year != 1961 && u.year != 1968) wrong("a time has another TAI count when it is created again from its fields");
}
static void checkTwoUTC(UTCDatetime a, UTCDatetime b)
{
	TAIRelDatetime d;
	UTCDatetime sum;
	int less = isLessMidpointUTCDatetimes(a, b), equal = isEqualMidpointUTCDatetimes(a, b), greater = isGreaterMidpointUTCDatetimes(a, b);
	if (less + equal + greater != 1) wrong("two times are not exactly one of before, equal and after");
	if (less != isGreaterMidpointUTCDatetimes(b, a)) wrong("a < b is different from b > a");
	if (mustBeLessUTCDatetimes(a, b) && !canBeLessUTCDatetimes(a, b)) wrong("must be before, but cannot be");
	if (mustBeLessUTCDatetimes(a, b) && canEqualUTCDatetimes(a, b)) wrong("must be before, but can be equal");
	if (mustEqualUTCDatetimes(a, b) && !canEqualUTCDatetimes(a, b)) wrong("must be equal, but cannot be");
	if (canEqualUTCDatetimes(a, b) == cannotEqualUTCDatetimes(a, b)) wrong("can and cannot be equal are the same");
	if (canEqualUTCDatetimes(a, b) != canEqualUTCDatetimes(b, a)) wrong("can be equal depends on the order");
	d = diffUTCDatetimes(a, b);
	if (d.relInit != 0) { wrong("two valid times have no difference"); return; }
	/* It can be rounded to 0 */
	if ((doubleSecondsRelDatetime(d) < 0 && greater) || (doubleSecondsRelDatetime(d) > 0 && less)) wrong("the sign of a difference is wrong");
	if (a.precision == 99 && b.precision == 99)
	{
		sum = addRelToUTCDatetime(b, d, 1);
		if (sum.taiInit != 0) wrong("b + (a - b) is not valid");
		/* Midnight on 1 Feb 1968 has two possible results, as the manual says */
		else if (!isEqualMidpointUTCDatetimes(sum, a) && a.year != 1961 && a.year != 1968) wrong("b + (a - b) is not a");
	}
}
static void checkTogether(UTCDatetime a, UTCDatetime b)
{
	/* The new answers must agree with the comparisons */
	UTCDatetime both[2], first, last;
	double less = probabilityLessUTCDatetimes(a, b), greater = probabilityLessUTCDatetimes(b, a);
	both[0] = a; both[1] = b;
	if (!(less >= 0 && less <= 1)) wrong("a probability is not from 0 to 1");
	if ((mustBeLessUTCDatetimes(a, b) && less != 1) || (mustBeGreaterUTCDatetimes(a, b) && less != 0)) wrong("a probability and a comparison disagree");
	if (fabs(less + greater - 1) > 1e-6 && !isEqualTicks(rangeOfUTCDatetime(a).minimum, rangeOfUTCDatetime(a).maximum)) wrong("the two probabilities are not 1 together");
	if (commonRangeUTCDatetimes(both, 2, &first, &last) != canEqualUTCDatetimes(a, b) && !(a.gigayear == 0 && a.year >= 1961 && a.year <= 1968)) wrong("a common range and a comparison disagree");
}
static void checkCounts(UTCDatetime a, LocalDatetime t)
{
	UnixTime x = unixTimeOfUTCDatetime(a); GPSTime g = gpsTimeOfUTCDatetime(a); UTCDatetime u;
	static const int8_t units[] = { -3, 0, 1, 2, 3, 4, 5 };
	int8_t unit = units[between(0, 6)]; LocalDatetime down, up;
	u = createUTCDatetimeFromGPSTime(g.week, g.second, g.nanosecond, g.attosecond, 99, 0, 1);
	if (u.taiInit != 0 || (!sameTicks(u.tai, a.tai) && !(a.gigayear == 0 && a.year >= 1961 && a.year <= 1968))) wrong("a GPS time is another time");
	u = createUTCDatetimeFromUnixTime(x.seconds, x.nanosecond, x.attosecond, 99, 0, 1);
	if (u.taiInit != 0 || (a.second != 60 && !sameTicks(u.tai, a.tai) && !(a.gigayear == 0 && a.year >= 1961 && a.year <= 1972))) wrong("a Unix time is another time");
	down = roundLocalDatetime(t, unit, 1, RoundDown); up = roundLocalDatetime(t, unit, 1, RoundUp);
	if (down.ldtInit == 0 && isGreaterTicks(down.tai, t.tai)) wrong("a time was rounded down to a later one");
	if (up.ldtInit == 0 && isLessTicks(up.tai, t.tai)) wrong("a time was rounded up to an earlier one");
	if (down.ldtInit != 0 && t.gigayear != -13) wrong("a time cannot be rounded down");
	/* The last year on the Julian calendar is about 2 million years before the last on the Gregorian calendar */
	if (up.ldtInit != 0 && doubleSeconds(diffTicks(EndOfTime, t.tai)) > 32000000 && t.gigayear != -13) { char text[200]; wrong("a time cannot be rounded up"); if (problems < 60) printf("  %s, unit %d, error %x\n", asStringLocalDatetime(t, text), unit, up.ldtInit); }
}
static void checkLocal(LocalDatetime t)
{
	UTCDatetime u = createUTCDatetimeFromLocalDatetime(t);
	LocalDatetime again;
	if (t.month < 1 || t.month > 12 || t.dayOfMonth < 1 || t.dayOfMonth > 31 || t.hour > 23 || t.minute > 59 || t.second > 60) wrong("a valid local time has an impossible field");
	if (u.taiInit != 0) { wrong("a valid local time has no UTC time"); return; }
	if (!sameTicks(u.tai, t.tai)) wrong("a local time and its UTC time have different TAI counts");
	again = createLocalDatetimeFromUTCDatetime(u, getLDTTimeZoneName(t), (uint8_t)getFrame(t.tzFields), t.calendar % 1000000000, 1);
	if (again.ldtInit != 0) wrong("a local time cannot be created again from its UTC time");
	/* A time that was translated can be on a date that the calendar skips, e.g., 14 Oct 1582.  It is the same time as another date. */
	else if (t.gigayear == 0 && isSkipped(t.year, t.month, t.dayOfMonth, t.calendar % 1000000000) && sameTicks(again.tai, t.tai)) return;
	else if (again.year != t.year || again.month != t.month || again.dayOfMonth != t.dayOfMonth || again.hour != t.hour || again.minute != t.minute || again.second != t.second || !sameTicks(again.tai, t.tai))
		wrong("a local time changes when it is converted to UTC and back");
}
static void showSum(double want, double sum, RelCalCoords r, const char * result, TAITicks ticks)
{
	char text[200];
	if (problems > 200) return;
	printf("  period %s, precision %d uncertainty %d end of month %d, result %s\n  TAI %llu %018llu, uncertainty %.17g, not %.17g\n", asStringRelCalCoords(r, text), r.precision,
		r.uncertainty, r.endOfMonth, result, (unsigned long long)ticks.seconds, (unsigned long long)ticks.attoseconds, sum, want);
}
/* Nothing is after the last year, so a month or year that would end after it is shorter */
static int atEnd(int gigayear, int64_t year) { return gigayear == 99 && year == 999999999; }
static int clocksChangedNear(LocalDatetime t)
{
	/* Whether the offset from UTC is different an hour before and after */
	TAIRelDatetime hour = createTAIRelDatetime(0, 0, 1, 0, 0, 0, 0, 0, 99, 0);
	LocalDatetime before = subtractRelFromLocalDatetime(t, hour, 1), after = addRelToLocalDatetime(t, hour, 1);
	return before.ldtInit == 0 && after.ldtInit == 0 &&
		doubleSecondsRelDatetime(utcOffsetOfLocalDatetime(before)) != doubleSecondsRelDatetime(utcOffsetOfLocalDatetime(after));
}
static void checkAddCalendar(UTCDatetime u, LocalDatetime t, RelCalCoords r)
{
	char text[200];
	/* The uncertainty of a sum is the sum of the uncertainties, rounded to 1 digit */
	/* A time in the 0.1 second that UTC jumped over, until 1972, becomes the end of the jump, and is less certain by up to that */
	double jump = 0, most = 1.6, least = 0.6, length = secondsUncertainty(r.uncertainty, r.precision, 0), want, sum;
	UTCDatetime a = addRelCalToUTCDatetime(u, r, 1);
	LocalDatetime b = addRelCalToLocalDatetime(t, r, 1);
	if (r.precision == 99) return;
	if (a.taiInit == 0)
	{
		want = length + secondsUncertainty(u.uncertainty, u.precision, 0); sum = secondsUncertainty(a.uncertainty, a.precision, 0);
		if (want > 1e-17 && ((sum < least * want && !atEnd(a.gigayear, a.year)) || sum > most * want + (a.gigayear == 0 && a.year >= 1961 && a.year <= 1972 ? 0.25 : 0))) { wrong("a time plus a calendar length has another uncertainty"); showSum(want, sum, r, asStringUTCDatetime(a, text, 0), a.tai); }
	}
	/* The first hour of a local time can be shorter, and so can a month or year when a calendar changed */
	if (b.ldtInit == 0 && !(t.gigayear == -13 && t.year == bbYear) && !(t.calendar != 0 && t.precision >= 4 && t.uncertainty == 0))
	{
		want = length + secondsUncertainty(t.uncertainty, t.precision, 0); sum = secondsUncertainty(b.uncertainty, b.precision, 0);
		if (b.gigayear == 0 && b.year >= 1960 && b.year <= 1972) jump = 0.25;
		/* These days were repeated in Alaska, Samoa and Kwajalein, so they had 48 hours */
		if (b.gigayear == 0 && (b.year == 1867 || b.year == 1892 || b.year == 1969) && t.precision == 3) jump = 86400;
		/* These days were skipped in Manila, Guam, Kwajalein, Kiribati, Samoa and Tokelau, so a day that ends in one is shorter */
		if (b.gigayear == 0 && (b.year == 1844 || b.year == 1845 || b.year == 1993 || b.year == 1994 || b.year == 1995 || b.year == 2011) && t.precision == 3) least = 0;
		/* An hour that the clocks skipped a part of is shorter, e.g., 00:30 to 01:00 on 1 Jan 1950 in Apia */
		if (t.precision == 2 && t.uncertainty == 0 && clocksChangedNear(b)) least = 0;
		if (want > 1e-17 && ((sum < least * want && !atEnd(b.gigayear, b.year)) || sum > most * want + jump)) { wrong("a local time plus a calendar length has another uncertainty"); showSum(want, sum, r, asStringLocalDatetime(b, text), b.tai); }
	}
}
static void checkRel(TAIRelDatetime r)
{
	TAIRelDatetime twice;
	if (r.days > 999999999 || r.hours > 23 || r.minutes > 59 || r.seconds > 59) wrong("a valid length has an impossible part");
	twice = negateRelDatetime(negateRelDatetime(r));
	if (twice.relInit != 0 || !isEqualRelDatetimes(r, twice)) wrong("-(-r) is not r");
	if (isLessRelDatetimes(r, r) || isGreaterRelDatetimes(r, r)) wrong("a length is before or after itself");
	twice = subtractRelDatetimes(r, r);
	/* The uncertainty can be too large */
	if (twice.relInit == 0 && doubleSecondsRelDatetime(twice) != 0) wrong("r - r is not 0");
}
static void checkSum(UncertainDouble a, UncertainDouble b)
{
	/* The uncertainty of a sum is the sum of the uncertainties, or about 16 digits */
	UncertainDouble s = addUncertainDoubles(a, b);
	double sum = a.value + b.value, digits = 1e-15 * (fabs(a.value) + fabs(b.value)), most = a.precision * a.uncertainty + b.precision * b.uncertainty;
	if (!isfinite(sum) || fabs(sum) > 1e90) return;
	if (fabs(s.value - sum) > 1.01 * s.precision + digits) wrong("a sum has another value");
	if (s.precision * s.uncertainty > 1.7 * most + digits + 1e-15) wrong("a sum is too uncertain");
	if (s.precision * s.uncertainty < 0.5 * most - 1e-15 * fabs(sum)) wrong("a sum is too certain");
}
static void checkUncertain(UncertainDouble u)
{
	if (((fabs(u.value) > 1e-200 && fabs(u.value) < 1e200) || u.value == 0) && (isnan(u.precision) || isnan(u.uncertainty) || u.precision < 0 || u.uncertainty < 0)) wrong("a number has an impossible uncertainty");
}
"""


def read_functions():
    functions = []
    for name in HEADERS:
        text = (PROJECT / name).read_text(encoding="utf-8", errors="replace")
        text = re.sub(r"//[^\n]*", "", re.sub(r"/\*.*?\*/", "", text, flags=re.S))
        for prototype in re.findall(r"DLLExport\s+([^;{]+?)\s*;", text):
            result, function, arguments = re.match(r"(.*?)(\w+)\s*\((.*)\)$", re.sub(r"\s+", " ", prototype)).groups()
            functions.append((result.replace(" *", "*").strip(), function, [a.strip() for a in arguments.split(",") if a.strip() not in ("", "void")]))
    return functions


def make_call(result, function, arguments):
    """The C code for one call, or None if an argument is not understood"""
    before, after, names = [], [], []
    for i, argument in enumerate(arguments):
        kind, name, array = re.match(r"(?:const )?(\w+(?: int)?)\s*(\*?\s*\w+)\s*(\[\])?$", argument).groups()
        variable = "a%d" % i
        if kind in STRUCTURES and not array and "*" not in name:
            before.append("%s %s = some%s();" % (kind, variable, kind))
            before.append('PRINT("%s ", "%s"); bytes(&%s, sizeof(%s));' % ("%s", kind, variable, variable))
            if (function.startswith("asString") or kind == "LocalCalCoordsDT" and result == "int") and STRUCTURES[kind]:
                before.append("if (%s.%s != 0) return; /* The manual says to check it first */" % (variable, STRUCTURES[kind]))
        elif kind == "char" and array:
            if name == "timezone" or name == "timeZone":
                before.append("char * %s = someZone(); PRINT(\"\\\"%%s\\\" \", %s);" % (variable, variable))
            elif name == "offsetType":
                before.append("char * %s = someOffsetType(); PRINT(\"\\\"%%s\\\" \", %s);" % (variable, variable))
            elif name == "text":
                text = "someLengthText" if function in ("readTAIRelDatetime", "readRelCalCoords") else "someDateText"
                before.append("char * %s = %s(); PRINT(\"\\\"%%s\\\" \", %s);" % (variable, text, variable))
            elif name == "buffer":
                before.append("char * %s = newBuffer(1600);" % variable)
            elif name == "abbreviation":
                before.append("char * %s = newBuffer(20);" % variable)
            elif name.startswith("string") or name == "tickElemString":
                before.append("char * %s = newBuffer(130);" % variable)  # The size that the manual gives
            else:
                return None
            after.append("free(%s);" % variable if "newBuffer" not in before[-1] else "endBuffer(%s, %d);" % (variable, {"buffer": 1600, "abbreviation": 20}.get(name, 130)))
        elif kind == "double":
            value = next(value for pattern, value in DOUBLES if re.search(pattern, name))
            other = "0" if function == "createUncertainDouble" else "someNumber()"
            before.append("double %s = chance(92) ? (double)(%s) : %s; PRINT(\"%%.17g \", %s);" % (variable, value, other, variable))
        elif re.match(r"u?int(\d+_t)?$", kind) and "*" not in name and not array:
            if name == "lenBuffer":
                before.append("int %s = 1600;" % variable)
            elif name == "failTest":
                before.append("int %s = 0;" % variable)
            else:
                usual = next((value for pattern, value in USUAL if re.search(pattern, name)), "between(0, 99)")
                before.append("%s %s = (%s)((VALID_ONLY || chance(97)) ? (int64_t)(%s) : (int64_t)random64()); PRINT(\"%%lld \", (long long)%s);" % (kind, variable, kind, usual, variable))
        else:
            return None
        names.append(variable)
    call = "%s(%s)" % (function, ", ".join(names))
    if result in STRUCTURES:
        code = "%s r = %s; keep%s(r);" % (result, call, result)
    elif result in ("const char*", "char*"):
        code = "checkText(%s, %d);" % (call, 1600 if function.startswith("report") else 130)
    elif result == "double":
        code = "volatile double r = %s; (void)r;" % call
    elif result in ("TickRange", "PrecisionUncertainty", "UnixTime", "JulianDate", "GPSTime"):
        code = "volatile %s r = %s; (void)r;" % (result, call)
    else:
        code = "volatile int64_t r = (int64_t)%s; (void)r;" % call
    return "static void call_%s(void)\n{\n\t%s\n\tPRINT(\")\\n\");\n\t%s\n\t%s\n}" % (function, "\n\t".join(before), code, "\n\t".join(after))


def main():
    code, called, skipped = [START], [], []
    for kind, status in STRUCTURES.items():
        # Keep the latest results in random places.  Keep fewer that are not valid.
        keep = "if (x.%s != 0 && (VALID_ONLY || !chance(5))) return;" % status if status else ""
        if kind == "UncertainDouble":
            keep = "if (!isfinite(x.value) || fabs(x.value) > 1e100 || (x.value != 0 && fabs(x.value) < 1e-100)) return;"
        part = {"DateCoords": "x.", "CalCoords": "x.date.", "LocalCalCoords": "x.cc.date.", "LocalCalCoordsDT": "x.cc.date.", "UTCDatetime": "x.", "LocalDatetime": "x."}.get(kind)
        if part:
            keep += ' if (x.%s == 0 && (P month < 1 || P month > 12 || P dayOfMonth < 1 || P dayOfMonth > 31)) { wrong("a valid result has an impossible date"); return; }'.replace("P ", part) % status
        code.append("static %s pool%s[POOL]; static int size%s;\nstatic uint64_t made%s;\nstatic void keep%s(%s x) { %s %s pool%s[size%s < POOL ? size%s++ : (int)between(0, POOL - 1)] = x; }\n"
                    "static %s some%s(void) { static %s none; return size%s == 0 ? none : pool%s[between(0, size%s - 1)]; }" % ((kind,) * 5 + (kind, "if (x.%s == 0) made%s++;" % (status, kind) if status else "made%s++;" % kind, keep) + (kind,) * 9))
    code.append(CHECKS)
    for result, function, arguments in read_functions():
        if function in INTERNAL or re.search(r"(32|64)$", function) or STOPS.search(function):
            skipped.append(function)
            continue
        text = make_call(result, function, arguments)
        if text is None:
            sys.exit("An argument of %s was not understood: %s" % (function, arguments))
        code.append(text)
        called.append(function)
    creators = [name for name in called if name.startswith(("create", "derive"))]
    code.append("#define EACH_KIND %s" % (" ".join(
        'printf(" %s %%llu", (unsigned long long)made%s); if (made%s == 0) { printf(" NONE\\n"); return 2; }' % (kind, kind, kind) for kind in STRUCTURES)))
    code.append("static const struct { const char * name; void (*call)(void); } functions[] = {\n%s\n};" % "\n".join('\t{ "%s", call_%s },' % (name, name) for name in called))
    code.append("static const struct { const char * name; void (*call)(void); } creators[] = {\n%s\n};" % "\n".join('\t{ "%s", call_%s },' % (name, name) for name in creators))
    code.append(r"""
#define SHOW(name, x) printf("  %s [%d]%d-%d-%d %d:%d:%d precision %d uncertainty %d\n", name, x.gigayear, (int)x.year, x.month, x.dayOfMonth, x.hour, x.minute, x.second, x.precision, x.uncertainty)
int main(int count, char ** arguments)
{
	time_t end = time(NULL) + (count > 2 ? atoi(arguments[2]) : 10);
	pthread_t watcher;
	state = count > 1 ? strtoull(arguments[1], NULL, 10) : 1;
	stopAt = count > 3 ? strtoull(arguments[3], NULL, 10) : 0;
#ifdef _WIN32
	createTimeZonePeriods(); /* On Windows, only the DLL does this by itself */
#endif
	setvbuf(stdout, NULL, _IOLBF, 1024);
	keepUTCDatetime(createUTCDatetime(0, 2019, 7, 23, 10, 0, 0, 0, 0, 99, 0, 0, 1));
	keepTAIRelDatetime(createTAIRelDatetime(0, 1, 2, 3, 4, 0, 0, 0, 99, 0));
	keepDateCoords(createDateCoords(0, 2019, 7, 23, 0));
	keepTimeCoords(createTimeCoords(10, 0, 0, 0, 0));
	keepCalCoords(createCalCoords(0, 2019, 7, 23, 10, 0, 0, 0, 0, 0));
	keepRelCalCoords(createRelCalCoords(0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 99, 0, 0));
	keepUTCOffset(createUTCOffset(0, 0, 5, 0, 0, 0, "u-s"));
	keepLocalCalCoords(createLocalCalCoords(0, 2019, 7, 23, 10, 0, 0, 0, 0, 0, "Europe/Rome", 2));
	keepLocalCalCoordsDT(createLocalCalCoordsDT(0, 2019, 7, 23, 10, 0, 0, 0, 0, 0, "Europe/Rome", 2, 0, 1));
	keepLocalDatetime(createLocalDatetime(0, 2019, 7, 23, 10, 0, 0, 0, 0, 99, 0, 0, "Europe/Rome", 2, 0, 1));
	keepUncertainDouble(createUncertainDouble(1.5, 0.1, 1));
	keepTAITicks(someUTCDatetime().tai);
	keepTAIRelTicks(someTAIRelDatetime().relTicks);
	pthread_create(&watcher, NULL, watch, NULL);
#ifndef CHECKED /* The checks of the compiler have better messages */
	signal(SIGSEGV, crashed);
	signal(SIGFPE, crashed);
	signal(SIGILL, crashed);
	signal(SIGABRT, crashed);
#endif
	for (calls = 1; stopAt != 0 ? calls <= stopAt : (calls % 1024 != 0 || time(NULL) < end); calls++)
	{
		if (calls < 2000 || chance(35)) { int i = (int)between(0, sizeof(creators) / sizeof(creators[0]) - 1); now = creators[i].name; creators[i].call(); }
		else if (chance(70)) { int i = (int)between(0, sizeof(functions) / sizeof(functions[0]) - 1); now = functions[i].name; functions[i].call(); }
		else
		{
			UTCDatetime a = someUTCDatetime(), b = someUTCDatetime();
			LocalDatetime t = someLocalDatetime();
			DateCoords d = someDateCoords();
			TAIRelDatetime r = someTAIRelDatetime();
			UncertainDouble n = someUncertainDouble();
			uint64_t before = problems;
			now = "checks";
			if (stopAt != 0 && calls + 12 >= stopAt)
			{
				char s[5][200] = { "", "", "", "", "" };
				if (a.taiInit == 0) asStringUTCDatetime(a, s[0], 0);
				if (b.taiInit == 0) asStringUTCDatetime(b, s[1], 0);
				if (t.ldtInit == 0) asStringLocalDatetime(t, s[2]);
				if (d.dateInit == 0) asStringDateCoords(d, s[3]);
				if (r.relInit == 0) asStringTAIRelDatetime(r, s[4]);
				fprintf(stderr, "%llu: checks a=%s (precision %d) b=%s (precision %d) local=%s (calendar %u) date=%s (%d %d-%d-%d on calendar %u) length=%s number=%.17g %.17g %.17g\n", (unsigned long long)calls, s[0], a.precision, s[1], b.precision, s[2], t.calendar, s[3], d.gigayear, (int)d.year, d.month, d.dayOfMonth, d.calendar, s[4], n.value, n.precision, n.uncertainty);
			}
			if (a.taiInit == 0) checkUTC(a);
			if (a.taiInit == 0 && b.taiInit == 0) { checkTwoUTC(a, b); checkTogether(a, b); }
			if (a.taiInit == 0 && t.ldtInit == 0) checkCounts(a, t);
			if (t.ldtInit == 0) checkLocal(t);
			if (d.dateInit == 0) checkDate(d);
			if (r.relInit == 0) checkRel(r);
			{ RelCalCoords c = someRelCalCoords(); if (a.taiInit == 0 && t.ldtInit == 0 && c.rccInit == 0) checkAddCalendar(a, t, c); }
			checkUncertain(n);
			checkSum(n, someUncertainDouble());
			checkSum(n, createUncertainDouble((double)between(-1000, 1000), 0, 0));
			if (problems != before && problems < 60)
			{
				UTCDatetime u = createUTCDatetimeFromLocalDatetime(t);
				SHOW("a", a); SHOW("b", b); SHOW("local", t); SHOW("local as UTC", u);
				printf("  local calendar %u, zone %s, frame %d, a adjust %d, b adjust %d\n  date [%d]%d-%d-%d calendar %u\n", t.calendar, getLDTTimeZoneName(t), (int)getFrame(t.tzFields), a.futureAdjust, b.futureAdjust, d.gigayear, (int)d.year, d.month, d.dayOfMonth, d.calendar);
			}
		}
	}
	/* Be sure that this tested something */
	printf("Valid values:");
	EACH_KIND
	printf("\n%llu calls of %d functions, %llu problems\n", (unsigned long long)calls, (int)(sizeof(functions) / sizeof(functions[0])), (unsigned long long)problems);
	return problems != 0;
}
""")
    Path(sys.argv[1]).write_text("\n\n".join(code), encoding="utf-8")
    print("%d functions are called, and %d are not: %s" % (len(called), len(skipped), " ".join(name for name in skipped if not re.search(r"(32|64)$", name))))


if __name__ == "__main__":
    main()
