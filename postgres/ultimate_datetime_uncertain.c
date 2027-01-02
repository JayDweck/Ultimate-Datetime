/*	PostgreSQL types for times and numbers with uncertainty, and for time zones, using the Ultimate Datetime library

	utc_datetime		A time in UTC, with a precision and an uncertainty.  24 bytes.
	local_datetime		The same in a time zone and on a calendar.  32 bytes.
	uncertain_double	A number with an uncertainty.  16 bytes.

	The first 20 bytes of the 2 times are the same, and the first 16 are the same as a tai_datetime.  So most functions, such as
	those for indexes, are the same for both.  Calendar fields are not stored.  Instead, a value has what is needed to find
	the date and time that it had when it was stored, even if leap seconds or time zones have changed since then.
*/
#include "ultimate_datetime_pg.h"

#include <float.h>
#include "catalog/pg_type_d.h"
#include "common/shortest_dec.h"
#include "nodes/miscnodes.h"
#include "utils/array.h"
#include "utils/float.h"
#include "utils/lsyscache.h"
#include "utils/rangetypes.h"

#define BEFORE_JUMP 1	// Just before one of the times when UTC went back, so it has the same count as a time after it
#define KEEP_INSTANT 2	// adjust keeps the instant instead of the date and time
#define LOCAL_UNIT 16	// A local_datetime that is a whole unit, such as a day.  Its length depends on the time zone.
#define FRAME_SHIFT 2	// 0 is wall, 1 is standard and 2 is universal time, so that most values have no flags
#define FRAME(flags) ((uint8_t) (2 - ((flags) >> FRAME_SHIFT & 3))) // For the library, 2 is wall and 0 is universal time

typedef struct
{
	int64 seconds;
	int64 attos;
	int8 precision;		// As in the library
	int8 uncertainty;
	uint8 flags;
	uint8 leaps;		// The number of leap seconds that the library knew
	int32 zero;			// Every byte has a value, since PostgreSQL can compare them
} UtcValue;

typedef struct
{
	int64 seconds;
	int64 attos;
	int8 precision;
	int8 uncertainty;
	uint8 flags;
	uint8 leaps;
	int32 offset;		// The local time minus UTC when it was stored, in hundredths of a second
	uint32 calendar;
	uint16 zone;		// The permanent number of the time zone
	uint16 zero;
} LocalValue;

StaticAssertDecl(sizeof(UtcValue) == 24, "utc_datetime must be 24 bytes");
StaticAssertDecl(sizeof(LocalValue) == 32, "local_datetime must be 32 bytes");

#define PG_GETARG_UTC(n) ((UtcValue *) PG_GETARG_POINTER(n))
#define PG_GETARG_LOCAL(n) ((LocalValue *) PG_GETARG_POINTER(n))

//******** Uncertainty, as text such as "5 minutes" or "0.5 seconds to the second"

static const char * const unitNames[] = { "second", "minute", "hour", "day", "month", "year" }; // Precision 0 to 5

static void appendPower(StringInfo s, const char * digits, int power)
{
	// digits * 10^power without an exponent, where digits is a whole number
	int length = (int) strlen(digits), i;
	if (power >= 0)
	{
		appendStringInfoString(s, digits);
		for (i = 0; i < power; i++) appendStringInfoChar(s, '0');
	}
	else if (length > -power)
	{
		appendBinaryStringInfo(s, digits, length + power);
		appendStringInfo(s, ".%s", digits + length + power);
	}
	else
	{
		appendStringInfoString(s, "0.");
		for (i = length; i < -power; i++) appendStringInfoChar(s, '0');
		appendStringInfoString(s, digits);
	}
}

static void appendUnits(StringInfo s, int count, int precision)
{
	char digits[12];
	int power = (precision > 5 ? precision - 5 : precision < 0 ? precision : 0);
	snprintf(digits, sizeof(digits), "%d", count);
	appendPower(s, digits, power);
	appendStringInfo(s, " %s%s", unitNames[Max(0, Min(precision, 5))], count == 1 && power == 0 ? "" : "s");
}

static void appendUncertainty(StringInfo s, int precision, int uncertainty)
{
	if (uncertainty > 0) appendUnits(s, uncertainty, precision);
	else
	{
		// A negative uncertainty is a number of the next smaller unit, and 0 is a whole unit, such as "to the day"
		if (uncertainty < 0)
		{
			appendUnits(s, -uncertainty, precision - 1);
			appendStringInfoChar(s, ' ');
		}
		appendStringInfoString(s, "to the ");
		if (precision >= 0 && precision <= 5) appendStringInfoString(s, unitNames[precision]);
		else appendUnits(s, 1, precision);
	}
}

static bool parseUnits(const char ** text, int * count, int * precision)
{
	// A number with one digit that is not 0, or a whole number of units such as 30 minutes
	static const struct { const char * name; int precision; int power; } units[] = {
		{ "s", 0, 0 }, { "second", 0, 0 }, { "seconds", 0, 0 }, { "ms", 0, -3 }, { "us", 0, -6 }, { "ns", 0, -9 },
		{ "minute", 1, 0 }, { "minutes", 1, 0 }, { "hour", 2, 0 }, { "hours", 2, 0 }, { "day", 3, 0 }, { "days", 3, 0 },
		{ "month", 4, 0 }, { "months", 4, 0 }, { "year", 5, 0 }, { "years", 5, 0 } };
	const char * p = skipSpaces(*text);
	int64 digits = 0;
	int power = 0, exponent = 0, i;
	bool point = false, any = false;

	for (; isdigit((unsigned char) *p) || (*p == '.' && !point); p++)
	{
		if (*p == '.') point = true;
		else
		{
			any = true;
			if (point) power--;
			// Keep zeros at the end as a power of 10
			if (*p == '0' && digits != 0) exponent++;
			else if (*p != '0')
			{
				for (; exponent > 0; exponent--) if (digits < 1000) digits *= 10;
				digits = digits * 10 + (*p - '0');
				if (digits > 1000) return false;
			}
		}
	}
	if (!any && *p != '\0' && !point)
	{
		// "to the minute"
		digits = 1;
		any = true;
	}
	power += exponent;
	if ((*p == 'e' || *p == 'E') && (isdigit((unsigned char) p[1]) || ((p[1] == '-' || p[1] == '+') && isdigit((unsigned char) p[2]))))
	{
		int64 n;
		int sign = (p[1] == '-' ? -1 : 1);
		p += (isdigit((unsigned char) p[1]) ? 1 : 2);
		if (parseNumber(&p, 3, &n) == 0) return false;
		power += sign * (int) n;
	}
	if (!any || digits == 0) return false;
	p = skipSpaces(p);
	for (i = 0; i < (int) lengthof(units); i++) if (parseWord(&p, units[i].name)) break;
	if (i == (int) lengthof(units)) return false;
	power += units[i].power;
	*precision = units[i].precision;
	// Whole numbers of the units that do not have powers of 10
	while (power > 0 && (*precision > 0 && *precision < 5 ? digits < 1000 : *precision == 0 && digits * 10 < 60))
	{
		digits *= 10;
		power--;
	}
	if (power != 0)
	{
		if (digits > 9 || (*precision > 0 && *precision < 5) || (*precision == 0 && power > 0) || (*precision == 5 && power < 0)) return false;
		*precision += power;
	}
	*count = (int) digits;
	*text = skipSpaces(p);
	return digits <= 127 && *precision >= -19 && *precision <= 15;
}

static bool parseWholeUnit(const char ** text, int8 * precision, int8 * uncertainty)
{
	// "to the day", for the whole day.  It begins at the time that was given, which is not cut to the unit.  E.g., a day in New York
	//	that was converted to UTC begins at 04:00 or 05:00, and its text must restore the same value.
	const char * p = *text;
	int one, unit;
	if (!parseWord(&p, "to")) return false;
	p = skipSpaces(p);
	if (!parseWord(&p, "the") || !parseUnits(&p, &one, &unit) || one != 1 || unit < -18 || !isWholeUnit((int8) unit, 0)) return false;
	*precision = (int8) unit;
	*uncertainty = 0;
	*text = p;
	return true;
}

static bool parseUncertainty(const char ** text, int8 * precision, int8 * uncertainty)
{
	// "exact", or a number of units, and then an optional "to the" and a larger unit
	int count, unit;
	*precision = NO_PRECISION;
	*uncertainty = 0;
	if (parseWord(text, "exact"))
	{
		*text = skipSpaces(*text);
		return true;
	}
	if (parseWholeUnit(text, precision, uncertainty)) return true;
	if (!parseUnits(text, &count, &unit)) return false;
	if (parseWord(text, "to"))
	{
		int one, larger;
		*text = skipSpaces(*text);
		if (!parseWord(text, "the") || !parseUnits(text, &one, &larger) || one != 1 || larger != unit + 1) return false;
		*precision = (int8) larger;
		*uncertainty = (int8) -count;
	}
	else
	{
		if (unit < -18) return false;
		*precision = (int8) unit;
		*uncertainty = (int8) count;
	}
	return isValidUncertainty(*uncertainty, *precision, 0) != 0;
}

static bool parsePlusMinus(const char ** text)
{
	if (strncmp(*text, "+/-", 3) == 0) *text = skipSpaces(*text + 3);
	else if (strncmp(*text, "\xC2\xB1", 2) == 0) *text = skipSpaces(*text + 2); // The plus-minus sign in UTF-8
	else return false;
	return true;
}

#define UNCERTAINTY_HINT "Use an uncertainty such as \"5 minutes\", \"0.001 seconds\" or \"20 years\".  Only minutes, hours, days, months and seconds up to 59 can have 2 digits."

