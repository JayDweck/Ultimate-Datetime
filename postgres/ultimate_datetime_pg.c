/*	PostgreSQL types for exact times, using the Ultimate Datetime library

	tai_datetime	An instant: the TAI count of the library, which is seconds and attoseconds since the Big Bang.  16 bytes.
	tai_duration	An exact length of time, which can be negative.  16 bytes.

	Only the TAI count is stored, so comparing, sorting and subtracting need no calendar.  The UTC date and time are
	calculated for text and for the parts of a date.  There is no precision or uncertainty: every value is exact.

	The types that have them, and time zones, are in ultimate_datetime_uncertain.c.
*/
#include "ultimate_datetime_pg.h"
#include "utils/timestamp.h"

#if defined(_MSC_VER)
#include <intrin.h>
#endif

PG_MODULE_MAGIC;

//******** Arithmetic with seconds and attoseconds

int compareParts(int64 s1, int64 a1, int64 s2, int64 a2)
{
	if (s1 != s2) return s1 < s2 ? -1 : 1;
	return a1 < a2 ? -1 : a1 > a2;
}

#define COMPARE(x, y) compareParts((x)->seconds, (x)->attos, (y)->seconds, (y)->attos)

bool addParts(int64 s1, int64 a1, int64 s2, int64 a2, int64 * s, int64 * a)
{
	// Returns false if the result does not fit
	int64 attos = a1 + a2, carry = 0;
	if (attos >= ATTOS)
	{
		attos -= ATTOS;
		carry = 1;
	}
	*a = attos;
	// Add the carry to the smaller, so that it cannot overflow by itself
	if (s1 <= s2) s1 += carry;
	else s2 += carry;
	return !pg_add_s64_overflow(s1, s2, s);
}

bool negateParts(int64 s, int64 a, int64 * ns, int64 * na)
{
	if (a == 0)
	{
		*na = 0;
		return !pg_sub_s64_overflow(0, s, ns);
	}
	*na = ATTOS - a;
	*ns = ~s; // -s - 1, which always fits
	return true;
}

static uint64 multiplyDivide(uint64 a, uint64 b, uint64 add, uint64 divisor, uint64 * remainder)
{
	// (a * b + add) / divisor, with a 128-bit product.  The quotient must fit in 64 bits.
#if defined(_MSC_VER) && defined(_M_X64)
	uint64 high, low = _umul128(a, b, &high);
	high += _addcarry_u64(0, low, add, &low);
	return _udiv128(high, low, divisor, remainder);
#else
	unsigned __int128 n = (unsigned __int128) a * b + add;
	*remainder = (uint64) (n % divisor);
	return (uint64) (n / divisor);
#endif
}

bool isInstant(int64 seconds, int64 attos)
{
	return seconds >= 0 && attos >= 0 && attos < ATTOS &&
		compareParts(seconds, attos, (int64) EndOfTime.seconds, (int64) EndOfTime.attoseconds) <= 0;
}

static void durationOverflow(void)
{
	ereport(ERROR, (errcode(ERRCODE_DATETIME_VALUE_OUT_OF_RANGE), errmsg("tai_duration out of range")));
}

Datum makeDuration(int64 seconds, int64 attos)
{
	Duration * result = (Duration *) palloc(sizeof(Duration));
	if (seconds == PG_INT64_MIN && attos == 0) durationOverflow(); // So that every length can be negated and written
	result->seconds = seconds;
	result->attos = attos;
	return PointerGetDatum(result);
}

//******** Dates and times

static UTCDatetime deriveUTC(int64 seconds, int64 attos)
{
	TAITicks t;
	t.seconds = (uint64) seconds;
	t.attoseconds = (uint64) attos;
	return deriveUTCDatetime(t, NO_PRECISION, 0, 2);
}

Fields fieldsOfUTC(UTCDatetime utc)
{
	Fields f;
	if (utc.taiInit != 0) elog(ERROR, "invalid time");
	f.year = (int64) utc.gigayear * 1000000000 + utc.year;
	f.month = utc.month;
	f.day = utc.dayOfMonth;
	f.hour = utc.hour;
	f.minute = utc.minute;
	f.second = utc.second;
	// UTC seconds were not SI seconds before 1972, so these can differ from the attoseconds of the count
	f.attos = (int64) getUTCNanosecond(utc) * 1000000000 + getUTCAttosecond(utc);
	return f;
}

static Fields fieldsOf(const Instant * t)
{
	return fieldsOfUTC(deriveUTC(t->seconds, t->attos));
}

UTCDatetime utcOfFields(const Fields * f)
{
	// taiInit has the error bits of the library, which are 0 if the date and time are valid
	int64 giga = f->year / 1000000000;
	if (f->year > INT64CONST(99999999999) || f->year < -INT64CONST(99999999999))
	{
		UTCDatetime invalid = { 0 };
		invalid.taiInit = InvalidYear;
		return invalid;
	}
	return createUTCDatetime((int8_t) giga, (int32_t) (f->year - giga * 1000000000), (uint8_t) f->month, (uint8_t) f->day,
		(uint8_t) f->hour, (uint8_t) f->minute, (uint8_t) f->second, (uint32_t) (f->attos / 1000000000),
		(uint32_t) (f->attos % 1000000000), NO_PRECISION, 0, 0, 2);
}

static uint16_t instantOf(const Fields * f, Instant * result)
{
	UTCDatetime utc = utcOfFields(f);
	result->seconds = (int64) utc.tai.seconds;
	result->attos = (int64) utc.tai.attoseconds;
	return utc.taiInit;
}

