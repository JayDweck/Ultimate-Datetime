// Ultimate Datetime for C++17 and later.  See MANUAL.md, chapter 12.
//
// This header is all that a program needs to include.  Link with the C libraries, UltimateDatetimeDLL and
// LocalDatetimeDLL.  It does not include the C headers, so none of their macros are defined.
#ifndef ULTIMATE_DATETIME_HPP
#define ULTIMATE_DATETIME_HPP

#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <functional>
#include <limits>
#include <ostream>
#include <optional>
#include <stdexcept>
#include <string>
#include <type_traits>
#include <utility>
#include <vector>

namespace ultimate_datetime {

// The structures and functions of the C libraries.  The structures must match the C headers.
namespace c {
struct Ticks { std::uint64_t seconds, attoseconds; };
struct UTCDatetime {
	std::uint8_t dayOfMonth, month;
	std::int32_t year;
	std::int8_t gigayear;
	std::uint8_t hour, minute, second;
	std::int8_t precision, uncertainty;
	std::uint8_t futureAdjust;
	Ticks tai;
	std::uint16_t taiInit;
};
struct LocalDatetime {
	std::uint8_t dayOfMonth, month;
	std::int32_t year;
	std::int8_t gigayear;
	std::uint8_t hour, minute, second;
	std::int8_t precision, uncertainty;
	Ticks tai;
	std::uint32_t calendar, tzFields;
	std::uint8_t sToWMinutes;
	std::uint16_t ldtInit;
};
struct TAIRelDatetime {
	std::uint16_t gigadays;
	std::uint32_t days;
	std::uint8_t hours, minutes, seconds;
	std::int8_t precision, uncertainty;
	Ticks relTicks;
	std::uint8_t relInit;
};
struct DateCoords {
	std::int8_t gigayear;
	std::int32_t year;
	std::uint8_t month, dayOfMonth;
	std::uint32_t calendar;
	std::uint16_t dateInit;
};
struct TimeCoords {
	std::uint8_t hour, minute, second;
	std::uint32_t nanosecond, attosecond;
	std::uint16_t timeInit;
};
struct CalCoords {
	DateCoords date;
	TimeCoords time;
	std::uint16_t ccInit;
};
struct RelCalCoords {
	std::uint8_t isNegative, gigayears;
	std::uint32_t years;
	std::uint8_t months;
	std::uint32_t days;
	std::uint8_t hours, minutes, seconds;
	std::uint32_t nanoseconds, attoseconds;
	std::int8_t precision, uncertainty;
	std::uint8_t rccInit, endOfMonth;
};
struct LocalCalCoordsDT {
	CalCoords cc;
	char timezone[33];
	std::uint8_t frame, bOrA, ambigS, ambigW, beforeFlag, futureAdjust;
	std::uint32_t timezoneIndex;
	std::uint8_t periodIndex, sToWMinutes;
	std::uint16_t lccInit;
};
struct UTCOffset { std::uint8_t isNegative, days, hours, minutes, seconds, hundredths, offsetType, uOffInit; };
struct UncertainDouble { double value, precision, uncertainty; };
struct UnixTime { std::int64_t seconds; std::uint32_t nanosecond, attosecond; std::uint16_t init; };
struct JulianDate { std::int64_t day; double fraction; std::uint16_t init; };
struct GPSTime { std::int64_t week; std::uint32_t second, nanosecond, attosecond; std::uint16_t init; };

extern "C" {
UTCDatetime createUTCDatetime(std::int8_t, std::int32_t, std::uint8_t, std::uint8_t, std::uint8_t, std::uint8_t,
	std::uint8_t, std::uint32_t, std::uint32_t, std::int8_t, std::int8_t, std::uint32_t, std::uint8_t);
UTCDatetime createUTCDatetimeFromDayFrac(std::int8_t, std::int32_t, std::uint8_t, std::uint8_t, double, std::int8_t,
	std::int8_t, std::uint32_t, std::uint8_t);
UTCDatetime createUTCDatetimeFromSecondFrac(std::int8_t, std::int32_t, std::uint8_t, std::uint8_t, std::uint8_t,
	std::uint8_t, double, std::int8_t, std::int8_t, std::uint32_t, std::uint8_t);
UTCDatetime createUTCDatetimeFromCalCoords(CalCoords, std::int8_t, std::int8_t, std::uint8_t);
UTCDatetime deriveUTCDatetime(Ticks, std::int8_t, std::int8_t, std::uint8_t);
const char * asStringUTCDatetime(UTCDatetime, char *, std::uint32_t);
std::uint32_t getUTCNanosecond(UTCDatetime);
std::uint32_t getUTCAttosecond(UTCDatetime);
UTCDatetime adjustUTCDatetime(UTCDatetime);
TAIRelDatetime diffLocalDatetimes(LocalDatetime, LocalDatetime);
TAIRelDatetime diffUTCDatetimes(UTCDatetime, UTCDatetime);
UTCDatetime addRelToUTCDatetime(UTCDatetime, TAIRelDatetime, std::uint8_t);
UTCDatetime subtractRelFromUTCDatetime(UTCDatetime, TAIRelDatetime, std::uint8_t);
UTCDatetime addRelCalToUTCDatetime(UTCDatetime, RelCalCoords, std::uint8_t);
UTCDatetime subtractRelCalFromUTCDatetime(UTCDatetime, RelCalCoords, std::uint8_t);
TAIRelDatetime createTAIRelDatetime(std::uint16_t, std::uint32_t, std::uint8_t, std::uint8_t, std::uint8_t,
	std::uint32_t, std::uint32_t, int, std::int8_t, std::int8_t);
TAIRelDatetime createTAIRelDatetimeFromDayFrac(double, std::int8_t, std::int8_t);
TAIRelDatetime createTAIRelDatetimeFromSecondFrac(double, std::int8_t, std::int8_t);
const char * asStringTAIRelDatetime(TAIRelDatetime, char *);
double doubleSecondsRelDatetime(TAIRelDatetime);
double secondsUncertainty(std::int8_t, std::int8_t, std::int8_t);
TAIRelDatetime addRelDatetimes(TAIRelDatetime, TAIRelDatetime);
TAIRelDatetime subtractRelDatetimes(TAIRelDatetime, TAIRelDatetime);
TAIRelDatetime negateRelDatetime(TAIRelDatetime);
TAIRelDatetime intMultRelDatetime(std::int32_t, TAIRelDatetime);
TAIRelDatetime doubleMultRelDatetime(UncertainDouble, TAIRelDatetime);
UncertainDouble ratioRelDatetimes(TAIRelDatetime, TAIRelDatetime);
RelCalCoords createRelCalCoords(std::uint8_t, std::uint32_t, std::uint32_t, std::uint32_t, std::uint32_t,
	std::uint32_t, std::uint32_t, std::uint32_t, std::uint32_t, std::uint8_t, std::int8_t, std::int8_t, std::uint8_t);
const char * asStringRelCalCoords(RelCalCoords, char *);
RelCalCoords negateRelCalCoords(RelCalCoords);
DateCoords createDateCoords(std::int8_t, std::int32_t, std::uint8_t, std::uint8_t, std::uint32_t);
DateCoords createDateCoordsFromDayOfYear(std::int8_t, std::int32_t, std::uint32_t, std::uint32_t);
DateCoords createDateCoordsFromWeekdayRule(std::int8_t, std::int32_t, std::uint8_t, std::uint8_t, std::uint8_t,
	std::uint8_t, std::uint32_t);
int isValidCalendar(std::uint32_t);
DateCoords convertToCalendar(DateCoords, std::uint32_t);
std::uint8_t dayOfTheWeek(DateCoords);
std::uint32_t dayOfYearFromDate(DateCoords);
const char * asStringDateCoords(DateCoords, char *);
const char * asStringCalCoords(CalCoords, char *);
CalCoords createCalCoords(std::int8_t, std::int32_t, std::uint8_t, std::uint8_t, std::uint8_t, std::uint8_t,
	std::uint8_t, std::uint32_t, std::uint32_t, std::uint32_t);
CalCoords convertCalToCalendar(CalCoords, std::uint32_t);
CalCoords addRelCalToCalCoords(CalCoords, RelCalCoords);
CalCoords subtractRelCalFromCalCoords(CalCoords, RelCalCoords);
RelCalCoords diffCalCoords(CalCoords, CalCoords);
RelCalCoords calendarDifferenceUTCDatetimes(UTCDatetime, UTCDatetime);
RelCalCoords calendarDifferenceLocalDatetimes(LocalDatetime, LocalDatetime);
TAIRelDatetime utcOffsetOfLocalDatetime(LocalDatetime);
UncertainDouble createUncertainDouble(double, double, double);
const char * asStringUncertainDouble(UncertainDouble);
UncertainDouble negateUncertainDouble(UncertainDouble);
UncertainDouble addUncertainDoubles(UncertainDouble, UncertainDouble);
UncertainDouble subtractUncertainDoubles(UncertainDouble, UncertainDouble);
UncertainDouble multiplyUncertainDoubles(UncertainDouble, UncertainDouble);
UncertainDouble divideUncertainDoubles(UncertainDouble, UncertainDouble);
UTCDatetime readUTCDatetime(const char *, std::uint8_t);
const char * asISOUTCDatetime(UTCDatetime, char *);
const char * getLibraryVersion();
TAIRelDatetime readTAIRelDatetime(const char *);
RelCalCoords readRelCalCoords(const char *);
UnixTime unixTimeOfUTCDatetime(UTCDatetime);
UTCDatetime createUTCDatetimeFromUnixTime(std::int64_t, std::uint32_t, std::uint32_t, std::int8_t, std::int8_t, std::uint8_t);
JulianDate julianDateOfUTCDatetime(UTCDatetime);
UTCDatetime createUTCDatetimeFromJulianDate(std::int64_t, double, std::int8_t, std::int8_t, std::uint8_t);
GPSTime gpsTimeOfUTCDatetime(UTCDatetime);
UTCDatetime createUTCDatetimeFromGPSTime(std::int64_t, std::uint32_t, std::uint32_t, std::uint32_t, std::int8_t, std::int8_t, std::uint8_t);
UTCDatetime roundUTCDatetime(UTCDatetime, std::int8_t, std::uint8_t, std::uint8_t);
int commonRangeUTCDatetimes(const UTCDatetime *, int, UTCDatetime *, UTCDatetime *);
double probabilityLessUTCDatetimes(UTCDatetime, UTCDatetime);
DateCoords getLastLeapSecond();
char * reportUTCConstructionError(std::uint16_t, char *, int, int);
char * reportTAIRelConstructionError(std::uint8_t, char *, int, int);
const char * getTimeZoneName(std::uint32_t, std::uint32_t);
LocalDatetime createLocalDatetime(std::int8_t, std::int32_t, std::uint8_t, std::uint8_t, std::uint8_t, std::uint8_t,
	std::uint8_t, std::uint32_t, std::uint32_t, std::int8_t, std::int8_t, std::uint32_t, const char *, std::uint8_t,
	std::uint8_t, std::uint8_t);
LocalDatetime createLocalDatetimeFromUTCDatetime(UTCDatetime, const char *, std::uint8_t, std::uint32_t, std::uint8_t);
LocalDatetime createLocalDatetimeFromLocalCalCoordsDT(LocalCalCoordsDT, std::int8_t, std::int8_t);
UTCDatetime createUTCDatetimeFromLocalDatetime(LocalDatetime);
LocalCalCoordsDT createLocalCalCoordsDTFromLocalDatetime(LocalDatetime);
LocalDatetime translateLocalDatetime(LocalDatetime, const char *, std::uint8_t);
const char * asStringLocalDatetime(LocalDatetime, char *);
const char * getLDTTimeZoneName(LocalDatetime);
std::uint32_t getLDTNanoSecond(LocalDatetime);
std::uint32_t getLDTAttosecond(LocalDatetime);
LocalDatetime adjustLocalDatetime(LocalDatetime);
LocalDatetime readLocalDatetime(const char *, const char *, std::uint8_t);
const char * asISOLocalDatetime(LocalDatetime, char *);
LocalDatetime nextClockChange(LocalDatetime);
LocalDatetime previousClockChange(LocalDatetime);
const char * getTimeZoneDataVersion();
const char * getTimeZoneAbbreviation(LocalDatetime, char *);
LocalDatetime roundLocalDatetime(LocalDatetime, std::int8_t, std::uint8_t, std::uint8_t);
int commonRangeLocalDatetimes(const LocalDatetime *, int, LocalDatetime *, LocalDatetime *);
double probabilityLessLocalDatetimes(LocalDatetime, LocalDatetime);
LocalDatetime addRelToLocalDatetime(LocalDatetime, TAIRelDatetime, std::uint8_t);
LocalDatetime subtractRelFromLocalDatetime(LocalDatetime, TAIRelDatetime, std::uint8_t);
LocalDatetime addRelCalToLocalDatetime(LocalDatetime, RelCalCoords, std::uint8_t);
LocalDatetime subtractRelCalFromLocalDatetime(LocalDatetime, RelCalCoords, std::uint8_t);
LocalCalCoordsDT createLocalCalCoordsDTFromCalCoords(CalCoords, const char *, std::uint8_t, std::uint8_t, std::uint8_t);
UTCDatetime createUTCDatetimeFromLocalCalCoordsDT(LocalCalCoordsDT, std::int8_t, std::int8_t);
LocalCalCoordsDT translateLocalCalCoordsDT(LocalCalCoordsDT, const char *, std::uint8_t);
const char * asStringLocalCalCoordsDT(LocalCalCoordsDT, char *);
TAIRelDatetime diffLocalCalCoordsDTs(LocalCalCoordsDT, LocalCalCoordsDT);
LocalCalCoordsDT addRelToLocalCalCoordsDT(LocalCalCoordsDT, TAIRelDatetime, std::uint8_t);
LocalCalCoordsDT subtractRelFromLocalCalCoordsDT(LocalCalCoordsDT, TAIRelDatetime, std::uint8_t);
LocalCalCoordsDT addRelCalToLocalCalCoordsDT(LocalCalCoordsDT, RelCalCoords, std::uint8_t);
LocalCalCoordsDT subtractRelCalFromLocalCalCoordsDT(LocalCalCoordsDT, RelCalCoords, std::uint8_t);
UTCOffset createUTCOffset(std::uint8_t, std::uint8_t, std::uint8_t, std::uint8_t, std::uint8_t, std::uint8_t, char *);
const char * asStringUTCOffset(UTCOffset);
UTCOffset addUTCOffsets(UTCOffset, UTCOffset);
UTCOffset subtractUTCOffsets(UTCOffset, UTCOffset);
UTCOffset negateUTCOffset(UTCOffset);
CalCoords offsetCalCoords(CalCoords, UTCOffset);
char * reportUTCOffsetConstructionError(std::uint8_t, char *, int, int);

#define ULTIMATE_DATETIME_ORDER(Type, Name) \
	int isEqual##Name(Type, Type); \
	int isLess##Name(Type, Type); \
	int isLessOrEqual##Name(Type, Type); \
	int isGreater##Name(Type, Type); \
	int isGreaterOrEqual##Name(Type, Type);
ULTIMATE_DATETIME_ORDER(TAIRelDatetime, RelDatetimes)
ULTIMATE_DATETIME_ORDER(DateCoords, DateCoords)
ULTIMATE_DATETIME_ORDER(CalCoords, CalCoords)
ULTIMATE_DATETIME_ORDER(LocalCalCoordsDT, LocalCalCoordsDT)
#undef ULTIMATE_DATETIME_ORDER

// The 20 comparisons that consider uncertainty
#define ULTIMATE_DATETIME_COMPARISONS(X) \
	X(mustEqual) X(mayNotEqual) X(isEqualMidpoint) X(isNotEqualMidpoint) X(canEqual) X(cannotEqual) \
	X(isEqualRange) X(isNotEqualRange) X(mustBeGreater) X(mayBeLessOrEqual) X(isGreaterMidpoint) \
	X(isLessOrEqualMidpoint) X(canBeGreater) X(mustBeLessOrEqual) X(mustBeLess) X(mayBeGreaterOrEqual) \
	X(isLessMidpoint) X(isGreaterOrEqualMidpoint) X(canBeLess) X(mustBeGreaterOrEqual)
#define ULTIMATE_DATETIME_X(name) \
	int name##UTCDatetimes(UTCDatetime, UTCDatetime); \
	int name##LocalDatetimes(LocalDatetime, LocalDatetime); \
	int name##UncertainDoubles(UncertainDouble, UncertainDouble);
ULTIMATE_DATETIME_COMPARISONS(ULTIMATE_DATETIME_X)
#undef ULTIMATE_DATETIME_X
} // extern "C"
static_assert(sizeof(UTCDatetime) == 40 && sizeof(LocalDatetime) == 48 && sizeof(TAIRelDatetime) == 40 &&
	sizeof(DateCoords) == 20 && sizeof(CalCoords) == 40 && sizeof(RelCalCoords) == 32 &&
	sizeof(LocalCalCoordsDT) == 88 && sizeof(UTCOffset) == 8, "The structures do not match the C library");
} // namespace c

// Constants -----------------------------------------------------------------------------------------------------

// The unit a value is given in.  -n is 10^-n second, and 6 to 15 are 10 to 10^10 years, such as Precision(12).
enum class Precision : int {
	Exact = 99, Gigayear = 14, Megayear = 11, Millennium = 8, Century = 7, Decade = 6, Year = 5, Month = 4, Day = 3,
	Hour = 2, Minute = 1, Second = 0, Millisecond = -3, Microsecond = -6, Nanosecond = -9, Picosecond = -12,
	Femtosecond = -15, Attosecond = -18
};

// Any other country is its last Julian date, such as Calendar(17520902)
enum class Calendar : std::uint32_t {
	Gregorian = 0, Julian = 1, Swedish = 2, Britain = 17520902, Russia = 19180131, Greece = 19230215
};

enum class Frame : int { Universal = 0, Standard = 1, Wall = 2 };

// Which of two times, when the clocks go back and repeat them
enum class Occurrence : int { None = 0, First = 1, Second = 2 };

// What adjust() keeps after a new leap second or time zone change.  None is only for a time that cannot change.
enum class FutureAdjust : int { None = 0, KeepTime = 1, KeepInstant = 2 };

// What to do when a month does not have the day.  E.g., 31 January + 1 month.
enum class EndOfMonth : int { LDOM = 0, NDONM = 1, Error = 2 };

enum class Weekday : int { Sunday, Monday, Tuesday, Wednesday, Thursday, Friday, Saturday };

constexpr int LastWeek = 6; // In a weekday rule

// Errors --------------------------------------------------------------------------------------------------------

namespace ErrorCode {
enum : int {
	BeforeBigBang = 0x0001, AfterLastDate = 0x0002, Year = 0x0004, Month = 0x0008, Day = 0x0010, Calendar = 0x0020,
	Time = 0x0040, Nanosecond = 0x0080, Attosecond = 0x0100, NotALeapSecond = 0x0200, Precision = 0x0400,
	FutureAdjust = 0x0800, Zone = 0x1000, Frame = 0x2000, Skipped = 0x4000, Repeated = 0x8000,
	Unreadable = 0x0003 // Text that is not a date.  A date cannot have both of these errors.
};
}

// A date, time or length of time is not valid.  For a date or time, code() is one or more ErrorCodes.
class DatetimeError : public std::invalid_argument {
public:
	explicit DatetimeError(const std::string & message, int code = 0) : std::invalid_argument(message), code_(code) {}
	int code() const noexcept { return code_; }
private:
	int code_;
};
// The clocks went forward and skipped this local time
class SkippedTimeError : public DatetimeError { using DatetimeError::DatetimeError; };
// The clocks went back and repeated this local time, and the occurrence was not given
class RepeatedTimeError : public DatetimeError { using DatetimeError::DatetimeError; };
// Before the Big Bang or after the year 99,999,999,999
class DateRangeError : public DatetimeError { using DatetimeError::DatetimeError; };

// Helpers -------------------------------------------------------------------------------------------------------

namespace detail {
// The C structures are converted by constructors for exactly that type, so that { 2019, 7, 23 } is always Fields
template <class C, class Required> using OnlyFor = typename std::enable_if<std::is_same<C, Required>::value>::type;

constexpr std::int64_t billion = 1000000000;
constexpr std::uint64_t quintillion = 1000000000000000000u;

template <class Function, class Code> std::string report(Function function, Code code)
{
	char buffer[1600];
	std::string message = function(code, buffer, sizeof(buffer), 0);
	return message.compare(0, 7, "FAILED ") == 0 ? message.substr(7) : message;
}

[[noreturn]] inline void raise(int code)
{
	if (code == ErrorCode::Skipped)
		throw SkippedTimeError("The clocks went forward and skipped this local time", code);
	if (code == ErrorCode::Repeated)
		throw RepeatedTimeError("The clocks went back, so this local time happened twice.  Use occurrence "
			"to choose the first or the second.", code);
	std::string message = report(c::reportUTCConstructionError, static_cast<std::uint16_t>(code));
	if (code == ErrorCode::BeforeBigBang || code == ErrorCode::AfterLastDate) throw DateRangeError(message, code);
	if (code & ErrorCode::Precision)
		message += ".  The largest uncertainty is 59 seconds, 59 minutes, 23 hours, 29 days or 11 months, and 9 of any "
			"other unit.  E.g., for 50 megayears, use a precision of 12, which is 10 megayears, and 5.";
	throw DatetimeError(message, code);
}

// For text that could not be read
[[noreturn]] inline void raiseReading(int code, const std::string & text)
{
	if (code == ErrorCode::Unreadable)
		throw DatetimeError("\"" + text + "\" is not a date and time that can be read.  Use a form such as 20190304, "
			"2019-03-04 10:00 or 4-Mar-2019 10:00 +/- 5 minutes.", code);
	if (code == ErrorCode::Repeated)
		throw RepeatedTimeError("The clocks went back, so the local time in \"" + text + "\" happened twice.  Add (-) for the "
			"first or (+) for the second, or the offset from UTC, such as -04:00.", code);
	raise(code);
}
// C would stop at a character of 0, and ignore the rest
inline const char * wholeText(const std::string & text) { return text.find('\0') == std::string::npos ? text.c_str() : ""; }

[[noreturn]] inline void raiseRelative(int code)
{
	std::string message = report(c::reportTAIRelConstructionError, static_cast<std::uint8_t>(code));
	if (code == 1) throw DateRangeError(message);
	throw DatetimeError(message);
}

// For text that is not a length of time
inline void checkLength(int code, const std::string & text, const char * form)
{
	if (code == 0x03)
		throw DatetimeError("\"" + text + "\" is not a length of time that can be read.  Use a form such as " + form + ".", ErrorCode::Unreadable);
}

inline int status(const c::UTCDatetime & v) { return v.taiInit; }
inline int status(const c::LocalDatetime & v) { return v.ldtInit; }
inline int status(const c::LocalCalCoordsDT & v) { return v.lccInit; }
inline int status(const c::CalCoords & v) { return v.ccInit; }
inline int status(const c::DateCoords & v) { return v.dateInit; }
template <class C> C valid(const C & value)
{
	if (status(value) != 0) raise(status(value));
	return value;
}
inline c::TAIRelDatetime valid(const c::TAIRelDatetime & value)
{
	if (value.relInit != 0) raiseRelative(value.relInit);
	return value;
}
inline c::RelCalCoords valid(const c::RelCalCoords & value)
{
	if (value.rccInit == 0x40) throw DatetimeError("Invalid end of month convention");
	if (value.rccInit != 0) raiseRelative(value.rccInit);
	return value;
}
inline c::UTCOffset valid(const c::UTCOffset & value)
{
	if (value.uOffInit != 0) throw DatetimeError(report(c::reportUTCOffsetConstructionError, value.uOffInit));
	return value;
}

// Keep a value within the range of a C type.  The limits are never valid, so the C library reports an error for
//	anything outside of the range, instead of discarding the leading digits.
inline std::uint8_t byte(std::int64_t value) { return static_cast<std::uint8_t>(value < 0 || value > 255 ? 255 : value); }
inline std::int8_t signedByte(std::int64_t value)
{
	return static_cast<std::int8_t>(value < -128 ? -128 : value > 127 ? 127 : value);
}
inline std::uint32_t fraction(std::int64_t value) { return static_cast<std::uint32_t>(value < 0 || value > billion ? billion : value); }
inline std::uint32_t calendar(Calendar value) // 3 is not a calendar
{
	return static_cast<std::uint32_t>(value) < billion ? static_cast<std::uint32_t>(value) : 3;
}
inline std::uint32_t checkedCalendar(Calendar value)
{
	std::uint32_t number = calendar(value);
	if (!c::isValidCalendar(number)) raise(ErrorCode::Calendar);
	return number;
}
// A year is split into gigayears and years, which have the same sign
inline std::int8_t gigayear(std::int64_t year) { return signedByte(year / billion); }
inline std::int32_t yearOfGigayear(std::int64_t year) { return static_cast<std::int32_t>(year % billion); }
inline double finite(double value)
{
	if (!std::isfinite(value)) throw DatetimeError("The number must be finite");
	return value;
}
inline std::string clean(std::string text, bool removeZone = false)
{
	// Calendar values have no time zone, so remove the one that the C library adds
	if (removeZone)
		for (const char * zone : { " UTC", " Universal" })
		{
			std::size_t at = text.find(zone);
			if (at != std::string::npos) text.erase(at, std::strlen(zone));
		}
	return text;
}
inline void hashCombine(std::size_t & seed, std::uint64_t value)
{
	seed ^= std::hash<std::uint64_t>()(value) + 0x9e3779b9 + (seed << 6) + (seed >> 2);
}
inline std::size_t hashTicks(const c::Ticks & ticks)
{
	std::size_t seed = 0;
	hashCombine(seed, ticks.seconds);
	hashCombine(seed, ticks.attoseconds);
	return seed;
}
// Integer arithmetic that reports a result that is too large
inline std::int64_t add(std::int64_t a, std::int64_t b)
{
	if (b > 0 ? a > (std::numeric_limits<std::int64_t>::max)() - b : a < (std::numeric_limits<std::int64_t>::min)() - b)
		raiseRelative(1);
	return a + b;
}
inline std::int64_t multiply(std::int64_t a, std::int64_t positive)
{
	if (a > (std::numeric_limits<std::int64_t>::max)() / positive || a < (std::numeric_limits<std::int64_t>::min)() / positive)
		raiseRelative(1);
	return a * positive;
}
inline std::uint64_t absolute(std::int64_t value) { return value < 0 ? 0 - static_cast<std::uint64_t>(value) : static_cast<std::uint64_t>(value); }
} // namespace detail

// The fields of a date and time.  E.g., { 2019, 7, 23, 10, 30 }.  0 is 1 BCE, and -1 is 2 BCE.
struct Fields {
	std::int64_t year;
	std::int64_t month = 1, day = 1, hour = 0, minute = 0, second = 0, nanosecond = 0, attosecond = 0;
};

// The options of a date and time.  E.g., Options().precision(Precision::Minute, 5).calendar(Calendar::Britain)
class Options {
public:
	Options & precision(Precision unit, int uncertainty = 0)
	{
		precision_ = static_cast<int>(unit);
		uncertainty_ = uncertainty;
		return *this;
	}
	Options & calendar(Calendar value) { calendar_ = value; return *this; }
	Options & futureAdjust(FutureAdjust value) { futureAdjust_ = value; return *this; }
	// These are only used for local times
	Options & occurrence(Occurrence value) { occurrence_ = value; return *this; }
	Options & frame(Frame value) { frame_ = value; return *this; }