static bool parseOptions(const char ** text, uint8 * flags, uint32 * calendar)
{
	// (keep instant), and for a local time also standard, universal, and Julian, Swedish or Julian to a date
	const char * p = *text;
	if (*p != '(') return true;
	do
	{
		p = skipSpaces(p + 1);
		if (parseWord(&p, "keep"))
		{
			p = skipSpaces(p);
			if (!parseWord(&p, "instant")) return false;
			*flags |= KEEP_INSTANT;
		}
		else if (calendar == NULL) return false;
		else if (parseWord(&p, "standard")) *flags |= 1 << FRAME_SHIFT;
		else if (parseWord(&p, "universal")) *flags |= 2 << FRAME_SHIFT;
		else if (parseWord(&p, "Swedish")) *calendar = 2;
		else if (parseWord(&p, "Julian"))
		{
			*calendar = 1;
			p = skipSpaces(p);
			if (parseWord(&p, "to"))
			{
				int64 year, month, day;
				p = skipSpaces(p);
				if (parseNumber(&p, 4, &year) != 4 || *p++ != '-' || parseNumber(&p, 2, &month) != 2 || *p++ != '-' || parseNumber(&p, 2, &day) != 2) return false;
				*calendar = (uint32) ((year * 100 + month) * 100 + day);
				if (!isValidCalendar(*calendar)) return false;
			}
		}
		else return false;
		p = skipSpaces(p);
	} while (*p == ',');
	if (*p != ')' || (*flags >> FRAME_SHIFT) > 2) return false;
	*text = skipSpaces(p + 1);
	return true;
}

static void appendOptions(StringInfo s, uint8 flags, uint32 calendar)
{
	const char * before = " (";
	int frame = flags >> FRAME_SHIFT & 3;
	if (frame != 0)
	{
		appendStringInfo(s, "%s%s", before, frame == 1 ? "standard" : "universal");
		before = ", ";
	}
	if (calendar != 0)
	{
		if (calendar <= 2) appendStringInfo(s, "%s%s", before, calendar == 1 ? "Julian" : "Swedish");
		else appendStringInfo(s, "%sJulian to %04u-%02u-%02u", before, calendar / 10000, calendar / 100 % 100, calendar % 100);
		before = ", ";
	}
	if (flags & KEEP_INSTANT)
	{
		appendStringInfo(s, "%skeep instant", before);
		before = ", ";
	}
	if (before[0] == ',') appendStringInfoChar(s, ')');
}

//******** Values and the types of the library

static int newLeapSeconds(int64 seconds, int leaps)
{
	// The number of leap seconds before a time that were added to the library after it was stored.  Before that, the time that
	//	had this count was this many seconds later.
	static int64 starts[numLeapSeconds]; // Of each leap second
	static bool initialized = false;
	int i, added = 0;
	if (leaps >= numLeapSeconds) return 0; // Also if it is from a newer library
	if (!initialized)
	{
		for (i = 0; i < numLeapSeconds; i++)
		{
			Fields f = { 0 };
			f.year = UTCLeapDates[i][0];
			f.month = UTCLeapDates[i][1];
			f.day = UTCLeapDates[i][2];
			f.hour = 23;
			f.minute = 59;
			f.second = 60;
			starts[i] = (int64) utcOfFields(&f).tai.seconds;
		}
		initialized = true;
	}
	// Without this leap second, its count was midnight
	for (i = leaps; i < numLeapSeconds; i++) if (seconds >= starts[i] - added) added++;
	return added;
}

static UTCDatetime utcOf(const UtcValue * v)
{
	// The current UTC time of the instant.  The precision is not given to the library, as it would round the time.
	TAITicks t;
	UTCDatetime utc;
	t.seconds = (uint64) v->seconds;
	t.attoseconds = (uint64) v->attos;
	utc = deriveUTCDatetimeNearJump(t, NO_PRECISION, 0, 1, (v->flags & BEFORE_JUMP) != 0);
	utc.precision = v->precision;
	utc.uncertainty = v->uncertainty;
	return utc;
}

static UTCDatetime comparable(const UtcValue * v)
{
	// Only the fields that the comparisons need.  The second is how the library finds the side of a jump.
	UTCDatetime utc = { 0 };
	utc.tai.seconds = (uint64) v->seconds;
	utc.tai.attoseconds = (uint64) v->attos;
	utc.second = (v->flags & BEFORE_JUMP ? 59 : 0);
	utc.precision = v->precision;
	utc.uncertainty = v->uncertainty;
	return utc;
}

static UtcValue shiftedByLeapSeconds(const UtcValue * v)
{
	// With the date and time that it had when it was stored
	UtcValue result = *v;
	if ((v->flags & KEEP_INSTANT) == 0) result.seconds += newLeapSeconds(v->seconds, v->leaps);
	return result;
}

static void setCommon(UtcValue * v, UTCDatetime utc, int8 precision, int8 uncertainty, uint8 flags)
{
	// Set the part that both types have
	v->seconds = (int64) utc.tai.seconds;
	v->attos = (int64) utc.tai.attoseconds;
	v->precision = precision;
	v->uncertainty = defaultUncertainty(uncertainty, precision);
	v->flags = (uint8) ((flags & ~(BEFORE_JUMP | LOCAL_UNIT)) | (isBeforeBackwardJump(utc) ? BEFORE_JUMP : 0));
	v->leaps = numLeapSeconds;
}

static void checkError(uint16_t error)
{
	char text[1000];
	if (error != 0) RANGE_ERROR(errmsg("invalid date or time"), errdetail_internal("%s", describeError(error, text, sizeof(text))));
}

static Datum makeUTC(UTCDatetime utc, int8 precision, int8 uncertainty, uint8 flags)
{
	UtcValue * result = (UtcValue *) palloc0(sizeof(UtcValue));
	checkError(utc.taiInit);
	setCommon(result, utc, precision, uncertainty, flags);
	return PointerGetDatum(result);
}

static const char * zoneName(uint32 zone)
{
	uint32_t index = timeZoneIndexFromNumber(zone);
	return index == numTimeZones ? "" : getTimeZoneName(index, 0);
}

static LocalDatetime localOf(const LocalValue * v)
{
	// The current local time of the instant
	UTCDatetime utc = utcOf((const UtcValue *) v);
	LocalDatetime local;
	utc.precision = NO_PRECISION;
	utc.uncertainty = 0;
	local = createLocalDatetimeFromUTCDatetime(utc, zoneName(v->zone), FRAME(v->flags), v->calendar, 1);
	checkError(local.ldtInit);
	return local;
}

static UncertainTime spanOf(const UtcValue * v)
{
	// What the comparisons need to know.  The end of a whole unit depends on its time zone.
	UTCDatetime utc;
	if (v->flags & LOCAL_UNIT)
	{
		LocalDatetime local = localOf((const LocalValue *) v);
		local.precision = v->precision;
		return uncertainTimeOfLocalDatetime(local);
	}
	if (isWholeUnit(v->precision, v->uncertainty)) return uncertainTimeOfUTCDatetime(utcOf(v));
	utc = comparable(v);
	return createUncertainTime(utc, utc.tai);
}

static Fields localFields(const LocalDatetime * local)
{
	Fields f;
	f.year = (int64) local->gigayear * 1000000000 + local->year;
	f.month = local->month;
	f.day = local->dayOfMonth;
	f.hour = local->hour;
	f.minute = local->minute;
	f.second = local->second;
	f.attos = (int64) getLDTNanoSecond(*local) * 1000000000 + getLDTAttosecond(*local);
	return f;
}

static bool toGregorian(Fields * f, uint32 calendar)
{
	// Change the date to the calendar of a UTC time
	DateCoords d = { 0 };
	int64 giga = f->year / 1000000000;
	if (calendar == 0) return true;
	d.gigayear = (int8_t) giga;
	d.year = (int32_t) (f->year - giga * 1000000000);
	d.month = (uint8_t) f->month;
	d.dayOfMonth = (uint8_t) f->day;
	d.calendar = calendar;
	d = convertToUTCGregorian(d);
	if (d.dateInit != 0) return false;
	f->year = (int64) d.gigayear * 1000000000 + d.year;
	f->month = d.month;
	f->day = d.dayOfMonth;
	return true;
}

static int32 offsetOf(const LocalDatetime * local)
{
	// The local time minus UTC, in hundredths of a second
	Fields a = localFields(local), b = fieldsOfUTC(createUTCDatetimeFromLocalDatetime(*local));
	(void) toGregorian(&a, local->calendar);
	return (int32) ((((dayNumber(&a) - dayNumber(&b)) * 24 + a.hour - b.hour) * 60 + a.minute - b.minute) * 6000 +
		(a.second - b.second) * 100 + (a.attos - b.attos) / INT64CONST(10000000000000000));
}

static Datum makeLocal(LocalDatetime local, int8 precision, int8 uncertainty, uint8 flags)
{
	LocalValue * result = (LocalValue *) palloc0(sizeof(LocalValue));
	checkError(local.ldtInit);
	setCommon((UtcValue *) result, createUTCDatetimeFromLocalDatetime(local), precision, uncertainty, flags);
	if (isWholeUnit(precision, uncertainty)) result->flags |= LOCAL_UNIT;
	result->offset = offsetOf(&local);
	result->calendar = local.calendar;
	result->zone = (uint16) getTimeZone(local.tzFields);
	return PointerGetDatum(result);
}

static bool isOutOfDate(const LocalValue * v, const LocalDatetime * local)
{
	// Whether the date and time when it was stored are not the current ones for this instant
	return offsetOf(local) != v->offset || newLeapSeconds(v->seconds, v->leaps) != 0;
}

static Fields storedFields(const LocalValue * v)
{
	// The local date and time when it was stored, or for (keep instant) the current ones
	LocalDatetime local = localOf(v);
	UtcValue shifted;
	Fields f;
	if ((v->flags & KEEP_INSTANT) || !isOutOfDate(v, &local)) return localFields(&local);
	shifted = shiftedByLeapSeconds((const UtcValue *) v);
	f = fieldsOfUTC(utcOf(&shifted));
	checkError(shiftFields(&f, v->offset));
	if (v->calendar != 0)
	{
		// A zone that is always the same as UTC only changes the calendar
		local = createLocalDatetimeFromUTCDatetime(utcOfFields(&f), "Etc/UTC", 0, v->calendar, 1);
		checkError(local.ldtInit);
		f.year = (int64) local.gigayear * 1000000000 + local.year;
		f.month = local.month;
		f.day = local.dayOfMonth;
	}
	return f;
}

static bool libraryOptions(const DatetimeText * t, int8 * precision, int8 * uncertainty, uint8 * flags)
{
	// What follows the date and time.  Without an uncertainty, it is exact, as for this extension's own form, and not the digits
	//	that were given as in the other languages.  So 23-Jul-2019 and 2019-07-23 are the same here.
	*precision = (t->hasUncertainty ? t->precision : NO_PRECISION);
	*uncertainty = (t->hasUncertainty ? t->uncertainty : 0);
	*flags = (uint8) ((t->keepInstant ? KEEP_INSTANT : 0) | (2 - t->frame) << FRAME_SHIFT);
	return t->hasUncertainty || t->datePrecision <= 3; // A year or a month by itself needs an uncertainty
}