const char * describeError(uint16_t error, char * buffer, int size)
{
	// The library begins with whether a test passed or failed
	return reportUTCConstructionError(error, buffer, size, 0) + strlen("FAILED ");
}

static bool isEarly(int64 seconds)
{
	// From 1958 to 1971, UTC seconds were a little longer than SI seconds, and UTC jumped several times
	static int64 start = 0, end = 0;
	if (end == 0)
	{
		Fields f = { 1958, 1, 1, 0, 0, 0, 0 };
		Instant t;
		(void) instantOf(&f, &t);
		start = t.seconds;
		f.year = 1972;
		(void) instantOf(&f, &t);
		end = t.seconds + 1;
	}
	return seconds >= start && seconds < end;
}

Datum makeInstant(int64 seconds, int64 attos)
{
	Instant * result = (Instant *) palloc(sizeof(Instant));
	if (!isInstant(seconds, attos))
		ereport(ERROR, (errcode(ERRCODE_DATETIME_VALUE_OUT_OF_RANGE), errmsg("tai_datetime out of range")));
	result->seconds = seconds;
	result->attos = attos;
	if (isEarly(seconds))
	{
		// Some counts are not a UTC time to an attosecond, or were skipped by a jump.  Use the nearest that is, as the library
		//	does, so that the text of a value is always the same value.  Otherwise, restoring a backup could change it.
		Fields f = fieldsOf(result);
		if (instantOf(&f, result) != 0) elog(ERROR, "invalid tai_datetime");
	}
	return PointerGetDatum(result);
}

static Datum makeInstantFromFields(const Fields * f)
{
	Instant t;
	uint16_t error = instantOf(f, &t);
	char text[1000];
	if (error != 0)
		ereport(ERROR, (errcode(ERRCODE_DATETIME_VALUE_OUT_OF_RANGE), errmsg("invalid UTC date or time"),
			errdetail_internal("%s", describeError(error, text, sizeof(text)))));
	return makeInstant(t.seconds, t.attos);
}

static uint16_t moveDays(Fields * f, int64 days)
{
	// Change the date.  Noon plus or minus 86,400 seconds is on the next or previous date, even with a leap second.
	Instant t;
	Fields noon = *f, moved;
	uint16_t error;
	noon.hour = 12;
	noon.minute = noon.second = 0;
	noon.attos = 0;
	error = instantOf(&noon, &t);
	if (error != 0) return error;
	t.seconds += days * DAY;
	if (!isInstant(t.seconds, t.attos)) return days < 0 ? NegativeTime : TimeGtMax;
	moved = fieldsOf(&t);
	f->year = moved.year;
	f->month = moved.month;
	f->day = moved.day;
	return 0;
}

uint16_t shiftFields(Fields * f, int64 hundredths)
{
	// Change a date and time from one offset from UTC to another.  A leap second is still second 60, unless the offset has seconds.
	int64 total, days, attos = f->attos;
	if (hundredths % 6000 == 0)
	{
		total = f->hour * 60 + f->minute + hundredths / 6000;
		days = (total < 0 ? -((1439 - total) / 1440) : total / 1440);
		total -= days * 1440;
	}
	else
	{
		total = ((f->hour * 60 + f->minute) * 60 + f->second) * INT64CONST(100) + attos / INT64CONST(10000000000000000) + hundredths;
		attos %= INT64CONST(10000000000000000);
		days = (total < 0 ? -((8639999 - total) / 8640000) : total / 8640000);
		total -= days * 8640000;
		f->attos = attos + total % 100 * INT64CONST(10000000000000000);
		f->second = (int) (total / 100 % 60);
		total /= 6000;
	}
	f->hour = (int) (total / 60);
	f->minute = (int) (total % 60);
	return days == 0 ? 0 : moveDays(f, days);
}

//******** Text

void appendFraction(StringInfo s, int64 attos)
{
	// Without zeros at the end
	char digits[20];
	int length = 18;
	if (attos == 0) return;
	snprintf(digits, sizeof(digits), "%018lld", (long long) attos);
	while (digits[length - 1] == '0') length--;
	appendStringInfoChar(s, '.');
	appendBinaryStringInfo(s, digits, length);
}

const char * skipSpaces(const char * p)
{
	while (isspace((unsigned char) *p)) p++;
	return p;
}

int parseNumber(const char ** p, int maxDigits, int64 * value)
{
	// Returns the number of digits, or 0 if there are none or the number is too large
	int digits = 0;
	*value = 0;
	while (isdigit((unsigned char) **p))
	{
		if (++digits > maxDigits) return 0;
		if (pg_mul_s64_overflow(*value, 10, value) || pg_add_s64_overflow(*value, *(*p)++ - '0', value)) return 0;
	}
	return digits;
}

static bool parseFraction(const char ** p, int64 * attos)
{
	// An optional fraction.  Digits past the 18th are only allowed if they are 0, since nothing is rounded.
	int digits = 0;
	*attos = 0;
	if (**p != '.') return true;
	(*p)++;
	for (; isdigit((unsigned char) **p); (*p)++, digits++)
	{
		if (digits < 18) *attos = *attos * 10 + (**p - '0');
		else if (**p != '0') return false;
	}
	if (digits == 0) return false;
	for (; digits < 18; digits++) *attos *= 10;
	return true;
}

bool parseWord(const char ** p, const char * word)
{
	size_t length = strlen(word);
	if (pg_strncasecmp(*p, word, length) != 0 || isalnum((unsigned char) (*p)[length])) return false;
	*p += length;
	return true;
}

