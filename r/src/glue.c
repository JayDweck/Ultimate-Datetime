/* Connect R to the C library.  A vector of values is a list with the bytes of a C structure in each element, or no
   bytes for NA.  Functions that create values return a list of the values and an integer vector of error codes. */
#include "../../LocalDatetimeDLL/LocalDatetime.h"
#include <R.h>
#include <Rinternals.h>
#include <R_ext/Rdynload.h>
#include <R_ext/Visibility.h>

/* Copy element i, repeating a vector of length 1.  Returns 0 for NA. */
static int get(SEXP list, R_xlen_t i, void * value, size_t size)
{
	SEXP bytes = VECTOR_ELT(list, XLENGTH(list) == 1 ? 0 : i);
	if (TYPEOF(bytes) != RAWSXP || (XLENGTH(bytes) != 0 && XLENGTH(bytes) != (R_xlen_t)size))
		error("This is not a valid value of its class");
	if (XLENGTH(bytes) == 0) return 0;
	memcpy(value, RAW(bytes), size);
	return 1;
}
static R_xlen_t common(SEXP x, SEXP y)
{
	R_xlen_t a = XLENGTH(x), b = XLENGTH(y);
	if (a == 0 || b == 0) return 0;
	if (a != b && a != 1 && b != 1) error("The lengths must be the same, or one must be 1");
	return a > b ? a : b;
}
static SEXP bytesOf(const void * value, size_t size)
{
	SEXP bytes = allocVector(RAWSXP, value == NULL ? 0 : (R_xlen_t)size);
	if (value != NULL) memcpy(RAW(bytes), value, size);
	return bytes;
}

/* Define a function that creates values.  The body sets value and code, or uses NA. */
#define RESULTS(count, Type, ...) \
	R_xlen_t i, n = (count); \
	SEXP result = PROTECT(allocVector(VECSXP, 2)), values = allocVector(VECSXP, n), codes; \
	SET_VECTOR_ELT(result, 0, values); \
	codes = allocVector(INTSXP, n); \
	SET_VECTOR_ELT(result, 1, codes); \
	for (i = 0; i < n; i++) \
	{ \
		Type value; \
		int code = 0, isNA = 0; \
		memset(&value, 0, sizeof(value)); \
		__VA_ARGS__ \
		INTEGER(codes)[i] = isNA ? 0 : code; \
		SET_VECTOR_ELT(values, i, bytesOf(isNA || code != 0 ? NULL : &value, sizeof(value))); \
	} \
	UNPROTECT(1); \
	return result;

/* Constructors take a list of numeric vectors of the same length */
#define NUMBER(k) (REAL(VECTOR_ELT(args, k))[i])
#define COUNT (XLENGTH(VECTOR_ELT(args, 0)))
static int anyNA(SEXP args, R_xlen_t i)
{
	R_xlen_t k;
	for (k = 0; k < XLENGTH(args); k++) if (ISNAN(REAL(VECTOR_ELT(args, k))[i])) return 1;
	return 0;
}
/* Values outside of the range of a C type become its limit, which is never valid */
static uint8_t u8(double v) { return v < 0 || v > 255 ? 255 : (uint8_t)v; }
static int8_t s8(double v) { return v < -128 ? -128 : v > 127 ? 127 : (int8_t)v; }
static uint32_t frac(double v) { return v < 0 || v > 1e9 ? e9 : (uint32_t)v; }
static uint32_t cal(double v) { return v < 0 || v >= 1e9 ? 3 : (uint32_t)v; }
static int8_t giga(double year) { return s8(trunc(year / 1e9)); }
static int32_t years(double year) { return (int32_t)fmod(year, 1e9); }
#define DATE giga(NUMBER(0)), years(NUMBER(0)), u8(NUMBER(1)), u8(NUMBER(2))
#define TIME u8(NUMBER(3)), u8(NUMBER(4)), u8(NUMBER(5)), frac(NUMBER(6)), frac(NUMBER(7))