//******** utc_datetime

static bool parseUTC(const char * text, Clock * clock, int8 * precision, int8 * uncertainty, uint8 * flags, bool * badUncertainty)
{
	const char * p = text;
	bool uncertain;
	if (!parseClock(&p, clock)) return false;
	uncertain = parsePlusMinus(&p);
	if (uncertain && !parseUncertainty(&p, precision, uncertainty))
	{
		*badUncertainty = true;
		return false;
	}
	if (!uncertain) uncertain = parseWholeUnit(&p, precision, uncertainty);
	// A year or a month by itself needs an uncertainty
	return (uncertain || clock->hasDay) && parseOptions(&p, flags, NULL) && *p == '\0';
}

PG_FUNCTION_INFO_V1(utc_datetime_in);
Datum utc_datetime_in(PG_FUNCTION_ARGS)
{
	// A date and time, then an optional uncertainty such as +/- 5 minutes, and (keep instant)
	const char * text = PG_GETARG_CSTRING(0);
	Clock clock;
	int8 precision = NO_PRECISION, uncertainty = 0;
	uint8 flags = 0;
	uint16_t error = 0;
	bool badUncertainty = false;
	UTCDatetime utc;

	if (isCompactDate(text) || !parseUTC(text, &clock, &precision, &uncertainty, &flags, &badUncertainty))
	{
		DatetimeText t;
		if (!parseLibraryText(text, &t, &clock))
		{
			if (badUncertainty) TEXT_ERROR(errmsg("invalid uncertainty: \"%s\"", text), errhint(UNCERTAINTY_HINT));
			goto invalid;
		}
		if (!libraryOptions(&t, &precision, &uncertainty, &flags) || t.timezone[0] != '\0' || t.frame == 1 || t.bOrA != 0) goto invalid;
		flags &= KEEP_INSTANT;
		if (!toGregorian(&clock.fields, t.calendar)) error = InvalidDayOfMonth;
	}
	if (clock.offset % 6000 != 0) goto invalid;
	if (error == 0 && clock.offset != 0 && clock.fields.hour < 24 && clock.fields.minute < 60) error = shiftFields(&clock.fields, -clock.offset);
	utc = utcOfFields(&clock.fields);
	if (error == 0) error = utc.taiInit;
	if (error != 0)
	{
		char report[1000];
		TEXT_ERROR(errmsg("invalid date or time: \"%s\"", text), errdetail_internal("%s", describeError(error, report, sizeof(report))));
	}
	return makeUTC(utc, precision, uncertainty, flags);

invalid:
	TEXT_ERROR(errmsg("invalid input syntax for type %s: \"%s\"", "utc_datetime", text),
		errhint("Use a UTC time and an uncertainty, such as \"2019-07-23 10:00 +/- 5 minutes\"."));
}

static Fields utcFields(const UtcValue * v)
{
	UtcValue shifted = shiftedByLeapSeconds(v);
	return fieldsOfUTC(utcOf(&shifted));
}

PG_FUNCTION_INFO_V1(utc_datetime_out);
Datum utc_datetime_out(PG_FUNCTION_ARGS)
{
	UtcValue * v = PG_GETARG_UTC(0);
	Fields f = utcFields(v);
	StringInfoData s;
	initStringInfo(&s);
	appendClock(&s, &f);
	appendStringInfoString(&s, f.year > 0 ? "Z" : "Z BC");
	if (v->precision != NO_PRECISION)
	{
		appendStringInfoString(&s, isWholeUnit(v->precision, v->uncertainty) ? " " : " +/- ");
		appendUncertainty(&s, v->precision, v->uncertainty);
	}
	appendOptions(&s, v->flags & KEEP_INSTANT, 0);
	PG_RETURN_CSTRING(s.data);
}

static void sendCommon(StringInfo s, const UtcValue * v)
{
	pq_sendint64(s, v->seconds);
	pq_sendint64(s, v->attos);
	pq_sendint8(s, (uint8) v->precision);
	pq_sendint8(s, (uint8) v->uncertainty);
	pq_sendint8(s, v->flags);
	pq_sendint8(s, v->leaps);
}

static void receiveCommon(StringInfo s, UtcValue * v, int maxFlags)
{
	v->seconds = pq_getmsgint64(s);
	v->attos = pq_getmsgint64(s);
	v->precision = (int8) pq_getmsgbyte(s);
	v->uncertainty = (int8) pq_getmsgbyte(s);
	v->flags = (uint8) pq_getmsgbyte(s);
	v->leaps = (uint8) pq_getmsgbyte(s);
	if (!isInstant(v->seconds, v->attos) || !isValidUncertainty(v->uncertainty, v->precision, 0) || (v->uncertainty == 0 && v->precision > 5 && v->precision != NO_PRECISION) ||
		(v->flags & ~LOCAL_UNIT) > maxFlags || ((v->flags & LOCAL_UNIT) != 0) != (maxFlags > 3 && isWholeUnit(v->precision, v->uncertainty)))
		ereport(ERROR, (errcode(ERRCODE_INVALID_BINARY_REPRESENTATION), errmsg("invalid date and time in binary form")));
}

PG_FUNCTION_INFO_V1(utc_datetime_send);
Datum utc_datetime_send(PG_FUNCTION_ARGS)
{
	StringInfoData s;
	pq_begintypsend(&s);
	sendCommon(&s, PG_GETARG_UTC(0));
	PG_RETURN_BYTEA_P(pq_endtypsend(&s));
}

PG_FUNCTION_INFO_V1(utc_datetime_recv);
Datum utc_datetime_recv(PG_FUNCTION_ARGS)
{
	UtcValue * v = (UtcValue *) palloc0(sizeof(UtcValue));
	receiveCommon((StringInfo) PG_GETARG_POINTER(0), v, 3);
	PG_RETURN_POINTER(v);
}

static void readUncertainty(text * argument, int8 * precision, int8 * uncertainty)
{
	const char * original = text_to_cstring(argument), * p = skipSpaces(original);
	if (!parseUncertainty(&p, precision, uncertainty) || *p != '\0')
		ereport(ERROR, (errcode(ERRCODE_INVALID_PARAMETER_VALUE), errmsg("invalid uncertainty: \"%s\"", original), errhint(UNCERTAINTY_HINT)));
}

static UTCDatetime utcOfInstant(const Instant * t)
{
	TAITicks ticks;
	ticks.seconds = (uint64) t->seconds;
	ticks.attoseconds = (uint64) t->attos;
	return deriveUTCDatetime(ticks, NO_PRECISION, 0, 1);
}

PG_FUNCTION_INFO_V1(tai_datetime_to_utc);
Datum tai_datetime_to_utc(PG_FUNCTION_ARGS)
{
	return makeUTC(utcOfInstant(PG_GETARG_INSTANT(0)), NO_PRECISION, 0, 0);
}

PG_FUNCTION_INFO_V1(utc_datetime_create);
Datum utc_datetime_create(PG_FUNCTION_ARGS)
{
	int8 precision, uncertainty;
	readUncertainty(PG_GETARG_TEXT_PP(1), &precision, &uncertainty);
	return makeUTC(utcOfInstant(PG_GETARG_INSTANT(0)), precision, uncertainty, PG_GETARG_BOOL(2) ? KEEP_INSTANT : 0);
}

//******** local_datetime

static void appendOffset(StringInfo s, int32 offset)
{
	int32 size = abs(offset);
	appendStringInfo(s, "%c%02d:%02d", offset < 0 ? '-' : '+', size / 360000, size / 6000 % 60);
	if (size % 6000 != 0) appendStringInfo(s, ":%02d", size / 100 % 60);
	if (size % 100 != 0) appendStringInfo(s, ".%02d", size % 100);
}

static LocalDatetime localOfFields(const Fields * f, uint32 calendar, const char * zone, int frame, int occurrence)
{
	int64 giga = f->year / 1000000000;
	if (f->year > INT64CONST(99999999999) || f->year < -INT64CONST(99999999999))
	{
		LocalDatetime invalid = { 0 };
		invalid.ldtInit = InvalidYear;
		return invalid;
	}
	return createLocalDatetime((int8_t) giga, (int32_t) (f->year - giga * 1000000000), (uint8_t) f->month, (uint8_t) f->day,
		(uint8_t) f->hour, (uint8_t) f->minute, (uint8_t) f->second, (uint32_t) (f->attos / 1000000000), (uint32_t) (f->attos % 1000000000),
		NO_PRECISION, 0, calendar, zone, (uint8_t) frame, (uint8_t) occurrence, 1);
}

static bool parseLocal(const char * text, Clock * clock, char * zone, int8 * precision, int8 * uncertainty, uint8 * flags, uint32 * calendar,
	bool * badUncertainty)
{
	const char * p = text;
	int length = 0;
	bool uncertain;
	if (!parseClock(&p, clock)) return false;
	while (p[length] != '\0' && !isspace((unsigned char) p[length]) && length < maxTZNameLength) length++;
	if (length == 0 || length == maxTZNameLength || !isalpha((unsigned char) *p)) return false;
	memcpy(zone, p, length);
	zone[length] = '\0';
	p = skipSpaces(p + length);
	uncertain = parsePlusMinus(&p);
	if (uncertain && !parseUncertainty(&p, precision, uncertainty))
	{
		*badUncertainty = true;
		return false;
	}
	if (!uncertain) uncertain = parseWholeUnit(&p, precision, uncertainty);
	return (uncertain || clock->hasDay) && parseOptions(&p, flags, calendar) && *p == '\0';
}

