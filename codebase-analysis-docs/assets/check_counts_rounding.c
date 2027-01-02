#include "LocalDatetimeDLL/LocalDatetime.h"
#include <math.h>
/* Lengths of time in text, Unix, Julian and GPS times, rounding, abbreviations, and uncertain times in common: fixed answers, then
	random values.
	check_counts_rounding [VALUES [SEED]] */
static uint64_t state;
static int failed = 0;
static char s[130], s2[130];
static uint64_t rnd(uint64_t n)
{
	/* splitmix64, so that every platform has the same values */
	uint64_t z = (state += 0x9E3779B97F4A7C15ULL);
	z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ULL;
	z = (z ^ (z >> 27)) * 0x94D049BB133111EBULL;
	return (z ^ (z >> 31)) % n;
}
static void fail(const char * what, const char * text, const char * got) { if (++failed <= 40) printf("FAILED %s: %s | %s\n", what, text, got); }
static void expect(const char * what, const char * text, const char * got, const char * expected) { if (strcmp(got, expected) != 0) fail(what, text, got); }
static void expectRel(const char * text, const char * expected)
{
	TAIRelDatetime r = readTAIRelDatetime(text);
	if (r.relInit != 0) sprintf(s, "%02x", r.relInit); else asStringTAIRelDatetime(r, s);
	expect("length", text, s, expected);
}
static void expectCal(const char * text, const char * expected)
{
	RelCalCoords r = readRelCalCoords(text);
	if (r.rccInit != 0) sprintf(s, "%02x", r.rccInit); else asStringRelCalCoords(r, s);
	expect("period", text, s, expected);
}
static void expectCounts(const char * text, const char * unixTime, const char * julian, const char * gps)
{
	UTCDatetime u = readUTCDatetime(text, 1);
	UnixTime x = unixTimeOfUTCDatetime(u); JulianDate j = julianDateOfUTCDatetime(u); GPSTime g = gpsTimeOfUTCDatetime(u);
	sprintf(s, "%lld.%09u", (long long)x.seconds, x.nanosecond); /* Negative seconds plus a positive fraction */ expect("Unix", text, s, unixTime);
	sprintf(s, "%lld %.9f", (long long)j.day, j.fraction); expect("Julian", text, s, julian);
	sprintf(s, "%lld %u.%09u", (long long)g.week, g.second, g.nanosecond); expect("GPS", text, s, gps);
}
static void expectRound(const char * text, int precision, int count, const char * nearest, const char * down, const char * up)
{
	const char * expected[3]; int mode;
	LocalDatetime t = readLocalDatetime(text, "", 1), r;
	expected[0] = nearest; expected[1] = down; expected[2] = up;
	for (mode = 0; mode < 3; mode++)
	{
		r = roundLocalDatetime(t, (int8_t)precision, (uint8_t)count, (uint8_t)mode);
		if (r.ldtInit != 0) sprintf(s, "%04x", r.ldtInit); else asISOLocalDatetime(r, s);
		expect(mode == 0 ? "nearest" : mode == 1 ? "down" : "up", text, s, expected[mode]);
	}
}
static void expectAbbreviation(const char * text, const char * expected) { expect("abbreviation", text, getTimeZoneAbbreviation(readLocalDatetime(text, "", 1), s), expected); }
static void expectPair(const char * a, const char * b, double less, const char * common)
{
	UTCDatetime u[2], first, last;
	double p, q; int any;
	u[0] = readUTCDatetime(a, 1); u[1] = readUTCDatetime(b, 1);
	p = probabilityLessUTCDatetimes(u[0], u[1]); q = probabilityLessUTCDatetimes(u[1], u[0]);
	sprintf(s, "%.9f", p); sprintf(s2, "%.9f", less);
	expect("probability", a, s, s2);
	if (common[0] != '=' && fabs(p + q - 1.) > 1e-12) fail("the two probabilities", a, b);
	if (common[0] == '=') common++;
	any = commonRangeUTCDatetimes(u, 2, &first, &last);
	if (any) { asISOUTCDatetime(first, s); strcat(s, " "); asISOUTCDatetime(last, s2); strcat(s, s2); } else strcpy(s, "none");
	expect("common", a, s, common);
}
static void fixed(void)
{
	#define E " 000000000s TAI"
	#define BAD "03"
	expectRel("3d 4h +/- 5 minutes", "3d 4h 0m +/- 5 minutes TAI"); expectRel("3d 4h \xC2\xB1 5 minutes", "3d 4h 0m +/- 5 minutes TAI");
	expectRel("3 days 4 hours", "3d 4h 0m 0.000000000" E); expectRel("3 days, 4 hours", "3d 4h 0m 0.000000000" E); expectRel("2 weeks", "14d 0h 0m 0.000000000" E);
	expectRel("90 min", "1h 30m 0.000000000" E); expectRel("1.5 hours", "1h 30m 0.000000000" E); expectRel("36 hours", "1d 12h 0m 0.000000000" E);
	expectRel("250 ms", "0.250000000" E); expectRel("1 s 5 ms 3 us", "1.005003000" E); expectRel("10:30", "10h 30m 0.000000000" E); expectRel("3 days 10:30:15.25", "3d 10h 30m 15.250000000" E);
	expectRel("P3DT4H30M", "3d 4h 30m 0.000000000" E); expectRel("-PT1.5H", "-1h 30m 0.000000000" E); expectRel("-1 day 3 hours", "-1d 3h 0m 0.000000000" E);
	expectRel("3d +/- 12 hours", "3d +/- 12 hours TAI"); expectRel("12,000d +/- 3 kilodays", "12,000d +/- 3 kilodays TAI"); expectRel("1h +/- exact", "1h 0m 0.000000000" E);
	expectRel("1 month", BAD); expectRel("P1M", BAD); expectRel("", BAD); expectRel("5", BAD); expectRel("5 apples", BAD); expectRel("4h 3d", BAD); expectRel("3d 3d", BAD); expectRel("1.5h 3m", BAD);
	expectRel("10:75", BAD); expectRel("PT", BAD); expectRel("P", BAD); expectRel("3d +/-", BAD); expectRel("+/- 3 days", BAD); expectRel("3d 4h +/- 5 minutes 3s", BAD); expectRel("3dx", BAD); expectRel("99999999999999 d", "01");
	expectRel("999999999999999 d", BAD); expectRel("2019-07-23", BAD); expectRel("1 day +/- 1 month", BAD); expectRel("0.5 attosecond", BAD); expectRel("--3d", BAD);
	expectCal("1 year 2 months 3 days 4h 5m 6.5s +/- 1 minute", "1 year 2 months 3 days 4h 5m 6.5s +/- 1 minute"); expectCal("-P1Y2M3DT4H", "-1 year 2 months 3 days 4h");
	expectCal("18 months", "1 year 6 months"); expectCal("1 month NDONM", "1 month NDONM"); expectCal("1 month +/- 1 day", "1 month +/- 1 day"); expectCal("P2W", "14 days");
	expectCal("1.5 years", BAD); expectCal("1 month 1 year", BAD); expectCal("1 month NDONM EOMError", BAD); expectCal("114,000,000,000 years", "01"); expectCal("3d TAI", BAD);

	expectCounts("1970-01-01", "0.000000000", "2440587 0.500000000", "-523 345589.000082000"); expectCounts("2000-01-01 12:00", "946728000.000000000", "2451545 0.000000000", "1042 561613.000000000");
	expectCounts("2016-12-31 23:59:60.5", "1483228800.500000000", "2457754 0.499994213", "1930 17.500000000"); expectCounts("1969-12-31 23:59:59.25", "-1.250000000", "2440587 0.499991319", "-523 345588.250081977");
	expectCounts("1980-01-06", "315964800.000000000", "2444244 0.500000000", "0 0.000000000"); expectCounts("1582-10-15", "-12219292800.000000000", "2299160 0.500000000", "-20727 431981.000000000");
	expectCounts("1582-10-04", "-12219379200.000000000", "2299159 0.500000000", "-20727 345581.000000000");

	#define NY "America/New_York"
	expectRound("2019-07-23 10:07:30 " NY, 1, 15, "2019-07-23T10:15:00-04:00", "2019-07-23T10:00:00-04:00", "2019-07-23T10:15:00-04:00");
	expectRound("2019-07-23 10:07:29 " NY, 1, 15, "2019-07-23T10:00:00-04:00", "2019-07-23T10:00:00-04:00", "2019-07-23T10:15:00-04:00");
	expectRound("2019-07-23 10:15 " NY, 1, 15, "2019-07-23T10:15:00-04:00", "2019-07-23T10:15:00-04:00", "2019-07-23T10:15:00-04:00");
	expectRound("2019-11-03T01:40-04:00 " NY, 2, 1, "2019-11-03T01:00:00-05:00", "2019-11-03T01:00:00-04:00", "2019-11-03T01:00:00-05:00"); /* Repeated */
	expectRound("2019-11-03T01:40-05:00 " NY, 2, 1, "2019-11-03T02:00:00-05:00", "2019-11-03T01:00:00-05:00", "2019-11-03T02:00:00-05:00");
	expectRound("2019-03-10 01:40 " NY, 2, 1, "2019-03-10T03:00:00-04:00", "2019-03-10T01:00:00-05:00", "2019-03-10T03:00:00-04:00"); /* Skipped */
	expectRound("2019-08-16 " NY, 4, 3, "2019-10-01T00:00:00-04:00", "2019-07-01T00:00:00-04:00", "2019-10-01T00:00:00-04:00"); /* A quarter */
	expectRound("2018-11-04 12:00 America/Sao_Paulo", 3, 1, "2018-11-04T01:00:00-02:00", "2018-11-04T01:00:00-02:00", "2018-11-05T00:00:00-02:00"); /* No midnight */
	expectRound("2011-12-29 13:00 Pacific/Apia", 3, 1, "2011-12-31T00:00:00+14:00", "2011-12-29T00:00:00-10:00", "2011-12-31T00:00:00+14:00"); /* No 30 December */
	expectRound("2006-10-28T23:30-03:30 America/St_Johns", 3, 1, "2006-10-29T00:00:00-03:30", "2006-10-28T00:00:00-02:30", "2006-10-29T00:00:00-03:30"); /* The day before began again */
	expectRound("2019-04-07T01:40+10:30 Australia/Lord_Howe", 2, 1, "2019-04-07T02:00:00+10:30", "2019-04-07T01:00:00+11:00", "2019-04-07T02:00:00+10:30");
	expectRound("2016-12-31 23:59:60 UTC", 0, 15, "2017-01-01T00:00:00+00:00", "2016-12-31T23:59:45+00:00", "2017-01-01T00:00:00+00:00"); /* A leap second */
	expectRound("2016-12-31 18:59:59.6 " NY, 0, 1, "2016-12-31T18:59:60-05:00", "2016-12-31T18:59:59-05:00", "2016-12-31T18:59:60-05:00");
	expectRound("2016-12-31 18:59:60 " NY, 1, 1, "2016-12-31T19:00:00-05:00", "2016-12-31T18:59:00-05:00", "2016-12-31T19:00:00-05:00");
	expectRound("2019-07-23 10:07 UTC", 1, 7, "0400", "0400", "0400"); expectRound("2019-07-23 10:07 UTC", 3, 2, "0400", "0400", "0400"); expectRound("2019-07-23 10:07 UTC", 6, 1, "0400", "0400", "0400");
	expectRound("31-Dec-99,999,999,999 23:59:59 UTC", 5, 1, "0002", "+99999999999-01-01T00:00:00+00:00", "0002");

	expectAbbreviation("2019-07-23 " NY, "EDT"); expectAbbreviation("2019-01-23 " NY, "EST"); expectAbbreviation("1945-06-20 " NY, "EWT"); expectAbbreviation("1945-08-20 " NY, "EPT"); expectAbbreviation("1850-01-01 " NY, "LMT");
	expectAbbreviation("2019-07-01 Europe/London", "BST"); expectAbbreviation("1970-01-01 Europe/London", "BST"); expectAbbreviation("2019-07-01 Africa/Casablanca", "+01"); expectAbbreviation("2019-07-01 UTC", "UTC");
	expectAbbreviation("1974-05-01 Pacific/Auckland", "NZST"); expectAbbreviation("1983-10-31 America/Juneau", "YST"); expectAbbreviation("1945-06-01 Europe/Berlin", "CEMT"); expectAbbreviation("4-Jul-54,000,002,026 " NY, "EDT"); expectAbbreviation("bad", "");

	expectPair("2019-07-23 10:00 +/- 10 minutes", "2019-07-23 10:05 +/- 10 minutes", 0.71875, "2019-07-23T09:55:00Z 2019-07-23T10:10:00Z");
	expectPair("2019-07-23 10:00 +/- 10 minutes", "2019-07-23 10:15 +/- 10 minutes", 0.96875, "2019-07-23T10:05:00Z 2019-07-23T10:10:00Z");
	expectPair("2019-07-23", "2019-07-24", 1., "none"); expectPair("2019-07-23", "2019-07-23", .5, "2019-07-23T00:00:00Z 2019-07-23T23:59:59.999999999999999999Z");
	expectPair("2019-07-23", "2019-07-23 12:00 +/- exact", .5, "2019-07-23T12:00:00Z 2019-07-23T12:00:00Z"); expectPair("2019-07-23 10:00 +/- exact", "2019-07-23 10:00 +/- exact", 0., "=2019-07-23T10:00:00Z 2019-07-23T10:00:00Z");
	expectPair("2019-07-23 +/- 1 day", "2019-07-23 00:00:00.000000000000000000 +/- 1 attosecond", .5, "2019-07-22T23:59:59.999999999999999999Z 2019-07-23T00:00:00.000000000000000001Z");
	/* Ranges that touch, where floating point numbers are not exact */
	expectPair("1963-04-30", "1963-05-01 00:00:00.000000000", 1., "none"); expectPair("1963-04-30", "1963-05-01 00:00:00.000000000000000000 +/- exact", 1., "none");
	{
		UTCDatetime day = readUTCDatetime("1963-04-30", 1), next = readUTCDatetime("1963-05-01 00:00:00.000000000", 1);
		if (probabilityLessUTCDatetimes(next, day) != 0. || probabilityLessUTCDatetimes(day, next) != 1.) fail("a probability is not exact", "1963-04-30", "1963-05-01");
	}
	{
		UTCDatetime bad = readUTCDatetime("bad", 1), good = readUTCDatetime("2019", 1), a, b, u[2];
		u[0] = good; u[1] = bad;
		if (!isnan(probabilityLessUTCDatetimes(bad, good)) || commonRangeUTCDatetimes(u, 2, &a, &b) || a.taiInit != UnreadableText || commonRangeUTCDatetimes(u, 0, &a, &b) || b.taiInit != InvalidDatetime) fail("invalid times", "", "");
	}
}
static UTCDatetime randomUTC(int * isExact)
{
	static const int64_t sizes[] = { 1000, 100000, 100000000LL, 4000000000LL, 100000000000LL, 400000000000000000LL };
	int64_t size = sizes[rnd(6)], x = (int64_t)rnd((uint64_t)size) - (rnd(2) ? size / 2 : 0) + (rnd(3) ? 1000000000 : 0);
	*isExact = rnd(4) != 0;
	return createUTCDatetimeFromUnixTime(x, *isExact ? (uint32_t)rnd(1000000000) : 0, *isExact && rnd(2) ? (uint32_t)rnd(1000000000) : 0, 99, 0, 1);
}
static void random1(void)
{
	/* Text and counts there and back */
	int isExact, k;
	UTCDatetime u = randomUTC(&isExact), v;
	static const int8_t units[] = { 0, 1, 2, 3, 4, -3, -9 };
	TAIRelDatetime r, r2; RelCalCoords c, c2;
	if (u.taiInit == 0)
	{
		UnixTime x = unixTimeOfUTCDatetime(u); GPSTime g = gpsTimeOfUTCDatetime(u); JulianDate j = julianDateOfUTCDatetime(u);
		asISOUTCDatetime(u, s);
		v = createUTCDatetimeFromUnixTime(x.seconds, x.nanosecond, x.attosecond, 99, 0, 1); if (v.taiInit != 0 || !isEqualTicks(u.tai, v.tai)) fail("Unix again", s, "");
		v = createUTCDatetimeFromGPSTime(g.week, g.second, g.nanosecond, g.attosecond, 99, 0, 1); if (v.taiInit != 0 || !isEqualTicks(u.tai, v.tai)) fail("GPS again", s, asISOUTCDatetime(v, s2));
		v = createUTCDatetimeFromJulianDate(j.day, j.fraction, 99, 0, 1); if (v.taiInit != 0 || fabs(doubleSeconds(diffTicks(u.tai, v.tai))) > 1.1e-9) fail("Julian again", s, asISOUTCDatetime(v, s2));
		if (!(j.fraction >= 0. && j.fraction < 1.)) fail("Julian fraction", s, "");
	}
	r = createTAIRelDatetime(rnd(3) ? 0 : (uint16_t)rnd(41574), rnd(3) ? (uint32_t)rnd(30) : (uint32_t)rnd(1000000000), (uint8_t)rnd(24), (uint8_t)rnd(60), (uint8_t)rnd(60), (uint32_t)rnd(1000000000), (uint32_t)rnd(1000000000), (int)rnd(2),
		99, 0);
	asStringTAIRelDatetime(r, s); r2 = readTAIRelDatetime(s);
	if (r2.relInit != 0 || !isEqualRelDatetimes(r, r2) || r2.precision != 99) fail("length again", s, asStringTAIRelDatetime(r2, s2));
	k = (int)rnd(7);
	r.precision = units[k]; r.uncertainty = (int8_t)(rnd(4) ? 1 + rnd(9) : -(int)(1 + rnd(9)));
	r = createTAIRelDatetime(r.gigadays, r.days, r.hours, r.minutes, r.seconds, 123456789, 0, isNegativeRelTicks(r.relTicks), r.precision, r.uncertainty);
	if (r.relInit == 0)
	{
		asStringTAIRelDatetime(r, s); r2 = readTAIRelDatetime(s);
		if (r2.relInit != 0 || !isEqualRelDatetimes(r, r2)) fail("uncertain length again", s, asStringTAIRelDatetime(r2, s2));
		else if (strcmp(asStringTAIRelDatetime(r2, s2), s) != 0 && !(r.precision > 3 && r.days % 10 == 0)) fail("text of a length", s, s2);
	}
	c = createRelCalCoords((uint8_t)(rnd(5) ? 0 : rnd(113)), (uint32_t)(rnd(2) ? rnd(100) : rnd(1000000000)), (uint32_t)rnd(12), (uint32_t)rnd(1000), (uint32_t)rnd(24), (uint32_t)rnd(60), (uint32_t)rnd(60), rnd(2) ? (uint32_t)rnd(1000000000) : 0, rnd(4) ? 0 : (uint32_t)rnd(1000000000),
		(uint8_t)rnd(2), 99, 0, (uint8_t)rnd(3));
	asStringRelCalCoords(c, s); c2 = readRelCalCoords(s);
	if (c2.rccInit != 0 || strcmp(asStringRelCalCoords(c2, s2), s) != 0) fail("period again", s, s2);
}
static int isBoundary(LocalDatetime t, int precision, int count)
{
	/* Whether the clocks show the start of a unit, or are there because they skipped it */
	LocalDatetime before;
	int value, previous;
	if (precision == 1 ? (t.second == 0 && t.minute % count == 0) : precision == 2 ? (t.second == 0 && t.minute == 0 && t.hour % count == 0) :
		t.second == 0 && t.minute == 0 && t.hour == 0 && (precision == 3 || (t.dayOfMonth == 1 && (precision == 4 ? (t.month - 1) % count == 0 : t.month == 1)))) { if (getLDTNanoSecond(t) == 0) return 1; }
	before = createLocalDatetimeFromUTCDatetime(deriveUTCDatetime(subtractRelTicksFromTicks(t.tai, createRelTicks(0, 0, 0, 1, 0)), 99, 0, 1), getLDTTimeZoneName(t), 2, 0, 1);
	value = t.hour * 60 + t.minute; previous = before.hour * 60 + before.minute;
	if (before.dayOfMonth != t.dayOfMonth) return 1;
	if (precision > 2) return 0;
	return value - previous > 1 && value / (precision == 1 ? count : 60 * count) != previous / (precision == 1 ? count : 60 * count);
}
static void random2(void)
{
	/* Round near clock changes, and step through the time between the two starts to see that there is no other */
	static const int options[][2] = { {1,1}, {1,5}, {1,15}, {1,30}, {2,1}, {2,2}, {2,6}, {3,1}, {4,1}, {4,3}, {5,1} };
	const int * o = options[rnd(11)];
	const char * zone = getTimeZoneName((uint32_t)rnd(numTimeZones), 0);
	LocalDatetime t = createLocalDatetime(0, (int32_t)(1850 + rnd(200)), (uint8_t)(1 + rnd(12)), (uint8_t)(1 + rnd(28)), 12, 0, 0, 0, 0, 99, 0, 0, zone, 2, 0, 1), down, up, near1, x;
	LocalDatetime change = nextClockChange(t);
	int64_t from; UnixTime a, b, c;
	if (t.ldtInit != 0) return;
	if (change.ldtInit == 0 && rnd(4) != 0) t = change;
	from = unixTimeOfUTCDatetime(createUTCDatetimeFromLocalDatetime(t)).seconds + (int64_t)rnd(20000) - 10000;
	t = createLocalDatetimeFromUTCDatetime(createUTCDatetimeFromUnixTime(from, 0, 0, 99, 0, 1), zone, 2, 0, 1);
	if (t.ldtInit != 0) return;
	down = roundLocalDatetime(t, (int8_t)o[0], (uint8_t)o[1], 1); up = roundLocalDatetime(t, (int8_t)o[0], (uint8_t)o[1], 2); near1 = roundLocalDatetime(t, (int8_t)o[0], (uint8_t)o[1], 0);
	asISOLocalDatetime(t, s); sprintf(s + strlen(s), " %s %d %d", zone, o[0], o[1]);
	if (down.ldtInit != 0 || up.ldtInit != 0 || near1.ldtInit != 0) { fail("rounding", s, "an error"); return; }
	if (isGreaterTicks(down.tai, t.tai) || isLessTicks(up.tai, t.tai)) fail("the order", s, asISOLocalDatetime(down, s2));
	if (!isBoundary(down, o[0], o[1])) fail("down is not a start", s, asISOLocalDatetime(down, s2));
	if (!isBoundary(up, o[0], o[1])) fail("up is not a start", s, asISOLocalDatetime(up, s2));
	if (!isEqualTicks(near1.tai, isLessRelTicks(diffTicks(t.tai, down.tai), diffTicks(up.tai, t.tai)) ? down.tai : up.tai)) fail("not the nearest", s, asISOLocalDatetime(near1, s2));
	if (o[0] > 2) return;
	/* No other start between them.  Offsets with seconds need steps of a second. */
	a = unixTimeOfUTCDatetime(createUTCDatetimeFromLocalDatetime(down)); b = unixTimeOfUTCDatetime(createUTCDatetimeFromLocalDatetime(up)); c = unixTimeOfUTCDatetime(createUTCDatetimeFromLocalDatetime(t));
	if (a.nanosecond != 0 || b.nanosecond != 0 || b.seconds - a.seconds > 8000) return;
	/* If the clocks went back after the start of the unit, other units can begin between them */
	from = (isEqualRelDatetimes(utcOffsetOfLocalDatetime(down), utcOffsetOfLocalDatetime(t)) ? a.seconds : c.seconds) + 1;
	for (; from < b.seconds; from++)
	{
		if (from == c.seconds) continue;
		x = createLocalDatetimeFromUTCDatetime(createUTCDatetimeFromUnixTime(from, 0, 0, 99, 0, 1), zone, 2, 0, 1);
		if (x.second == 0 && (o[0] == 1 ? x.minute % o[1] == 0 : x.minute == 0 && x.hour % o[1] == 0)) { fail("a start is missing", s, asISOLocalDatetime(x, s2)); break; }
	}
}
static void random4(void)
{
	/* Whole units that touch: the probability must be exactly 0 or 1 */
	static const int8_t units[] = { -18, -15, -9, -3, 0, 1, 2, 3, 4, 5 };
	int8_t p = units[rnd(10)], q = units[rnd(10)];
	UTCDatetime start = createUTCDatetime(0, (int32_t)(1500 + rnd(700)), (uint8_t)(1 + rnd(12)), (uint8_t)(1 + rnd(28)), 0, 0, 0, 0, 0, 99, 0, 0, 1), a, b;
	start = roundUTCDatetime(start, p > q ? (p > 3 ? p : 3) : (q > 3 ? q : 3), 1, RoundDown);
	if (start.taiInit != 0) return;
	a = deriveUTCDatetime(subtractRelTicksFromTicks(start.tai, createRelTicks(0, 0, 0, 1, 0)), p, 0, 1); b = deriveUTCDatetime(start.tai, q, 0, 1);
	if (a.taiInit != 0 || b.taiInit != 0 || !mustBeLessUTCDatetimes(a, b)) return;
	asStringUTCDatetime(a, s, 0); asStringUTCDatetime(b, s2, 0);
	if (probabilityLessUTCDatetimes(a, b) != 1. || probabilityLessUTCDatetimes(b, a) != 0.) fail("touching units", s, s2);
}
static void random3(void)
{
	/* The probability against a sum, and the common range against the comparisons */
	int i, n = 400;
	UTCDatetime u[3], first, last; UncertainTime t[2];
	double p, sum = 0., length, x, c, length2;
	int64_t base = 1000000000 + (int64_t)rnd(500000000);
	static const int8_t units[] = { 99, 0, 1, 2, 3 };
	for (i = 0; i < 3; i++)
	{
		int8_t precision = units[rnd(5)];
		u[i] = createUTCDatetimeFromUnixTime(base + (int64_t)rnd(rnd(2) ? 100 : 100000), 0, 0, precision, (int8_t)(precision == 99 ? 0 : rnd(3) ? 1 + rnd(20) : 0), 1);
	}
	p = probabilityLessUTCDatetimes(u[0], u[1]);
	t[0] = uncertainTimeOfUTCDatetime(u[0]); t[1] = uncertainTimeOfUTCDatetime(u[1]);
	length = doubleSeconds(diffTicks(t[0].range.maximum, t[0].range.minimum)); length2 = doubleSeconds(diffTicks(t[1].range.maximum, t[1].range.minimum));
	c = doubleSeconds(diffTicks(t[1].range.minimum, t[0].range.minimum));
	for (i = 0; i < n; i++)
	{
		x = length * (i + .5) / n - c;
		sum += (length2 == 0. ? x < 0. : x <= 0. ? 1. : x >= length2 ? 0. : 1. - x / length2);
	}
	asStringUTCDatetime(u[0], s, 0); asStringUTCDatetime(u[1], s2, 0);
	if (fabs(p - sum / n) > 2. / n) fail("probability", s, s2);
	if ((mustBeLessUTCDatetimes(u[0], u[1]) && p != 1.) || (mustBeGreaterUTCDatetimes(u[0], u[1]) && p != 0.) || !(p >= 0. && p <= 1.)) fail("probability and comparison", s, s2);
	if (commonRangeUTCDatetimes(u, 2, &first, &last) != canEqualUTCDatetimes(u[0], u[1])) fail("common range and comparison", s, s2);
	if (commonRangeUTCDatetimes(u, 3, &first, &last))
		for (i = 0; i < 3; i++) if (!canEqualUTCDatetimes(u[i], first) || !canEqualUTCDatetimes(u[i], last)) fail("not in common", s, s2);
}
int main(int argc, char ** argv)
{
	int i, values = (argc > 1 ? atoi(argv[1]) : 20000);
	state = (argc > 2 ? (uint64_t)atoll(argv[2]) : 1);
#ifdef STATIC
	createTimeZonePeriods();
#endif
	fixed();
	for (i = 0; i < values; i++) { random1(); random3(); random4(); if (i % 4 == 0) random2(); }
	printf("%d random values: failed %d\n", values, failed);
	return failed != 0;
}
