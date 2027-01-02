#include "../ultimate_datetime.hpp"

#include <algorithm>
#include <cstddef>
#include <iostream>
#include <set>
#include <sstream>
#include <thread>
#include <unordered_set>

using namespace ultimate_datetime;

// From test_c_headers.cpp, which uses the C headers
std::vector<std::size_t> cLayout();
std::size_t cTimeZones();
static std::vector<std::size_t> cppLayout()
{
#define LAYOUT c::
	return {
#include "layout.inc"
	};
}

static int failed = 0, passed = 0;
#define CHECK(x) do { if (x) passed++; else { failed++; std::cout << "FAILED line " << __LINE__ << ": " #x "\n"; } } while (0)
#define TEXT(value, expected) do { std::string text_ = (value).str(); if (text_ == (expected)) passed++; else { failed++; \
	std::cout << "FAILED line " << __LINE__ << ": " << text_ << " is not " << (expected) << "\n"; } } while (0)
#define THROWS(type, x) do { try { (void)(x); failed++; std::cout << "FAILED line " << __LINE__ << ": no error from " #x "\n"; } \
	catch (const type &) { passed++; } } while (0)
template <class F> int codeOf(F f) { try { f(); return 0; } catch (const DatetimeError & e) { return e.code(); } }

static const std::string newYork = "America/New_York";

static void utc()
{
	UTCDatetime t({ 2019, 7, 23, 10, 30, 15, 123456789, 987654321 });
	CHECK(t.year() == 2019 && t.month() == 7 && t.day() == 23 && t.hour() == 10 && t.minute() == 30 && t.second() == 15);
	CHECK(t.nanosecond() == 123456789 && t.attosecond() == 987654321 && t.precision() == Precision::Exact);
	TEXT(t, "23-Jul-2019 10:30:15.123456789 987654321 UTC");
	CHECK(UTCDatetime::fromTai(t.tai()) == t);
	for (std::int64_t year : { -13826151187LL, -4540000000LL, -1000000000LL, -43LL, 0LL, 1LL, 1000000000LL, 99999999999LL })
		CHECK(UTCDatetime({ year }).year() == year);
	TEXT(UTCDatetime({ -4539999999LL }, Options().precision(Precision(12), 5)), "4,540,000,000 BCE +/- 50 megayears UTC");
	TEXT(UTCDatetime({ 2019, 7, 23 }, Options().precision(Precision::Day)), "23-Jul-2019 UTC");
	{
		const UTCDatetime day({ 2019, 7, 23 }, Options().precision(Precision::Day));
		CHECK(!day.canEqual(UTCDatetime({ 2019, 7, 22, 15 })) && day.canEqual(UTCDatetime({ 2019, 7, 23, 15 })) && day == day && !day.mustEqual(day));
		TEXT(day + TAIRelDatetime::hours(1), "23-Jul-2019 13h +/- 12 hours UTC");
		TEXT(day + TAIRelDatetime::hours(24), "24-Jul-2019 UTC");
		TEXT(calendarDifference(UTCDatetime({ 2020, 3, 15 }, Options().precision(Precision::Day, 2)),
			UTCDatetime({ 2019, 1, 10 }, Options().precision(Precision::Day, 1))), "1 year 2 months 5 days +/- 3 days");
		TEXT(calendarDifference(LocalDatetime({ 2024, 3, 10, 12 }, "America/New_York"), UTCDatetime({ 2024, 3, 9, 17 })), "23h");
		// A day with 23 hours
		const LocalDatetime spring({ 2024, 3, 10 }, "America/New_York", Options().precision(Precision::Day));
		const UTCDatetime midnight({ 2024, 3, 11, 4 });
		CHECK(!spring.canEqual(midnight) && !midnight.canEqual(spring) && spring < midnight && midnight > spring);
	}
	CHECK(UTCDatetime({ 2019 }, Options().precision(Precision::Second, -8)).uncertaintySeconds() == 0.8);
	TEXT(UTCDatetime::fromDayFraction(2019, 7, 23, 0.75, Options().precision(Precision::Second)), "23-Jul-2019 18:00:00 UTC");
	TEXT(UTCDatetime::fromSecondFraction(2019, 7, 23, 10, 0, 15.25, Options().precision(Precision(-2))), "23-Jul-2019 10:00:15.25 UTC");
	CHECK(UTCDatetime({ 2017 }) - UTCDatetime({ 2016, 12, 31 }) == TAIRelDatetime::seconds(86401));
	CHECK(UTCDatetime({ 2016, 12, 31, 23, 59, 59 }) + TAIRelDatetime::seconds(1) == UTCDatetime({ 2016, 12, 31, 23, 59, 60 }));
	CHECK(UTCDatetime({ 2019, 1, 31 }) + RelCalCoords::ofMonths(1) == UTCDatetime({ 2019, 2, 28 }));
	CHECK((UTCDatetime({ 2030 }, Options().futureAdjust(FutureAdjust::KeepInstant)) + TAIRelDatetime::days(1)).futureAdjust() == FutureAdjust::KeepInstant);
	UTCDatetime british({ 1752, 9, 2 }, Options().calendar(Calendar::Britain));
	CHECK(british.day() == 13 && british.str(Calendar::Britain).substr(0, 11) == "02-Sep-1752");
	CHECK(UTCDatetime({ 2030 }).adjust() == UTCDatetime({ 2030 }));
}