bool parseClock(const char ** text, Clock * clock)
{
	// [-]year[-month[-day[ hour:minute[:second[.fraction]]]]][Z | UTC | +hour[:minute[:second[.hundredths]]]] [BC | BCE | AD | CE]
	const char * p = skipSpaces(*text);
	Fields * f = &clock->fields;
	int64 n;
	bool negative = (*p == '-');

	memset(clock, 0, sizeof(*clock));
	f->month = f->day = 1;
	if (*p == '-' || *p == '+') p++;
	if (parseNumber(&p, 12, &f->year) == 0) return false;
	if (*p == '-' && isdigit((unsigned char) p[1]))
	{
		p++;
		if (parseNumber(&p, 2, &n) == 0) return false;
		f->month = (int) n;
		clock->hasMonth = true;
		if (*p == '-')
		{
			p++;
			if (parseNumber(&p, 2, &n) == 0) return false;
			f->day = (int) n;
			clock->hasDay = true;
		}
	}
	if (isdigit((unsigned char) *p)) return false;
	if (clock->hasDay)
	{
		if ((*p == 'T' || *p == 't') && isdigit((unsigned char) p[1])) p++;
		else p = skipSpaces(p);
		if (isdigit((unsigned char) *p))
		{
			clock->hasTime = true;
			if (parseNumber(&p, 2, &n) == 0 || *p++ != ':') return false;
			f->hour = (int) n;
			if (parseNumber(&p, 2, &n) != 2) return false;
			f->minute = (int) n;
			if (*p == ':')
			{
				p++;
				if (parseNumber(&p, 2, &n) != 2) return false;
				f->second = (int) n;
				if (!parseFraction(&p, &f->attos)) return false;
			}
		}
	}
	p = skipSpaces(p);
	if (clock->hasTime && (*p == '+' || *p == '-') && isdigit((unsigned char) p[1]))
	{
		int sign = (*p++ == '-' ? -1 : 1), part;
		int64 parts[3] = { 0 }, hundredths = 0;
		// Two digits each, with or without a colon
		for (part = 0; part < 3; part++)
		{
			if (part > 0 && *p == ':') p++;
			else if (part == 2 || (part > 0 && !isdigit((unsigned char) *p))) break;
			if (!isdigit((unsigned char) p[0]) || !isdigit((unsigned char) p[1])) return false;
			parts[part] = (p[0] - '0') * 10 + (p[1] - '0');
			p += 2;
		}
		if (part == 3 && *p == '.')
		{
			if (!parseFraction(&p, &hundredths) || hundredths % (ATTOS / 100) != 0) return false;
			hundredths /= ATTOS / 100;
		}
		if (parts[0] > 15 || parts[1] > 59 || parts[2] > 59) return false;
		clock->hasOffset = true;
		clock->offset = sign * (((parts[0] * 60 + parts[1]) * 60 + parts[2]) * 100 + hundredths);
	}
	else if (parseWord(&p, "Z") || parseWord(&p, "UTC")) clock->hasOffset = true;
	p = skipSpaces(p);
	if (parseWord(&p, "BC") || parseWord(&p, "BCE"))
	{
		if (negative || f->year == 0) return false;
		f->year = 1 - f->year;
	}
	else
	{
		(void) (parseWord(&p, "AD") || parseWord(&p, "CE"));
		if (negative) f->year = -f->year;
	}
	*text = skipSpaces(p);
	return true;
}

bool isCompactDate(const char * text)
{
	// 20190723, and not a year of 8 digits such as 20190723-01-01 or 13800000 BC
	int digits = 0;
	text = skipSpaces(text);
	while (isdigit((unsigned char) text[digits])) digits++;
	if (digits != 8 || text[8] == '-') return false;
	text = skipSpaces(text + 8);
	return !parseWord(&text, "BC") && !parseWord(&text, "BCE");
}

bool parseLibraryText(const char * text, DatetimeText * t, Clock * clock)
{
	// The forms that the other languages read and write, such as 23-Jul-2019 10:00 +/- 5 minutes UTC and 20190723.  The types try
	//	their own form first, which has a few more features, such as a time zone that changed since a backup.
	if (parseDatetimeText(text, t) != 0) return false;
	memset(clock, 0, sizeof(*clock));
	clock->fields.year = (int64) t->gigayear * 1000000000 + t->year;
	clock->fields.month = t->month;
	clock->fields.day = t->dayOfMonth;
	clock->fields.hour = t->hour;
	clock->fields.minute = t->minute;
	clock->fields.second = t->second;
	clock->fields.attos = (int64) t->nanosecond * 1000000000 + t->attosecond;
	clock->hasMonth = (t->datePrecision <= 4);
	clock->hasDay = (t->datePrecision <= 3);
	clock->hasTime = (t->datePrecision < 3);
	clock->hasOffset = (t->hasOffset != 0);
	clock->offset = t->offset;
	return true;
}