	std::int8_t cPrecision() const { return detail::signedByte(precision_); }
	std::int8_t cUncertainty() const { return detail::signedByte(uncertainty_); }
	std::uint32_t cCalendar() const { return detail::calendar(calendar_); }
	std::uint8_t cFutureAdjust() const { return detail::byte(static_cast<int>(futureAdjust_)); }
	std::uint8_t cOccurrence() const { return detail::byte(static_cast<int>(occurrence_)); }
	std::uint8_t cFrame() const { return detail::byte(static_cast<int>(frame_)); }
private:
	int precision_ = 99, uncertainty_ = 0;
	Calendar calendar_ = Calendar::Gregorian;
	FutureAdjust futureAdjust_ = FutureAdjust::KeepTime;
	Occurrence occurrence_ = Occurrence::None;
	Frame frame_ = Frame::Wall;
};

// Uncertain numbers ---------------------------------------------------------------------------------------------

// A number with an uncertainty.  The precision is the unit, such as 0.1, and the uncertainty is a number of units.
//	If neither is given, a whole number is exact, and any other has the uncertainty of a double, about 16 digits.
class UncertainDouble {
public:
	UncertainDouble(double value, double precision = 0, double uncertainty = 0)
		: c_(c::createUncertainDouble(detail::finite(value), detail::finite(precision), detail::finite(uncertainty))) {}
	template <class C, class = detail::OnlyFor<C, c::UncertainDouble>> explicit UncertainDouble(const C & value) : c_(value) {}
	double value() const { return c_.value; }
	double precision() const { return c_.precision; }
	double uncertainty() const { return c_.uncertainty; }
	double error() const { return c_.precision * c_.uncertainty; } // The uncertainty as a number
	std::string str() const { return detail::clean(c::asStringUncertainDouble(c_)); }
	const c::UncertainDouble & native() const { return c_; }
#define ULTIMATE_DATETIME_X(name) bool name(const UncertainDouble & other) const { return c::name##UncertainDoubles(c_, other.c_) != 0; }
	ULTIMATE_DATETIME_COMPARISONS(ULTIMATE_DATETIME_X)
#undef ULTIMATE_DATETIME_X
	UncertainDouble operator-() const { return UncertainDouble(c::negateUncertainDouble(c_)); }
	friend UncertainDouble operator+(const UncertainDouble & a, const UncertainDouble & b) { return UncertainDouble(c::addUncertainDoubles(a.c_, b.c_)); }
	friend UncertainDouble operator-(const UncertainDouble & a, const UncertainDouble & b) { return UncertainDouble(c::subtractUncertainDoubles(a.c_, b.c_)); }
	friend UncertainDouble operator*(const UncertainDouble & a, const UncertainDouble & b) { return UncertainDouble(c::multiplyUncertainDoubles(a.c_, b.c_)); }
	friend UncertainDouble operator/(const UncertainDouble & a, const UncertainDouble & b)
	{
		if (b.value() == 0) throw DatetimeError("Division by zero");
		return UncertainDouble(c::divideUncertainDoubles(a.c_, b.c_));
	}
private:
	c::UncertainDouble c_;
};

// Lengths of time -----------------------------------------------------------------------------------------------

// An exact length of time.  A day is always 86,400 seconds.
class TAIRelDatetime {
public:
	// The parts can be negative and any size, and are added together
	struct Parts { std::int64_t days = 0, hours = 0, minutes = 0, seconds = 0, nanoseconds = 0, attoseconds = 0; };