static void errors()
{
	CHECK(codeOf([] { UTCDatetime({ 2019, 13 }); }) == ErrorCode::Month);
	CHECK(codeOf([] { UTCDatetime({ 2019, 257 }); }) == ErrorCode::Month);
	CHECK(codeOf([] { UTCDatetime({ 2019, -1 }); }) == ErrorCode::Month);
	CHECK(codeOf([] { UTCDatetime({ 2019, 2, 29 }); }) == ErrorCode::Day);
	CHECK(codeOf([] { UTCDatetime({ 2019, 1, 1, 0, 0, 0, 5000000000LL }); }) == ErrorCode::Nanosecond);
	CHECK(codeOf([] { UTCDatetime({ 2015, 12, 31, 23, 59, 60 }); }) == ErrorCode::NotALeapSecond);
	CHECK(codeOf([] { UTCDatetime({ 2019 }, Options().precision(Precision(300))); }) == ErrorCode::Precision);
	CHECK(codeOf([] { UTCDatetime({ 2019 }, Options().calendar(Calendar(5))); }) == ErrorCode::Calendar);
	CHECK(codeOf([] { LocalDatetime({ 2019 }, "Nowhere"); }) == ErrorCode::Zone);
	CHECK(codeOf([] { LocalDatetime({ 2019 }, std::string(500, 'x')); }) == ErrorCode::Zone);
	for (std::int64_t year : { 100000000001LL, 9000000000000000000LL, -9000000000000000000LL, -13826151189LL })
		THROWS(DatetimeError, UTCDatetime({ year }));
	THROWS(std::invalid_argument, UTCDatetime({ 2019, 13 }));
	THROWS(DateRangeError, UTCDatetime({ 99999999999LL, 12, 31 }) + TAIRelDatetime::days(2));
	THROWS(DateRangeError, UTCDatetime({ -13826151188LL, 12, 26 }) - TAIRelDatetime::days(2));
	THROWS(SkippedTimeError, LocalDatetime({ 2019, 3, 10, 2, 30 }, newYork));
	THROWS(RepeatedTimeError, LocalDatetime({ 2019, 11, 3, 1, 30 }, newYork));
	THROWS(DatetimeError, UTCDatetime::fromDayFraction(2019, 1, 1, std::nan("")));
	THROWS(DatetimeError, DateCoords(2019, 1, 1).toCalendar(Calendar(7)));
}