PG_FUNCTION_INFO_V1(local_datetime_in);
Datum local_datetime_in(PG_FUNCTION_ARGS)
{
	// A date and time, an optional offset from UTC, a time zone, an optional uncertainty and options.  The offset chooses between
	//	the two times when the clocks go back.
	const char * text = PG_GETARG_CSTRING(0);
	char zone[maxTZNameLength + 1], report[1000];
	Clock clock;
	int8 precision = NO_PRECISION, uncertainty = 0;
	uint8 flags = 0;
	uint32 calendar = 0;
	LocalDatetime local, second;
	int occurrence = 0; // (-) or (+), which only the library writes
	bool badUncertainty = false;

	if (isCompactDate(text) || !parseLocal(text, &clock, zone, &precision, &uncertainty, &flags, &calendar, &badUncertainty))
	{
		DatetimeText t;
		if (!parseLibraryText(text, &t, &clock))
		{
			if (badUncertainty) TEXT_ERROR(errmsg("invalid uncertainty: \"%s\"", text), errhint(UNCERTAINTY_HINT));
			goto invalid;
		}
		if (t.timezone[0] == '\0' && t.isUTC) strcpy(t.timezone, "Etc/UTC"); // The library writes only UTC
		if (!libraryOptions(&t, &precision, &uncertainty, &flags) || t.timezone[0] == '\0' || strlen(t.timezone) >= maxTZNameLength) goto invalid;
		strcpy(zone, t.timezone);
		calendar = t.calendar;
		occurrence = t.bOrA;
	}

	local = localOfFields(&clock.fields, calendar, zone, FRAME(flags), 0);
	if (local.ldtInit == MissingBOrA && occurrence != 0 && !clock.hasOffset) local = localOfFields(&clock.fields, calendar, zone, FRAME(flags), occurrence);
	if (local.ldtInit == MissingBOrA)
	{
		local = localOfFields(&clock.fields, calendar, zone, FRAME(flags), 1);
		second = localOfFields(&clock.fields, calendar, zone, FRAME(flags), 2);
		if (local.ldtInit == 0 && second.ldtInit == 0)
		{
			if (!clock.hasOffset)
			{
				StringInfoData s;
				initStringInfo(&s);
				appendOffset(&s, offsetOf(&local));
				appendStringInfoString(&s, " for the first or ");
				appendOffset(&s, offsetOf(&second));
				TEXT_ERROR(errmsg("the clocks went back, so this local time occurred twice: \"%s\"", text),
					errhint("After the time, add %s for the second.", s.data));
			}
			if (offsetOf(&second) == clock.offset) local = second;
		}
	}
	if (clock.hasOffset && (local.ldtInit == 0 ? offsetOf(&local) != clock.offset : local.ldtInit == InvalidDatetime))
	{
		// The rules of the zone can have changed since this was stored, for example if it is from a backup.  Keep it as it was,
		//	so that adjust can change it.  A large difference is a mistake.
		LocalValue * result;
		Fields f = clock.fields;
		UTCDatetime utc;
		LocalDatetime now;
		uint16_t error = 0;
		if (!toGregorian(&f, calendar)) error = InvalidDayOfMonth;
		if (error == 0) error = shiftFields(&f, -clock.offset);
		utc = utcOfFields(&f);
		if (error == 0) error = utc.taiInit;
		now = createLocalDatetimeFromUTCDatetime(utc, zone, FRAME(flags), calendar, 1);
		if (error == 0) error = now.ldtInit;
		if (error == 0 && llabs(offsetOf(&now) - clock.offset) <= 3 * 360000)
		{
			result = (LocalValue *) DatumGetPointer(makeLocal(now, precision, uncertainty, flags));
			result->offset = (int32) clock.offset;
			PG_RETURN_POINTER(result);
		}
		if (error == 0)
		{
			StringInfoData s;
			initStringInfo(&s);
			appendOffset(&s, offsetOf(&now));
			TEXT_ERROR(errmsg("the offset from UTC is not correct for the time zone: \"%s\"", text), errhint("Leave it out, or use %s.", s.data));
		}
	}
	if (local.ldtInit == InvalidTimeZone)
		TEXT_ERROR(errmsg("time zone \"%s\" not recognized", zone), errhint("Use a name from the IANA database, such as America/New_York."));
	if (local.ldtInit == InvalidDatetime)
		TEXT_ERROR(errmsg("the clocks went forward and skipped this local time: \"%s\"", text));
	if (local.ldtInit != 0)
		TEXT_ERROR(errmsg("invalid date or time: \"%s\"", text), errdetail_internal("%s", describeError(local.ldtInit, report, sizeof(report))));
	return makeLocal(local, precision, uncertainty, flags);

invalid:
	TEXT_ERROR(errmsg("invalid input syntax for type %s: \"%s\"", "local_datetime", text),
		errhint("Use a local time, a time zone and an uncertainty, such as \"2019-07-23 10:00 America/New_York +/- 5 minutes\"."));
}

PG_FUNCTION_INFO_V1(local_datetime_out);
Datum local_datetime_out(PG_FUNCTION_ARGS)
{
	LocalValue * v = PG_GETARG_LOCAL(0);
	Fields f = storedFields(v);
	StringInfoData s;
	int32 offset = v->offset;
	if (v->flags & KEEP_INSTANT)
	{
		LocalDatetime local = localOf(v);
		offset = offsetOf(&local);
	}
	initStringInfo(&s);
	appendClock(&s, &f);
	appendOffset(&s, offset);
	appendStringInfo(&s, "%s %s", f.year > 0 ? "" : " BC", zoneName(v->zone));
	if (v->precision != NO_PRECISION)
	{
		appendStringInfoString(&s, isWholeUnit(v->precision, v->uncertainty) ? " " : " +/- ");
		appendUncertainty(&s, v->precision, v->uncertainty);
	}
	appendOptions(&s, v->flags & ~BEFORE_JUMP, v->calendar);
	PG_RETURN_CSTRING(s.data);
}

PG_FUNCTION_INFO_V1(local_datetime_send);
Datum local_datetime_send(PG_FUNCTION_ARGS)
{
	LocalValue * v = PG_GETARG_LOCAL(0);
	StringInfoData s;
	pq_begintypsend(&s);
	sendCommon(&s, (UtcValue *) v);
	pq_sendint32(&s, (uint32) v->offset);
	pq_sendint32(&s, v->calendar);
	pq_sendint16(&s, v->zone);
	PG_RETURN_BYTEA_P(pq_endtypsend(&s));
}

PG_FUNCTION_INFO_V1(local_datetime_recv);
Datum local_datetime_recv(PG_FUNCTION_ARGS)
{
	StringInfo s = (StringInfo) PG_GETARG_POINTER(0);
	LocalValue * v = (LocalValue *) palloc0(sizeof(LocalValue));
	receiveCommon(s, (UtcValue *) v, 11);
	v->offset = (int32) pq_getmsgint(s, 4);
	v->calendar = pq_getmsgint(s, 4);
	v->zone = (uint16) pq_getmsgint(s, 2);
	if (!isValidCalendar(v->calendar) || zoneName(v->zone)[0] == '\0' || abs(v->offset) > 16 * 360000)
		ereport(ERROR, (errcode(ERRCODE_INVALID_BINARY_REPRESENTATION), errmsg("invalid local date and time in binary form")));
	PG_RETURN_POINTER(v);
}

static LocalDatetime toZone(UTCDatetime utc, text * name, uint8 flags, uint32 calendar)
{
	const char * zone = text_to_cstring(name);
	LocalDatetime local;
	utc.precision = NO_PRECISION;
	utc.uncertainty = 0;
	local = createLocalDatetimeFromUTCDatetime(utc, zone, FRAME(flags), calendar, 1);
	if (local.ldtInit == InvalidTimeZone)
		ereport(ERROR, (errcode(ERRCODE_INVALID_PARAMETER_VALUE), errmsg("time zone \"%s\" not recognized", zone),
			errhint("Use a name from the IANA database, such as America/New_York.")));
	checkError(local.ldtInit);
	return local;
}

PG_FUNCTION_INFO_V1(local_datetime_create);
Datum local_datetime_create(PG_FUNCTION_ARGS)
{
	// tai_datetime, time zone, uncertainty, and options without their parentheses
	const char * original = text_to_cstring(PG_GETARG_TEXT_PP(3)), * p = psprintf("(%s)", original);
	int8 precision, uncertainty;
	uint8 flags = 0;
	uint32 calendar = 0;
	readUncertainty(PG_GETARG_TEXT_PP(2), &precision, &uncertainty);
	if (*skipSpaces(original) != '\0' && (!parseOptions(&p, &flags, &calendar) || *p != '\0'))
		ereport(ERROR, (errcode(ERRCODE_INVALID_PARAMETER_VALUE), errmsg("invalid options: \"%s\"", original),
			errhint("Use one or more of: keep instant, standard, universal, Julian, Swedish, Julian to 1752-09-02.")));
	return makeLocal(toZone(utcOfInstant(PG_GETARG_INSTANT(0)), PG_GETARG_TEXT_PP(1), flags, calendar), precision, uncertainty, flags);
}

PG_FUNCTION_INFO_V1(utc_datetime_to_zone);
Datum utc_datetime_to_zone(PG_FUNCTION_ARGS)
{
	UtcValue * v = PG_GETARG_UTC(0);
	return makeLocal(toZone(utcOf(v), PG_GETARG_TEXT_PP(1), 0, 0), v->precision, v->uncertainty, v->flags);
}

PG_FUNCTION_INFO_V1(local_datetime_to_zone);
Datum local_datetime_to_zone(PG_FUNCTION_ARGS)
{
	LocalValue * v = PG_GETARG_LOCAL(0);
	return makeLocal(toZone(utcOf((UtcValue *) v), PG_GETARG_TEXT_PP(1), v->flags, v->calendar), v->precision, v->uncertainty, v->flags);
}

PG_FUNCTION_INFO_V1(local_datetime_to_utc);
Datum local_datetime_to_utc(PG_FUNCTION_ARGS)
{
	LocalValue * v = PG_GETARG_LOCAL(0);
	return makeUTC(utcOf((UtcValue *) v), v->precision, v->uncertainty, v->flags & KEEP_INSTANT);
}

PG_FUNCTION_INFO_V1(local_datetime_zone);
Datum local_datetime_zone(PG_FUNCTION_ARGS)
{
	PG_RETURN_TEXT_P(cstring_to_text(zoneName(PG_GETARG_LOCAL(0)->zone)));
}

PG_FUNCTION_INFO_V1(local_datetime_part);
Datum local_datetime_part(PG_FUNCTION_ARGS)
{
	Fields f = storedFields(PG_GETARG_LOCAL(1));
	return partOfFields(PG_GETARG_TEXT_PP(0), &f);
}

PG_FUNCTION_INFO_V1(utc_datetime_part);
Datum utc_datetime_part(PG_FUNCTION_ARGS)
{
	Fields f = utcFields(PG_GETARG_UTC(1));
	return partOfFields(PG_GETARG_TEXT_PP(0), &f);
}