	TAIRelDatetime() : TAIRelDatetime(Parts{}) {}
	explicit TAIRelDatetime(const Parts & p, Precision precision = Precision::Exact, int uncertainty = 0)
	{
		using namespace detail;
		std::int64_t seconds = add(multiply(add(multiply(add(multiply(p.days, 24), p.hours), 60), p.minutes), 60), p.seconds);
		std::int64_t nano = add(p.nanoseconds, p.attoseconds / billion), atto = p.attoseconds % billion;
		seconds = add(seconds, nano / billion);
		nano %= billion;
		// Give all of the parts the same sign
		std::int64_t sign = seconds != 0 ? seconds : nano != 0 ? nano : atto;
		if (sign > 0)
		{
			if (atto < 0) { atto += billion; nano--; }
			if (nano < 0) { nano += billion; seconds--; }
		}
		else if (sign < 0)
		{
			if (atto > 0) { atto -= billion; nano++; }
			if (nano > 0) { nano -= billion; seconds++; }
		}
		std::uint64_t whole = absolute(seconds), days = whole / 86400, rest = whole % 86400;
		if (days >= 65536 * static_cast<std::uint64_t>(billion)) raiseRelative(1);
		c_ = valid(c::createTAIRelDatetime(static_cast<std::uint16_t>(days / billion), static_cast<std::uint32_t>(days % billion),
			static_cast<std::uint8_t>(rest / 3600), static_cast<std::uint8_t>(rest / 60 % 60), static_cast<std::uint8_t>(rest % 60),
			static_cast<std::uint32_t>(absolute(nano)), static_cast<std::uint32_t>(absolute(atto)), sign < 0,
			signedByte(static_cast<int>(precision)), signedByte(uncertainty)));
	}
	template <class C, class = detail::OnlyFor<C, c::TAIRelDatetime>> explicit TAIRelDatetime(const C & value) : c_(detail::valid(value)) {}