static void comparisons()
{
	Options five = Options().precision(Precision::Minute, 5);
	UTCDatetime a({ 2019, 7, 23, 10, 0 }, five), b({ 2019, 7, 23, 10, 8 }, five);
	CHECK(a == a && !(a != a) && !a.mustEqual(a) && a.isEqualRange(a));
	CHECK(!(a < b) && a.canBeLess(b) && a.isLessMidpoint(b) && a.canEqual(b) && a < UTCDatetime({ 2019, 7, 23, 11 }));
	LocalDatetime here({ 2019, 7, 23, 10 }, newYork, five), there = here.toZone("Asia/Tokyo");
	CHECK(here == there && here == here.toUtc() && here.toUtc() == here && here.canEqual(there));
	CHECK(here - there.toUtc() == TAIRelDatetime(TAIRelDatetime::Parts(), Precision::Minute, 10));
	std::unordered_set<UTCDatetime> set { here, there, a };
	CHECK(set.size() == 2);
	std::vector<UTCDatetime> times;
	for (int i = 0; i < 100; i++) times.push_back(UTCDatetime({ 1900 + i * 37 % 100 }, Options().precision(Precision::Year)));
	std::sort(times.begin(), times.end(), ByMidpoint());
	CHECK(times.front().year() == 1900 && times.back().year() == 1999 && times[50].year() == 1950);
	std::set<LocalDatetime, ByMidpoint> ordered { here, there };
	CHECK(ordered.size() == 1);
	// Compare the 20 methods with their definitions, for exact ranges in seconds
	int bad = 0;
	for (int i = 0; i < 24 * 24; i++)
	{
		int m1 = i % 8, u1 = i / 8 % 3, m2 = i / 24 % 8, u2 = i / 192;
		auto make = [](int m, int u) { return UTCDatetime({ 2019, 1, 1, 0, 0, m }, Options().precision(u ? Precision::Second : Precision::Exact, u)); };
		UTCDatetime x = make(m1, u1), y = make(m2, u2);
		int low1 = m1 - u1, high1 = m1 + u1, low2 = m2 - u2, high2 = m2 + u2;
		bool same = m1 == m2 && u1 == u2;
		bad += x.mustEqual(y) != (same && u1 == 0) || x.mayNotEqual(y) == (same && u1 == 0) || x.isEqualMidpoint(y) != (m1 == m2) ||
			x.isNotEqualMidpoint(y) == (m1 == m2) || x.canEqual(y) != (low1 <= high2 && low2 <= high1) || x.cannotEqual(y) == (low1 <= high2 && low2 <= high1) ||
			x.isEqualRange(y) != same || x.isNotEqualRange(y) == same || x.mustBeGreater(y) != (low1 > high2) || x.mayBeLessOrEqual(y) != (low1 <= high2) ||
			x.isGreaterMidpoint(y) != (m1 > m2) || x.isLessOrEqualMidpoint(y) != (m1 <= m2) || x.canBeGreater(y) != (high1 > low2) ||
			x.mustBeLessOrEqual(y) != (high1 <= low2) || x.mustBeLess(y) != (high1 < low2) || x.mayBeGreaterOrEqual(y) != (high1 >= low2) ||
			x.isLessMidpoint(y) != (m1 < m2) || x.isGreaterOrEqualMidpoint(y) != (m1 >= m2) || x.canBeLess(y) != (low1 < high2) ||
			x.mustBeGreaterOrEqual(y) != (low1 >= high2) || (x == y) != same || (x < y) != (high1 < low2) || (x <= y) != (high1 <= low2) ||
			(x > y) != (low1 > high2) || (x >= y) != (low1 >= high2);
	}
	CHECK(bad == 0);
}

static void text()
{
	UTCDatetime day({ 2019, 3, 4 }, Options().precision(Precision::Day));
	for (const std::string & form : { std::string("20190304"), std::string("2019-03-04"), std::string("4 March 2019"), std::string("03/04/2019"), std::string("04.03.2019"), day.str(), day.toIso() })
		CHECK(UTCDatetime::fromText(form) == day);
	CHECK(UTCDatetime::fromText("03.04.2019").month() == 4);
	TEXT(UTCDatetime::fromText("2019-07-23T10:00-04:00 \xC2\xB1 5 minutes"), "23-Jul-2019 14:00 +/- 5 minutes UTC");
	LocalDatetime t({ 2018, 11, 4, 1, 30 }, newYork, Options().precision(Precision::Minute, -30).occurrence(Occurrence::Second));
	CHECK(LocalDatetime::fromText(t.str()) == t && t.toIso() == "2018-11-04T01:30-05:00" && LocalDatetime::fromText(t.toIso(), newYork).toUtc().hour() == 6);
	CHECK(codeOf([] { UTCDatetime::fromText("03/04/19"); }) == ErrorCode::Unreadable && codeOf([] { UTCDatetime::fromText(std::string("20190304\0", 9)); }) == ErrorCode::Unreadable);
	CHECK(codeOf([] { LocalDatetime::fromText("20190304"); }) == ErrorCode::Zone && codeOf([] { UTCDatetime::fromText("2019-02-30"); }) == ErrorCode::Day);
	THROWS(RepeatedTimeError, LocalDatetime::fromText("2018-11-04 01:30", newYork));
	THROWS(SkippedTimeError, LocalDatetime::fromText("2019-03-10 02:30", newYork));
	LocalDatetime summer({ 2026, 7, 4 }, newYork), tokyo({ 2026, 7, 4 }, "Asia/Tokyo"), early({ 1800 }, "Asia/Tokyo");
	CHECK(summer.nextClockChange()->toIso() == "2026-11-01T01:00:00-05:00" && summer.previousClockChange()->toIso() == "2026-03-08T03:00:00-04:00");
	CHECK(!tokyo.nextClockChange() && tokyo.previousClockChange() && !early.previousClockChange());
	CHECK(libraryVersion().size() >= 5 && timeZoneVersion().size() == 5 && lastLeapSecond() >= DateCoords(2016, 12, 31));
}