PG_FUNCTION_INFO_V1(tai_datetime_in);
Datum tai_datetime_in(PG_FUNCTION_ARGS)
{
	const char * text = PG_GETARG_CSTRING(0), * p = text;
	Clock clock;
	Instant t;
	uint16_t error = 0;

	if (isCompactDate(text) || !parseClock(&p, &clock) || *p != '\0')
	{
		// An uncertainty cannot be stored, so it is an error
		DatetimeText t;
		if (!parseLibraryText(text, &t, &clock) || (t.hasUncertainty && t.precision != NO_PRECISION) || t.timezone[0] != '\0' || t.calendar != 0 ||
			t.bOrA != 0 || t.frame == 1 || t.keepInstant) clock.hasDay = false;
	}
	if (!clock.hasDay || clock.offset % 6000 != 0)
		TEXT_ERROR(errmsg("invalid input syntax for type %s: \"%s\"", "tai_datetime", text),
			errhint("Use a UTC time such as \"2016-12-31 23:59:60.5\", with up to 18 decimal places."));
	// An hour of 24 and a minute of 60 are errors, whatever the offset is
	if (clock.offset != 0 && clock.fields.hour < 24 && clock.fields.minute < 60) error = shiftFields(&clock.fields, -clock.offset);
	if (error == 0) error = instantOf(&clock.fields, &t);
	if (error != 0)
	{
		char report[1000];
		TEXT_ERROR(errmsg("invalid date or time: \"%s\"", text), errdetail_internal("%s", describeError(error, report, sizeof(report))));
	}
	return makeInstant(t.seconds, t.attos);
}

void appendClock(StringInfo s, const Fields * f)
{
	// ISO 8601.  The caller writes BC after the offset, as PostgreSQL does.
	appendStringInfo(s, "%04lld-%02d-%02d %02d:%02d:%02d", (long long) (f->year > 0 ? f->year : 1 - f->year), f->month, f->day,
		f->hour, f->minute, f->second);
	appendFraction(s, f->attos);
}

PG_FUNCTION_INFO_V1(tai_datetime_out);
Datum tai_datetime_out(PG_FUNCTION_ARGS)
{
	Fields f = fieldsOf(PG_GETARG_INSTANT(0));
	StringInfoData s;
	initStringInfo(&s);
	appendClock(&s, &f);
	appendStringInfoString(&s, f.year > 0 ? "Z" : "Z BC");
	PG_RETURN_CSTRING(s.data);
}

PG_FUNCTION_INFO_V1(tai_duration_in);
Datum tai_duration_in(PG_FUNCTION_ARGS)
{
	// A number of seconds, or [-][days d] [hours h] [minutes m] [seconds s], in that order
	static const char units[] = "dhms";
	static const int64 length[] = { DAY, 3600, 60, 1 };
	const char * text = PG_GETARG_CSTRING(0), * p = skipSpaces(text);
	bool negative = (*p == '-');
	int64 seconds = 0, attos = 0, n;
	int next = 0, parts = 0;

	if (*p == '-' || *p == '+') p = skipSpaces(p + 1);
	while (*p != '\0')
	{
		const char * unit;
		bool fraction;
		if (parseNumber(&p, 19, &n) == 0) goto invalid;
		fraction = (*p == '.');
		if (!parseFraction(&p, &attos)) goto invalid;
		p = skipSpaces(p);
		if (*p == '\0' && parts == 0) unit = units + 3;
		else
		{
			unit = (*p == '\0' ? NULL : strchr(units, tolower((unsigned char) *p)));
			if (unit == NULL || isalpha((unsigned char) p[1])) goto invalid;
			p = skipSpaces(p + 1);
		}
		if (unit - units < next || (fraction && *unit != 's')) goto invalid;
		next = (int) (unit - units) + 1;
		parts++;
		if (pg_mul_s64_overflow(n, length[unit - units], &n) || pg_add_s64_overflow(seconds, n, &seconds))
			TEXT_ERROR(errmsg("tai_duration out of range: \"%s\"", text));
	}
	if (parts == 0) goto invalid;
	if (negative) negateParts(seconds, attos, &seconds, &attos);
	return makeDuration(seconds, attos);

invalid:
	{
		// The other forms that the library reads, such as 90 min and P1DT2H.  This type is exact, so it cannot have an uncertainty.
		TAIRelDatetime r = readTAIRelDatetime(text);
		if (r.relInit == RelTimeGtMax) TEXT_ERROR(errmsg("tai_duration out of range: \"%s\"", text));
		if (r.relInit == 0 && r.precision == NO_PRECISION)
		{
			TAIRelTicks ticks = (isNegativeRelTicks(r.relTicks) ? negateRelTicks(r.relTicks) : r.relTicks);
			seconds = (int64) ticks.seconds;
			attos = (int64) ticks.attoseconds;
			if (isNegativeRelTicks(r.relTicks)) negateParts(seconds, attos, &seconds, &attos);
			return makeDuration(seconds, attos);
		}
	}
	TEXT_ERROR(errmsg("invalid input syntax for type %s: \"%s\"", "tai_duration", text),
		errhint("Use a number of seconds, or a length such as \"1d 2h 3m 4.5s\" or \"90 min\"."));
}

PG_FUNCTION_INFO_V1(tai_duration_out);
Datum tai_duration_out(PG_FUNCTION_ARGS)
{
	Duration * d = PG_GETARG_DURATION(0);
	StringInfoData s;
	uint64 seconds = (uint64) d->seconds;
	int64 attos = d->attos;
	initStringInfo(&s);
	if (d->seconds < 0)
	{
		appendStringInfoChar(&s, '-');
		seconds = 0 - seconds;
		if (attos != 0)
		{
			seconds--;
			attos = ATTOS - attos;
		}
	}
	if (seconds >= DAY) appendStringInfo(&s, "%llud ", (unsigned long long) (seconds / DAY));
	if (seconds >= 3600) appendStringInfo(&s, "%dh ", (int) (seconds % DAY / 3600));
	if (seconds >= 60) appendStringInfo(&s, "%dm ", (int) (seconds % 3600 / 60));
	appendStringInfo(&s, "%d", (int) (seconds % 60));
	appendFraction(&s, attos);
	appendStringInfoChar(&s, 's');
	PG_RETURN_CSTRING(s.data);
}

