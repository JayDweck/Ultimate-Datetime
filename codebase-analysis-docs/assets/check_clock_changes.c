#include "LocalDatetimeDLL/LocalDatetime.h"
/* Follow the clock changes of every time zone from 1840 to 2100, in both directions, and compare them with the offset every few hours.
	check_clock_changes [HOURS [PART PARTS]] */
static long failed = 0;
static void fail(const char * what, LocalDatetime t) { char s[130]; if (++failed <= 20) printf("FAILED %s: %x %s\n", what, t.ldtInit, t.ldtInit ? "" : asStringLocalDatetime(t, s)); }
static long offset(TAITicks tai, const char * zone)
{
	/* Local minus universal time in hundredths of a second, from the fields */
	UTCDatetime u = deriveUTCDatetime(tai, 99, 0, 1);
	LocalDatetime l = createLocalDatetimeFromUTCDatetime(u, zone, 2, 0, 1);
	int days = (l.dayOfMonth == u.dayOfMonth ? 0 : l.year != u.year ? (l.year > u.year ? 1 : -1) : l.month != u.month ? (l.month > u.month ? 1 : -1) : l.dayOfMonth > u.dayOfMonth ? 1 : -1);
	return (((days * 24 + l.hour - u.hour) * 60 + l.minute - u.minute) * 60 + l.second - u.second) * 100L + ((long)getLDTNanoSecond(l) - (long)getUTCNanosecond(u)) / 10000000;
}
static void expect(const char * from, const char * next, const char * previous)
{
	char s[130];
	LocalDatetime t = readLocalDatetime(from, "", 1), n = nextClockChange(t), p = previousClockChange(t);
	if (n.ldtInit != 0) sprintf(s, "%04x", n.ldtInit); else asISOLocalDatetime(n, s);
	if (strcmp(s, next) != 0) { failed++; printf("FAILED after %s: %s\n", from, s); }
	if (p.ldtInit != 0) sprintf(s, "%04x", p.ldtInit); else asISOLocalDatetime(p, s);
	if (strcmp(s, previous) != 0) { failed++; printf("FAILED before %s: %s\n", from, s); }
}
int main(int argc, char ** argv)
{
	int hours = (argc > 1 ? atoi(argv[1]) : 240), part = (argc > 3 ? atoi(argv[2]) : 0), parts = (argc > 3 ? atoi(argv[3]) : 1);
	uint32_t z;
	long changes = 0, samples = 0;
	TAIRelTicks step = createRelTicks(0, hours * 3600, 0, 0, 0), second = createRelTicks(0, 1, 0, 0, 0);
	LocalDatetime bad = createLocalDatetime(0, 2019, 13, 1, 0, 0, 0, 0, 0, 99, 0, 0, "Etc/UTC", 2, 0, 1);

	expect("2026-07-04 America/New_York", "2026-11-01T01:00:00-05:00", "2026-03-08T03:00:00-04:00");
	expect("2026-03-08 03:00 America/New_York", "2026-11-01T01:00:00-05:00", "2025-11-02T01:00:00-05:00"); /* At a change */
	expect("1800-01-01 America/New_York", "1883-11-18T12:00:00-05:00", "0001");
	expect("1943-06-01 America/New_York", "1945-09-30T01:00:00-05:00", "1942-02-09T03:00:00-04:00");
	expect("1964-06-01 Antarctica/Palmer", "1964-12-31T21:00:00-03:00", "0001"); /* UTC jumped forward at the same time */
	expect("2019-01-01 Etc/UTC", "0002", "0001"); expect("2026-01-01 Asia/Tokyo", "0002", "1951-09-09T00:00:00+09:00");
	expect("2011-12-29 12:00 Pacific/Apia", "2011-12-31T00:00:00+14:00", "2011-09-24T04:00:00-10:00");
	expect("54,000,002,026-07-04 America/New_York", "0003", "0003"); /* Not a form of date, so use the next one */
	expect("4-Jul-54,000,002,026 America/New_York", "+54000002026-11-01T01:00:00-05:00", "+54000002026-03-08T03:00:00-04:00");
	expect("25-Dec-99,999,999,999 America/New_York", "0002", "+99999999999-11-07T01:00:00-05:00");
	if (nextClockChange(bad).ldtInit != InvalidMonth || previousClockChange(bad).ldtInit != InvalidMonth) fail("an invalid time", bad);

	for (z = part; z < numTimeZones; z += parts)
	{
		const char * zone = getTimeZoneName(z, 0);
		LocalDatetime t = createLocalDatetime(0, 1840, 1, 1, 12, 0, 0, 0, 0, 99, 0, 0, zone, 2, 0, 1), last = t, n, back;
		TAITicks end = createUTCDatetime(0, 2100, 1, 1, 0, 0, 0, 0, 0, 99, 0, 0, 1).tai, x;
		int isFirst = 1;
		for (;; last = n, isFirst = 0)
		{
			long now = offset(last.tai, zone);
			n = nextClockChange(last);
			if (n.ldtInit != 0 && n.ldtInit != TimeGtMax) { fail("next", last); break; }
			/* The offset does not change before the next one */
			for (x = last.tai; isLessTicks(x, end) && (n.ldtInit != 0 || isLessTicks(x, n.tai)); x = addRelTicksToTicks(x, step), samples++)
				if (offset(x, zone) != now) { fail("a change is missing after", last); break; }
			if (n.ldtInit != 0 || !isLessTicks(n.tai, end)) break;
			changes++;
			if (!isGreaterTicks(n.tai, last.tai) || offset(subtractRelTicksFromTicks(n.tai, second), zone) != now || offset(n.tai, zone) == now) fail("not a change", n);
			back = previousClockChange(n);
			if (isFirst ? back.ldtInit != NegativeTime : back.ldtInit != 0 || !isEqualTicks(back.tai, last.tai)) fail("previous", n);
		}
	}
	printf("%ld clock changes, %ld offsets: failed %ld\n", changes, samples, failed);
	return failed != 0;
}