	static TAIRelDatetime days(std::int64_t n) { Parts p; p.days = n; return TAIRelDatetime(p); }
	static TAIRelDatetime hours(std::int64_t n) { Parts p; p.hours = n; return TAIRelDatetime(p); }
	static TAIRelDatetime minutes(std::int64_t n) { Parts p; p.minutes = n; return TAIRelDatetime(p); }
	static TAIRelDatetime seconds(std::int64_t n) { Parts p; p.seconds = n; return TAIRelDatetime(p); }
	static TAIRelDatetime nanoseconds(std::int64_t n) { Parts p; p.nanoseconds = n; return TAIRelDatetime(p); }
	// Read a length of time, such as "3d 4h +/- 5 minutes", "90 min", "10:30:00", or "P3DT4H" from ISO 8601, or what str() writes.
	//	Without an uncertainty it is exact.  For months and years, use RelCalCoords.
	static TAIRelDatetime fromText(const std::string & text)
	{
		c::TAIRelDatetime value = c::readTAIRelDatetime(detail::wholeText(text));
		detail::checkLength(value.relInit, text, "3d 4h +/- 5 minutes, or 90 min.  Months and years need a RelCalCoords");
		return TAIRelDatetime(value);
	}
	// Numbers with a fraction.  If the precision is not given, the uncertainty is that of a double, about 16 digits.
	static TAIRelDatetime fromSeconds(double n, Precision precision = Precision::Exact, int uncertainty = 0)
	{
		return TAIRelDatetime(c::createTAIRelDatetimeFromSecondFrac(detail::finite(n),
			detail::signedByte(static_cast<int>(precision)), detail::signedByte(uncertainty)));
	}
	static TAIRelDatetime fromDays(double n, Precision precision = Precision::Exact, int uncertainty = 0)
	{
		return TAIRelDatetime(c::createTAIRelDatetimeFromDayFrac(detail::finite(n),
			detail::signedByte(static_cast<int>(precision)), detail::signedByte(uncertainty)));
	}
	template <class Rep, class Period> static TAIRelDatetime fromDuration(std::chrono::duration<Rep, Period> length)
	{
		auto whole = std::chrono::duration_cast<std::chrono::seconds>(length);
		Parts p;
		p.seconds = whole.count();
		p.nanoseconds = std::chrono::duration_cast<std::chrono::nanoseconds>(length - whole).count();
		return TAIRelDatetime(p);
	}

	bool isNegative() const { return c_.relTicks.attoseconds >= detail::quintillion; }
	std::uint64_t wholeSeconds() const { return c_.relTicks.seconds; } // Of the absolute value
	std::uint64_t attosecondsOfSecond() const { return c_.relTicks.attoseconds % detail::quintillion; } // Of the absolute value
	double totalSeconds() const { return c::doubleSecondsRelDatetime(c_); }
	std::chrono::nanoseconds toDuration() const
	{
		if (wholeSeconds() > 9223372035u) throw DateRangeError("The length is too long for nanoseconds");
		std::int64_t n = static_cast<std::int64_t>(wholeSeconds()) * detail::billion + static_cast<std::int64_t>(attosecondsOfSecond() / 1000000000);
		return std::chrono::nanoseconds(isNegative() ? -n : n);
	}
	Precision precision() const { return static_cast<Precision>(c_.precision); }
	int uncertainty() const { return c_.uncertainty; } // Units of the precision.  Negative is the next smaller unit.
	double uncertaintySeconds() const { return c::secondsUncertainty(c_.uncertainty, c_.precision, 1); }
	std::string str() const { char s[130]; return detail::clean(c::asStringTAIRelDatetime(c_, s)); }
	const c::TAIRelDatetime & native() const { return c_; }

	TAIRelDatetime operator-() const { return TAIRelDatetime(c::negateRelDatetime(c_)); }
	TAIRelDatetime abs() const { return isNegative() ? -*this : *this; }
	friend TAIRelDatetime operator+(const TAIRelDatetime & a, const TAIRelDatetime & b) { return TAIRelDatetime(c::addRelDatetimes(a.c_, b.c_)); }
	friend TAIRelDatetime operator-(const TAIRelDatetime & a, const TAIRelDatetime & b) { return TAIRelDatetime(c::subtractRelDatetimes(a.c_, b.c_)); }
	template <class N, class = typename std::enable_if<std::is_integral<N>::value>::type>
	friend TAIRelDatetime operator*(N n, const TAIRelDatetime & a)
	{
		if (static_cast<long double>(n) > 2147483647.L || static_cast<long double>(n) < -2147483647.L)
			throw DatetimeError("A length of time can be multiplied by an integer from -2147483647 to 2147483647");
		return TAIRelDatetime(c::intMultRelDatetime(static_cast<std::int32_t>(n), a.c_));
	}
	template <class N, class = typename std::enable_if<std::is_integral<N>::value>::type>
	friend TAIRelDatetime operator*(const TAIRelDatetime & a, N n) { return n * a; }
	friend TAIRelDatetime operator*(const UncertainDouble & n, const TAIRelDatetime & a) { return TAIRelDatetime(c::doubleMultRelDatetime(n.native(), a.c_)); }
	friend TAIRelDatetime operator*(const TAIRelDatetime & a, const UncertainDouble & n) { return n * a; }
	friend TAIRelDatetime operator*(double n, const TAIRelDatetime & a) { return UncertainDouble(n) * a; }
	friend TAIRelDatetime operator*(const TAIRelDatetime & a, double n) { return UncertainDouble(n) * a; }
	friend TAIRelDatetime operator/(const TAIRelDatetime & a, const UncertainDouble & n) { return a * (UncertainDouble(1) / n); }
	friend TAIRelDatetime operator/(const TAIRelDatetime & a, double n) { return a / UncertainDouble(n); }
	friend UncertainDouble operator/(const TAIRelDatetime & a, const TAIRelDatetime & b)
	{
		if (b.wholeSeconds() == 0 && b.attosecondsOfSecond() == 0) throw DatetimeError("Division by a length of time of zero");
		return UncertainDouble(c::ratioRelDatetimes(a.c_, b.c_));
	}
	// The same length and uncertainty.  The other comparisons ignore uncertainty.
	friend bool operator==(const TAIRelDatetime & a, const TAIRelDatetime & b)
	{
		return c::isEqualRelDatetimes(a.c_, b.c_) && a.uncertaintySeconds() == b.uncertaintySeconds();
	}
	friend bool operator<(const TAIRelDatetime & a, const TAIRelDatetime & b) { return c::isLessRelDatetimes(a.c_, b.c_) != 0; }
	friend bool operator<=(const TAIRelDatetime & a, const TAIRelDatetime & b) { return c::isLessOrEqualRelDatetimes(a.c_, b.c_) != 0; }
private:
	c::TAIRelDatetime c_;
};

// A period on a calendar, such as 1 year and 2 months.  Its length depends on where it starts.
class RelCalCoords {
public:
	// The parts can be any size, but cannot have different signs.  Days do not become months.
	struct Parts { std::int64_t years = 0, months = 0, days = 0, hours = 0, minutes = 0, seconds = 0, nanoseconds = 0, attoseconds = 0; };

	RelCalCoords() : RelCalCoords(Parts{}) {}
	explicit RelCalCoords(const Parts & p, EndOfMonth endOfMonth = EndOfMonth::LDOM, Precision precision = Precision::Exact,
		int uncertainty = 0)
	{
		using namespace detail;
		const std::int64_t parts[] = { p.years, p.months, p.days, p.hours, p.minutes, p.seconds, p.nanoseconds, p.attoseconds };
		bool negative = false, positive = false;
		for (std::int64_t part : parts) (part < 0 ? negative : positive) |= (part != 0);
		if (negative && positive) throw DatetimeError("The parts of a RelCalCoords cannot have different signs");
		std::uint64_t v[8];
		for (int i = 0; i < 8; i++) v[i] = absolute(parts[i]);
		const std::uint64_t giga = static_cast<std::uint64_t>(billion);
		// Carry the smaller parts.  None of these sums can overflow.
		v[6] += v[7] / giga; v[7] %= giga;
		std::uint64_t seconds = v[5] % 86400 + v[6] / giga % 86400 + v[4] % 1440 * 60 + v[3] % 24 * 3600;
		std::uint64_t days = v[5] / 86400 + v[6] / giga / 86400 + v[4] / 1440 + v[3] / 24 + seconds / 86400;
		std::uint64_t years = v[1] / 12;
		if (v[0] >= 256 * giga || years >= 256 * giga || v[2] >= 4294967295u || days >= 4294967295u) raiseRelative(1);
		years += v[0];
		days += v[2];
		if (years >= 256 * giga || days >= 4294967295u) raiseRelative(1);
		c_ = valid(c::createRelCalCoords(static_cast<std::uint8_t>(years / giga), static_cast<std::uint32_t>(years % giga),
			static_cast<std::uint32_t>(v[1] % 12), static_cast<std::uint32_t>(days), 0, 0, static_cast<std::uint32_t>(seconds % 86400),
			static_cast<std::uint32_t>(v[6] % giga), static_cast<std::uint32_t>(v[7]), negative,
			signedByte(static_cast<int>(precision)), signedByte(uncertainty), byte(static_cast<int>(endOfMonth))));
	}
	template <class C, class = detail::OnlyFor<C, c::RelCalCoords>> explicit RelCalCoords(const C & value) : c_(detail::valid(value)) {}

	// Read a period on the calendar, such as "1 year 2 months", or "P1Y2M" from ISO 8601, or what str() writes
	static RelCalCoords fromText(const std::string & text)
	{
		c::RelCalCoords value = c::readRelCalCoords(detail::wholeText(text));
		detail::checkLength(value.rccInit, text, "1 year 2 months, or 3 days 4h");
		return RelCalCoords(value);
	}
	static RelCalCoords ofYears(std::int64_t n) { Parts p; p.years = n; return RelCalCoords(p); }
	static RelCalCoords ofMonths(std::int64_t n, EndOfMonth endOfMonth = EndOfMonth::LDOM) { Parts p; p.months = n; return RelCalCoords(p, endOfMonth); }
	static RelCalCoords ofDays(std::int64_t n) { Parts p; p.days = n; return RelCalCoords(p); }