//******** Binary, which is the same on every computer

PG_FUNCTION_INFO_V1(tai_send);
Datum tai_send(PG_FUNCTION_ARGS)
{
	Instant * t = PG_GETARG_INSTANT(0);
	StringInfoData s;
	pq_begintypsend(&s);
	pq_sendint64(&s, t->seconds);
	pq_sendint64(&s, t->attos);
	PG_RETURN_BYTEA_P(pq_endtypsend(&s));
}

PG_FUNCTION_INFO_V1(tai_datetime_recv);
Datum tai_datetime_recv(PG_FUNCTION_ARGS)
{
	StringInfo s = (StringInfo) PG_GETARG_POINTER(0);
	int64 seconds = pq_getmsgint64(s), attos = pq_getmsgint64(s);
	return makeInstant(seconds, attos);
}

PG_FUNCTION_INFO_V1(tai_duration_recv);
Datum tai_duration_recv(PG_FUNCTION_ARGS)
{
	StringInfo s = (StringInfo) PG_GETARG_POINTER(0);
	int64 seconds = pq_getmsgint64(s), attos = pq_getmsgint64(s);
	if (attos < 0 || attos >= ATTOS) durationOverflow();
	return makeDuration(seconds, attos);
}

//******** Comparisons, which are the same for both types

#define COMPARISON(name, operator) \
	PG_FUNCTION_INFO_V1(name); \
	Datum name(PG_FUNCTION_ARGS) { PG_RETURN_BOOL(COMPARE(PG_GETARG_INSTANT(0), PG_GETARG_INSTANT(1)) operator 0); }

COMPARISON(tai_eq, ==)
COMPARISON(tai_ne, !=)
COMPARISON(tai_lt, <)
COMPARISON(tai_le, <=)
COMPARISON(tai_gt, >)
COMPARISON(tai_ge, >=)

PG_FUNCTION_INFO_V1(tai_cmp);
Datum tai_cmp(PG_FUNCTION_ARGS)
{
	PG_RETURN_INT32(COMPARE(PG_GETARG_INSTANT(0), PG_GETARG_INSTANT(1)));
}

static int compareForSort(Datum x, Datum y, SortSupport support)
{
	return COMPARE((Instant *) DatumGetPointer(x), (Instant *) DatumGetPointer(y));
}

PG_FUNCTION_INFO_V1(tai_sortsupport);
Datum tai_sortsupport(PG_FUNCTION_ARGS)
{
	((SortSupport) PG_GETARG_POINTER(0))->comparator = compareForSort;
	PG_RETURN_VOID();
}

PG_FUNCTION_INFO_V1(tai_hash);
Datum tai_hash(PG_FUNCTION_ARGS)
{
	return hash_any((unsigned char *) PG_GETARG_POINTER(0), sizeof(Instant));
}

PG_FUNCTION_INFO_V1(tai_hash_extended);
Datum tai_hash_extended(PG_FUNCTION_ARGS)
{
	return hash_any_extended((unsigned char *) PG_GETARG_POINTER(0), sizeof(Instant), PG_GETARG_INT64(1));
}

PG_FUNCTION_INFO_V1(tai_smaller);
Datum tai_smaller(PG_FUNCTION_ARGS)
{
	PG_RETURN_POINTER(COMPARE(PG_GETARG_INSTANT(0), PG_GETARG_INSTANT(1)) <= 0 ? PG_GETARG_POINTER(0) : PG_GETARG_POINTER(1));
}

PG_FUNCTION_INFO_V1(tai_larger);
Datum tai_larger(PG_FUNCTION_ARGS)
{
	PG_RETURN_POINTER(COMPARE(PG_GETARG_INSTANT(0), PG_GETARG_INSTANT(1)) >= 0 ? PG_GETARG_POINTER(0) : PG_GETARG_POINTER(1));
}

PG_FUNCTION_INFO_V1(tai_in_range);
Datum tai_in_range(PG_FUNCTION_ARGS)
{
	// For windows such as RANGE BETWEEN '1h' PRECEDING AND CURRENT ROW.  Both types have the same layout.
	Instant * value = PG_GETARG_INSTANT(0), * base = PG_GETARG_INSTANT(1);
	Duration offset = *PG_GETARG_DURATION(2);
	bool subtract = PG_GETARG_BOOL(3), less = PG_GETARG_BOOL(4);
	int64 seconds, attos;
	int order;
	if (offset.seconds < 0)
		ereport(ERROR, (errcode(ERRCODE_INVALID_PRECEDING_OR_FOLLOWING_SIZE),
			errmsg("invalid preceding or following size in window function")));
	if (subtract) negateParts(offset.seconds, offset.attos, &offset.seconds, &offset.attos);
	// If the limit does not fit, it is past every value
	if (!addParts(base->seconds, base->attos, offset.seconds, offset.attos, &seconds, &attos)) PG_RETURN_BOOL(subtract ? !less : less);
	order = compareParts(value->seconds, value->attos, seconds, attos);
	PG_RETURN_BOOL(less ? order <= 0 : order >= 0);
}

//******** Arithmetic