static LocalDatetime truncateLocal(LocalDatetime local, int precision)
{
	// The library cuts a new value to its precision in local time.  If the clocks skip midnight, the day starts when they change.
	LocalDatetime result = createLocalDatetimeFromLocalCalCoordsDT(createLocalCalCoordsDTFromLocalDatetime(local), (int8_t) precision, 0);
	checkError(result.ldtInit);
	return result;
}

PG_FUNCTION_INFO_V1(local_datetime_trunc);
Datum local_datetime_trunc(PG_FUNCTION_ARGS)
{
	int unit = unitOf(PG_GETARG_TEXT_PP(0), true);
	LocalValue * v = PG_GETARG_LOCAL(1);
	LocalDatetime local = localOf(v);
	if (unit == 6)
	{
		// Go back to noon on the Monday, by the clock to within an hour or two, then to the start of that day
		Fields f = localFields(&local);
		int64 weekday;
		LocalValue noon;
		(void) toGregorian(&f, v->calendar);
		weekday = dayNumber(&f) % 7;
		if (weekday < 0) weekday += 7;
		noon = *v;
		noon.seconds += (12 - f.hour) * 3600 - weekday * DAY;
		if (!isInstant(noon.seconds, noon.attos)) return makeLocal(toZone(utcOfInstant((Instant *) v), cstring_to_text(zoneName(v->zone)), v->flags, v->calendar), NO_PRECISION, 0, v->flags);
		local = localOf(&noon);
		unit = 2;
	}
	return makeLocal(truncateLocal(local, 5 - unit), NO_PRECISION, 0, v->flags);
}

//******** Functions for both types of time

PG_FUNCTION_INFO_V1(uncertain_time_to_tai);
Datum uncertain_time_to_tai(PG_FUNCTION_ARGS)
{
	return makeInstant(PG_GETARG_UTC(0)->seconds, PG_GETARG_UTC(0)->attos);
}

static Datum limitOf(const UtcValue * v, bool maximum)
{
	TickRange range;
	TAITicks t;
	if (v->precision == NO_PRECISION) return makeInstant(v->seconds, v->attos);
	range = spanOf(v).range;
	t = (maximum ? range.maximum : range.minimum);
	// The library's result for a time past the end of time is not a time
	if (!isInstant((int64) t.seconds, (int64) t.attoseconds)) t = (maximum ? EndOfTime : Creation);
	return makeInstant((int64) t.seconds, (int64) t.attoseconds);
}

PG_FUNCTION_INFO_V1(uncertain_time_earliest);
Datum uncertain_time_earliest(PG_FUNCTION_ARGS)
{
	return limitOf(PG_GETARG_UTC(0), false);
}

PG_FUNCTION_INFO_V1(uncertain_time_latest);
Datum uncertain_time_latest(PG_FUNCTION_ARGS)
{
	return limitOf(PG_GETARG_UTC(0), true);
}

PG_FUNCTION_INFO_V1(uncertain_time_range);
Datum uncertain_time_range(PG_FUNCTION_ARGS)
{
	// From the earliest to the latest time that it can be, including both
	TypeCacheEntry * type = (TypeCacheEntry *) fcinfo->flinfo->fn_extra;
	RangeBound lower, upper;
	if (type == NULL) type = range_get_typcache(fcinfo, get_func_rettype(fcinfo->flinfo->fn_oid));
	lower.val = limitOf(PG_GETARG_UTC(0), false);
	upper.val = limitOf(PG_GETARG_UTC(0), true);
	lower.infinite = upper.infinite = false;
	lower.inclusive = upper.inclusive = true;
	lower.lower = true;
	upper.lower = false;
	PG_RETURN_RANGE_P(make_range(type, &lower, &upper, false, NULL));
}

PG_FUNCTION_INFO_V1(uncertain_time_uncertainty);
Datum uncertain_time_uncertainty(PG_FUNCTION_ARGS)
{
	UtcValue * v = PG_GETARG_UTC(0);
	StringInfoData s;
	initStringInfo(&s);
	if (v->precision == NO_PRECISION) appendStringInfoString(&s, "exact");
	else appendUncertainty(&s, v->precision, v->uncertainty);
	PG_RETURN_TEXT_P(cstring_to_text_with_len(s.data, s.len));
}

PG_FUNCTION_INFO_V1(uncertain_time_uncertainty_seconds);
Datum uncertain_time_uncertainty_seconds(PG_FUNCTION_ARGS)
{
	UtcValue * v = PG_GETARG_UTC(0);
	PG_RETURN_FLOAT8(secondsUncertainty(v->uncertainty, v->precision, 0));
}

static bool isAfterJump(const UtcValue * before, const UtcValue * t)
{
	// Whether t is after the jump that the other time is just before.  UTC went back, so the first times after a jump have the
	//	same counts as the last ones before it.
	static Instant jumps[2];
	static bool initialized = false;
	int i;
	if (!initialized)
	{
		Fields f[2] = { { 1961, 8, 1 }, { 1968, 2, 1 } };
		for (i = 0; i < 2; i++)
		{
			UTCDatetime utc = utcOfFields(&f[i]);
			jumps[i].seconds = (int64) utc.tai.seconds;
			jumps[i].attos = (int64) utc.tai.attoseconds;
		}
		initialized = true;
	}
	i = (before->seconds > jumps[0].seconds + 1000 ? 1 : 0);
	return compareParts(t->seconds, t->attos, jumps[i].seconds, jumps[i].attos) >= 0;
}

static int compareTimes(const UtcValue * a, const UtcValue * b)
{
	// By midpoint, then by the size of the uncertainty.  Equal means the same instant and the same uncertainty.
	int order = compareParts(a->seconds, a->attos, b->seconds, b->attos);
	double x, y;
	if ((a->flags ^ b->flags) & BEFORE_JUMP)
	{
		if ((a->flags & BEFORE_JUMP) && isAfterJump(a, b)) return -1;
		if ((b->flags & BEFORE_JUMP) && isAfterJump(b, a)) return 1;
	}
	if (order != 0) return order;
	if (a->precision == b->precision && a->uncertainty == b->uncertainty) return 0;
	// A whole day is not the same as +/- 12 hours
	if (isWholeUnit(a->precision, a->uncertainty) != isWholeUnit(b->precision, b->uncertainty)) return isWholeUnit(a->precision, a->uncertainty) ? 1 : -1;
	x = secondsUncertainty(a->uncertainty, a->precision, 0);
	y = secondsUncertainty(b->uncertainty, b->precision, 0);
	// 5 tenths of a second and half a second are the same, but may not be the same floating point number
	return fabs(x - y) <= 1e-12 * x ? 0 : x < y ? -1 : 1;
}