static SEXP newUtc(SEXP args)
{
	RESULTS(COUNT, UTCDatetime, if (!(isNA = anyNA(args, i))) {
		value = createUTCDatetime(DATE, TIME, s8(NUMBER(8)), s8(NUMBER(9)), cal(NUMBER(10)), u8(NUMBER(11)));
		code = value.taiInit; })
}
static SEXP newUtcFraction(SEXP args)
{
	/* A fraction of a day if the hour is negative.  Otherwise, seconds with a fraction. */
	RESULTS(COUNT, UTCDatetime, if (!(isNA = anyNA(args, i))) {
		value = NUMBER(3) < 0 ?
			createUTCDatetimeFromDayFrac(DATE, NUMBER(5), s8(NUMBER(6)), s8(NUMBER(7)), cal(NUMBER(8)), u8(NUMBER(9))) :
			createUTCDatetimeFromSecondFrac(DATE, u8(NUMBER(3)), u8(NUMBER(4)), NUMBER(5), s8(NUMBER(6)), s8(NUMBER(7)), cal(NUMBER(8)), u8(NUMBER(9)));
		code = value.taiInit; })
}
static const char * zoneAt(SEXP zone, R_xlen_t i)
{
	SEXP s = STRING_ELT(zone, XLENGTH(zone) == 1 ? 0 : i);
	return s == NA_STRING ? NULL : CHAR(s);
}
static SEXP newLocal(SEXP args, SEXP zone)
{
	RESULTS(COUNT, LocalDatetime, const char * z = zoneAt(zone, i); if (!(isNA = z == NULL || anyNA(args, i))) {
		value = createLocalDatetime(DATE, TIME, s8(NUMBER(8)), s8(NUMBER(9)), cal(NUMBER(10)), z, u8(NUMBER(12)), u8(NUMBER(13)), u8(NUMBER(11)));
		code = value.ldtInit; })
}
/* Read text, which is a character vector in UTF-8.  args has future_adjust. */
static SEXP readUtc(SEXP args, SEXP text)
{
	RESULTS(COUNT, UTCDatetime, const char * s = zoneAt(text, i); if (!(isNA = s == NULL || anyNA(args, i))) {
		value = readUTCDatetime(s, u8(NUMBER(0)));
		code = value.taiInit; })
}
static SEXP readLocal(SEXP args, SEXP text, SEXP zone)
{
	RESULTS(COUNT, LocalDatetime, const char * s = zoneAt(text, i); const char * z = zoneAt(zone, i);
		if (!(isNA = s == NULL || z == NULL || anyNA(args, i))) {
			value = readLocalDatetime(s, z, u8(NUMBER(0)));
			code = value.ldtInit; })
}
static SEXP readRel(SEXP text)
{
	RESULTS(XLENGTH(text), TAIRelDatetime, const char * s = zoneAt(text, i); if (!(isNA = s == NULL)) { value = readTAIRelDatetime(s); code = value.relInit; })
}
static SEXP readRelCal(SEXP text)
{
	RESULTS(XLENGTH(text), RelCalCoords, const char * s = zoneAt(text, i); if (!(isNA = s == NULL)) { value = readRelCalCoords(s); code = value.rccInit; })
}
/* args has two numbers, then the precision, uncertainty and future_adjust.  The limits are years that the library says are out of range. */
static int64_t i64(double v) { return v > 4e18 ? 4000000000000000000LL : v < -4e18 ? -4000000000000000000LL : (int64_t)v; }
static SEXP newUtcUnix(SEXP args)
{
	RESULTS(COUNT, UTCDatetime, if (!(isNA = anyNA(args, i))) {
		value = createUTCDatetimeFromUnixTime(i64(NUMBER(0)), frac(NUMBER(1)), 0, s8(NUMBER(2)), s8(NUMBER(3)), u8(NUMBER(4)));
		code = value.taiInit; })
}
static SEXP newUtcJulian(SEXP args)
{
	RESULTS(COUNT, UTCDatetime, if (!(isNA = anyNA(args, i))) {
		value = createUTCDatetimeFromJulianDate(i64(NUMBER(0)), NUMBER(1), s8(NUMBER(2)), s8(NUMBER(3)), u8(NUMBER(4)));
		code = value.taiInit; })
}
static SEXP newUtcGps(SEXP args)
{
	RESULTS(COUNT, UTCDatetime, if (!(isNA = anyNA(args, i))) {
		double weeks = floor(NUMBER(1) / 604800);
		int64_t nano = (int64_t)floor((NUMBER(1) - weeks * 604800) * 1e9 + 0.5), second = nano / e9;
		value = createUTCDatetimeFromGPSTime(i64(NUMBER(0) + weeks + (double)(second / 604800)), (uint32_t)(second % 604800), (uint32_t)(nano % e9), 0,
			s8(NUMBER(2)), s8(NUMBER(3)), u8(NUMBER(4)));
		code = value.taiInit; })
}
/* A list of numeric vectors: the Unix seconds and nanosecond, the Julian date, and the GPS week and second */
static SEXP utcCounts(SEXP x)
{
	R_xlen_t i, n = XLENGTH(x);
	SEXP result = PROTECT(allocVector(VECSXP, 5));
	double * v[5];
	int k;
	for (k = 0; k < 5; k++) { SET_VECTOR_ELT(result, k, allocVector(REALSXP, n)); v[k] = REAL(VECTOR_ELT(result, k)); }
	for (i = 0; i < n; i++)
	{
		UTCDatetime a;
		for (k = 0; k < 5; k++) v[k][i] = NA_REAL;
		if (get(x, i, &a, sizeof(a)))
		{
			UnixTime u = unixTimeOfUTCDatetime(a);
			JulianDate j = julianDateOfUTCDatetime(a);
			GPSTime g = gpsTimeOfUTCDatetime(a);
			v[0][i] = (double)u.seconds;
			v[1][i] = u.nanosecond;
			v[2][i] = (double)j.day + j.fraction;
			v[3][i] = (double)g.week;
			v[4][i] = g.second + (g.nanosecond + g.attosecond / 1e9) / 1e9;
		}
	}
	UNPROTECT(1);
	return result;
}
static SEXP newDate(SEXP args)
{
	RESULTS(COUNT, DateCoords, if (!(isNA = anyNA(args, i))) { value = createDateCoords(DATE, cal(NUMBER(3))); code = value.dateInit; })
}
static SEXP newDateFromDay(SEXP args)
{
	RESULTS(COUNT, DateCoords, if (!(isNA = anyNA(args, i))) {
		value = createDateCoordsFromDayOfYear(giga(NUMBER(0)), years(NUMBER(0)), NUMBER(1) < 0 || NUMBER(1) > 1000 ? 0 : (uint32_t)NUMBER(1), cal(NUMBER(2)));
		code = value.dateInit; })
}
static SEXP newDateFromRule(SEXP args)
{
	RESULTS(COUNT, DateCoords, if (!(isNA = anyNA(args, i))) {
		value = createDateCoordsFromWeekdayRule(giga(NUMBER(0)), years(NUMBER(0)), u8(NUMBER(1)), u8(NUMBER(4)), u8(NUMBER(2)), u8(NUMBER(3)), cal(NUMBER(5)));
		code = value.dateInit; })
}
static SEXP newCal(SEXP args)
{
	RESULTS(COUNT, CalCoords, if (!(isNA = anyNA(args, i))) { value = createCalCoords(DATE, TIME, cal(NUMBER(8))); code = value.ccInit; })
}
static SEXP newRel(SEXP args)
{
	/* The parts are whole numbers that can have different signs, so add them exactly */
	RESULTS(COUNT, TAIRelDatetime, if (!(isNA = anyNA(args, i))) {
		__extension__ typedef __int128 Wide;
		if (fabs(NUMBER(0)) > 1e14 || fabs(NUMBER(1)) > 1e15 || fabs(NUMBER(2)) > 9e15) code = RelTimeGtMax;
		else {
			Wide total = ((((Wide)NUMBER(0) * 24 + (Wide)NUMBER(1)) * 60 + (Wide)NUMBER(2)) * 60 + (Wide)NUMBER(3)) * e18 + (Wide)NUMBER(4) * e9 + (Wide)NUMBER(5);
			int negative = total < 0;
			uint64_t seconds, atto, days;
			if (negative) total = -total;
			seconds = (uint64_t)(total / e18);
			atto = (uint64_t)(total % e18);
			days = seconds / 86400;
			seconds %= 86400;
			if (days / e9 > 65535) code = RelTimeGtMax;
			else {
				value = createTAIRelDatetime((uint16_t)(days / e9), (uint32_t)(days % e9), (uint8_t)(seconds / 3600), (uint8_t)(seconds / 60 % 60),
					(uint8_t)(seconds % 60), (uint32_t)(atto / e9), (uint32_t)(atto % e9), negative, s8(NUMBER(6)), s8(NUMBER(7)));
				code = value.relInit; }
		} })
}
static SEXP newRelFraction(SEXP args)
{
	RESULTS(COUNT, TAIRelDatetime, if (!(isNA = anyNA(args, i))) {
		value = NUMBER(1) != 0 ? createTAIRelDatetimeFromDayFrac(NUMBER(0), s8(NUMBER(2)), s8(NUMBER(3))) :
			createTAIRelDatetimeFromSecondFrac(NUMBER(0), s8(NUMBER(2)), s8(NUMBER(3)));
		code = value.relInit; })
}
static SEXP newRelCal(SEXP args)
{
	RESULTS(COUNT, RelCalCoords, if (!(isNA = anyNA(args, i))) {
		uint64_t v[8];
		uint64_t seconds, days;
		int k, negative = 0;
		for (k = 0; k < 8; k++) {
			if (NUMBER(k) < 0) negative = 1;
			if (fabs(NUMBER(k)) > 9e15) code = RelTimeGtMax;
			else v[k] = (uint64_t)fabs(NUMBER(k)); }
		if (code == 0) {
			v[6] += v[7] / e9;
			seconds = v[5] + v[6] / e9 + v[4] * 60 + v[3] % 24 * 3600;
			days = v[2] + v[3] / 24 + seconds / 86400;
			v[0] += v[1] / 12;
			if (v[0] >= 256ULL * e9 || days >= UINT32_MAX) code = RelTimeGtMax;
			else {
				value = createRelCalCoords((uint8_t)(v[0] / e9), (uint32_t)(v[0] % e9), (uint32_t)(v[1] % 12), (uint32_t)days, 0, 0, (uint32_t)(seconds % 86400),
					(uint32_t)(v[6] % e9), (uint32_t)(v[7] % e9), (uint8_t)negative, s8(NUMBER(8)), s8(NUMBER(9)), u8(NUMBER(10)));
				code = value.rccInit == 0 ? 0 : value.rccInit == InvalidEndOfMonth ? -2 : value.rccInit; }
		} })
}
static SEXP newOffset(SEXP args, SEXP kind)
{
	RESULTS(COUNT, UTCOffset, const char * k = zoneAt(kind, i); if (!(isNA = k == NULL || anyNA(args, i))) {
		char type[8];
		int negative = NUMBER(0) < 0 || NUMBER(1) < 0 || NUMBER(2) < 0 || NUMBER(3) < 0;
		double hours = fabs(NUMBER(0));
		strncpy(type, k, 7);
		type[7] = 0;
		value = createUTCOffset((uint8_t)negative, u8(floor(hours / 24)), (uint8_t)fmod(hours, 24), u8(fabs(NUMBER(1))), u8(fabs(NUMBER(2))), u8(fabs(NUMBER(3))), type);
		code = value.uOffInit; })
}
static SEXP newUncertain(SEXP args)
{
	RESULTS(COUNT, UncertainDouble, if (!(isNA = anyNA(args, i))) value = createUncertainDouble(NUMBER(0), NUMBER(1), NUMBER(2)); )
}

