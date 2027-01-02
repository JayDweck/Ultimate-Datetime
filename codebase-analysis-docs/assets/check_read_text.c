#include "LocalDatetimeDLL/LocalDatetime.h"
/* Write random times as text and read them again, then read other forms of text.
	check_read_text [VALUES [SEED]] */
static uint64_t state;
static int failed = 0;
static uint32_t rnd(uint32_t n)
{
	/* splitmix64, so that every platform has the same values */
	uint64_t z = (state += 0x9E3779B97F4A7C15ULL);
	z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ULL;
	z = (z ^ (z >> 27)) * 0x94D049BB133111EBULL;
	return (uint32_t)((z ^ (z >> 31)) % n);
}
static void fail(const char * what, const char * text, const char * again)
{
	if (++failed <= 40) printf("FAILED %s: %s | %s\n", what, text, again);
}
static void expectUTC(const char * text, const char * expected)
{
	/* expected is what asStringUTCDatetime writes, or an error code in hexadecimal */
	char s[130];
	UTCDatetime u = readUTCDatetime(text, 1);
	if (u.taiInit != 0) sprintf(s, "%04x", u.taiInit);
	else asStringUTCDatetime(u, s, 0);
	if (strcmp(s, expected) != 0) fail("UTC", text, s);
}
static void expectLocal(const char * text, const char * zone, const char * expected)
{
	char s[130];
	LocalDatetime l = readLocalDatetime(text, zone, 1);
	if (l.ldtInit != 0) sprintf(s, "%04x", l.ldtInit);
	else asStringLocalDatetime(l, s);
	if (strcmp(s, expected) != 0) fail("local", text, s);
}
static void expectISO(const char * text, const char * zone, const char * expected)
{
	char s[130];
	if (zone == NULL) asISOUTCDatetime(readUTCDatetime(text, 1), s);
	else asISOLocalDatetime(readLocalDatetime(text, zone, 1), s);
	if (strcmp(s, expected) != 0) fail("ISO", text, s);
}
static void fixed(void)
{
	#define MARCH4 "04-Mar-2019 UTC"
	#define APRIL3 "03-Apr-2019 UTC"
	#define BAD "0003"
	expectUTC("03/04/2019", MARCH4); expectUTC("3/4/2019", MARCH4);
	expectUTC("03.04.2019", APRIL3); expectUTC("3.4.2019", APRIL3);
	expectUTC("20190304", MARCH4); expectUTC("2019-03-04", MARCH4); expectUTC("4-Mar-2019", MARCH4); expectUTC(" 4 march 2019 ", MARCH4);
	expectUTC("03/04/2019 10:00", "04-Mar-2019 10:00 UTC"); expectUTC("03.04.2019 10:00", "03-Apr-2019 10:00 UTC");
	expectUTC("20190304T1000Z", "04-Mar-2019 10:00 UTC"); expectUTC("20190304T100005.25Z", "04-Mar-2019 10:00:05.25 UTC");
	expectUTC("20190304 10:00", "04-Mar-2019 10:00 UTC");
	expectUTC("13/04/2019", "0008"); expectUTC("04.13.2019", "0008"); expectUTC("02/30/2019", "0010");
	expectUTC("03/04/19", BAD); expectUTC("03.04.19", BAD); expectUTC("03/04.2019", BAD); expectUTC("03-04-2019", BAD); expectUTC("03-04-19", BAD);
	expectUTC("2019/03/04", BAD); expectUTC("201903", BAD); expectUTC("2019030", BAD); expectUTC("201903045", BAD);
	expectUTC("20,190,304", "20,190,304 UTC"); expectUTC("2,0190,304", BAD); expectUTC("2019,304", BAD);
	expectUTC("Mar-2019", "Mar-2019 UTC"); expectUTC("2019-03", "Mar-2019 UTC"); expectUTC("2019", "2019 UTC");
	expectUTC("44 BCE", "44 BCE UTC"); expectUTC("15-Mar-44 BCE", "15-Mar-44 BCE UTC"); expectUTC("-0043-03-15", "15-Mar-44 BCE UTC");
	expectUTC("0044-03-15 BC", "15-Mar-44 BCE UTC"); expectUTC("0000-01-01", "01-Jan-1 BCE UTC"); expectUTC("0 BCE", BAD); expectUTC("0 +/- 5 years", "0 +/- 5 years UTC"); expectUTC("0 BCE +/- 5 years", "0 BCE +/- 5 years UTC"); expectUTC("0 +/- 4 years", BAD); expectUTC("-0043 BCE", BAD);
	expectUTC("13,826,151,189 BCE", "13,826,151,189 BCE UTC"); expectUTC("13,826,151,190 BCE", "0001"); expectUTC("100,000,000,000", "0003");
	expectUTC("2019-07-23T10:00:00-04:00", "23-Jul-2019 14:00:00 UTC"); expectUTC("2019-07-23T22:00:00-0400", "24-Jul-2019 02:00:00 UTC");
	expectUTC("2020-01-01 00:30+01", "31-Dec-2019 23:30 UTC"); expectUTC("1582-10-15 00:30+01:00", "04-Oct-1582 23:30 UTC");
	expectUTC("2016-12-31T18:59:60-05:00", "31-Dec-2016 23:59:60 UTC"); expectUTC("2016-12-30T23:59:60Z", "0200");
	expectUTC("2019-07-23 10:32 +/- 1 hour", "23-Jul-2019 10h +/- 1 hour UTC"); /* The minutes are kept but not shown */
	if (readUTCDatetime("2019-07-23 10:32 +/- 1 hour", 1).minute != 32) fail("minutes", "10:32 +/- 1 hour", "");
	expectUTC("2019-07-23 10:32 \xC2\xB1 5 minutes", "23-Jul-2019 10:32 +/- 5 minutes UTC");
	expectUTC("2019-07-23 10:32 +/- 30 seconds", "23-Jul-2019 10:32 +/- 30 seconds UTC");
	expectUTC("2019-07-23 10:32 +/- 60 seconds", BAD); expectUTC("2019-07-23 10:32 +/- 1.5 minutes", BAD); expectUTC("2019-07-23 +/-", BAD);
	expectUTC("2019-07-23 +/- exact", "23-Jul-2019 00:00:00.000000000 000000000 UTC");
	expectUTC("2019-07-23 04:00:00Z to the day", "23-Jul-2019 UTC");
	expectUTC("2019-07-23 24:00", "0040"); expectUTC("2019-07-23 10:60", "0040"); expectUTC("2019-07-23 1:2", BAD);
	expectUTC("", BAD); expectUTC("July", BAD); expectUTC("23-Jux-2019", BAD); expectUTC("2019-07-23 10:00 10:00", BAD); expectUTC("2019-07-23x", "1000");
	expectUTC("2019-07-23 10:00 America/New_York", "1000"); expectUTC("2019-07-23 10:00 UTC UTC", BAD);
	if (readUTCDatetime(NULL, 1).taiInit != UnreadableText) fail("NULL", "", "");
	if (readUTCDatetime("2040-01-01", 0).taiInit != InvalidFutureAdjust) fail("futureAdjust", "", "");

	expectLocal("2019-07-23 10:00 America/New_York", "", "23-Jul-2019 10:00 America/New_York");
	expectLocal("2019-07-23 10:00", "America/New_York", "23-Jul-2019 10:00 America/New_York");
	expectLocal("2019-07-23 10:00", "", "1000"); expectLocal("2019-07-23 10:00-04:00", "", "1000"); expectLocal("2019-07-23 10:00 Not/Real", "", "1000");
	expectLocal("2019-07-23T14:00Z", "America/New_York", "23-Jul-2019 10:00 America/New_York");
	expectLocal("2018-11-04 01:30 America/New_York", "", "8000");
	expectLocal("2018-11-04 01:30 America/New_York (+)", "", "04-Nov-2018 01:30 America/New_York (+)");
	expectLocal("2018-11-04 01:30-05:00 America/New_York", "", "04-Nov-2018 01:30 America/New_York (+)");
	expectLocal("2018-11-04 01:30-04:00 America/New_York", "", "04-Nov-2018 01:30 America/New_York (-)");
	expectLocal("2019-07-23 10:00-05:00 America/New_York", "", "4000"); expectLocal("2019-03-10 02:30 America/New_York", "", "4000");
	expectLocal("2017-10-15 America/Sao_Paulo", "", "15-Oct-2017 America/Sao_Paulo");
	expectLocal("2026-12-31 15:20 America/New_York +/- 2 minutes", "", "31-Dec-2026 15:20 +/- 2 minutes America/New_York");
	expectLocal("1752-09-02 12:00:00-00:01:15 Europe/London to the second (Julian to 1752-09-02)", "", "02-Sep-1752 12:00:00 Europe/London Julian");

	expectISO("2019-07-23 10:00:00", NULL, "2019-07-23T10:00:00Z"); expectISO("2019-07-23", NULL, "2019-07-23"); expectISO("Jul-2019", NULL, "2019-07");
	expectISO("15-Mar-44 BCE", NULL, "-0043-03-15"); expectISO("12,019", NULL, "+12019"); expectISO("2019-07-23 10h", NULL, "2019-07-23T10:00Z");
	expectISO("2019-07-23 10:00:00.250", NULL, "2019-07-23T10:00:00.250Z"); expectISO("2019-07-23 10:00:00.25 +/- exact", NULL, "2019-07-23T10:00:00.25Z");
	expectISO("2019-07-23 10:00:00", "America/New_York", "2019-07-23T10:00:00-04:00"); expectISO("2020-01-01 01:00", "Asia/Kathmandu", "2020-01-01T01:00+05:45");
	expectISO("1850-01-01 12:00:00", "America/New_York", "1850-01-01T12:00:00-04:56:01.60");
}
static void damaged(int count)
{
	/* Text with random changes must not read past its end.  Compile with -fsanitize=address to test this. */
	static const char * texts[] = { "23-Jul-2019 10:00:00.123456789 123456789 +/- 0.5 attosecond America/New_York (+) Julian", "13,826,151,189 BCE +/- 5 gigayears",
		"2019-07-23T10:00:00.25-04:56:01.60 to the day (standard, Julian to 1752-09-02, keep instant)", "20190723T100000,5Z", "07/23/2019 10h UTC" };
	static const char characters[] = "0123456789 -+/:.,()TZhJulBCEto\xC2\xB1";
	int i, j, n;
	for (i = 0; i < count; i++)
	{
		const char * original = texts[rnd(5)];
		char * copy;
		n = (int)strlen(original);
		if (rnd(2)) n = 1 + (int)rnd(n);
		copy = malloc(n + 1); /* Exactly the size of the text */
		memcpy(copy, original, n);
		copy[n] = 0;
		for (j = rnd(4); j > 0; j--) copy[rnd(n)] = characters[rnd(sizeof(characters) - 1)];
		readUTCDatetime(copy, 1);
		readLocalDatetime(copy, "Asia/Tokyo", 1);
		free(copy);
	}
}
static void randomDate(int8_t * giga, int32_t * year)
{
	*giga = 0;
	switch (rnd(7))
	{
	case 0: *year = 1958 + (int32_t)rnd(15); break;
	case 1: *year = 1500 + (int32_t)rnd(300); break;
	case 2: *year = 3000 - (int32_t)rnd(6000); break;
	case 3: *giga = (int8_t)rnd(100); *year = (int32_t)rnd(1000000000); break;
	case 4: *giga = -(int8_t)rnd(13); *year = -(int32_t)rnd(1000000000); break;
	default: *year = 1850 + (int32_t)rnd(250);
	}
}
int main(int argc, char ** argv)
{
	char date[130];
	int count = (argc > 1 ? atoi(argv[1]) : 300000), i, utcs = 0, locals = 0;
	state = (argc > 2 ? atoi(argv[2]) : 1) * 1000003ULL;
	fixed();
	damaged(count);
	for (i = 0; i < count; i++)
	{
		int8_t giga, p = (rnd(6) == 0 ? 99 : (int8_t)((int)rnd(34) - 18)), unc = (rnd(3) == 0 ? 0 : (int8_t)((int)rnd(120) - 60));
		int32_t year;
		uint8_t mo = (uint8_t)(1 + rnd(12)), d = (uint8_t)(1 + rnd(31)), h = (uint8_t)rnd(24), mi = (uint8_t)rnd(60), s = (uint8_t)rnd(60);
		uint32_t n = rnd(1000000000), a = rnd(1000000000);
		static const uint32_t calendars[] = { 0, 0, 0, 1, 2, 17520902 };
		uint32_t calendar = (p <= 3 || p == 99 ? calendars[rnd(6)] : 0); /* A Julian month is not a month in UTC */
		char text[130], again[130];
		UTCDatetime u, v;
		LocalDatetime l, m;
		randomDate(&giga, &year);
		if (!isValidUncertainty(unc, p, 0)) unc = 0;
		/* To the nearest 10 billion years, 1 to 4 billion BCE should be 0.  They are written as 0, but the value is kept. */
		if (p == 15 && (giga < 0 || year < 0)) continue;
		u = createUTCDatetime(giga, year, mo, d, h, mi, s, n, a, p, unc, 0, 1);
		if (u.taiInit == 0)
		{
			utcs++;
			asStringUTCDatetime(u, text, calendar);
			v = readUTCDatetime(text, 1);
			asStringUTCDatetime(v, again, calendar);
			if (v.taiInit != 0 || !isEqualTicks(u.tai, v.tai) || !isEqualRangeUTCDatetimes(u, v) || strcmp(text, again) != 0 ||
				(p < 5 && p > -18 && (p != v.precision || u.uncertainty != v.uncertainty))) fail("UTC", text, again);
			/* ISO 8601 has the same instant, without the uncertainty */
			asISOUTCDatetime(u, text);
			v = readUTCDatetime(text, 1);
			if (v.taiInit != 0 || !isEqualTicks(u.tai, v.tai)) fail("UTC, ISO", text, asStringUTCDatetime(v, again, 0));
		}
		{
			const char * zone = getTimeZoneName(rnd(numTimeZones), 0);
			uint8_t frame = (uint8_t)(rnd(5) == 0 ? rnd(2) : 2);
			l = createLocalDatetime(giga, year, mo, d, h, mi, s, n, a, p, unc, calendar, zone, frame, 0, 1);
			if (l.ldtInit == MissingBOrA) l = createLocalDatetime(giga, year, mo, d, h, mi, s, n, a, p, unc, calendar, zone, frame, (uint8_t)(1 + rnd(2)), 1);
			if (l.ldtInit != 0) continue;
			locals++;
			asStringLocalDatetime(l, text);
			m = readLocalDatetime(text, "", 1);
			asStringLocalDatetime(m, again);
			if (m.ldtInit != 0 || !isEqualTicks(l.tai, m.tai) || !isEqualRangeLocalDatetimes(l, m) ||
				(p < 5 && p > -18 && (p != m.precision || l.uncertainty != m.uncertainty))) fail("local", text, again);
			asISOLocalDatetime(l, text);
			m = readLocalDatetime(text, zone, 1);
			/* A date without a time has no offset, so it is in wall time */
			if (frame != 2 && strchr(text, 'T') == NULL) continue;
			if (m.ldtInit != 0 || !isEqualTicks(l.tai, m.tai)) fail("local, ISO", text, asStringLocalDatetime(m, again));
		}
	}
	printf("UTC %d, local %d, library %s, time zones %s, last leap second %s: failed %d\n", utcs, locals, getLibraryVersion(), getTimeZoneDataVersion(),
		asStringDateCoords(getLastLeapSecond(), date), failed);
	return failed != 0;
}