PG_FUNCTION_INFO_V1(tai_range_subdiff);
Datum tai_range_subdiff(PG_FUNCTION_ARGS)
{
	// For indexes and statistics of ranges, which only need to be approximate
	Instant * a = PG_GETARG_INSTANT(0), * b = PG_GETARG_INSTANT(1);
	PG_RETURN_FLOAT8((double) (a->seconds - b->seconds) + (double) (a->attos - b->attos) / 1e18);
}

PG_FUNCTION_INFO_V1(tai_datetime_mi);
Datum tai_datetime_mi(PG_FUNCTION_ARGS)
{
	Instant * a = PG_GETARG_INSTANT(0), * b = PG_GETARG_INSTANT(1);
	int64 attos = a->attos - b->attos;
	return attos < 0 ? makeDuration(a->seconds - b->seconds - 1, attos + ATTOS) : makeDuration(a->seconds - b->seconds, attos);
}

static Datum addDuration(const Instant * t, const Duration * d, bool subtract)
{
	int64 seconds = d->seconds, attos = d->attos;
	if ((subtract && !negateParts(seconds, attos, &seconds, &attos)) ||
		!addParts(t->seconds, t->attos, seconds, attos, &seconds, &attos)) seconds = -1; // Which is out of range
	return makeInstant(seconds, attos);
}

PG_FUNCTION_INFO_V1(tai_datetime_pl_duration);
Datum tai_datetime_pl_duration(PG_FUNCTION_ARGS)
{
	return addDuration(PG_GETARG_INSTANT(0), PG_GETARG_DURATION(1), false);
}

PG_FUNCTION_INFO_V1(tai_duration_pl_datetime);
Datum tai_duration_pl_datetime(PG_FUNCTION_ARGS)
{
	return addDuration(PG_GETARG_INSTANT(1), PG_GETARG_DURATION(0), false);
}

PG_FUNCTION_INFO_V1(tai_datetime_mi_duration);
Datum tai_datetime_mi_duration(PG_FUNCTION_ARGS)
{
	return addDuration(PG_GETARG_INSTANT(0), PG_GETARG_DURATION(1), true);
}

PG_FUNCTION_INFO_V1(tai_duration_um);
Datum tai_duration_um(PG_FUNCTION_ARGS)
{
	Duration * d = PG_GETARG_DURATION(0);
	int64 seconds, attos;
	if (!negateParts(d->seconds, d->attos, &seconds, &attos)) durationOverflow();
	return makeDuration(seconds, attos);
}

PG_FUNCTION_INFO_V1(tai_duration_pl);
Datum tai_duration_pl(PG_FUNCTION_ARGS)
{
	Duration * a = PG_GETARG_DURATION(0), * b = PG_GETARG_DURATION(1);
	int64 seconds, attos;
	if (!addParts(a->seconds, a->attos, b->seconds, b->attos, &seconds, &attos)) durationOverflow();
	return makeDuration(seconds, attos);
}

PG_FUNCTION_INFO_V1(tai_duration_mi);
Datum tai_duration_mi(PG_FUNCTION_ARGS)
{
	Duration * a = PG_GETARG_DURATION(0), * b = PG_GETARG_DURATION(1);
	int64 seconds, attos = a->attos - b->attos;
	bool borrow = attos < 0;
	if (pg_sub_s64_overflow(a->seconds, b->seconds, &seconds) || (borrow && pg_sub_s64_overflow(seconds, 1, &seconds))) durationOverflow();
	return makeDuration(seconds, borrow ? attos + ATTOS : attos);
}

PG_FUNCTION_INFO_V1(tai_duration_mul);
Datum tai_duration_mul(PG_FUNCTION_ARGS)
{
	Duration * d = PG_GETARG_DURATION(0);
	int64 n = PG_GETARG_INT64(1), seconds, attos = 0, carry;
	uint64 size = (n < 0 ? 0 - (uint64) n : (uint64) n), remainder;
	// The attoseconds, as a positive length, then the seconds
	carry = (int64) multiplyDivide((uint64) d->attos, size, 0, ATTOS, &remainder);
	attos = (int64) remainder;
	if (n < 0) negateParts(carry, attos, &carry, &attos);
	if (pg_mul_s64_overflow(d->seconds, n, &seconds) || pg_add_s64_overflow(seconds, carry, &seconds)) durationOverflow();
	return makeDuration(seconds, attos);
}

PG_FUNCTION_INFO_V1(tai_duration_div);
Datum tai_duration_div(PG_FUNCTION_ARGS)
{
	Duration * a = PG_GETARG_DURATION(0), * b = PG_GETARG_DURATION(1);
	if (b->seconds == 0 && b->attos == 0) ereport(ERROR, (errcode(ERRCODE_DIVISION_BY_ZERO), errmsg("division by zero")));
	PG_RETURN_FLOAT8((a->seconds + a->attos / 1e18) / (b->seconds + b->attos / 1e18));
}

//******** Parts of a date

int unitOf(text * name, bool extended)
{
	static const char * const names[] = { "year", "month", "day", "hour", "minute", "second" };
	char * unit = text_to_cstring(name);
	int i;
	for (i = 0; i < 6; i++) if (pg_strcasecmp(unit, names[i]) == 0) return i;
	if (extended && pg_strcasecmp(unit, "week") == 0) return 6;
	ereport(ERROR, (errcode(ERRCODE_INVALID_PARAMETER_VALUE), errmsg("unit \"%s\" not recognized", unit),
		errhint("Use year, month, %sday, hour, minute or second.", extended ? "week, " : "")));
	return -1;
}