/* Functions of one value, and an integer vector of options */
#define OPTION(k) (INTEGER(options)[k])
#define UNARY(name, From, To, expression, field) \
	static SEXP name(SEXP x, SEXP options) \
	{ RESULTS(XLENGTH(x), To, From a; if (get(x, i, &a, sizeof(a))) { value = expression; code = field; } else isNA = 1; ) }
UNARY(utcAdjust, UTCDatetime, UTCDatetime, adjustUTCDatetime(a), value.taiInit)
UNARY(localAdjust, LocalDatetime, LocalDatetime, adjustLocalDatetime(a), value.ldtInit)
/* NA if the clocks do not change */
UNARY(localNextChange, LocalDatetime, LocalDatetime, nextClockChange(a), value.ldtInit; isNA = code == TimeGtMax)
UNARY(localPreviousChange, LocalDatetime, LocalDatetime, previousClockChange(a), value.ldtInit; isNA = code == NegativeTime)
/* The options are the unit, the count and the mode */
UNARY(utcRound, UTCDatetime, UTCDatetime, roundUTCDatetime(a, s8(OPTION(0)), u8(OPTION(1)), u8(OPTION(2))), value.taiInit)
UNARY(localRound, LocalDatetime, LocalDatetime, roundLocalDatetime(a, s8(OPTION(0)), u8(OPTION(1)), u8(OPTION(2))), value.ldtInit)
UNARY(localUtcOffset, LocalDatetime, TAIRelDatetime, utcOffsetOfLocalDatetime(a), value.relInit)
UNARY(localToUtc, LocalDatetime, UTCDatetime, createUTCDatetimeFromLocalDatetime(a), value.taiInit)
UNARY(localToLcc, LocalDatetime, LocalCalCoordsDT, createLocalCalCoordsDTFromLocalDatetime(a), value.lccInit)
UNARY(lccToUtc, LocalCalCoordsDT, UTCDatetime, createUTCDatetimeFromLocalCalCoordsDT(a, s8(OPTION(0)), s8(OPTION(1))), value.taiInit)
UNARY(lccToLocal, LocalCalCoordsDT, LocalDatetime, createLocalDatetimeFromLocalCalCoordsDT(a, s8(OPTION(0)), s8(OPTION(1))), value.ldtInit)
UNARY(lccToCal, LocalCalCoordsDT, CalCoords, a.cc, value.ccInit)
UNARY(utcToCal, UTCDatetime, CalCoords, createCalCoords(a.gigayear, a.year, a.month, a.dayOfMonth, a.hour, a.minute, a.second, getUTCNanosecond(a), getUTCAttosecond(a), 0), value.ccInit)
UNARY(calToUtc, CalCoords, UTCDatetime, createUTCDatetimeFromCalCoords(a, s8(OPTION(0)), s8(OPTION(1)), u8(OPTION(2))), value.taiInit)
UNARY(calToDate, CalCoords, DateCoords, a.date, value.dateInit)
UNARY(calToCalendar, CalCoords, CalCoords, convertCalToCalendar(a, (uint32_t)OPTION(0)), value.ccInit)
UNARY(dateToCalendar, DateCoords, DateCoords, convertToCalendar(a, (uint32_t)OPTION(0)), value.dateInit)
UNARY(relNegate, TAIRelDatetime, TAIRelDatetime, negateRelDatetime(a), value.relInit)
UNARY(relCalNegate, RelCalCoords, RelCalCoords, negateRelCalCoords(a), value.rccInit)
UNARY(offsetNegate, UTCOffset, UTCOffset, negateUTCOffset(a), value.uOffInit)
UNARY(uncertainNegate, UncertainDouble, UncertainDouble, negateUncertainDouble(a), 0)