static void local()
{
	LocalDatetime t({ 2019, 7, 23, 10 }, newYork, Options().precision(Precision::Minute, 1));
	TEXT(t.toZone("Asia/Kathmandu"), "23-Jul-2019 19:45 +/- 1 minute Asia/Kathmandu");
	CHECK(t.toFrame(Frame::Standard).hour() == 9 && t.utcOffset() == TAIRelDatetime::hours(-4) && t.daylightSavingMinutes() == 60);
	CHECK(t.zone() == newYork && t.frame() == Frame::Wall && t.occurrence() == Occurrence::None && LocalDatetime({ 2019 }, "US/Eastern").zone() == newYork);
	LocalDatetime first({ 2019, 11, 3, 1, 30 }, newYork, Options().occurrence(Occurrence::First)),
		second({ 2019, 11, 3, 1, 30 }, newYork, Options().occurrence(Occurrence::Second));
	CHECK(second - first == TAIRelDatetime::hours(1) && first + TAIRelDatetime::hours(1) == second);
	CHECK(first.occurrence() == Occurrence::First && second.occurrence() == Occurrence::Second);
	LocalDatetime noon({ 2019, 11, 2, 12 }, newYork);
	CHECK((noon + TAIRelDatetime::days(1)).hour() == 11 && (noon + RelCalCoords::ofDays(1)).hour() == 12 && (noon - RelCalCoords::ofMonths(1)).month() == 10);
	TEXT(LocalDatetime({ 1850, 1, 1, 12 }, newYork).utcOffset(), "-4h 56m 1.600000000 000000000s TAI");
	TEXT(LocalDatetime({ 1917, 10, 25 }, "Europe/Moscow", Options().calendar(Calendar::Russia)).date(), "25-Oct-1917 Julian");
	std::vector<std::string> zones = timeZones(), all = timeZones(true);
	CHECK(zones.size() >= 440 && all.size() > zones.size());
	int bad = 0;
	for (const std::string & zone : all) bad += LocalDatetime({ 2019, 7, 1, 12 }, zone).hour() != 12;
	CHECK(bad == 0);
	LocalCalCoordsDT c = t.toLocalCalCoords();
	CHECK(c == c.toZone("Asia/Tokyo") && c.toLocalDatetime() == LocalDatetime({ 2019, 7, 23, 10 }, newYork) && c < c + TAIRelDatetime::hours(1));
	CHECK((c + RelCalCoords::ofMonths(1)).calCoords().month() == 8 && c.toUtc().hour() == 14 && LocalCalCoordsDT({ 2019, 7, 23, 10 }, newYork) == c);
	// The system clock
	using namespace std::chrono;
	bad = 0;
	for (std::int64_t s = -9000000000LL; s < 9000000000LL; s += 12345678)
	{
		system_clock::time_point p { duration_cast<system_clock::duration>(seconds(s) + microseconds(123456)) };
		bad += UTCDatetime::fromTimePoint(p).toTimePoint() != p;
	}
	CHECK(bad == 0 && UTCDatetime::fromTimePoint(system_clock::time_point(seconds(1563877800))) == UTCDatetime({ 2019, 7, 23, 10, 30 }));
	CHECK((UTCDatetime::now() - UTCDatetime::fromTimePoint(system_clock::now())).abs() < TAIRelDatetime::seconds(5));
	CHECK(LocalDatetime::now("Asia/Tokyo").zone() == "Asia/Tokyo");
	THROWS(DatetimeError, UTCDatetime({ 2016, 12, 31, 23, 59, 60 }).toTimePoint());
	THROWS(DatetimeError, UTCDatetime({ 1500 }).toTimePoint());
}