	std::int64_t years() const { return part(c_.gigayears * detail::billion + c_.years); }
	std::int64_t months() const { return part(c_.months); }
	std::int64_t days() const { return part(c_.days); }
	std::int64_t hours() const { return part(c_.hours); }
	std::int64_t minutes() const { return part(c_.minutes); }
	std::int64_t seconds() const { return part(c_.seconds); }
	std::int64_t nanoseconds() const { return part(c_.nanoseconds); }
	std::int64_t attoseconds() const { return part(c_.attoseconds); }
	Precision precision() const { return static_cast<Precision>(c_.precision); }
	int uncertainty() const { return c_.uncertainty; }
	EndOfMonth endOfMonth() const { return static_cast<EndOfMonth>(c_.endOfMonth); }
	std::string str() const { char s[160]; return detail::clean(c::asStringRelCalCoords(c_, s)); }
	const c::RelCalCoords & native() const { return c_; }
	RelCalCoords operator-() const { return RelCalCoords(c::negateRelCalCoords(c_)); }
	friend bool operator==(const RelCalCoords & a, const RelCalCoords & b)
	{
		return a.years() == b.years() && a.months() == b.months() && a.days() == b.days() && a.hours() == b.hours() &&
			a.minutes() == b.minutes() && a.seconds() == b.seconds() && a.nanoseconds() == b.nanoseconds() &&
			a.attoseconds() == b.attoseconds() && a.c_.precision == b.c_.precision &&
			a.c_.uncertainty == b.c_.uncertainty && a.c_.endOfMonth == b.c_.endOfMonth;
	}
private:
	std::int64_t part(std::int64_t value) const { return c_.isNegative ? -value : value; }
	c::RelCalCoords c_;
};

// The difference between two frames of reference.  The kind is "u-s" for universal to standard time, "s-w" for
//	standard to wall time, "u-w" for universal to wall time, or one of these in the opposite direction, such as "s-u".
class UTCOffset {
public:
	explicit UTCOffset(int hours, int minutes = 0, int seconds = 0, int hundredths = 0, const std::string & kind = "u-s")
	{
		bool negative = hours < 0 || minutes < 0 || seconds < 0 || hundredths < 0;
		if (negative && (hours > 0 || minutes > 0 || seconds > 0 || hundredths > 0))
			throw DatetimeError("The parts of a UTCOffset cannot have different signs");
		std::int64_t h = negative ? -static_cast<std::int64_t>(hours) : hours, sign = negative ? -1 : 1;
		std::string type = kind;
		c_ = detail::valid(c::createUTCOffset(negative, detail::byte(h / 24), detail::byte(h % 24), detail::byte(sign * minutes),
			detail::byte(sign * seconds), detail::byte(sign * hundredths), &type[0]));
	}
	template <class C, class = detail::OnlyFor<C, c::UTCOffset>> explicit UTCOffset(const C & value) : c_(detail::valid(value)) {}
	std::string kind() const { std::string s = str(); return s.substr(s.size() - 3); }
	double totalSeconds() const
	{
		double total = ((c_.days * 24 + c_.hours) * 60 + c_.minutes) * 60 + c_.seconds + c_.hundredths / 100.;
		return c_.isNegative ? -total : total;
	}
	std::string str() const { return c::asStringUTCOffset(c_); }
	const c::UTCOffset & native() const { return c_; }
	UTCOffset operator-() const { return UTCOffset(c::negateUTCOffset(c_)); }
	friend UTCOffset operator+(const UTCOffset & a, const UTCOffset & b) { return UTCOffset(c::addUTCOffsets(a.c_, b.c_)); }
	friend UTCOffset operator-(const UTCOffset & a, const UTCOffset & b) { return UTCOffset(c::subtractUTCOffsets(a.c_, b.c_)); }
	friend bool operator==(const UTCOffset & a, const UTCOffset & b) { return a.str() == b.str(); }
private:
	c::UTCOffset c_;
};

// Dates on a calendar -------------------------------------------------------------------------------------------

class DateCoords {
public:
	DateCoords(std::int64_t year, std::int64_t month, std::int64_t day, Calendar calendar = Calendar::Gregorian)
		: c_(detail::valid(c::createDateCoords(detail::gigayear(year), detail::yearOfGigayear(year), detail::byte(month),
			detail::byte(day), detail::calendar(calendar)))) {}
	template <class C, class = detail::OnlyFor<C, c::DateCoords>> explicit DateCoords(const C & value) : c_(detail::valid(value)) {}
	static DateCoords fromDayOfYear(std::int64_t year, int dayOfYear, Calendar calendar = Calendar::Gregorian)
	{
		return DateCoords(c::createDateCoordsFromDayOfYear(detail::gigayear(year), detail::yearOfGigayear(year),
			static_cast<std::uint32_t>(dayOfYear < 0 ? 0 : dayOfYear), detail::calendar(calendar)));
	}
	// Find a date such as the 4th Thursday in November.  The week is 1 to 5, or LastWeek.  after is the earliest day
	//	of the month to consider.
	static DateCoords fromWeekdayRule(std::int64_t year, int month, int week, Weekday weekday, int after = 1,
		Calendar calendar = Calendar::Gregorian)
	{
		return DateCoords(c::createDateCoordsFromWeekdayRule(detail::gigayear(year), detail::yearOfGigayear(year),
			detail::byte(month), detail::byte(after), detail::byte(week), detail::byte(static_cast<int>(weekday)),
			detail::calendar(calendar)));
	}
	std::int64_t year() const { return c_.gigayear * detail::billion + c_.year; }
	int month() const { return c_.month; }
	int day() const { return c_.dayOfMonth; }
	Calendar calendar() const { return static_cast<Calendar>(c_.calendar % detail::billion); }
	Weekday dayOfWeek() const { return static_cast<Weekday>(c::dayOfTheWeek(c_)); }
	int dayOfYear() const { return static_cast<int>(c::dayOfYearFromDate(c_)); }
	DateCoords toCalendar(Calendar calendar) const { return DateCoords(c::convertToCalendar(c_, detail::checkedCalendar(calendar))); }
	DateCoords toGregorian() const { return toCalendar(Calendar::Gregorian); }
	DateCoords toJulian() const { return toCalendar(Calendar::Julian); }
	std::string str() const
	{
		char s[130];
		std::string text = detail::clean(c::asStringDateCoords(c_, s), true);
		const std::string midnight = " 00:00:00.000000000 000000000";
		return text.erase(text.find(midnight), midnight.size());
	}
	const c::DateCoords & native() const { return c_; }
	// The same day, even if the calendars are different
	friend bool operator==(const DateCoords & a, const DateCoords & b) { return c::isEqualDateCoords(a.c_, b.c_) != 0; }
	friend bool operator<(const DateCoords & a, const DateCoords & b) { return c::isLessDateCoords(a.c_, b.c_) != 0; }
	friend bool operator<=(const DateCoords & a, const DateCoords & b) { return c::isLessOrEqualDateCoords(a.c_, b.c_) != 0; }
private:
	c::DateCoords c_;
};

// A date and time on a calendar, with no time zone
class CalCoords {
public:
	explicit CalCoords(const Fields & f, Calendar calendar = Calendar::Gregorian)
		: c_(detail::valid(c::createCalCoords(detail::gigayear(f.year), detail::yearOfGigayear(f.year), detail::byte(f.month),
			detail::byte(f.day), detail::byte(f.hour), detail::byte(f.minute), detail::byte(f.second),
			detail::fraction(f.nanosecond), detail::fraction(f.attosecond), detail::calendar(calendar)))) {}
	template <class C, class = detail::OnlyFor<C, c::CalCoords>> explicit CalCoords(const C & value) : c_(detail::valid(value)) {}
	DateCoords date() const { return DateCoords(c_.date); }
	std::int64_t year() const { return date().year(); }
	int month() const { return c_.date.month; }
	int day() const { return c_.date.dayOfMonth; }
	int hour() const { return c_.time.hour; }
	int minute() const { return c_.time.minute; }
	int second() const { return c_.time.second; }
	int nanosecond() const { return static_cast<int>(c_.time.nanosecond); }
	int attosecond() const { return static_cast<int>(c_.time.attosecond); }
	Calendar calendar() const { return date().calendar(); }
	CalCoords toCalendar(Calendar calendar) const { return CalCoords(c::convertCalToCalendar(c_, detail::checkedCalendar(calendar))); }
	CalCoords toGregorian() const { return toCalendar(Calendar::Gregorian); }
	CalCoords toJulian() const { return toCalendar(Calendar::Julian); }
	std::string str() const { char s[130]; return detail::clean(c::asStringCalCoords(c_, s), true); }
	const c::CalCoords & native() const { return c_; }
	friend CalCoords operator+(const CalCoords & a, const RelCalCoords & b) { return CalCoords(c::addRelCalToCalCoords(a.c_, b.native())); }
	friend CalCoords operator+(const RelCalCoords & a, const CalCoords & b) { return b + a; }
	friend CalCoords operator-(const CalCoords & a, const RelCalCoords & b) { return CalCoords(c::subtractRelCalFromCalCoords(a.c_, b.native())); }
	friend RelCalCoords operator-(const CalCoords & a, const CalCoords & b) { return RelCalCoords(c::diffCalCoords(a.c_, b.c_)); }
	friend CalCoords operator+(const CalCoords & a, const UTCOffset & b) { return CalCoords(c::offsetCalCoords(a.c_, b.native())); }
	friend bool operator==(const CalCoords & a, const CalCoords & b) { return c::isEqualCalCoords(a.c_, b.c_) != 0; }
	friend bool operator<(const CalCoords & a, const CalCoords & b) { return c::isLessCalCoords(a.c_, b.c_) != 0; }
	friend bool operator<=(const CalCoords & a, const CalCoords & b) { return c::isLessOrEqualCalCoords(a.c_, b.c_) != 0; }
private:
	c::CalCoords c_;
};

// Dates and times -----------------------------------------------------------------------------------------------

class LocalDatetime;
class LocalCalCoordsDT;

// The week since 6 January 1980, which does not return to 0 after 1,024, and the seconds of the week
struct GPSTime {
	std::int64_t week;
	double seconds;
};

// An instant in UTC, with a precision and an uncertainty.  It is stored on the Gregorian calendar.
class UTCDatetime {
public:
	explicit UTCDatetime(const Fields & f, const Options & o = Options())
		: c_(detail::valid(c::createUTCDatetime(detail::gigayear(f.year), detail::yearOfGigayear(f.year), detail::byte(f.month),
			detail::byte(f.day), detail::byte(f.hour), detail::byte(f.minute), detail::byte(f.second),
			detail::fraction(f.nanosecond), detail::fraction(f.attosecond), o.cPrecision(), o.cUncertainty(),
			o.cCalendar(), o.cFutureAdjust()))) {}
	explicit UTCDatetime(const CalCoords & value, const Options & o = Options())
		: c_(detail::valid(c::createUTCDatetimeFromCalCoords(value.native(), o.cPrecision(), o.cUncertainty(), o.cFutureAdjust()))) {}
	template <class C, class = detail::OnlyFor<C, c::UTCDatetime>> explicit UTCDatetime(const C & value) : c_(detail::valid(value)) {}
	// Read text, such as "2019-03-04 10:00 +/- 5 minutes", or what str() and toIso() write.  20190304, 2019-03-04 and 4-Mar-2019 are
	//	clear.  Avoid 03/04/2019, which is 4 March, as in the US, and 03.04.2019, which is 3 April, as in the UK.
	//	Without an uncertainty, the digits are the precision: 20190304 is the whole day.
	static UTCDatetime fromText(const std::string & text, FutureAdjust futureAdjust = FutureAdjust::KeepTime)
	{
		c::UTCDatetime value = c::readUTCDatetime(detail::wholeText(text), detail::byte(static_cast<int>(futureAdjust)));
		if (value.taiInit != 0) detail::raiseReading(value.taiInit, text);
		return UTCDatetime(value);
	}
	// A fraction of a day.  E.g., 0.75 is 18:00.
	static UTCDatetime fromDayFraction(std::int64_t year, int month, int day, double fraction, const Options & o = Options())
	{
		return UTCDatetime(c::createUTCDatetimeFromDayFrac(detail::gigayear(year), detail::yearOfGigayear(year), detail::byte(month),
			detail::byte(day), detail::finite(fraction), o.cPrecision(), o.cUncertainty(), o.cCalendar(), o.cFutureAdjust()));
	}
	static UTCDatetime fromSecondFraction(std::int64_t year, int month, int day, int hour, int minute, double seconds,
		const Options & o = Options())
	{
		return UTCDatetime(c::createUTCDatetimeFromSecondFrac(detail::gigayear(year), detail::yearOfGigayear(year), detail::byte(month),
			detail::byte(day), detail::byte(hour), detail::byte(minute), detail::finite(seconds), o.cPrecision(),
			o.cUncertainty(), o.cCalendar(), o.cFutureAdjust()));
	}
	// Seconds and attoseconds of International Atomic Time since the Big Bang, as given by tai()
	static UTCDatetime fromTai(c::Ticks ticks, const Options & o = Options())
	{
		return UTCDatetime(c::deriveUTCDatetime(ticks, o.cPrecision(), o.cUncertainty(), o.cFutureAdjust()));
	}
	// A Unix time, which is the number of seconds since 1970 in UTC without leap seconds.  The unit can also be Precision::Millisecond,
	//	Microsecond or Nanosecond.
	static UTCDatetime fromUnix(std::int64_t value, Precision unit = Precision::Second, const Options & o = Options())
	{
		std::int64_t perSecond = unixUnits(unit), seconds = value / perSecond, rest = value % perSecond;
		if (rest < 0) { rest += perSecond; seconds--; }
		return UTCDatetime(c::createUTCDatetimeFromUnixTime(seconds, static_cast<std::uint32_t>(rest * (detail::billion / perSecond)), 0,
			o.cPrecision(), o.cUncertainty(), o.cFutureAdjust()));
	}
	std::int64_t toUnix(Precision unit = Precision::Second) const // Rounded down
	{
		std::int64_t perSecond = unixUnits(unit);
		c::UnixTime value = c::unixTimeOfUTCDatetime(c_);
		if (value.seconds > (std::numeric_limits<std::int64_t>::max)() / perSecond - 1 || value.seconds < (std::numeric_limits<std::int64_t>::min)() / perSecond + 1)
			throw DateRangeError("This Unix time does not fit in 64 bits.  Use a larger unit.");
		return value.seconds * perSecond + value.nanosecond / (detail::billion / perSecond);
	}
	// A Julian date in UTC, as astronomers use, such as 2451545.0 for noon on 1 January 2000.  A double has room for about 0.00004
	//	seconds, so it is rounded to the nearest millisecond.  In two parts, such as (2451545, 0.25), it is to the nearest nanosecond.
	static UTCDatetime fromJulianDate(double date, const Options & o = Options())
	{
		double day = std::floor(detail::finite(date));
		if (std::fabs(day) > 1e14) detail::raise(day < 0 ? ErrorCode::BeforeBigBang : ErrorCode::AfterLastDate);
		return fromJulianDate(static_cast<std::int64_t>(day), std::floor((date - day) * 86400000. + 0.5) / 86400000., o);
	}
	static UTCDatetime fromJulianDate(std::int64_t day, double fraction, const Options & o = Options())
	{
		return UTCDatetime(c::createUTCDatetimeFromJulianDate(day, detail::finite(fraction), o.cPrecision(), o.cUncertainty(), o.cFutureAdjust()));
	}
	double toJulianDate() const
	{
		c::JulianDate value = c::julianDateOfUTCDatetime(c_);
		return static_cast<double>(value.day) + value.fraction;
	}
	// A GPS time.  A receiver can give a week that returned to 0, to which you must add 1,024 or 2,048.  The seconds are rounded to
	//	the nearest nanosecond, and can be from any week.
	static UTCDatetime fromGps(std::int64_t week, double seconds = 0, const Options & o = Options())
	{
		double weeks = std::floor(detail::finite(seconds) / 604800.);
		if (std::fabs(weeks) > 1e12 || week > 1000000000000000 || week < -1000000000000000) detail::raise(ErrorCode::AfterLastDate);
		std::int64_t nano = static_cast<std::int64_t>(std::floor((seconds - weeks * 604800.) * 1e9 + 0.5)), second = nano / detail::billion;
		return UTCDatetime(c::createUTCDatetimeFromGPSTime(week + static_cast<std::int64_t>(weeks) + second / 604800,
			static_cast<std::uint32_t>(second % 604800), static_cast<std::uint32_t>(nano % detail::billion), 0, o.cPrecision(), o.cUncertainty(), o.cFutureAdjust()));
	}
	GPSTime toGps() const
	{
		c::GPSTime value = c::gpsTimeOfUTCDatetime(c_);
		return { value.week, value.second + (value.nanosecond + value.attosecond / 1e9) / 1e9 };
	}
	static UTCDatetime fromTimePoint(std::chrono::system_clock::time_point time, const Options & o = Options())
	{
		using namespace std::chrono;
		std::int64_t total = duration_cast<seconds>(time.time_since_epoch()).count();
		std::int64_t nano = duration_cast<nanoseconds>(time.time_since_epoch() - seconds(total)).count();
		if (nano < 0) { nano += detail::billion; total--; }
		std::int64_t days = total / 86400, second = total % 86400;
		if (second < 0) { second += 86400; days--; }
		// This clock has no leap seconds, so add days and the time of day separately
		CalCoords day = CalCoords({ 1970 }) + RelCalCoords::ofDays(days);
		return UTCDatetime({ day.year(), day.month(), day.day(), second / 3600, second / 60 % 60, second % 60, nano }, o);
	}
	static UTCDatetime now(Precision precision = Precision::Microsecond, int uncertainty = 0)
	{
		return fromTimePoint(std::chrono::system_clock::now(), Options().precision(precision, uncertainty));
	}
	std::chrono::system_clock::time_point toTimePoint() const
	{
		using namespace std::chrono;
		if (second() == 60) throw DatetimeError("The system clock cannot represent a leap second");
		if (year() < 1678 || year() > 2261) throw DateRangeError("The system clock can only represent 1678 to 2261");
		std::int64_t days = 0;
		for (std::int64_t y = year() < 1970 ? year() : 1970, end = year() < 1970 ? 1970 : year(); y < end; y++)
			days += y % 4 == 0 && (y % 100 != 0 || y % 400 == 0) ? 366 : 365;
		days = (year() < 1970 ? -days : days) + calCoords().date().dayOfYear() - 1;
		return system_clock::time_point(duration_cast<system_clock::duration>(
			seconds(days * 86400 + hour() * 3600 + minute() * 60 + second()) + nanoseconds(nanosecond())));
	}