/* Change the time zone and frame.  A frame of -1 is unchanged. */
#define ZONED(name, From, To, expression, field) \
	static SEXP name(SEXP x, SEXP zone, SEXP options) \
	{ RESULTS(common(x, zone), To, From a; const char * z = zoneAt(zone, i); if (z != NULL && get(x, i, &a, sizeof(a))) { value = expression; code = field; } else isNA = 1; ) }
ZONED(utcToZone, UTCDatetime, LocalDatetime, createLocalDatetimeFromUTCDatetime(a, z, u8(OPTION(0)), cal(OPTION(1)), a.futureAdjust == 2 ? 2 : 1), value.ldtInit)
ZONED(localToZone, LocalDatetime, LocalDatetime, translateLocalDatetime(a, *z ? z : getLDTTimeZoneName(a), OPTION(0) < 0 ? getFrame(a.tzFields) : u8(OPTION(0))), value.ldtInit)
ZONED(lccToZone, LocalCalCoordsDT, LocalCalCoordsDT, translateLocalCalCoordsDT(a, *z ? z : a.timezone, OPTION(0) < 0 ? a.frame : u8(OPTION(0))), value.lccInit)
ZONED(calToLcc, CalCoords, LocalCalCoordsDT, createLocalCalCoordsDTFromCalCoords(a, z, u8(OPTION(0)), u8(OPTION(1)), u8(OPTION(2))), value.lccInit)

/* Functions of two values */
#define BINARY(name, A, B, To, expression, field) \
	static SEXP name(SEXP x, SEXP y) \
	{ RESULTS(common(x, y), To, A a; B b; if (get(x, i, &a, sizeof(a)) && get(y, i, &b, sizeof(b))) { value = expression; code = field; } else isNA = 1; )  }