static void calendars()
{
	DateCoords d(1776, 7, 4);
	TEXT(d.toJulian(), "23-Jun-1776 Julian");
	CHECK(d == d.toJulian() && std::hash<DateCoords>()(d) == std::hash<DateCoords>()(d.toJulian()) && d.dayOfWeek() == Weekday::Thursday);
	CHECK(DateCoords(2019, 7, 4).dayOfYear() == 185 && DateCoords::fromDayOfYear(2019, 185) == DateCoords(2019, 7, 4) && d < DateCoords(1776, 7, 5));
	CHECK(DateCoords::fromWeekdayRule(2019, 11, 4, Weekday::Thursday) == DateCoords(2019, 11, 28));
	CHECK(DateCoords::fromWeekdayRule(2019, 5, LastWeek, Weekday::Monday) == DateCoords(2019, 5, 27));
	THROWS(DatetimeError, DateCoords::fromWeekdayRule(2019, 11, 5, Weekday::Monday));
	THROWS(DatetimeError, DateCoords::fromWeekdayRule(2019, 3, LastWeek, Weekday::Tuesday, 27));
	THROWS(DatetimeError, DateCoords(1752, 9, 5, Calendar::Britain));
	TEXT(DateCoords(-43, 3, 15), "15-Mar-44 BCE");
	THROWS(DatetimeError, DateCoords(1958, 12, 26, static_cast<Calendar>(19588218)));
	THROWS(DatetimeError, DateCoords(1958, 12, 26).toCalendar(static_cast<Calendar>(19588218)));
	THROWS(DatetimeError, DateCoords(1000000100, 2, 29));
	CHECK(DateCoords(1000000100, 3, 1).dayOfWeek() == Weekday::Monday && DateCoords(2000001935, 7, 23) == DateCoords(2000001935, 7, 23).toJulian());
	CalCoords jan31({ 2019, 1, 31 }), c({ 1752, 9, 2, 9 }, Calendar::Britain);
	CHECK(jan31 + RelCalCoords::ofMonths(1) == CalCoords({ 2019, 2, 28 }) && jan31 + RelCalCoords::ofMonths(1, EndOfMonth::NDONM) == CalCoords({ 2019, 3, 3 }));
	THROWS(DatetimeError, jan31 + RelCalCoords::ofMonths(1, EndOfMonth::Error));
	TEXT(CalCoords({ 2019, 7, 23 }) - CalCoords({ 1776, 7, 4 }), "243 years 19 days");
	TEXT(c + RelCalCoords::ofDays(1), "14-Sep-1752 09:00:00.000000000 000000000");
	CHECK(c.date() == DateCoords(1752, 9, 13) && std::hash<CalCoords>()(c) == std::hash<CalCoords>()(c.toGregorian()) && UTCDatetime(c).calCoords() == c);
	RelCalCoords::Parts p;
	p.years = 1; p.months = 14; p.hours = 30;
	TEXT(RelCalCoords(p), "2 years 2 months 1 day 6h");
	p.months = -1;
	THROWS(DatetimeError, RelCalCoords(p));
	RelCalCoords::Parts q;
	q.seconds = 1000000; q.nanoseconds = 1000000000000LL;
	TEXT(RelCalCoords(q), "11 days 14h 3m 20s");
	q = RelCalCoords::Parts();
	q.nanoseconds = q.attoseconds = 9223372036854775807LL;
	CHECK(RelCalCoords(q).days() == 106751);
	UTCOffset est(-5);
	TEXT(est + UTCOffset(1, 0, 0, 0, "s-w"), "-04:00 u-w");
	CHECK(est.totalSeconds() == -18000 && est.kind() == "u-s" && CalCoords({ 2019, 7, 23, 2 }) + est == CalCoords({ 2019, 7, 22, 21 }));
	THROWS(DatetimeError, est + est);
}