Numeric numericOf(int64 whole, int64 attos)
{
	// whole + attos * 10^-18
	StringInfoData s;
	initStringInfo(&s);
	if (whole < 0 && attos != 0)
	{
		// -1 and 0.75 is -0.25
		whole++;
		attos = ATTOS - attos;
		if (whole == 0) appendStringInfoChar(&s, '-');
	}
	appendStringInfo(&s, "%lld", (long long) whole);
	appendFraction(&s, attos);
	return DatumGetNumeric(DirectFunctionCall3(numeric_in, CStringGetDatum(s.data), ObjectIdGetDatum(InvalidOid), Int32GetDatum(-1)));
}

Datum partOfFields(text * unit, const Fields * f)
{
	switch (unitOf(unit, false))
	{
		case 0: PG_RETURN_NUMERIC(numericOf(f->year > 0 ? f->year : f->year - 1, 0)); // As for timestamps, 1 BC is -1
		case 1: PG_RETURN_NUMERIC(numericOf(f->month, 0));
		case 2: PG_RETURN_NUMERIC(numericOf(f->day, 0));
		case 3: PG_RETURN_NUMERIC(numericOf(f->hour, 0));
		case 4: PG_RETURN_NUMERIC(numericOf(f->minute, 0));
		default: PG_RETURN_NUMERIC(numericOf(f->second, f->attos));
	}
}

PG_FUNCTION_INFO_V1(tai_part);
Datum tai_part(PG_FUNCTION_ARGS)
{
	Fields f = fieldsOf(PG_GETARG_INSTANT(1));
	return partOfFields(PG_GETARG_TEXT_PP(0), &f);
}

int64 dayNumber(const Fields * f)
{
	// Julian day number at noon.  Dates before 15 October 1582 are Julian, as in the library.
	int64 a = (14 - f->month) / 12, y = f->year + 4800 - a, m = f->month + 12 * a - 3;
	int64 day = f->day + (153 * m + 2) / 5 + 365 * y + (y >= 0 ? y / 4 : -((3 - y) / 4));
	if (f->year > 1582 || (f->year == 1582 && (f->month > 10 || (f->month == 10 && f->day >= 15)))) return day - y / 100 + y / 400 - 32045;
	return day - 32083;
}

PG_FUNCTION_INFO_V1(tai_trunc);
Datum tai_trunc(PG_FUNCTION_ARGS)
{
	int unit = unitOf(PG_GETARG_TEXT_PP(0), true);
	Instant * t = PG_GETARG_INSTANT(1);
	Fields f = fieldsOf(t);
	f.attos = 0;
	if (unit == 6)
	{
		// The Monday.  Day number 0 was a Monday.
		int64 weekday = dayNumber(&f) % 7;
		if (weekday < 0) weekday += 7;
		if (weekday != 0 && moveDays(&f, -weekday) != 0) return makeInstant(0, 0);
	}
	if (unit != 5) f.second = 0;
	if (unit != 5 && unit != 4) f.minute = 0;
	if (unit < 3 || unit == 6) f.hour = 0;
	if (unit < 2) f.day = 1;
	if (unit < 1) f.month = 1;
	// The first year began at noon on 25 December, so the start of its day, month or year is the Big Bang
	{
		Instant start;
		if (instantOf(&f, &start) != 0) return t->seconds < 7 * DAY ? makeInstant(0, 0) : makeInstantFromFields(&f);
		return makeInstant(start.seconds, start.attos);
	}
}

static void remainderOf(int64 seconds, int64 attos, const Duration * width, int64 * remSeconds, int64 * remAttos)
{
	// The remainder of a length of 0 or more
	if (width->attos == 0)
	{
		*remSeconds = seconds % width->seconds;
		*remAttos = attos;
	}
	else if (width->seconds == 0)
	{
		uint64 remainder;
		(void) multiplyDivide((uint64) (seconds % width->attos), (uint64) ATTOS % (uint64) width->attos,
			(uint64) (attos % width->attos), (uint64) width->attos, &remainder);
		*remSeconds = 0;
		*remAttos = (int64) remainder;
	}
	else
	{
		// Subtract the width times powers of 2
		int64 s[64], a[64];
		int i = 0;
		s[0] = width->seconds;
		a[0] = width->attos;
		while (compareParts(s[i], a[i], seconds, attos) <= 0 && addParts(s[i], a[i], s[i], a[i], &s[i + 1], &a[i + 1])) i++;
		for (; i >= 0; i--) if (compareParts(seconds, attos, s[i], a[i]) >= 0)
		{
			seconds -= s[i];
			attos -= a[i];
			if (attos < 0)
			{
				attos += ATTOS;
				seconds--;
			}
		}
		*remSeconds = seconds;
		*remAttos = attos;
	}
}

PG_FUNCTION_INFO_V1(tai_bucket);
Datum tai_bucket(PG_FUNCTION_ARGS)
{
	// The start of the interval with this width that contains the time.  One interval starts at the origin.
	Duration * width = PG_GETARG_DURATION(0);
	Instant * t = PG_GETARG_INSTANT(1), * origin = PG_GETARG_INSTANT(2);
	Instant * late = (COMPARE(t, origin) >= 0 ? t : origin), * early = (late == t ? origin : t);
	int64 seconds = late->seconds - early->seconds, attos = late->attos - early->attos;
	if (width->seconds < 0 || (width->seconds == 0 && width->attos == 0))
		ereport(ERROR, (errcode(ERRCODE_INVALID_PARAMETER_VALUE), errmsg("the width must be greater than zero")));
	if (attos < 0)
	{
		attos += ATTOS;
		seconds--;
	}
	remainderOf(seconds, attos, width, &seconds, &attos);
	if (late != t && (seconds != 0 || attos != 0))
	{
		// Before the origin
		negateParts(seconds, attos, &seconds, &attos);
		addParts(seconds, attos, width->seconds, width->attos, &seconds, &attos);
	}
	negateParts(seconds, attos, &seconds, &attos);
	addParts(t->seconds, t->attos, seconds, attos, &seconds, &attos);
	return makeInstant(seconds, attos);
}