#define UTC_NEXT (a.futureAdjust == 2 ? 2 : 1)
#define LOCAL_NEXT (getFutureAdjust(a.tzFields) == 2 ? 2 : 1)
BINARY(utcMinusUtc, UTCDatetime, UTCDatetime, TAIRelDatetime, diffUTCDatetimes(a, b), value.relInit)
BINARY(localMinusLocal, LocalDatetime, LocalDatetime, TAIRelDatetime, diffLocalDatetimes(a, b), value.relInit)
BINARY(utcPlusRel, UTCDatetime, TAIRelDatetime, UTCDatetime, addRelToUTCDatetime(a, b, UTC_NEXT), value.taiInit)
BINARY(utcMinusRel, UTCDatetime, TAIRelDatetime, UTCDatetime, subtractRelFromUTCDatetime(a, b, UTC_NEXT), value.taiInit)
BINARY(utcPlusRelCal, UTCDatetime, RelCalCoords, UTCDatetime, addRelCalToUTCDatetime(a, b, UTC_NEXT), value.taiInit)
BINARY(utcMinusRelCal, UTCDatetime, RelCalCoords, UTCDatetime, subtractRelCalFromUTCDatetime(a, b, UTC_NEXT), value.taiInit)
BINARY(localPlusRel, LocalDatetime, TAIRelDatetime, LocalDatetime, addRelToLocalDatetime(a, b, LOCAL_NEXT), value.ldtInit)
BINARY(localMinusRel, LocalDatetime, TAIRelDatetime, LocalDatetime, subtractRelFromLocalDatetime(a, b, LOCAL_NEXT), value.ldtInit)
BINARY(localPlusRelCal, LocalDatetime, RelCalCoords, LocalDatetime, addRelCalToLocalDatetime(a, b, LOCAL_NEXT), value.ldtInit)
BINARY(localMinusRelCal, LocalDatetime, RelCalCoords, LocalDatetime, subtractRelCalFromLocalDatetime(a, b, LOCAL_NEXT), value.ldtInit)
BINARY(lccMinusLcc, LocalCalCoordsDT, LocalCalCoordsDT, TAIRelDatetime, diffLocalCalCoordsDTs(a, b), value.relInit)
BINARY(lccPlusRel, LocalCalCoordsDT, TAIRelDatetime, LocalCalCoordsDT, addRelToLocalCalCoordsDT(a, b, UTC_NEXT), value.lccInit)
BINARY(lccMinusRel, LocalCalCoordsDT, TAIRelDatetime, LocalCalCoordsDT, subtractRelFromLocalCalCoordsDT(a, b, UTC_NEXT), value.lccInit)
BINARY(lccPlusRelCal, LocalCalCoordsDT, RelCalCoords, LocalCalCoordsDT, addRelCalToLocalCalCoordsDT(a, b, UTC_NEXT), value.lccInit)
BINARY(lccMinusRelCal, LocalCalCoordsDT, RelCalCoords, LocalCalCoordsDT, subtractRelCalFromLocalCalCoordsDT(a, b, UTC_NEXT), value.lccInit)
BINARY(calPlusRelCal, CalCoords, RelCalCoords, CalCoords, addRelCalToCalCoords(a, b), value.ccInit)
BINARY(calMinusRelCal, CalCoords, RelCalCoords, CalCoords, subtractRelCalFromCalCoords(a, b), value.ccInit)
BINARY(calMinusCal, CalCoords, CalCoords, RelCalCoords, diffCalCoords(a, b), value.rccInit)
BINARY(utcCalendarDifference, UTCDatetime, UTCDatetime, RelCalCoords, calendarDifferenceUTCDatetimes(a, b), value.rccInit)
BINARY(localCalendarDifference, LocalDatetime, LocalDatetime, RelCalCoords, calendarDifferenceLocalDatetimes(a, b), value.rccInit)
BINARY(calPlusOffset, CalCoords, UTCOffset, CalCoords, offsetCalCoords(a, b), value.ccInit)
BINARY(offsetPlusOffset, UTCOffset, UTCOffset, UTCOffset, addUTCOffsets(a, b), value.uOffInit)
BINARY(offsetMinusOffset, UTCOffset, UTCOffset, UTCOffset, subtractUTCOffsets(a, b), value.uOffInit)
BINARY(relPlusRel, TAIRelDatetime, TAIRelDatetime, TAIRelDatetime, addRelDatetimes(a, b), value.relInit)
BINARY(relMinusRel, TAIRelDatetime, TAIRelDatetime, TAIRelDatetime, subtractRelDatetimes(a, b), value.relInit)
BINARY(relOverRel, TAIRelDatetime, TAIRelDatetime, UncertainDouble, ratioRelDatetimes(a, b), 0)
/* An exact whole number is multiplied exactly */
BINARY(relTimes, TAIRelDatetime, UncertainDouble, TAIRelDatetime, b.uncertainty == 0. && fabs(b.value) <= 2147483647. ? intMultRelDatetime((int32_t)b.value, a) :
	doubleMultRelDatetime(b, a), value.relInit)
BINARY(uncertainPlus, UncertainDouble, UncertainDouble, UncertainDouble, addUncertainDoubles(a, b), 0)
BINARY(uncertainMinus, UncertainDouble, UncertainDouble, UncertainDouble, subtractUncertainDoubles(a, b), 0)
BINARY(uncertainTimes, UncertainDouble, UncertainDouble, UncertainDouble, multiplyUncertainDoubles(a, b), 0)
BINARY(uncertainOver, UncertainDouble, UncertainDouble, UncertainDouble, divideUncertainDoubles(a, b), 0)

/* The 20 comparisons that consider uncertainty */
#define COMPARISONS(X) X(mustEqual) X(mayNotEqual) X(isEqualMidpoint) X(isNotEqualMidpoint) X(canEqual) X(cannotEqual) X(isEqualRange) \
	X(isNotEqualRange) X(mustBeGreater) X(mayBeLessOrEqual) X(isGreaterMidpoint) X(isLessOrEqualMidpoint) X(canBeGreater) X(mustBeLessOrEqual) \
	X(mustBeLess) X(mayBeGreaterOrEqual) X(isLessMidpoint) X(isGreaterOrEqualMidpoint) X(canBeLess) X(mustBeGreaterOrEqual)
