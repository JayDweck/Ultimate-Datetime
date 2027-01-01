#include "UltimateDatetimeDLL/UltimateDatetime.h"
#include "LocalDatetimeDLL/LocalDatetime.h" /* Both headers can be included, and by more than one file */
/* Defects found while writing the manual.  Compiled with check_edge_cases_2.c. */
int sumFromSecondFile(void);
static int failed = 0, passed = 0;
static void check(int ok, const char * name) { if (ok) passed++; else { failed++; printf("FAILED %s\n", name); } }
static int weekdayOK(int32_t year, uint8_t month, uint8_t after, uint8_t week, uint8_t weekday, uint32_t calendar)
{
	/* Compare a weekday rule with a search through the days of the month */
	int day, found = 0, count = 0;
	DateCoords d, r = createDateCoordsFromWeekdayRule(0, year, month, after, week, weekday, calendar);
	for (day = (after < 1 || week == 6 ? 1 : after); day <= 31; day++)
	{
		d = createDateCoords(0, year, month, (uint8_t)day, calendar);
		if (d.dateInit == 0 && dayOfTheWeek(d) == weekday && (++count == week || week == 6)) found = day;
	}
	if (found == 0) return r.dateInit == InvalidDayOfMonth;
	return r.dateInit == 0 && r.year == year && r.month == month && r.dayOfMonth == found;
}
int main(void)
{
	TAIRelDatetime hour = createTAIRelDatetime(0, 0, 1, 0, 0, 0, 1, 0, 1, 5), r;
	TAIRelDatetime big = createTAIRelDatetime(41000, 0, 0, 0, 0, 0, 0, 0, 99, 0), day = createTAIRelDatetime(0, 1, 0, 0, 0, 0, 0, 0, 99, 0);
	UTCDatetime u, bang = createUTCDatetime(-13, -826151188, 12, 25, 12, 0, 0, 0, 0, 99, 0, 0, 1);
	UTCDatetime last = createUTCDatetime(99, 999999999, 12, 31, 12, 0, 0, 0, 0, 99, 0, 0, 1);
	LocalDatetime l, m;
	LocalCalCoordsDT lcc;
	uint32_t calendars[] = { 0, 1, 2, 17520902, 19180131, 19230215 };
	int32_t years[] = { 1582, 1700, 1712, 1752, 1753, 1918, 1923, 2019, 2020 };
	int n, i, j, bad, month, after, week, weekday;
	char s[130];

	/* Multiplication by integers of both signs */
	for (bad = 0, n = -3000; n <= 3000; n++)
	{
		r = createTAIRelDatetimeFromSecondFrac(3600. * n, 99, 0);
		if (!isEqualRelDatetimes(intMultRelDatetime(n, createTAIRelDatetime(0, 0, 1, 0, 0, 0, 0, 0, 99, 0)), r)) bad++;
		if (!isEqualRelTicks(intMultRelDatetime(n, hour).relTicks, intMultRelDatetime(-n, negateRelDatetime(hour)).relTicks)) bad++;
		if (!isEqualRelTicks(intMultRelDatetime(n, hour).relTicks, negateRelTicks(intMultRelDatetime(-n, hour).relTicks))) bad++;
	}
	check(bad == 0, "integer multiplication");
	check(strcmp(asStringTAIRelDatetime(intMultRelDatetime(-3, createTAIRelDatetime(0, 0, 1, 0, 0, 0, 0, 0, 1, 1)), s), "-3h 0m +/- 3 minutes TAI") == 0, "-3 * 1 hour");
	check(intMultRelDatetime(2, big).relInit == RelTimeGtMax && intMultRelDatetime(-2, big).relInit == RelTimeGtMax &&
		intMultRelDatetime(2, negateRelDatetime(big)).relInit == RelTimeGtMax, "multiplication that is too large");
	check(isEqualRelTicks(intMultTAIRelTicks(INT32_MIN, createRelTicks(0, 1, 0, 0, 0)), createRelTicks(2, 147483648, 0, 0, 1)), "largest negative integer");

	r = createTAIRelDatetime(0, 0, 0, 0, 0, 0, 0, 0, 99, 0);
	check(isEqualRelDatetimes(r, negateRelDatetime(r)) && isEqualRelDatetimes(r, intMultRelDatetime(-1, r)) &&
		isEqualRelTicks32(createRelTicks32(0, 0, 0, 0, 1), negateRelTicks32(createRelTicks32(0, 0, 0, 0, 0))) && !isNegativeRelTicks(createRelTicks(0, 0, 0, 0, 1)), "zero is never negative");

	/* Every weekday rule for months with a calendar change, and some without */
	for (bad = 0, i = 0; i < 6; i++) for (j = 0; j < 9; j++) for (month = 1; month <= 12; month++)
		for (after = 0; after <= 31; after += (after < 2 ? 1 : 3)) for (week = 1; week <= 6; week++) for (weekday = 0; weekday < 7; weekday++)
			if (week != 6 || after <= 1) bad += !weekdayOK(years[j], (uint8_t)month, (uint8_t)after, (uint8_t)week, (uint8_t)weekday, calendars[i]);
	if (bad) printf("weekday rules wrong: %d\n", bad);
	check(bad == 0, "weekday rules");
	check(createDateCoordsFromWeekdayRule(0, 2019, 13, 1, 1, 1, 0).dateInit == InvalidMonth, "weekday rule, month");
	check(createDateCoordsFromWeekdayRule(0, 2019, 1, 1, 1, 1, 3).dateInit == InvalidCalendar, "weekday rule, calendar");
	check(createDateCoordsFromWeekdayRule(0, 2019, 1, 1, 7, 1, 0).dateInit == InvalidDayOfMonth, "weekday rule, week");
	check(createDateCoordsFromWeekdayRule(-13, -826151188, 12, 1, 6, 4, 0).dateInit == 0, "weekday rule, Big Bang");
	check(createDateCoordsFromDayOfYear(0, 2019, 1, 3).dateInit == InvalidCalendar, "day of year, calendar");
	check(createDateCoordsFromDayOfYear(-13, -826151188, 361, 0).dateInit == 0, "day of year, Big Bang");

	/* An uncertainty of 0 means the whole unit, up to a year */
	l = createLocalDatetime(0, 2019, 7, 4, 0, 0, 0, 0, 0, 3, 0, 0, "Asia/Tokyo", 'w', 0, 1);
	check(strcmp(asStringLocalDatetime(l, s), "04-Jul-2019 Asia/Tokyo") == 0, "default uncertainty, LocalDatetime");
	check(!mustEqualLocalDatetimes(l, l) && isEqualRangeLocalDatetimes(l, l), "default uncertainty, comparison");
	m = l;
	m.uncertainty = 0; /* As saved by an earlier version */
	check(!mustEqualLocalDatetimes(m, m) && isEqualRangeLocalDatetimes(l, m) && adjustLocalDatetime(m).uncertainty == l.uncertainty, "default uncertainty, saved value");
	for (bad = 0, n = maxPrecision; n <= minUTCPrecision; n++)
	{
		u = createUTCDatetime(0, 2019, 1, 1, 0, 0, 0, 0, 0, (int8_t)n, 0, 0, 1);
		l = createLocalDatetime(0, 2019, 1, 1, 0, 0, 0, 0, 0, (int8_t)n, 0, 0, "Etc/UTC", 'w', 0, 1);
		if (u.taiInit != 0 || l.ldtInit != 0 || u.uncertainty != l.uncertainty || deriveUTCDatetime(u.tai, (int8_t)n, 0, 1).uncertainty != u.uncertainty) bad++;
	}
	check(bad == 0, "default uncertainty, every precision");
	check(createLocalDatetime(0, 2019, 7, 4, 0, 0, 0, 0, 0, 99, 0, 0, "Asia/Tokyo", 'w', 0, 1).uncertainty == 0, "exact LocalDatetime");

	/* Results outside the range of dates */
	check(subtractRelFromUTCDatetime(bang, day, 1).taiInit == NegativeTime && addRelToUTCDatetime(bang, negateRelDatetime(day), 1).taiInit == NegativeTime, "before the Big Bang, UTC");
	check(addRelToUTCDatetime(last, day, 1).taiInit == TimeGtMax, "after the last date, UTC");
	check(subtractRelFromUTCDatetime(addRelToUTCDatetime(bang, day, 1), day, 1).taiInit == 0, "exactly the Big Bang");
	l = createLocalDatetimeFromUTCDatetime(bang, "Etc/UTC", 'w', 0, 1);
	check(l.ldtInit == 0 && subtractRelFromLocalDatetime(l, day, 1).ldtInit == NegativeTime, "before the Big Bang, LocalDatetime");
	l = createLocalDatetimeFromUTCDatetime(last, "Etc/UTC", 'w', 0, 1);
	check(l.ldtInit == 0 && addRelToLocalDatetime(l, day, 1).ldtInit == TimeGtMax, "after the last date, LocalDatetime");
	lcc = createLocalCalCoordsDTFromUTCDatetime(bang, "Etc/UTC", 'w', 0, 1);
	check(lcc.lccInit == 0 && subtractRelFromLocalCalCoordsDT(lcc, day, 1).lccInit == NegativeTime, "before the Big Bang, LocalCalCoordsDT");
	lcc = createLocalCalCoordsDTFromUTCDatetime(last, "Etc/UTC", 'w', 0, 1);
	check(lcc.lccInit == 0 && addRelToLocalCalCoordsDT(lcc, day, 1).lccInit == TimeGtMax, "after the last date, LocalCalCoordsDT");

	/* Local times billions of years away have the same offset as in the same year of another 400-year cycle */
	for (bad = 0, i = 0; i < 40000; i++)
	{
		static const char * zones[] = { "America/New_York", "Etc/UTC", "Asia/Tokyo", "Europe/London", "Australia/Sydney", "America/Santiago", "Africa/Casablanca" };
		int8_t giga = (int8_t)(i % 113 - 13);
		int32_t year = (int32_t)((i * 7919LL * 104729LL) % 999999999), near;
		UTCDatetime v;
		if (giga < 0) year = -(giga == -13 ? year % 826151180 : year);
		else if (i % 7 == 0) year = 999999999 - i % 3;
		near = (giga < 0 ? -400 - (-year) % 400 : 2800 + year % 400);
		l = createLocalDatetime(giga, year, (uint8_t)(1 + i % 12), (uint8_t)(1 + i % 28), 12, 0, 0, 0, 0, 99, 0, 0, zones[i % 7], 'w', 0, 1);
		m = createLocalDatetime(0, near, (uint8_t)(1 + i % 12), (uint8_t)(1 + i % 28), 12, 0, 0, 0, 0, 99, 0, 0, zones[i % 7], 'w', 0, 1);
		u = createUTCDatetimeFromLocalDatetime(l);
		v = createUTCDatetimeFromLocalDatetime(m);
		if (l.ldtInit != 0 || m.ldtInit != 0 || u.hour != v.hour || u.minute != v.minute || u.dayOfMonth != v.dayOfMonth || l.sToWMinutes != m.sToWMinutes) bad++;
		m = createLocalDatetimeFromUTCDatetime(u, zones[i % 7], 'w', 0, 1);
		if (m.ldtInit != 0 || m.gigayear != giga || m.year != year || m.hour != 12 || !isEqualTicks(m.tai, l.tai)) bad++;
		lcc = translateToUniversal(createLocalCalCoordsDTFromLocalDatetime(l));
		if (lcc.lccInit != 0 || lcc.cc.date.gigayear != u.gigayear || lcc.cc.date.year != u.year || lcc.cc.time.hour != u.hour) bad++;
	}
	if (bad) printf("local times far away wrong: %d\n", bad);
	check(bad == 0, "local times far away");
	check(createLocalDatetime(99, 999999999, 12, 31, 23, 59, 59, 999999999, 999999999, 99, 0, 0, "Etc/UTC", 'w', 0, 1).ldtInit == 0, "last local time");
	check(createLocalDatetime(99, 999999999, 12, 31, 23, 0, 0, 0, 0, 99, 0, 0, "America/New_York", 'w', 0, 1).ldtInit == TimeGtMax, "after the last time, New York");
	check(createLocalDatetime(100, 0, 1, 1, 8, 0, 0, 0, 0, 99, 0, 0, "Asia/Tokyo", 'w', 0, 1).ldtInit == 0, "last day, Tokyo");
	check(createLocalDatetime(100, 0, 1, 1, 9, 0, 0, 0, 0, 99, 0, 0, "Asia/Tokyo", 'w', 0, 1).ldtInit == TimeGtMax, "after the last time, Tokyo");

	/* Fractions of a second and decimal multiplication, compared with exact integers */
	for (bad = 0, i = 1; i < 300000; i++)
	{
		int64_t eighths = (int64_t)((i * 7919LL * 104729LL) % 300000000) * (i % 4000 + 1);
		double error;
		r = doubleMultRelDatetime(createUncertainDouble((i % 4000 + 1) / 8., 0, 0),
			createTAIRelDatetimeFromSecondFrac((double)((i * 7919LL * 104729LL) % 300000000), 99, 0));
		error = (double)((int64_t)r.relTicks.seconds - eighths / 8) + ((double)r.relTicks.attoseconds / 1.e18 - (eighths % 8) / 8.);
		if (fabs(error) > 1.e-15 * (double)eighths) bad++;
		r = createTAIRelDatetimeFromSecondFrac(i * 7 / 1.e6, 99, 0);
		error = (double)((int64_t)r.relTicks.seconds * 1000000 - i * 7LL) * 1.e12 + (double)r.relTicks.attoseconds;
		if (fabs(error) > 1000.) bad++;
		u = createUTCDatetimeFromSecondFrac(0, 2019, 1, 1, 0, 0, (i % 60000) / 1000., 99, 0, 0, 1);
		if (u.taiInit != 0 || fabs(u.second * 1.e9 + getUTCNanosecond(u) + getUTCAttosecond(u) / 1.e9 - (i % 60000) * 1.e6) > 2.e-5) bad++;
	}
	if (bad) printf("fractions wrong: %d\n", bad);
	check(bad == 0, "fractions and decimal multiplication");

	/* Decimals of up to 15 digits are kept exactly */
	for (bad = 0, n = 1; n < 200000; n++)
	{
		if (createUncertainDouble(n / 1000., 0, 0).value != n / 1000.) bad++;
		if (createUncertainDouble(n / 1.e9, 0, 0).value != n / 1.e9) bad++;
		if (createUncertainDouble(n / 100., 0.01, 1).value != n / 100.) bad++;
	}
	if (bad) printf("uncertain numbers changed: %d\n", bad);
	check(bad == 0, "uncertain numbers");
	check(strcmp(asStringUncertainDouble(ratioRelDatetimes(day, subtractRelDatetimes(day, day))), "Infinity") == 0, "infinite ratio");

	check(sumFromSecondFile() == 3, "headers in two files");
	printf("passed %d, failed %d\n", passed, failed);
	return failed != 0;
}