static void lengths()
{
	TAIRelDatetime hour = TAIRelDatetime::hours(1);
	TEXT(-3 * hour, "-3h 0m 0.000000000 000000000s TAI");
	TEXT(3 * TAIRelDatetime({ 0, 10, 30 }, Precision::Minute, 2), "1d 7h 30m +/- 6 minutes TAI");
	CHECK(TAIRelDatetime({ 1, -1 }) == TAIRelDatetime::hours(23) && (-hour).abs() == hour && hour + hour - hour == hour && -hour < hour);
	TEXT(TAIRelDatetime({ 0, 0, 0, 1, 0, -1 }), "0.999999999 999999999s TAI");
	TEXT(TAIRelDatetime({ 0, 0, 0, -1, 0, 1 }), "-0.999999999 999999999s TAI");
	TEXT(TAIRelDatetime({ 0, 0, 0, 0, 1, -1 }), "0.000000000 999999999s TAI");
	TEXT(TAIRelDatetime({ 0, 0, 0, 0, -1, 0 }), "-0.000000001 000000000s TAI");
	CHECK((hour * 2.5).totalSeconds() == 9000 && (hour / 2).totalSeconds() == 1800 && (TAIRelDatetime::hours(3) / TAIRelDatetime::hours(2)).value() == 1.5);
	CHECK(hour * 2LL == TAIRelDatetime::hours(2) && hour != TAIRelDatetime({ 0, 1 }, Precision::Second, 1));
	THROWS(DatetimeError, hour / TAIRelDatetime());
	THROWS(DatetimeError, hour * 3000000000LL);
	THROWS(DateRangeError, TAIRelDatetime::days(100000000000000LL));
	THROWS(DateRangeError, TAIRelDatetime::days(9223372036854775807LL));
	THROWS(DateRangeError, TAIRelDatetime::days(40000000000000LL) * 2);
	CHECK(TAIRelDatetime::fromDuration(std::chrono::milliseconds(-1500)) == TAIRelDatetime({ 0, 0, 0, -1, -500000000 }));
	CHECK(TAIRelDatetime::fromSeconds(-2.5).toDuration() == std::chrono::milliseconds(-2500));
	UncertainDouble a(10, 1, 2), b(5, 0.1, 3);
	TEXT(a + b, "15 +/- 2"); TEXT(a * b, "50 +/- 10"); TEXT(a / b, "2.0 +/- 0.5"); TEXT(3 * a + 1, "31 +/- 6"); TEXT(-a, "-10 +/- 2");
	CHECK(UncertainDouble(3) == 3 && UncertainDouble(1.5).value() == 1.5 && a > 7 && a.canEqual(12) && a != 10);
	THROWS(DatetimeError, a / 0);
	std::ostringstream stream;
	stream << a << " " << hour;
	CHECK(stream.str() == "10 +/- 2 1h 0m 0.000000000 000000000s TAI");
}