static SEXP compare(SEXP x, SEXP y, SEXP name)
{
	static const struct { const char * name; int (*utc)(UTCDatetime, UTCDatetime); int (*local)(LocalDatetime, LocalDatetime); int (*uncertain)(UncertainDouble, UncertainDouble); } table[] = {
#define X(f) { #f, f##UTCDatetimes, f##LocalDatetimes, f##UncertainDoubles },
		COMPARISONS(X)
#undef X
	};
	const int isUTC = inherits(x, "utc_datetime"), isLocal = inherits(x, "local_datetime");
	R_xlen_t i, n = common(x, y);
	SEXP result = PROTECT(allocVector(LGLSXP, n));
	size_t k;
	for (k = 0; k < sizeof(table) / sizeof(table[0]); k++) if (strcmp(CHAR(STRING_ELT(name, 0)), table[k].name) == 0) break;
	if (k == sizeof(table) / sizeof(table[0])) error("There is no such comparison");
	for (i = 0; i < n; i++)
	{
		UTCDatetime a, b;
		UncertainDouble c, d;
		LocalDatetime e, f;
		if (isLocal) LOGICAL(result)[i] = get(x, i, &e, sizeof(e)) && get(y, i, &f, sizeof(f)) ? table[k].local(e, f) != 0 : NA_LOGICAL;
		else if (isUTC) LOGICAL(result)[i] = get(x, i, &a, sizeof(a)) && get(y, i, &b, sizeof(b)) ? table[k].utc(a, b) != 0 : NA_LOGICAL;
		else LOGICAL(result)[i] = get(x, i, &c, sizeof(c)) && get(y, i, &d, sizeof(d)) ? table[k].uncertain(c, d) != 0 : NA_LOGICAL;
	}
	UNPROTECT(1);
	return result;
}
static SEXP probability(SEXP x, SEXP y)
{
	const int isLocal = inherits(x, "local_datetime");
	R_xlen_t i, n = common(x, y);
	SEXP result = PROTECT(allocVector(REALSXP, n));
	for (i = 0; i < n; i++)
	{
		UTCDatetime a, b;
		LocalDatetime e, f;
		if (isLocal) REAL(result)[i] = get(x, i, &e, sizeof(e)) && get(y, i, &f, sizeof(f)) ? probabilityLessLocalDatetimes(e, f) : NA_REAL;
		else REAL(result)[i] = get(x, i, &a, sizeof(a)) && get(y, i, &b, sizeof(b)) ? probabilityLessUTCDatetimes(a, b) : NA_REAL;
	}
	UNPROTECT(1);
	return result;
}
/* The earliest and latest times that all of the values have in common, or two NA */
#define COMMON_RANGE(name, Type, function) \
	static SEXP name(SEXP x) \
	{ \
		R_xlen_t i, n = XLENGTH(x); \
		SEXP result = PROTECT(allocVector(VECSXP, 2)); \
		Type * times = (Type *)R_alloc((size_t)n, sizeof(Type)), ends[2]; \
		int any = n > 0 && n <= INT_MAX; \
		for (i = 0; i < n && any; i++) any = get(x, i, &times[i], sizeof(Type)); \
		any = any && function(times, (int)n, &ends[0], &ends[1]); \
		for (i = 0; i < 2; i++) SET_VECTOR_ELT(result, i, bytesOf(any ? &ends[i] : NULL, sizeof(Type))); \
		UNPROTECT(1); \
		return result; \
	}
COMMON_RANGE(utcCommon, UTCDatetime, commonRangeUTCDatetimes)
COMMON_RANGE(localCommon, LocalDatetime, commonRangeLocalDatetimes)
/* Compare two values of another type: -1, 0 or 1 */
#define ORDER(name, Type, less, equal) \
	static SEXP name(SEXP x, SEXP y) \
	{ \
		R_xlen_t i, n = common(x, y); \
		SEXP result = PROTECT(allocVector(INTSXP, n)); \
		for (i = 0; i < n; i++) \
		{ \
			Type a, b; \
			INTEGER(result)[i] = !get(x, i, &a, sizeof(a)) || !get(y, i, &b, sizeof(b)) ? NA_INTEGER : equal(a, b) ? 0 : less(a, b) ? -1 : 1; \
		} \
		UNPROTECT(1); \
		return result; \
	}
ORDER(relOrder, TAIRelDatetime, isLessRelDatetimes, isEqualRelDatetimes)
ORDER(dateOrder, DateCoords, isLessDateCoords, isEqualDateCoords)
ORDER(calOrder, CalCoords, isLessCalCoords, isEqualCalCoords)
ORDER(lccOrder, LocalCalCoordsDT, isLessLocalCalCoordsDT, isEqualLocalCalCoordsDT)
ORDER(utcOrder, UTCDatetime, isLessMidpointUTCDatetimes, isEqualMidpointUTCDatetimes)

/* Text */
#define FORMAT(name, Type, expression) \
	static SEXP name(SEXP x, SEXP options) \
	{ \
		R_xlen_t i, n = XLENGTH(x); \
		SEXP result = PROTECT(allocVector(STRSXP, n)); \
		for (i = 0; i < n; i++) \
		{ \
			Type a; \
			char s[160]; \
			SET_STRING_ELT(result, i, get(x, i, &a, sizeof(a)) ? mkChar(expression) : NA_STRING); \
		} \
		UNPROTECT(1); \
		return result; \
	}
FORMAT(utcText, UTCDatetime, asStringUTCDatetime(a, s, (uint32_t)OPTION(0)))
FORMAT(localText, LocalDatetime, asStringLocalDatetime(a, s))
FORMAT(utcISO, UTCDatetime, asISOUTCDatetime(a, s))
FORMAT(localISO, LocalDatetime, asISOLocalDatetime(a, s))
FORMAT(lccText, LocalCalCoordsDT, asStringLocalCalCoordsDT(a, s))
FORMAT(calText, CalCoords, asStringCalCoords(a, s))
FORMAT(dateText, DateCoords, asStringDateCoords(a, s))
FORMAT(relText, TAIRelDatetime, asStringTAIRelDatetime(a, s))
FORMAT(relCalText, RelCalCoords, asStringRelCalCoords(a, s))
FORMAT(offsetText, UTCOffset, ((void)s, asStringUTCOffset(a)))
FORMAT(uncertainText, UncertainDouble, ((void)s, asStringUncertainDouble(a)))
FORMAT(localAbbreviation, LocalDatetime, getTimeZoneAbbreviation(a, s))
FORMAT(localZone, LocalDatetime, ((void)s, getLDTTimeZoneName(a)))
FORMAT(lccZone, LocalCalCoordsDT, ((void)s, a.timezone))