//******** Conversions

PG_FUNCTION_INFO_V1(tai_seconds);
Datum tai_seconds(PG_FUNCTION_ARGS)
{
	// Whole seconds of TAI since the Big Bang, which always increase, to divide a table into time periods
	PG_RETURN_INT64(PG_GETARG_INSTANT(0)->seconds);
}

PG_FUNCTION_INFO_V1(tai_duration_to_numeric);
Datum tai_duration_to_numeric(PG_FUNCTION_ARGS)
{
	Duration * d = PG_GETARG_DURATION(0);
	PG_RETURN_NUMERIC(numericOf(d->seconds, d->attos));
}

PG_FUNCTION_INFO_V1(tai_duration_to_float8);
Datum tai_duration_to_float8(PG_FUNCTION_ARGS)
{
	Duration * d = PG_GETARG_DURATION(0);
	PG_RETURN_FLOAT8(d->seconds + d->attos / 1e18);
}

PG_FUNCTION_INFO_V1(numeric_to_tai_duration);
Datum numeric_to_tai_duration(PG_FUNCTION_ARGS)
{
	// The text of a number of seconds.  A fraction smaller than an attosecond, NaN and infinity are errors.
	return DirectFunctionCall1(tai_duration_in, DirectFunctionCall1(numeric_out, PG_GETARG_DATUM(0)));
}

PG_FUNCTION_INFO_V1(interval_to_tai_duration);
Datum interval_to_tai_duration(PG_FUNCTION_ARGS)
{
	Interval * i = PG_GETARG_INTERVAL_P(0);
	int64 seconds = i->time / USECS_PER_SEC, micros = i->time % USECS_PER_SEC;
	if (i->month != 0)
		ereport(ERROR, (errcode(ERRCODE_DATETIME_VALUE_OUT_OF_RANGE), errmsg("a month or a year is not an exact length of time")));
	if (micros < 0)
	{
		micros += USECS_PER_SEC;
		seconds--;
	}
	return makeDuration(seconds + (int64) i->day * DAY, micros * INT64CONST(1000000000000));
}

PG_FUNCTION_INFO_V1(timestamptz_to_tai_datetime);
Datum timestamptz_to_tai_datetime(PG_FUNCTION_ARGS)
{
	TimestampTz stamp = PG_GETARG_TIMESTAMPTZ(0);
	int64 days, micros, julian, a, b, c, d, e, m;
	Fields f;
	if (TIMESTAMP_NOT_FINITE(stamp))
		ereport(ERROR, (errcode(ERRCODE_DATETIME_VALUE_OUT_OF_RANGE), errmsg("cannot convert infinity to tai_datetime")));
	days = stamp / USECS_PER_DAY;
	micros = stamp % USECS_PER_DAY;
	if (micros < 0)
	{
		micros += USECS_PER_DAY;
		days--;
	}
	// The calendar of a timestamp is Gregorian for all dates, but the library's is Julian before 15 October 1582.
	//	Go through the day number, so that it is the same day.
	julian = days + POSTGRES_EPOCH_JDATE;
	if (julian >= 2299161)
	{
		a = julian + 32044;
		b = (4 * a + 3) / 146097;
		c = a - 146097 * b / 4;
	}
	else
	{
		b = 0;
		c = julian + 32082;
	}
	d = (4 * c + 3) / 1461;
	e = c - 1461 * d / 4;
	m = (5 * e + 2) / 153;
	f.day = (int) (e - (153 * m + 2) / 5 + 1);
	f.month = (int) (m + 3 - 12 * (m / 10));
	f.year = 100 * b + d - 4800 + m / 10;
	f.hour = (int) (micros / USECS_PER_HOUR);
	f.minute = (int) (micros / USECS_PER_MINUTE % 60);
	f.second = (int) (micros / USECS_PER_SEC % 60);
	f.attos = micros % USECS_PER_SEC * INT64CONST(1000000000000);
	return makeInstantFromFields(&f);
}

PG_FUNCTION_INFO_V1(tai_datetime_to_timestamptz);
Datum tai_datetime_to_timestamptz(PG_FUNCTION_ARGS)
{
	// Rounds down to a microsecond.  A leap second becomes the first second of the next day, as in PostgreSQL.
	Fields f = fieldsOf(PG_GETARG_INSTANT(0));
	TimestampTz stamp = 0;
	if (f.year >= -4713 && f.year <= 294277)
		stamp = (dayNumber(&f) - POSTGRES_EPOCH_JDATE) * USECS_PER_DAY +
			((f.hour * 60 + f.minute) * INT64CONST(60) + f.second) * USECS_PER_SEC + f.attos / INT64CONST(1000000000000);
	if (f.year < -4713 || f.year > 294277 || !IS_VALID_TIMESTAMP(stamp))
		ereport(ERROR, (errcode(ERRCODE_DATETIME_VALUE_OUT_OF_RANGE), errmsg("timestamp out of range")));
	PG_RETURN_TIMESTAMPTZ(stamp);
}