	std::int64_t year() const { return c_.gigayear * detail::billion + c_.year; }
	int month() const { return c_.month; }
	int day() const { return c_.dayOfMonth; }
	int hour() const { return c_.hour; }
	int minute() const { return c_.minute; }
	int second() const { return c_.second; } // 60 for a leap second
	int nanosecond() const { return static_cast<int>(c::getUTCNanosecond(c_)); }
	int attosecond() const { return static_cast<int>(c::getUTCAttosecond(c_)); }
	Precision precision() const { return static_cast<Precision>(c_.precision); }
	int uncertainty() const { return c_.uncertainty; } // Units of the precision.  Negative is the next smaller unit.
	double uncertaintySeconds() const { return c::secondsUncertainty(c_.uncertainty, c_.precision, 0); }
	FutureAdjust futureAdjust() const { return static_cast<FutureAdjust>(c_.futureAdjust); }
	c::Ticks tai() const { return c_.tai; }
	CalCoords calCoords() const { return CalCoords(Fields{ year(), month(), day(), hour(), minute(), second(), nanosecond(), attosecond() }); }
	// The nearest start of a unit, such as Precision::Hour, or the later one if it is halfway.  The result is exact.  count is how many
	//	units: roundTo(Precision::Minute, 15) is to a quarter of an hour.  It must divide 60 seconds or minutes, 24 hours or 12 months,
	//	and is 1 for other units.  A local time is rounded in its time zone.  The uncertainty is not used.
	UTCDatetime roundTo(Precision unit, int count = 1) const { return round(unit, count, 0); }
	UTCDatetime roundDown(Precision unit, int count = 1) const { return round(unit, count, 1); } // The start of the unit that this is in
	UTCDatetime roundUp(Precision unit, int count = 1) const { return round(unit, count, 2); } // The next start, unless this is one
	// The probability that this is before another time, from 0 to 1.  Every time in a range is equally likely, and the two errors are
	//	separate, which they are not if both times came from the same clock.  It is 0 for two exact times that are equal.
	double probabilityBefore(const UTCDatetime & other) const { return c::probabilityLessUTCDatetimes(c_, other.c_); }
	double probabilityBefore(const LocalDatetime & other) const;
	UTCDatetime adjust() const { return UTCDatetime(c::adjustUTCDatetime(c_)); } // Update a saved value
	LocalDatetime toZone(const std::string & zone, Frame frame = Frame::Wall, Calendar calendar = Calendar::Gregorian) const;
	std::string str(Calendar calendar = Calendar::Gregorian) const
	{
		char s[130];
		return detail::clean(c::asStringUTCDatetime(c_, s, detail::checkedCalendar(calendar)));
	}
	std::string toIso() const { char s[130]; return c::asISOUTCDatetime(c_, s); } // ISO 8601, without the uncertainty
	const c::UTCDatetime & native() const { return c_; }
	UTCDatetime(const LocalDatetime & value); // The same instant
#define ULTIMATE_DATETIME_X(name) bool name(const UTCDatetime & other) const { return c::name##UTCDatetimes(c_, other.c_) != 0; } bool name(const LocalDatetime & other) const;
	ULTIMATE_DATETIME_COMPARISONS(ULTIMATE_DATETIME_X)
#undef ULTIMATE_DATETIME_X
private:
	static std::int64_t unixUnits(Precision unit)
	{
		switch (unit)
		{
		case Precision::Second: return 1;
		case Precision::Millisecond: return 1000;
		case Precision::Microsecond: return 1000000;
		case Precision::Nanosecond: return detail::billion;
		default: throw DatetimeError("The unit of a Unix time must be Precision::Second, Millisecond, Microsecond or Nanosecond");
		}
	}
	UTCDatetime round(Precision unit, int count, std::uint8_t mode) const
	{
		return UTCDatetime(c::roundUTCDatetime(c_, detail::signedByte(static_cast<int>(unit)), detail::byte(count), mode));
	}
	std::uint8_t nextAdjust() const { return c_.futureAdjust == 2 ? 2 : 1; }
	friend UTCDatetime operator+(const UTCDatetime & a, const TAIRelDatetime & b) { return UTCDatetime(c::addRelToUTCDatetime(a.c_, b.native(), a.nextAdjust())); }
	friend UTCDatetime operator+(const TAIRelDatetime & a, const UTCDatetime & b) { return b + a; }
	friend UTCDatetime operator-(const UTCDatetime & a, const TAIRelDatetime & b) { return UTCDatetime(c::subtractRelFromUTCDatetime(a.c_, b.native(), a.nextAdjust())); }
	friend UTCDatetime operator+(const UTCDatetime & a, const RelCalCoords & b) { return UTCDatetime(c::addRelCalToUTCDatetime(a.c_, b.native(), a.nextAdjust())); }
	friend UTCDatetime operator+(const RelCalCoords & a, const UTCDatetime & b) { return b + a; }
	friend UTCDatetime operator-(const UTCDatetime & a, const RelCalCoords & b) { return UTCDatetime(c::subtractRelCalFromUTCDatetime(a.c_, b.native(), a.nextAdjust())); }
	c::UTCDatetime c_;
};

// An instant in a time zone, with a precision and an uncertainty.  The zone is a name from the IANA database, such as
//	"America/New_York".
class LocalDatetime {
public:
	LocalDatetime(const Fields & f, const std::string & zone, const Options & o = Options())
		: c_(detail::valid(c::createLocalDatetime(detail::gigayear(f.year), detail::yearOfGigayear(f.year), detail::byte(f.month),
			detail::byte(f.day), detail::byte(f.hour), detail::byte(f.minute), detail::byte(f.second),
			detail::fraction(f.nanosecond), detail::fraction(f.attosecond), o.cPrecision(), o.cUncertainty(),
			o.cCalendar(), zone.c_str(), o.cFrame(), o.cOccurrence(), o.cFutureAdjust()))) {}
	template <class C, class = detail::OnlyFor<C, c::LocalDatetime>> explicit LocalDatetime(const C & value) : c_(detail::valid(value)) {}
	// Read text with a time zone, such as "2019-03-04 10:00 America/New_York".  The zone is for text that has none.  If that text
	//	has an offset from UTC, or is in UTC, it is converted to the zone.  See UTCDatetime::fromText for the forms of dates.
	static LocalDatetime fromText(const std::string & text, const std::string & zone = "", FutureAdjust futureAdjust = FutureAdjust::KeepTime)
	{
		c::LocalDatetime value = c::readLocalDatetime(detail::wholeText(text), zone.c_str(), detail::byte(static_cast<int>(futureAdjust)));
		if (value.ldtInit != 0) detail::raiseReading(value.ldtInit, text);
		return LocalDatetime(value);
	}
	static LocalDatetime now(const std::string & zone, Precision precision = Precision::Microsecond, int uncertainty = 0)
	{
		return UTCDatetime::now(precision, uncertainty).toZone(zone);
	}