static void version23()
{
	// Lengths from text
	TEXT(TAIRelDatetime::fromText("3d 4h +/- 5 minutes"), "3d 4h 0m +/- 5 minutes TAI");
	for (const char * text : { "90 min", "1.5 hours", "1:30", "PT1H30M", "1h 30m" }) CHECK(TAIRelDatetime::fromText(text) == TAIRelDatetime::minutes(90));
	TEXT(RelCalCoords::fromText("-P1Y2M3DT4H"), "-1 year 2 months 3 days 4h");
	for (const char * text : { "", "5", "1 month", "4h 3d" }) CHECK(codeOf([&] { TAIRelDatetime::fromText(text); }) == ErrorCode::Unreadable);
	CHECK(codeOf([] { RelCalCoords::fromText("1 month 1 year"); }) == ErrorCode::Unreadable);
	THROWS(DatetimeError, TAIRelDatetime::fromText(std::string("3d\0", 3)));
	THROWS(DateRangeError, TAIRelDatetime::fromText("99999999999999 days"));
	// Other counts
	const UTCDatetime t({ 2019, 7, 23, 14, 30, 15, 250000000 });
	CHECK(t.toUnix() == 1563892215 && t.toUnix(Precision::Millisecond) == 1563892215250 && t.toZone(newYork).toUnix() == t.toUnix());
	for (Precision unit : { Precision::Millisecond, Precision::Microsecond, Precision::Nanosecond }) CHECK(UTCDatetime::fromUnix(t.toUnix(unit), unit) == t);
	CHECK(UTCDatetime::fromUnix(-1, Precision::Millisecond) == UTCDatetime({ 1969, 12, 31, 23, 59, 59, 999000000 }) && UTCDatetime::fromUnix(-1, Precision::Millisecond).toUnix() == -1);
	THROWS(DatetimeError, t.toUnix(Precision::Day));
	THROWS(DateRangeError, UTCDatetime({ 5000 }).toUnix(Precision::Nanosecond));
	THROWS(DateRangeError, UTCDatetime::fromUnix((std::numeric_limits<std::int64_t>::max)()));
	CHECK(UTCDatetime({ 2000, 1, 1, 12 }).toJulianDate() == 2451545. && UTCDatetime::fromJulianDate(2458687.9166666665) == UTCDatetime({ 2019, 7, 23, 10 }));
	CHECK(UTCDatetime::fromJulianDate(2451545, 0.25) == UTCDatetime({ 2000, 1, 1, 18 }) && UTCDatetime::fromJulianDate(2451545) == UTCDatetime({ 2000, 1, 1, 12 }));
	THROWS(DateRangeError, UTCDatetime::fromJulianDate(1e30));
	CHECK(t.toGps().week == 2063 && t.toGps().seconds == 225033.25 && UTCDatetime::fromGps(2063, 225033.25) == t && UTCDatetime::fromGps(0, 604800) == UTCDatetime::fromGps(1));
	// Rounding
	const LocalDatetime local({ 2019, 8, 16, 10, 7, 30 }, newYork);
	CHECK(local.roundTo(Precision::Minute, 15) == LocalDatetime({ 2019, 8, 16, 10, 15 }, newYork) && local.roundDown(Precision::Day) == LocalDatetime({ 2019, 8, 16 }, newYork));
	CHECK(local.roundUp(Precision::Month, 3) == LocalDatetime({ 2019, 10, 1 }, newYork) && t.roundDown(Precision::Year) == UTCDatetime({ 2019 }));
	THROWS(DatetimeError, local.roundTo(Precision::Minute, 7));
	CHECK(local.zoneAbbreviation() == "EDT" && LocalDatetime({ 2019, 1, 1 }, newYork).zoneAbbreviation() == "EST");
	// Uncertain times together
	const Options ten = Options().precision(Precision::Minute, 10);
	const UTCDatetime a({ 2019, 7, 23, 10 }, ten), b({ 2019, 7, 23, 10, 15 }, ten);
	auto common = commonRange(a, b);
	CHECK(common && common->first == UTCDatetime({ 2019, 7, 23, 10, 5 }) && common->second == UTCDatetime({ 2019, 7, 23, 10, 10 }));
	CHECK(!commonRange(a, UTCDatetime({ 2020 })) && !commonRange(std::vector<UTCDatetime>{ a, b, UTCDatetime({ 2019, 7, 23, 10, 11 }) }));
	CHECK(commonRange(b.toZone(newYork), a.toZone("Asia/Tokyo"))->first.str() == LocalDatetime({ 2019, 7, 23, 6, 5 }, newYork).str());
	CHECK(a.probabilityBefore(b) == 0.96875 && b.toZone(newYork).probabilityBefore(a) == 0.03125 && a.probabilityBefore(UTCDatetime({ 2020 })) == 1);
}

static void threads()
{
	auto result = [](int i)
	{
		LocalDatetime t({ 2019, i + 1, 2 * i + 3, 12 }, "Asia/Tokyo", Options().precision(Precision::Minute, 5));
		return (t + TAIRelDatetime::hours(1)).toZone(newYork).str() + DateCoords(2019, i + 1, 5).toJulian().str();
	};
	std::vector<std::string> expected;
	for (int i = 0; i < 8; i++) expected.push_back(result(i));
	std::vector<int> wrong(8);
	std::vector<std::thread> running;
	for (int i = 0; i < 8; i++)
		running.emplace_back([&, i] { for (int n = 0; n < 20000; n++) wrong[i] += result(i) != expected[i]; });
	for (std::thread & thread : running) thread.join();
	CHECK(std::count(wrong.begin(), wrong.end(), 0) == 8);
}

int main()
{
	try
	{
		CHECK(cppLayout() == cLayout());
		CHECK(cTimeZones() == timeZones().size());
		utc(); errors(); comparisons(); local(); text(); calendars(); lengths(); version23(); threads();
	}
	catch (const std::exception & e)
	{
		std::cout << "FAILED with an unexpected error: " << e.what() << "\n";
		failed++;
	}
	std::cout << passed << " checks passed, " << failed << " failed\n";
	return failed != 0;
}