/* Fields, as a list of numeric vectors.  The names are added in R. */
#define FIELDS(name, Type, count, ...) \
	static SEXP name(SEXP x) \
	{ \
		R_xlen_t i, n = XLENGTH(x); \
		int k; \
		SEXP result = PROTECT(allocVector(VECSXP, count)); \
		for (k = 0; k < count; k++) SET_VECTOR_ELT(result, k, allocVector(REALSXP, n)); \
		for (i = 0; i < n; i++) \
		{ \
			Type a; \
			if (get(x, i, &a, sizeof(a))) \
			{ \
				double v[count] = { __VA_ARGS__ }; \
				for (k = 0; k < count; k++) REAL(VECTOR_ELT(result, k))[i] = v[k]; \
			} \
			else for (k = 0; k < count; k++) REAL(VECTOR_ELT(result, k))[i] = NA_REAL; \
		} \
		UNPROTECT(1); \
		return result; \
	}
#define YEAR(d) (d).gigayear * 1e9 + (d).year
#define TICKS(t) (double)((t).seconds / e9), (double)((t).seconds % e9), (double)((t).attoseconds % e18 / e9), (double)((t).attoseconds % e9)
FIELDS(utcFields, UTCDatetime, 16, YEAR(a), a.month, a.dayOfMonth, a.hour, a.minute, a.second, getUTCNanosecond(a), getUTCAttosecond(a),
	a.precision, a.uncertainty, secondsUncertainty(a.uncertainty, a.precision, 0), a.futureAdjust, TICKS(a.tai))
FIELDS(utcMidpoints, UTCDatetime, 4, TICKS(midpointOfUTCDatetime(a)))
FIELDS(localMidpoints, LocalDatetime, 4, TICKS(midpointOfLocalDatetime(a)))
FIELDS(localFields, LocalDatetime, 20, YEAR(a), a.month, a.dayOfMonth, a.hour, a.minute, a.second, getLDTNanoSecond(a), getLDTAttosecond(a),
	a.precision, a.uncertainty, secondsUncertainty(a.uncertainty, a.precision, 0), getFutureAdjust(a.tzFields), TICKS(a.tai),
	a.calendar % e9, getFrame(a.tzFields), getBOrA(a.tzFields), a.sToWMinutes)
FIELDS(dateFields, DateCoords, 6, YEAR(a), a.month, a.dayOfMonth, a.calendar % e9, dayOfTheWeek(a), dayOfYearFromDate(a))
FIELDS(calFields, CalCoords, 9, YEAR(a.date), a.date.month, a.date.dayOfMonth, a.time.hour, a.time.minute, a.time.second, a.time.nanosecond, a.time.attosecond, a.date.calendar % e9)
FIELDS(lccFields, LocalCalCoordsDT, 10, YEAR(a.cc.date), a.cc.date.month, a.cc.date.dayOfMonth, a.cc.time.hour, a.cc.time.minute, a.cc.time.second,
	a.cc.time.nanosecond, a.cc.time.attosecond, a.cc.date.calendar % e9, a.frame)
FIELDS(relFields, TAIRelDatetime, 9, doubleSecondsRelDatetime(a), a.precision, a.uncertainty, secondsUncertainty(a.uncertainty, a.precision, 1),
	isNegativeRelTicks(a.relTicks), TICKS(a.relTicks))
#define PART(v) (a.isNegative ? -(double)(v) : (double)(v))
FIELDS(relCalFields, RelCalCoords, 11, PART(a.gigayears * 1e9 + a.years), PART(a.months), PART(a.days), PART(a.hours), PART(a.minutes), PART(a.seconds),
	PART(a.nanoseconds), PART(a.attoseconds), a.precision, a.uncertainty, a.endOfMonth)
FIELDS(offsetFields, UTCOffset, 2, (((a.days * 24. + a.hours) * 60 + a.minutes) * 60 + a.seconds + a.hundredths / 100.) * (a.isNegative ? -1 : 1), a.offsetType)
FIELDS(uncertainFields, UncertainDouble, 4, a.value, a.precision, a.uncertainty, a.precision * a.uncertainty)

/* The message for an error code.  The kind is 0 for a date and time, 1 for a length, and 2 for an offset. */
static SEXP describe(SEXP code, SEXP kind)
{
	char s[1600];
	int c = asInteger(code), k = asInteger(kind);
	return mkString(k == 0 ? reportUTCConstructionError((uint16_t)c, s, sizeof(s), 0) : k == 1 ? reportTAIRelConstructionError((uint8_t)c, s, sizeof(s), 0) :
		reportUTCOffsetConstructionError((uint8_t)c, s, sizeof(s), 0));
}
static SEXP zones(SEXP older)
{
	uint32_t zone, name, n = 0, pass;
	SEXP result = R_NilValue;
	for (pass = 0; pass < 2; pass++)
	{
		n = 0;
		for (zone = 0; *getTimeZoneName(zone, 0); zone++)
			for (name = 0; (name == 0 || asLogical(older)) && *getTimeZoneName(zone, name); name++)
			{
				if (pass == 1) SET_STRING_ELT(result, n, mkChar(getTimeZoneName(zone, name)));
				n++;
			}
		if (pass == 0) result = PROTECT(allocVector(STRSXP, n));
	}
	UNPROTECT(1);
	return result;
}