	std::int64_t year() const { return c_.gigayear * detail::billion + c_.year; }
	int month() const { return c_.month; }
	int day() const { return c_.dayOfMonth; }
	int hour() const { return c_.hour; }
	int minute() const { return c_.minute; }
	int second() const { return c_.second; }
	int nanosecond() const { return static_cast<int>(c::getLDTNanoSecond(c_)); }
	int attosecond() const { return static_cast<int>(c::getLDTAttosecond(c_)); }
	Precision precision() const { return static_cast<Precision>(c_.precision); }
	int uncertainty() const { return c_.uncertainty; }
	double uncertaintySeconds() const { return c::secondsUncertainty(c_.uncertainty, c_.precision, 0); }
	Calendar calendar() const { return static_cast<Calendar>(c_.calendar % detail::billion); }
	std::string zone() const { return c::getLDTTimeZoneName(c_); }
	Frame frame() const { return static_cast<Frame>(c_.tzFields >> 16 & 3); }
	// Which of two repeated times this is, or None if it was not repeated
	Occurrence occurrence() const
	{
		bool repeated = (frame() == Frame::Standard && (c_.tzFields >> 18 & 1)) || (frame() == Frame::Wall && (c_.tzFields >> 19 & 1));
		return !repeated ? Occurrence::None : (c_.tzFields >> 20 & 1) ? Occurrence::First : Occurrence::Second;
	}
	FutureAdjust futureAdjust() const { return static_cast<FutureAdjust>(c_.tzFields >> 21 & 3); }
	int daylightSavingMinutes() const { return c_.sToWMinutes; }
	// The length of time to subtract from this local time to get UTC
	TAIRelDatetime utcOffset() const { return TAIRelDatetime(c::utcOffsetOfLocalDatetime(c_)); }
	c::Ticks tai() const { return c_.tai; }
	CalCoords calCoords() const { return CalCoords(detail::valid(c::createLocalCalCoordsDTFromLocalDatetime(c_)).cc); }
	DateCoords date() const { return calCoords().date(); }
	UTCDatetime toUtc() const { return UTCDatetime(c::createUTCDatetimeFromLocalDatetime(c_)); }
	LocalDatetime toZone(const std::string & zone) const { return toZone(zone, frame()); }
	LocalDatetime toZone(const std::string & zone, Frame frame) const
	{
		return LocalDatetime(c::translateLocalDatetime(c_, zone.c_str(), detail::byte(static_cast<int>(frame))));
	}
	LocalDatetime toFrame(Frame frame) const { return toZone(zone(), frame); }
	LocalCalCoordsDT toLocalCalCoords() const;
	// The nearest start of a unit, such as Precision::Hour, or the later one if it is halfway.  The result is exact.  count is how many
	//	units: roundTo(Precision::Minute, 15) is to a quarter of an hour.  It must divide 60 seconds or minutes, 24 hours or 12 months,
	//	and is 1 for other units.  A local time is rounded in its time zone.  The uncertainty is not used.
	LocalDatetime roundTo(Precision unit, int count = 1) const { return round(unit, count, 0); }
	LocalDatetime roundDown(Precision unit, int count = 1) const { return round(unit, count, 1); } // The start of the unit that this is in
	LocalDatetime roundUp(Precision unit, int count = 1) const { return round(unit, count, 2); } // The next start, unless this is one
	// The probability that this is before another time, from 0 to 1.  Every time in a range is equally likely, and the two errors are
	//	separate, which they are not if both times came from the same clock.  It is 0 for two exact times that are equal.
	double probabilityBefore(const LocalDatetime & other) const { return c::probabilityLessLocalDatetimes(c_, other.c_); }
	double probabilityBefore(const UTCDatetime & other) const { return probabilityBefore(other.toZone("Etc/UTC")); }
	// What the clocks of this time zone are called at this time, such as EST, or EDT in summer.  Different places can use the same one,
	//	and some have only numbers, such as +03, so use zone() to identify a place.
	std::string zoneAbbreviation() const { char s[20]; return c::getTimeZoneAbbreviation(c_, s); }
	// See UTCDatetime
	std::int64_t toUnix(Precision unit = Precision::Second) const { return toUtc().toUnix(unit); }
	double toJulianDate() const { return toUtc().toJulianDate(); }
	GPSTime toGps() const { return toUtc().toGps(); }
	LocalDatetime adjust() const { return LocalDatetime(c::adjustLocalDatetime(c_)); } // Update a saved value
	std::string str() const { char s[130]; return detail::clean(c::asStringLocalDatetime(c_, s)); }
	std::string toIso() const { char s[130]; return c::asISOLocalDatetime(c_, s); } // ISO 8601, without the time zone or uncertainty
	// The first instant after the clocks next change in this time zone, or last changed before this time.  Nothing if they don't.
	std::optional<LocalDatetime> nextClockChange() const { return change(c::nextClockChange(c_), ErrorCode::AfterLastDate); }
	std::optional<LocalDatetime> previousClockChange() const { return change(c::previousClockChange(c_), ErrorCode::BeforeBigBang); }
	const c::LocalDatetime & native() const { return c_; }
	// A LocalDatetime must not be converted to UTC to compare it.  E.g., a whole day with 23 hours would become 24 hours.
#define ULTIMATE_DATETIME_X(name) bool name(const LocalDatetime & other) const { return c::name##LocalDatetimes(c_, other.c_) != 0; } bool name(const UTCDatetime & other) const { return name(other.toZone("Etc/UTC")); }
	ULTIMATE_DATETIME_COMPARISONS(ULTIMATE_DATETIME_X)
#undef ULTIMATE_DATETIME_X
private:
	LocalDatetime round(Precision unit, int count, std::uint8_t mode) const
	{
		return LocalDatetime(c::roundLocalDatetime(c_, detail::signedByte(static_cast<int>(unit)), detail::byte(count), mode));
	}
	std::uint8_t nextAdjust() const { return futureAdjust() == FutureAdjust::KeepInstant ? 2 : 1; }
	static std::optional<LocalDatetime> change(const c::LocalDatetime & value, int none)
	{
		if (value.ldtInit == none) return std::nullopt;
		return LocalDatetime(value);
	}
	friend LocalDatetime operator+(const LocalDatetime & a, const TAIRelDatetime & b) { return LocalDatetime(c::addRelToLocalDatetime(a.c_, b.native(), a.nextAdjust())); }
	friend LocalDatetime operator+(const TAIRelDatetime & a, const LocalDatetime & b) { return b + a; }
	friend LocalDatetime operator-(const LocalDatetime & a, const TAIRelDatetime & b) { return LocalDatetime(c::subtractRelFromLocalDatetime(a.c_, b.native(), a.nextAdjust())); }
	friend LocalDatetime operator+(const LocalDatetime & a, const RelCalCoords & b) { return LocalDatetime(c::addRelCalToLocalDatetime(a.c_, b.native(), a.nextAdjust())); }
	friend LocalDatetime operator+(const RelCalCoords & a, const LocalDatetime & b) { return b + a; }
	friend LocalDatetime operator-(const LocalDatetime & a, const RelCalCoords & b) { return LocalDatetime(c::subtractRelCalFromLocalDatetime(a.c_, b.native(), a.nextAdjust())); }
	c::LocalDatetime c_;
};

inline UTCDatetime::UTCDatetime(const LocalDatetime & value) : c_(value.toUtc().c_) {}
inline LocalDatetime UTCDatetime::toZone(const std::string & zone, Frame frame, Calendar calendar) const
{
	return LocalDatetime(c::createLocalDatetimeFromUTCDatetime(c_, zone.c_str(), detail::byte(static_cast<int>(frame)),
		detail::calendar(calendar), nextAdjust()));
}
inline double UTCDatetime::probabilityBefore(const LocalDatetime & other) const { return toZone("Etc/UTC").probabilityBefore(other); }

// The earliest and latest times that are possible for all of several uncertain times.  Nothing if they do not agree.  E.g., 10:00 +/- 10
//	minutes and 10:15 +/- 10 minutes have 10:05 to 10:10 in common.  The results are exact, and local times are in the time zone of
//	the first one.  With one time, they are the ends of its range.  To combine the two types, convert one with toZone.
template <class Time> std::optional<std::pair<Time, Time>> commonRange(const std::vector<Time> & times)
{
	using Value = typename std::decay<decltype(times[0].native())>::type;
	std::vector<Value> values;
	Value earliest, latest;
	int any;
	for (const Time & time : times) values.push_back(time.native());
	if (values.empty()) throw DatetimeError("commonRange needs one or more times");
	if constexpr (std::is_same<Time, UTCDatetime>::value) any = c::commonRangeUTCDatetimes(values.data(), static_cast<int>(values.size()), &earliest, &latest);
	else any = c::commonRangeLocalDatetimes(values.data(), static_cast<int>(values.size()), &earliest, &latest);
	if (!any) return std::nullopt;
	return std::make_pair(Time(earliest), Time(latest));
}
template <class Time> std::optional<std::pair<Time, Time>> commonRange(const Time & a, const Time & b) { return commonRange(std::vector<Time>{ a, b }); }

// The time between two instants, which can be in different time zones
inline TAIRelDatetime operator-(const UTCDatetime & a, const UTCDatetime & b)
{
	return TAIRelDatetime(c::diffUTCDatetimes(a.native(), b.native()));
}
inline TAIRelDatetime operator-(const LocalDatetime & a, const LocalDatetime & b)
{
	return TAIRelDatetime(c::diffLocalDatetimes(a.native(), b.native()));
}
// The same as a period on the calendar, such as 1 year, 2 months and 5 days.  The uncertainties are added.  With local times,
//	both are on the clock and the calendar of the second.
inline RelCalCoords calendarDifference(const UTCDatetime & a, const UTCDatetime & b)
{
	return RelCalCoords(c::calendarDifferenceUTCDatetimes(a.native(), b.native()));
}
inline RelCalCoords calendarDifference(const LocalDatetime & a, const LocalDatetime & b)
{
	return RelCalCoords(c::calendarDifferenceLocalDatetimes(a.native(), b.native()));
}
inline RelCalCoords calendarDifference(const LocalDatetime & a, const UTCDatetime & b) { return calendarDifference(a, b.toZone("Etc/UTC")); }
inline RelCalCoords calendarDifference(const UTCDatetime & a, const LocalDatetime & b) { return calendarDifference(a.toZone("Etc/UTC"), b); }
inline TAIRelDatetime operator-(const LocalDatetime & a, const UTCDatetime & b) { return a - b.toZone("Etc/UTC"); }
inline TAIRelDatetime operator-(const UTCDatetime & a, const LocalDatetime & b) { return a.toZone("Etc/UTC") - b; }
#define ULTIMATE_DATETIME_X(name) inline bool UTCDatetime::name(const LocalDatetime & other) const { return toZone("Etc/UTC").name(other); }
ULTIMATE_DATETIME_COMPARISONS(ULTIMATE_DATETIME_X)
#undef ULTIMATE_DATETIME_X

// A date and time in a time zone, without a precision.  LocalDatetime is better for most purposes.
class LocalCalCoordsDT {
public:
	LocalCalCoordsDT(const CalCoords & value, const std::string & zone, const Options & o = Options())
		: c_(detail::valid(c::createLocalCalCoordsDTFromCalCoords(value.native(), zone.c_str(), o.cFrame(), o.cOccurrence(), o.cFutureAdjust()))) {}
	LocalCalCoordsDT(const Fields & f, const std::string & zone, const Options & o = Options())
		: LocalCalCoordsDT(CalCoords(f, static_cast<Calendar>(o.cCalendar())), zone, o) {}
	template <class C, class = detail::OnlyFor<C, c::LocalCalCoordsDT>> explicit LocalCalCoordsDT(const C & value) : c_(detail::valid(value)) {}
	CalCoords calCoords() const { return CalCoords(c_.cc); }
	std::string zone() const { return c_.timezone; }
	Frame frame() const { return static_cast<Frame>(c_.frame); }
	LocalDatetime toLocalDatetime(Precision precision = Precision::Exact, int uncertainty = 0) const
	{
		return LocalDatetime(c::createLocalDatetimeFromLocalCalCoordsDT(c_, detail::signedByte(static_cast<int>(precision)), detail::signedByte(uncertainty)));
	}
	UTCDatetime toUtc() const { return UTCDatetime(c::createUTCDatetimeFromLocalCalCoordsDT(c_, 99, 0)); }
	LocalCalCoordsDT toZone(const std::string & zone) const { return toZone(zone, frame()); }
	LocalCalCoordsDT toZone(const std::string & zone, Frame frame) const
	{
		return LocalCalCoordsDT(c::translateLocalCalCoordsDT(c_, zone.c_str(), detail::byte(static_cast<int>(frame))));
	}
	std::string str() const { char s[130]; return detail::clean(c::asStringLocalCalCoordsDT(c_, s)); }
	const c::LocalCalCoordsDT & native() const { return c_; }
	friend LocalCalCoordsDT operator+(const LocalCalCoordsDT & a, const TAIRelDatetime & b) { return LocalCalCoordsDT(c::addRelToLocalCalCoordsDT(a.c_, b.native(), a.nextAdjust())); }
	friend LocalCalCoordsDT operator-(const LocalCalCoordsDT & a, const TAIRelDatetime & b) { return LocalCalCoordsDT(c::subtractRelFromLocalCalCoordsDT(a.c_, b.native(), a.nextAdjust())); }
	friend LocalCalCoordsDT operator+(const LocalCalCoordsDT & a, const RelCalCoords & b) { return LocalCalCoordsDT(c::addRelCalToLocalCalCoordsDT(a.c_, b.native(), a.nextAdjust())); }
	friend LocalCalCoordsDT operator-(const LocalCalCoordsDT & a, const RelCalCoords & b) { return LocalCalCoordsDT(c::subtractRelCalFromLocalCalCoordsDT(a.c_, b.native(), a.nextAdjust())); }
	friend TAIRelDatetime operator-(const LocalCalCoordsDT & a, const LocalCalCoordsDT & b) { return TAIRelDatetime(c::diffLocalCalCoordsDTs(a.c_, b.c_)); }
	// The same instant, even if the zones are different
	friend bool operator==(const LocalCalCoordsDT & a, const LocalCalCoordsDT & b) { return c::isEqualLocalCalCoordsDT(a.c_, b.c_) != 0; }
	friend bool operator<(const LocalCalCoordsDT & a, const LocalCalCoordsDT & b) { return c::isLessLocalCalCoordsDT(a.c_, b.c_) != 0; }
	friend bool operator<=(const LocalCalCoordsDT & a, const LocalCalCoordsDT & b) { return c::isLessOrEqualLocalCalCoordsDT(a.c_, b.c_) != 0; }
private:
	std::uint8_t nextAdjust() const { return c_.futureAdjust == 2 ? 2 : 1; }
	c::LocalCalCoordsDT c_;
};
inline LocalCalCoordsDT LocalDatetime::toLocalCalCoords() const { return LocalCalCoordsDT(c::createLocalCalCoordsDTFromLocalDatetime(c_)); }

// Operators -----------------------------------------------------------------------------------------------------

// == is the same value: the same instant or number, and the same uncertainty.  < <= > >= mean "must be".
//	A LocalDatetime can be compared with a UTCDatetime.
#define ULTIMATE_DATETIME_UNCERTAIN_OPERATORS(A, B) \
	inline bool operator==(const A & a, const B & b) { return a.isEqualRange(b); } \
	inline bool operator!=(const A & a, const B & b) { return a.isNotEqualRange(b); } \
	inline bool operator<(const A & a, const B & b) { return a.mustBeLess(b); } \
	inline bool operator<=(const A & a, const B & b) { return a.mustBeLessOrEqual(b); } \
	inline bool operator>(const A & a, const B & b) { return a.mustBeGreater(b); } \
	inline bool operator>=(const A & a, const B & b) { return a.mustBeGreaterOrEqual(b); }
ULTIMATE_DATETIME_UNCERTAIN_OPERATORS(UncertainDouble, UncertainDouble)
ULTIMATE_DATETIME_UNCERTAIN_OPERATORS(UTCDatetime, UTCDatetime)
ULTIMATE_DATETIME_UNCERTAIN_OPERATORS(LocalDatetime, LocalDatetime)
ULTIMATE_DATETIME_UNCERTAIN_OPERATORS(LocalDatetime, UTCDatetime)
ULTIMATE_DATETIME_UNCERTAIN_OPERATORS(UTCDatetime, LocalDatetime)
#undef ULTIMATE_DATETIME_UNCERTAIN_OPERATORS
#undef ULTIMATE_DATETIME_COMPARISONS

#define ULTIMATE_DATETIME_ORDER(A) \
	inline bool operator!=(const A & a, const A & b) { return !(a == b); } \
	inline bool operator>(const A & a, const A & b) { return b < a; } \
	inline bool operator>=(const A & a, const A & b) { return b <= a; }
ULTIMATE_DATETIME_ORDER(TAIRelDatetime)
ULTIMATE_DATETIME_ORDER(DateCoords)
ULTIMATE_DATETIME_ORDER(CalCoords)
ULTIMATE_DATETIME_ORDER(LocalCalCoordsDT)
#undef ULTIMATE_DATETIME_ORDER
inline bool operator!=(const RelCalCoords & a, const RelCalCoords & b) { return !(a == b); }
inline bool operator!=(const UTCOffset & a, const UTCOffset & b) { return !(a == b); }

// Compare by midpoint, to sort, or for a std::set or std::map.  E.g., std::sort(v.begin(), v.end(), ByMidpoint())
struct ByMidpoint {
	bool operator()(const UTCDatetime & a, const UTCDatetime & b) const { return a.isLessMidpoint(b); }
	bool operator()(const LocalDatetime & a, const LocalDatetime & b) const { return a.isLessMidpoint(b); }
	bool operator()(const UncertainDouble & a, const UncertainDouble & b) const { return a.isLessMidpoint(b); }
};

#define ULTIMATE_DATETIME_STREAM(A) \
	inline std::ostream & operator<<(std::ostream & stream, const A & value) { return stream << value.str(); }
ULTIMATE_DATETIME_STREAM(UncertainDouble)
ULTIMATE_DATETIME_STREAM(TAIRelDatetime)
ULTIMATE_DATETIME_STREAM(RelCalCoords)
ULTIMATE_DATETIME_STREAM(UTCOffset)
ULTIMATE_DATETIME_STREAM(DateCoords)
ULTIMATE_DATETIME_STREAM(CalCoords)
ULTIMATE_DATETIME_STREAM(UTCDatetime)
ULTIMATE_DATETIME_STREAM(LocalDatetime)
ULTIMATE_DATETIME_STREAM(LocalCalCoordsDT)
#undef ULTIMATE_DATETIME_STREAM

// The names of the time zones.  The older names, such as US/Eastern, can also be used.
inline std::vector<std::string> timeZones(bool olderNames = false)
{
	std::vector<std::string> names;
	for (std::uint32_t zone = 0; *c::getTimeZoneName(zone, 0) != '\0'; zone++)
		for (std::uint32_t i = 0; (i == 0 || olderNames) && *c::getTimeZoneName(zone, i) != '\0'; i++)
			names.push_back(c::getTimeZoneName(zone, i));
	return names;
}

// What the C library has.  Saved times may need adjust() after any of these changes.
inline std::string libraryVersion() { return c::getLibraryVersion(); }
inline std::string timeZoneVersion() { return c::getTimeZoneDataVersion(); }
inline DateCoords lastLeapSecond() { return DateCoords(c::getLastLeapSecond()); }

} // namespace ultimate_datetime