#define ORDER(prefix, type, compare, name, operator) \
	PG_FUNCTION_INFO_V1(prefix##_##name); \
	Datum prefix##_##name(PG_FUNCTION_ARGS) { PG_RETURN_BOOL(compare((type *) PG_GETARG_POINTER(0), (type *) PG_GETARG_POINTER(1)) operator 0); }

#define ORDERS(prefix, type, compare) \
	ORDER(prefix, type, compare, eq, ==) ORDER(prefix, type, compare, ne, !=) ORDER(prefix, type, compare, lt, <) \
	ORDER(prefix, type, compare, le, <=) ORDER(prefix, type, compare, gt, >) ORDER(prefix, type, compare, ge, >=) \
	PG_FUNCTION_INFO_V1(prefix##_cmp); \
	Datum prefix##_cmp(PG_FUNCTION_ARGS) { PG_RETURN_INT32(compare((type *) PG_GETARG_POINTER(0), (type *) PG_GETARG_POINTER(1))); } \
	static int prefix##_sort(Datum x, Datum y, SortSupport support) { return compare((type *) DatumGetPointer(x), (type *) DatumGetPointer(y)); } \
	PG_FUNCTION_INFO_V1(prefix##_sortsupport); \
	Datum prefix##_sortsupport(PG_FUNCTION_ARGS) { ((SortSupport) PG_GETARG_POINTER(0))->comparator = prefix##_sort; PG_RETURN_VOID(); } \
	PG_FUNCTION_INFO_V1(prefix##_smaller); \
	Datum prefix##_smaller(PG_FUNCTION_ARGS) { PG_RETURN_DATUM(compare((type *) PG_GETARG_POINTER(0), (type *) PG_GETARG_POINTER(1)) <= 0 ? PG_GETARG_DATUM(0) : PG_GETARG_DATUM(1)); } \
	PG_FUNCTION_INFO_V1(prefix##_larger); \
	Datum prefix##_larger(PG_FUNCTION_ARGS) { PG_RETURN_DATUM(compare((type *) PG_GETARG_POINTER(0), (type *) PG_GETARG_POINTER(1)) >= 0 ? PG_GETARG_DATUM(0) : PG_GETARG_DATUM(1)); }

ORDERS(uncertain_time, UtcValue, compareTimes)

// Both functions with each name.  For times, each is one of the 7 comparisons in the library, perhaps with the times in the
//	opposite order, or the negation of one.
#define UNCERTAIN_COMPARISON(name, function, comparison, swap, negate) \
	PG_FUNCTION_INFO_V1(uncertain_time_##name); \
	Datum uncertain_time_##name(PG_FUNCTION_ARGS) \
	{ PG_RETURN_BOOL((compareUncertainTimes(spanOf(PG_GETARG_UTC(swap)), spanOf(PG_GETARG_UTC(1 - swap)), comparison) != 0) != negate); } \
	PG_FUNCTION_INFO_V1(uncertain_double_##name); \
	Datum uncertain_double_##name(PG_FUNCTION_ARGS) \
	{ PG_RETURN_BOOL(function##UncertainDoubles(numberOf(PG_GETARG_NUMBER(0)), numberOf(PG_GETARG_NUMBER(1))) != 0); }

static int compareClocks(const Fields * a, const Fields * b)
{
	// Only whether they are different
	return a->year != b->year || a->month != b->month || a->day != b->day || a->hour != b->hour || a->minute != b->minute || a->second != b->second;
}

PG_FUNCTION_INFO_V1(utc_datetime_needs_adjust);
Datum utc_datetime_needs_adjust(PG_FUNCTION_ARGS)
{
	UtcValue * v = PG_GETARG_UTC(0);
	PG_RETURN_BOOL(newLeapSeconds(v->seconds, v->leaps) != 0);
}

PG_FUNCTION_INFO_V1(utc_datetime_adjust);
Datum utc_datetime_adjust(PG_FUNCTION_ARGS)
{
	// Keep the date and time from when it was stored, or for (keep instant) the instant
	UtcValue shifted = shiftedByLeapSeconds(PG_GETARG_UTC(0));
	return makeUTC(utcOf(&shifted), shifted.precision, shifted.uncertainty, shifted.flags);
}

PG_FUNCTION_INFO_V1(local_datetime_needs_adjust);
Datum local_datetime_needs_adjust(PG_FUNCTION_ARGS)
{
	LocalValue * v = PG_GETARG_LOCAL(0);
	LocalDatetime local = localOf(v);
	PG_RETURN_BOOL(isOutOfDate(v, &local));
}

PG_FUNCTION_INFO_V1(local_datetime_adjust);
Datum local_datetime_adjust(PG_FUNCTION_ARGS)
{
	LocalValue * v = PG_GETARG_LOCAL(0);
	LocalDatetime local = localOf(v);
	if ((v->flags & KEEP_INSTANT) == 0 && isOutOfDate(v, &local))
	{
		// Give the library the value as it was when it was stored
		Fields f = storedFields(v), now = localFields(&local);
		if (compareClocks(&f, &now) != 0 || f.attos != now.attos)
		{
			int64 giga = f.year / 1000000000;
			local.gigayear = (int8_t) giga;
			local.year = (int32_t) (f.year - giga * 1000000000);
			local.month = (uint8_t) f.month;
			local.dayOfMonth = (uint8_t) f.day;
			local.hour = (uint8_t) f.hour;
			local.minute = (uint8_t) f.minute;
			local.second = (uint8_t) f.second;
			local.tzFields = setPacked8BitValue(local.tzFields, 7, 23, (uint8_t) ((v->offset % 100 + 100) % 100));
			local = adjustLocalDatetime(local);
		}
	}
	return makeLocal(local, v->precision, v->uncertainty, v->flags);
}

//******** Arithmetic with times

static TAIRelDatetime lengthOf(const Duration * d, bool negate)
{
	int64 seconds = d->seconds, attos = d->attos;
	TAIRelDatetime length;
	bool negative;
	if (negate) (void) negateParts(seconds, attos, &seconds, &attos);
	negative = (seconds < 0);
	if (negative) (void) negateParts(seconds, attos, &seconds, &attos);
	if (seconds > INT64CONST(8000000000000000000)) RANGE_ERROR(errmsg("tai_duration out of range"));
	length = createTAIRelDatetime(0, 0, 0, 0, 0, 0, 0, 0, NO_PRECISION, 0);
	length.relTicks.seconds = (uint64) seconds;
	length.relTicks.attoseconds = (uint64) attos;
	length = deriveTAIRelDatetime(length.relTicks, NO_PRECISION, 0);
	if (length.relInit != 0) RANGE_ERROR(errmsg("tai_duration out of range"));
	return negative ? negateRelDatetime(length) : length;
}

static Datum addToUTC(const UtcValue * v, const Duration * d, bool negate)
{
	// The library would give an exact length the least precise uncertainty that a floating point number can have, so keep this one's
	UTCDatetime utc = utcOf(v);
	if (isWholeUnit(v->precision, v->uncertainty))
	{
		// The sum is either a whole unit or the middle of its range
		utc = addRelToUTCDatetime(utc, lengthOf(d, negate), 1);
		return makeUTC(utc, utc.precision, utc.uncertainty, v->flags);
	}
	utc.precision = NO_PRECISION;
	utc.uncertainty = 0;
	return makeUTC(addRelToUTCDatetime(utc, lengthOf(d, negate), 1), v->precision, v->uncertainty, v->flags);
}

static Datum addToLocal(const LocalValue * v, const Duration * d, bool negate)
{
	LocalDatetime local = localOf(v);
	if (v->flags & LOCAL_UNIT)
	{
		local.precision = v->precision;
		local = addRelToLocalDatetime(local, lengthOf(d, negate), 1);
		return makeLocal(local, local.precision, local.uncertainty, v->flags);
	}
	return makeLocal(addRelToLocalDatetime(local, lengthOf(d, negate), 1), v->precision, v->uncertainty, v->flags);
}

PG_FUNCTION_INFO_V1(utc_datetime_pl);
Datum utc_datetime_pl(PG_FUNCTION_ARGS) { return addToUTC(PG_GETARG_UTC(0), PG_GETARG_DURATION(1), false); }
PG_FUNCTION_INFO_V1(utc_datetime_mi_duration);
Datum utc_datetime_mi_duration(PG_FUNCTION_ARGS) { return addToUTC(PG_GETARG_UTC(0), PG_GETARG_DURATION(1), true); }
PG_FUNCTION_INFO_V1(local_datetime_pl);
Datum local_datetime_pl(PG_FUNCTION_ARGS) { return addToLocal(PG_GETARG_LOCAL(0), PG_GETARG_DURATION(1), false); }
PG_FUNCTION_INFO_V1(local_datetime_mi_duration);
Datum local_datetime_mi_duration(PG_FUNCTION_ARGS) { return addToLocal(PG_GETARG_LOCAL(0), PG_GETARG_DURATION(1), true); }

//******** uncertain_double

typedef struct
{
	double value;
	float4 uncertainty;	// A number of units of 10^exponent
	int16 exponent;		// Of the precision, which is always a power of 10
	uint16 zero;
} Number;

StaticAssertDecl(sizeof(Number) == 16, "uncertain_double must be 16 bytes");

#define INFINITE_PRECISION PG_INT16_MAX
#define PG_GETARG_NUMBER(n) ((Number *) PG_GETARG_POINTER(n))

static UncertainDouble numberOf(const Number * n)
{
	UncertainDouble u;
	double decimal = rint(n->uncertainty * 1e6) / 1e6;
	u.value = n->value;
	u.precision = (n->exponent == INFINITE_PRECISION ? get_float8_infinity() : pow(10., n->exponent));
	// 1.4 units is stored as 1.39999998, and would not reach the end of its range.  Use the number with 7 digits, if it is the same.
	u.uncertainty = ((float4) decimal == n->uncertainty ? decimal : n->uncertainty);
	return u;
}

static Number packNumber(UncertainDouble u)
{
	// Repeat until the library returns the same value.  Then the text of a value is always the same value.
	Number n, last;
	int i;
	memset(&last, 0, sizeof(last));
	for (i = 0; i < 5; i++)
	{
		memset(&n, 0, sizeof(n));
		n.value = (u.value == 0. ? 0. : u.value); // Not -0
		n.exponent = (int16) (isinf(u.precision) || isnan(u.precision) ? INFINITE_PRECISION : lround(log10(u.precision)));
		n.uncertainty = (float4) u.uncertainty;
		// Rounding must not make this 10 units, as the library would then remove a digit from the value
		if (u.uncertainty < 10. && n.uncertainty >= 10.f) n.uncertainty = nextafterf(10.f, 0.f);
		if (n.exponent == INFINITE_PRECISION || (i > 0 && memcmp(&n, &last, sizeof(n)) == 0)) break;
		last = n;
		u = numberOf(&n);
		u = createUncertainDouble(u.value, u.precision, u.uncertainty);
	}
	return n;
}

static Datum makeNumber(UncertainDouble u)
{
	Number * result = (Number *) palloc(sizeof(Number));
	*result = packNumber(u);
	PG_RETURN_POINTER(result);
}

PG_FUNCTION_INFO_V1(uncertain_double_in);
Datum uncertain_double_in(PG_FUNCTION_ARGS)
{
	// A number, and an optional uncertainty.  "0.5e2" is half of 100, and "50" is 5 tens, so only an exponent says which is meant.
	char * text = PG_GETARG_CSTRING(0), * p = (char *) skipSpaces(text), * start;
	double value, uncertainty;
	int64 exponent = 0;
	value = float8in_internal(p, &p, "uncertain_double", text, fcinfo->context);
	if (SOFT_ERROR_OCCURRED(fcinfo->context)) PG_RETURN_NULL();
	p = (char *) skipSpaces(p);
	if (*p == '\0') return makeNumber(createUncertainDouble(value, 0., 0.));
	{
		const char * q = p;
		if (!parsePlusMinus(&q)) goto invalid;
		p = start = (char *) q;
	}
	if (!isdigit((unsigned char) *p) && *p != '.') goto invalid;
	uncertainty = float8in_internal(p, &p, "uncertain_double", text, fcinfo->context);
	if (SOFT_ERROR_OCCURRED(fcinfo->context)) PG_RETURN_NULL();
	if (*skipSpaces(p) != '\0') goto invalid;
	if (uncertainty > 0.)
	{
		char * e = strpbrk(start, "eE");
		if (e != NULL)
		{
			uncertainty = strtod(pnstrdup(start, e - start), NULL);
			exponent = strtol(e + 1, NULL, 10);
		}
		if (e == NULL || uncertainty >= 10. || uncertainty < 0.5)
		{
			// Between 1 and 10 units
			char digits[40];
			snprintf(digits, sizeof(digits), "%.8e", uncertainty);
			e = strchr(digits, 'e');
			exponent += strtol(e + 1, NULL, 10);
			*e = '\0';
			uncertainty = strtod(digits, NULL);
		}
		if (exponent < -306 || exponent > 307) goto invalid;
		return makeNumber(createUncertainDouble(value, pow(10., (double) exponent), uncertainty));
	}
	return makeNumber(createUncertainDouble(value, 0., 0.));

invalid:
	TEXT_ERROR(errmsg("invalid input syntax for type %s: \"%s\"", "uncertain_double", text),
		errhint("Use a number and an uncertainty, such as \"1.10 +/- 0.01\"."));
}

PG_FUNCTION_INFO_V1(uncertain_double_out);
Datum uncertain_double_out(PG_FUNCTION_ARGS)
{
	Number * n = PG_GETARG_NUMBER(0), usual = packNumber(createUncertainDouble(n->value, 0., 0.));
	StringInfoData s;
	char digits[64], whole[64];
	int power, i, length = 0;
	initStringInfo(&s);
	// The value has the digits that the precision gives it, if they are the value
	snprintf(digits, sizeof(digits), "%.*f", n->exponent < 0 && n->exponent >= -17 && fabs(n->value) < 1e17 ? -n->exponent : 0, fabs(n->value) < 1e17 ? n->value : 0.);
	if (memcmp(n, &usual, sizeof(Number)) == 0 || strtod(digits, NULL) != n->value) appendStringInfoString(&s, float8out_internal(n->value));
	else appendStringInfoString(&s, digits);
	// Most numbers without an uncertainty have that of a floating point number, about 16 digits, which is not worth writing
	if (memcmp(n, &usual, sizeof(Number)) == 0 || n->exponent == INFINITE_PRECISION) PG_RETURN_CSTRING(s.data);
	appendStringInfoString(&s, " +/- ");
	float_to_shortest_decimal_buf(n->uncertainty, digits);
	power = n->exponent;
	if (strpbrk(digits, "eE") != NULL || n->uncertainty < 1.f || n->uncertainty >= 10.f || power < -9 || power > 15) appendStringInfo(&s, "%se%d", digits, power);
	else
	{
		// Move the decimal point
		for (i = 0; digits[i] != '\0'; i++) if (digits[i] != '.') whole[length++] = digits[i];
		whole[length] = '\0';
		appendPower(&s, whole, power - (length - 1));
	}
	PG_RETURN_CSTRING(s.data);
}

PG_FUNCTION_INFO_V1(uncertain_double_send);
Datum uncertain_double_send(PG_FUNCTION_ARGS)
{
	Number * n = PG_GETARG_NUMBER(0);
	StringInfoData s;
	pq_begintypsend(&s);
	pq_sendfloat8(&s, n->value);
	pq_sendfloat4(&s, n->uncertainty);
	pq_sendint16(&s, (uint16) n->exponent);
	PG_RETURN_BYTEA_P(pq_endtypsend(&s));
}

PG_FUNCTION_INFO_V1(uncertain_double_recv);
Datum uncertain_double_recv(PG_FUNCTION_ARGS)
{
	StringInfo s = (StringInfo) PG_GETARG_POINTER(0);
	Number n;
	n.value = pq_getmsgfloat8(s);
	n.uncertainty = pq_getmsgfloat4(s);
	n.exponent = (int16) pq_getmsgint(s, 2);
	if (n.exponent != INFINITE_PRECISION && (n.exponent < -306 || n.exponent > 308 || !(n.uncertainty >= 0.f) || isinf(n.uncertainty)))
		ereport(ERROR, (errcode(ERRCODE_INVALID_BINARY_REPRESENTATION), errmsg("invalid uncertain_double in binary form")));
	{
		UncertainDouble u = numberOf(&n);
		return makeNumber(createUncertainDouble(u.value, u.precision, u.uncertainty));
	}
}

static double errorOf(const Number * n)
{
	UncertainDouble u = numberOf(n);
	if (n->exponent == INFINITE_PRECISION) return get_float8_infinity();
	// Negative powers of 10 are not exact, but their inverses are
	return n->exponent < 0 && n->exponent >= -22 ? u.uncertainty / pow(10., -n->exponent) : u.precision * u.uncertainty;
}

static int compareNumbers(const Number * a, const Number * b)
{
	// By value, then by uncertainty.  As in PostgreSQL, NaN is equal to itself and greater than other numbers.
	int order = float8_cmp_internal(a->value, b->value);
	double x, y;
	if (order != 0 || (a->exponent == b->exponent && a->uncertainty == b->uncertainty) || isnan(a->value)) return order;
	x = errorOf(a);
	y = errorOf(b);
	return fabs(x - y) <= 1e-7 * x || x == y ? 0 : x < y ? -1 : 1;
}

ORDERS(uncertain_double, Number, compareNumbers)

PG_FUNCTION_INFO_V1(uncertain_double_hash);
Datum uncertain_double_hash(PG_FUNCTION_ARGS)
{
	return DirectFunctionCall1(hashfloat8, Float8GetDatum(PG_GETARG_NUMBER(0)->value));
}

PG_FUNCTION_INFO_V1(uncertain_double_hash_extended);
Datum uncertain_double_hash_extended(PG_FUNCTION_ARGS)
{
	return DirectFunctionCall2(hashfloat8extended, Float8GetDatum(PG_GETARG_NUMBER(0)->value), PG_GETARG_DATUM(1));
}

UNCERTAIN_COMPARISON(must_equal, mustEqual, MustEqual, 0, false)
UNCERTAIN_COMPARISON(may_not_equal, mayNotEqual, MustEqual, 0, true)
UNCERTAIN_COMPARISON(is_equal_midpoint, isEqualMidpoint, EqualMidpoint, 0, false)
UNCERTAIN_COMPARISON(is_not_equal_midpoint, isNotEqualMidpoint, EqualMidpoint, 0, true)
UNCERTAIN_COMPARISON(can_equal, canEqual, CanEqual, 0, false)
UNCERTAIN_COMPARISON(cannot_equal, cannotEqual, CanEqual, 0, true)
UNCERTAIN_COMPARISON(is_equal_range, isEqualRange, EqualRange, 0, false)
UNCERTAIN_COMPARISON(is_not_equal_range, isNotEqualRange, EqualRange, 0, true)
UNCERTAIN_COMPARISON(must_be_greater, mustBeGreater, MustBeGreater, 0, false)
UNCERTAIN_COMPARISON(may_be_less_or_equal, mayBeLessOrEqual, MustBeGreater, 0, true)
UNCERTAIN_COMPARISON(is_greater_midpoint, isGreaterMidpoint, GreaterMidpoint, 0, false)
UNCERTAIN_COMPARISON(is_less_or_equal_midpoint, isLessOrEqualMidpoint, GreaterMidpoint, 0, true)
UNCERTAIN_COMPARISON(can_be_greater, canBeGreater, CanBeGreater, 0, false)
UNCERTAIN_COMPARISON(must_be_less_or_equal, mustBeLessOrEqual, CanBeGreater, 0, true)
UNCERTAIN_COMPARISON(must_be_less, mustBeLess, MustBeGreater, 1, false)
UNCERTAIN_COMPARISON(may_be_greater_or_equal, mayBeGreaterOrEqual, MustBeGreater, 1, true)
UNCERTAIN_COMPARISON(is_less_midpoint, isLessMidpoint, GreaterMidpoint, 1, false)
UNCERTAIN_COMPARISON(is_greater_or_equal_midpoint, isGreaterOrEqualMidpoint, GreaterMidpoint, 1, true)
UNCERTAIN_COMPARISON(can_be_less, canBeLess, CanBeGreater, 1, false)
UNCERTAIN_COMPARISON(must_be_greater_or_equal, mustBeGreaterOrEqual, CanBeGreater, 1, true)

#define NUMBER_ARITHMETIC(name, function) \
	PG_FUNCTION_INFO_V1(uncertain_double_##name); \
	Datum uncertain_double_##name(PG_FUNCTION_ARGS) \
	{ return makeNumber(function##UncertainDoubles(numberOf(PG_GETARG_NUMBER(0)), numberOf(PG_GETARG_NUMBER(1)))); }

NUMBER_ARITHMETIC(pl, add)
NUMBER_ARITHMETIC(mi, subtract)
NUMBER_ARITHMETIC(mul, multiply)

PG_FUNCTION_INFO_V1(uncertain_double_div);
Datum uncertain_double_div(PG_FUNCTION_ARGS)
{
	UncertainDouble a = numberOf(PG_GETARG_NUMBER(0)), b = numberOf(PG_GETARG_NUMBER(1));
	if (b.value == 0.) ereport(ERROR, (errcode(ERRCODE_DIVISION_BY_ZERO), errmsg("division by zero")));
	return makeNumber(divideUncertainDoubles(a, b));
}

PG_FUNCTION_INFO_V1(uncertain_double_um);
Datum uncertain_double_um(PG_FUNCTION_ARGS)
{
	return makeNumber(negateUncertainDouble(numberOf(PG_GETARG_NUMBER(0))));
}

static UncertainDouble withError(double value, double error)
{
	// A number that is known to +/- error, with as many digits as the library allows
	if (error == 0. || !isfinite(error) || !isfinite(value)) return createUncertainDouble(value, 0., 0.);
	{
		double precision = pow(10., floor(log10(error)));
		return createUncertainDouble(value, precision, error / precision);
	}
}

PG_FUNCTION_INFO_V1(uncertain_double_create);
Datum uncertain_double_create(PG_FUNCTION_ARGS)
{
	double error = PG_GETARG_FLOAT8(1);
	if (!(error >= 0.)) ereport(ERROR, (errcode(ERRCODE_INVALID_PARAMETER_VALUE), errmsg("the uncertainty cannot be negative")));
	return makeNumber(withError(PG_GETARG_FLOAT8(0), error));
}

PG_FUNCTION_INFO_V1(float8_to_uncertain_double);
Datum float8_to_uncertain_double(PG_FUNCTION_ARGS)
{
	return makeNumber(createUncertainDouble(PG_GETARG_FLOAT8(0), 0., 0.));
}

PG_FUNCTION_INFO_V1(uncertain_double_to_float8);
Datum uncertain_double_to_float8(PG_FUNCTION_ARGS)
{
	PG_RETURN_FLOAT8(PG_GETARG_NUMBER(0)->value);
}

PG_FUNCTION_INFO_V1(uncertain_double_error);
Datum uncertain_double_error(PG_FUNCTION_ARGS)
{
	// From the decimal digits, so that 2.01 units is not 2.0099999904632568
	Number * n = PG_GETARG_NUMBER(0);
	char digits[64];
	int length;
	if (n->exponent == INFINITE_PRECISION) PG_RETURN_FLOAT8(get_float8_infinity());
	length = float_to_shortest_decimal_buf(n->uncertainty, digits);
	if (strpbrk(digits, "eE") != NULL) PG_RETURN_FLOAT8(errorOf(n));
	snprintf(digits + length, sizeof(digits) - length, "e%d", n->exponent);
	PG_RETURN_FLOAT8(strtod(digits, NULL));
}

PG_FUNCTION_INFO_V1(uncertain_time_mi);
Datum uncertain_time_mi(PG_FUNCTION_ARGS)
{
	// A number of seconds.  The uncertainties are added, as in the library.  An exact number of seconds is an exact number.
	UtcValue * a = PG_GETARG_UTC(0), * b = PG_GETARG_UTC(1);
	double seconds = (double) (a->seconds - b->seconds) + (double) (a->attos - b->attos) / 1e18;
	if (isWholeUnit(a->precision, a->uncertainty) || isWholeUnit(b->precision, b->uncertainty))
	{
		UncertainTime x = spanOf(a), y = spanOf(b);
		return makeNumber(withError(doubleSeconds(diffTicks(x.midpoint, y.midpoint)),
			(isWholeUnit(a->precision, a->uncertainty) ? halfLengthInSeconds(x) : secondsUncertainty(a->uncertainty, a->precision, 0)) +
			(isWholeUnit(b->precision, b->uncertainty) ? halfLengthInSeconds(y) : secondsUncertainty(b->uncertainty, b->precision, 0))));
	}
	return makeNumber(withError(seconds, secondsUncertainty(a->uncertainty, a->precision, 0) + secondsUncertainty(b->uncertainty, b->precision, 0)));
}

//******** Other counts of time.  All three types of time begin with the same fields as an Instant.

PG_FUNCTION_INFO_V1(time_to_unix);
Datum time_to_unix(PG_FUNCTION_ARGS)
{
	UnixTime u = unixTimeOfUTCDatetime(utcOfInstant(PG_GETARG_INSTANT(0)));
	checkError(u.init);
	PG_RETURN_NUMERIC(numericOf(u.seconds, (int64) u.nanosecond * 1000000000 + u.attosecond));
}

static Duration secondsOfNumeric(Datum number)
{
	return *(Duration *) DatumGetPointer(DirectFunctionCall1(numeric_to_tai_duration, number));
}

PG_FUNCTION_INFO_V1(time_from_unix);
Datum time_from_unix(PG_FUNCTION_ARGS)
{
	Duration d = secondsOfNumeric(PG_GETARG_DATUM(0));
	UTCDatetime utc = createUTCDatetimeFromUnixTime(d.seconds, (uint32) (d.attos / 1000000000), (uint32) (d.attos % 1000000000), NO_PRECISION, 0, 1);
	checkError(utc.taiInit);
	return makeInstant((int64) utc.tai.seconds, (int64) utc.tai.attoseconds);
}

PG_FUNCTION_INFO_V1(time_to_julian_date);
Datum time_to_julian_date(PG_FUNCTION_ARGS)
{
	JulianDate j = julianDateOfUTCDatetime(utcOfInstant(PG_GETARG_INSTANT(0)));
	checkError(j.init);
	PG_RETURN_FLOAT8((double) j.day + j.fraction);
}

PG_FUNCTION_INFO_V1(time_from_julian_date);
Datum time_from_julian_date(PG_FUNCTION_ARGS)
{
	// To the nearest nanosecond.  A number of days has the same form as a number of seconds.
	Duration d = secondsOfNumeric(PG_GETARG_DATUM(0));
	UTCDatetime utc = createUTCDatetimeFromJulianDate(d.seconds, (double) d.attos / 1e18, NO_PRECISION, 0, 1);
	checkError(utc.taiInit);
	return makeInstant((int64) utc.tai.seconds, (int64) utc.tai.attoseconds);
}

PG_FUNCTION_INFO_V1(time_gps_week);
Datum time_gps_week(PG_FUNCTION_ARGS)
{
	GPSTime g = gpsTimeOfUTCDatetime(utcOfInstant(PG_GETARG_INSTANT(0)));
	checkError(g.init);
	PG_RETURN_INT64(g.week);
}

PG_FUNCTION_INFO_V1(time_gps_seconds);
Datum time_gps_seconds(PG_FUNCTION_ARGS)
{
	GPSTime g = gpsTimeOfUTCDatetime(utcOfInstant(PG_GETARG_INSTANT(0)));
	checkError(g.init);
	PG_RETURN_NUMERIC(numericOf(g.second, (int64) g.nanosecond * 1000000000 + g.attosecond));
}

PG_FUNCTION_INFO_V1(time_from_gps);
Datum time_from_gps(PG_FUNCTION_ARGS)
{
	// The seconds can be from any week
	int64 week = PG_GETARG_INT64(0), weeks, rest;
	Duration d = secondsOfNumeric(PG_GETARG_DATUM(1));
	UTCDatetime utc;
	weeks = d.seconds / 604800;
	rest = d.seconds % 604800;
	if (rest < 0)
	{
		rest += 604800;
		weeks--;
	}
	if (pg_add_s64_overflow(week, weeks, &week)) checkError(week < 0 ? NegativeTime : TimeGtMax);
	utc = createUTCDatetimeFromGPSTime(week, (uint32) rest, (uint32) (d.attos / 1000000000), (uint32) (d.attos % 1000000000), NO_PRECISION, 0, 1);
	checkError(utc.taiInit);
	return makeInstant((int64) utc.tai.seconds, (int64) utc.tai.attoseconds);
}

//******** Round

static void roundingOf(FunctionCallInfo fcinfo, uint8 mode, int8 * precision, uint8 * count)
{
	int32 number = PG_GETARG_INT32(2);
	*precision = (int8) (5 - unitOf(PG_GETARG_TEXT_PP(0), false));
	*count = (uint8) (number < 0 || number > 255 ? 0 : number);
	if (!isValidRounding(*precision, *count, mode)) ereport(ERROR, (errcode(ERRCODE_INVALID_PARAMETER_VALUE),
		errmsg("cannot round to %d of this unit", number), errhint("The number must divide 60 seconds or minutes, 24 hours or 12 months, and is 1 for days and years.")));
}

#define ROUND(name, mode) \
	PG_FUNCTION_INFO_V1(tai_##name); \
	Datum tai_##name(PG_FUNCTION_ARGS) \
	{ \
		int8 precision; \
		uint8 count; \
		UTCDatetime utc; \
		roundingOf(fcinfo, mode, &precision, &count); \
		utc = roundUTCDatetime(utcOfInstant(PG_GETARG_INSTANT(1)), precision, count, mode); \
		checkError(utc.taiInit); \
		return makeInstant((int64) utc.tai.seconds, (int64) utc.tai.attoseconds); \
	} \
	PG_FUNCTION_INFO_V1(utc_##name); \
	Datum utc_##name(PG_FUNCTION_ARGS) \
	{ \
		int8 precision; \
		uint8 count; \
		UTCDatetime utc = utcOf(PG_GETARG_UTC(1)); \
		roundingOf(fcinfo, mode, &precision, &count); \
		return makeUTC(roundUTCDatetime(utc, precision, count, mode), NO_PRECISION, 0, PG_GETARG_UTC(1)->flags); \
	} \
	PG_FUNCTION_INFO_V1(local_##name); \
	Datum local_##name(PG_FUNCTION_ARGS) \
	{ \
		int8 precision; \
		uint8 count; \
		LocalDatetime local = localOf(PG_GETARG_LOCAL(1)); \
		roundingOf(fcinfo, mode, &precision, &count); \
		return makeLocal(roundLocalDatetime(local, precision, count, mode), NO_PRECISION, 0, PG_GETARG_LOCAL(1)->flags); \
	}
ROUND(round_to, RoundNearest)
ROUND(round_down, RoundDown)
ROUND(round_up, RoundUp)

PG_FUNCTION_INFO_V1(local_datetime_abbreviation);
Datum local_datetime_abbreviation(PG_FUNCTION_ARGS)
{
	char abbreviation[20];
	PG_RETURN_TEXT_P(cstring_to_text(getTimeZoneAbbreviation(localOf(PG_GETARG_LOCAL(0)), abbreviation)));
}

PG_FUNCTION_INFO_V1(uncertain_time_probability_before);
Datum uncertain_time_probability_before(PG_FUNCTION_ARGS)
{
	PG_RETURN_FLOAT8(probabilityLessUncertainTimes(spanOf(PG_GETARG_UTC(0)), spanOf(PG_GETARG_UTC(1))));
}

/*	sum and avg.  Adding one at a time with the library would round the sum each time, and many small numbers could be lost
	when the sum is large.  So add the values and the uncertainties as floating point numbers, and create the result at the end. */

static double * stateOf(ArrayType * array)
{
	if (ARR_NDIM(array) != 1 || ARR_DIMS(array)[0] != 3 || ARR_HASNULL(array) || ARR_ELEMTYPE(array) != FLOAT8OID)
		elog(ERROR, "expected an array of 3 numbers");
	return (double *) ARR_DATA_PTR(array);
}

static Datum makeState(double count, double value, double error)
{
	Datum parts[3];
	parts[0] = Float8GetDatum(count);
	parts[1] = Float8GetDatum(value);
	parts[2] = Float8GetDatum(error);
	return PointerGetDatum(construct_array_builtin(parts, 3, FLOAT8OID));
}

PG_FUNCTION_INFO_V1(uncertain_double_accum);
Datum uncertain_double_accum(PG_FUNCTION_ARGS)
{
	ArrayType * array = PG_GETARG_ARRAYTYPE_P(0);
	double * state = stateOf(array);
	Number * n = PG_GETARG_NUMBER(1);
	if (AggCheckCallContext(fcinfo, NULL))
	{
		state[0] += 1.;
		state[1] += n->value;
		state[2] += errorOf(n);
		PG_RETURN_ARRAYTYPE_P(array);
	}
	return makeState(state[0] + 1., state[1] + n->value, state[2] + errorOf(n));
}

PG_FUNCTION_INFO_V1(uncertain_double_combine);
Datum uncertain_double_combine(PG_FUNCTION_ARGS)
{
	double * a = stateOf(PG_GETARG_ARRAYTYPE_P(0)), * b = stateOf(PG_GETARG_ARRAYTYPE_P(1));
	return makeState(a[0] + b[0], a[1] + b[1], a[2] + b[2]);
}

PG_FUNCTION_INFO_V1(uncertain_double_sum);
Datum uncertain_double_sum(PG_FUNCTION_ARGS)
{
	double * state = stateOf(PG_GETARG_ARRAYTYPE_P(0));
	if (state[0] == 0.) PG_RETURN_NULL();
	return makeNumber(withError(state[1], state[2]));
}

PG_FUNCTION_INFO_V1(uncertain_double_avg);
Datum uncertain_double_avg(PG_FUNCTION_ARGS)
{
	double * state = stateOf(PG_GETARG_ARRAYTYPE_P(0));
	if (state[0] == 0.) PG_RETURN_NULL();
	return makeNumber(withError(state[1] / state[0], state[2] / state[0]));
}