static SEXP versions(void)
{
	SEXP result = PROTECT(allocVector(STRSXP, 2));
	SET_STRING_ELT(result, 0, mkChar(getLibraryVersion()));
	SET_STRING_ELT(result, 1, mkChar(getTimeZoneDataVersion()));
	UNPROTECT(1);
	return result;
}
static SEXP leapSecond(void)
{
	RESULTS(1, DateCoords, value = getLastLeapSecond(); code = value.dateInit; )
}

#define ENTRY(name, count) { #name, (DL_FUNC)&name, count }
static const R_CallMethodDef entries[] = {
	ENTRY(newUtc, 1), ENTRY(newUtcFraction, 1), ENTRY(newLocal, 2), ENTRY(newDate, 1), ENTRY(newDateFromDay, 1), ENTRY(newDateFromRule, 1),
	ENTRY(newCal, 1), ENTRY(newRel, 1), ENTRY(newRelFraction, 1), ENTRY(newRelCal, 1), ENTRY(newOffset, 2), ENTRY(newUncertain, 1),
	ENTRY(readUtc, 2), ENTRY(readLocal, 3), ENTRY(utcISO, 2), ENTRY(localISO, 2), ENTRY(localNextChange, 2), ENTRY(localPreviousChange, 2),
	ENTRY(versions, 0), ENTRY(readRel, 1), ENTRY(readRelCal, 1), ENTRY(newUtcUnix, 1), ENTRY(newUtcJulian, 1), ENTRY(newUtcGps, 1),
	ENTRY(utcCounts, 1), ENTRY(utcRound, 2), ENTRY(localRound, 2), ENTRY(localAbbreviation, 2), ENTRY(probability, 2), ENTRY(utcCommon, 1), ENTRY(localCommon, 1), ENTRY(leapSecond, 0),
	ENTRY(utcAdjust, 2), ENTRY(localAdjust, 2), ENTRY(localToUtc, 2), ENTRY(localUtcOffset, 2), ENTRY(localToLcc, 2), ENTRY(lccToUtc, 2), ENTRY(lccToLocal, 2),
	ENTRY(lccToCal, 2), ENTRY(utcToCal, 2), ENTRY(calToUtc, 2), ENTRY(calToDate, 2), ENTRY(calToCalendar, 2), ENTRY(dateToCalendar, 2),
	ENTRY(relNegate, 2), ENTRY(relCalNegate, 2), ENTRY(offsetNegate, 2), ENTRY(uncertainNegate, 2),
	ENTRY(utcToZone, 3), ENTRY(localToZone, 3), ENTRY(lccToZone, 3), ENTRY(calToLcc, 3),
	ENTRY(utcMinusUtc, 2), ENTRY(localMinusLocal, 2), ENTRY(utcCalendarDifference, 2), ENTRY(localCalendarDifference, 2), ENTRY(utcPlusRel, 2), ENTRY(utcMinusRel, 2), ENTRY(utcPlusRelCal, 2), ENTRY(utcMinusRelCal, 2),
	ENTRY(localPlusRel, 2), ENTRY(localMinusRel, 2), ENTRY(localPlusRelCal, 2), ENTRY(localMinusRelCal, 2),
	ENTRY(lccMinusLcc, 2), ENTRY(lccPlusRel, 2), ENTRY(lccMinusRel, 2), ENTRY(lccPlusRelCal, 2), ENTRY(lccMinusRelCal, 2),
	ENTRY(calPlusRelCal, 2), ENTRY(calMinusRelCal, 2), ENTRY(calMinusCal, 2), ENTRY(calPlusOffset, 2), ENTRY(offsetPlusOffset, 2),
	ENTRY(offsetMinusOffset, 2), ENTRY(relPlusRel, 2), ENTRY(relMinusRel, 2), ENTRY(relOverRel, 2), ENTRY(relTimes, 2),
	ENTRY(uncertainPlus, 2), ENTRY(uncertainMinus, 2), ENTRY(uncertainTimes, 2), ENTRY(uncertainOver, 2), ENTRY(compare, 3),
	ENTRY(relOrder, 2), ENTRY(dateOrder, 2), ENTRY(calOrder, 2), ENTRY(lccOrder, 2), ENTRY(utcOrder, 2),
	ENTRY(utcText, 2), ENTRY(localText, 2), ENTRY(lccText, 2), ENTRY(calText, 2), ENTRY(dateText, 2), ENTRY(relText, 2),
	ENTRY(relCalText, 2), ENTRY(offsetText, 2), ENTRY(uncertainText, 2), ENTRY(localZone, 2), ENTRY(lccZone, 2),
	ENTRY(utcFields, 1), ENTRY(utcMidpoints, 1), ENTRY(localMidpoints, 1), ENTRY(localFields, 1), ENTRY(dateFields, 1), ENTRY(calFields, 1), ENTRY(lccFields, 1), ENTRY(relFields, 1),
	ENTRY(relCalFields, 1), ENTRY(offsetFields, 1), ENTRY(uncertainFields, 1), ENTRY(describe, 2), ENTRY(zones, 1),
	{ NULL, NULL, 0 }
};
void attribute_visible R_init_ultimatedatetime(DllInfo * info)
{
	R_registerRoutines(info, NULL, entries, NULL, NULL);
	R_useDynamicSymbols(info, FALSE);
	R_forceSymbols(info, TRUE);
}