namespace std {
template <> struct hash<ultimate_datetime::UTCDatetime> {
	size_t operator()(const ultimate_datetime::UTCDatetime & v) const { return ultimate_datetime::detail::hashTicks(v.tai()); }
};
template <> struct hash<ultimate_datetime::LocalDatetime> {
	size_t operator()(const ultimate_datetime::LocalDatetime & v) const { return ultimate_datetime::detail::hashTicks(v.tai()); }
};
template <> struct hash<ultimate_datetime::TAIRelDatetime> {
	size_t operator()(const ultimate_datetime::TAIRelDatetime & v) const { return ultimate_datetime::detail::hashTicks(v.native().relTicks); }
};
template <> struct hash<ultimate_datetime::UncertainDouble> {
	size_t operator()(const ultimate_datetime::UncertainDouble & v) const { return hash<double>()(v.value()); }
};
template <> struct hash<ultimate_datetime::DateCoords> {
	size_t operator()(const ultimate_datetime::DateCoords & v) const
	{
		// Dates on different calendars can be equal
		ultimate_datetime::DateCoords day = v.toJulian();
		return hash<int64_t>()((day.year() * 12 + day.month()) * 31 + day.day());
	}
};
template <> struct hash<ultimate_datetime::CalCoords> {
	size_t operator()(const ultimate_datetime::CalCoords & v) const
	{
		size_t seed = hash<ultimate_datetime::DateCoords>()(v.date());
		ultimate_datetime::detail::hashCombine(seed, static_cast<uint64_t>((v.hour() * 60 + v.minute()) * 60 + v.second()));
		ultimate_datetime::detail::hashCombine(seed, static_cast<uint64_t>(v.nanosecond()) * 1000000000u + static_cast<uint64_t>(v.attosecond()));
		return seed;
	}
};
} // namespace std

#endif
