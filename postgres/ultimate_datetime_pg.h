// Shared by the source files of the PostgreSQL extension
#ifndef ultimate_datetime_pg_h
#define ultimate_datetime_pg_h

#include "postgres.h"

#if PG_VERSION_NUM < 160000
#error This needs PostgreSQL 16 or later
#endif

#include <ctype.h>
#include "common/hashfn.h"
#include "common/int.h"
#include "fmgr.h"
#include "lib/stringinfo.h"
#include "libpq/pqformat.h"
#include "utils/builtins.h"
#include "utils/numeric.h"
#include "utils/sortsupport.h"
#include "varatt.h"

#include "LocalDatetimeDLL/LocalDatetime.h"

#define ATTOS INT64CONST(1000000000000000000)
#define DAY 86400
#define NO_PRECISION 99

typedef struct
{
	int64 seconds;	// Since the Big Bang, and never negative
	int64 attos;	// 0 to 10^18 - 1
} Instant;

typedef struct
{
	int64 seconds;	// Rounded down, so -0.5 seconds is -1 second and 5 * 10^17 attoseconds
	int64 attos;	// 0 to 10^18 - 1
} Duration;

typedef struct
{
	int64 year;		// 0 is 1 BCE
	int month, day, hour, minute, second;
	int64 attos;
} Fields;

typedef struct
{
	// A date and time in text.  Parts that were not given have their first value.
	Fields fields;
	bool hasMonth, hasDay, hasTime, hasOffset;
	int64 offset; // From UTC, in hundredths of a second.  Z and UTC are 0.
} Clock;

#define PG_GETARG_INSTANT(n) ((Instant *) PG_GETARG_POINTER(n))
#define PG_GETARG_DURATION(n) ((Duration *) PG_GETARG_POINTER(n))

// Errors in text can be returned instead of raised, which pg_input_is_valid and COPY use
#define TEXT_ERROR(...) ereturn(fcinfo->context, (Datum) 0, (errcode(ERRCODE_INVALID_DATETIME_FORMAT), __VA_ARGS__))
#define RANGE_ERROR(...) ereport(ERROR, (errcode(ERRCODE_DATETIME_VALUE_OUT_OF_RANGE), __VA_ARGS__))

extern int compareParts(int64 s1, int64 a1, int64 s2, int64 a2);
extern bool addParts(int64 s1, int64 a1, int64 s2, int64 a2, int64 * s, int64 * a);
extern bool negateParts(int64 s, int64 a, int64 * ns, int64 * na);
extern bool isInstant(int64 seconds, int64 attos);
extern Datum makeInstant(int64 seconds, int64 attos);
extern Datum makeDuration(int64 seconds, int64 attos);

extern Fields fieldsOfUTC(UTCDatetime utc);
extern UTCDatetime utcOfFields(const Fields * f);
extern uint16_t shiftFields(Fields * f, int64 hundredths);
extern int64 dayNumber(const Fields * f);
extern Numeric numericOf(int64 whole, int64 attos);
extern PGDLLEXPORT Datum numeric_to_tai_duration(PG_FUNCTION_ARGS);
extern Datum partOfFields(text * unit, const Fields * f);
extern int unitOf(text * name, bool extended);
extern const char * describeError(uint16_t error, char * buffer, int size);

extern void appendFraction(StringInfo s, int64 attos);
extern void appendClock(StringInfo s, const Fields * f);
extern const char * skipSpaces(const char * p);
extern int parseNumber(const char ** p, int maxDigits, int64 * value);
extern bool parseWord(const char ** p, const char * word);
extern bool parseClock(const char ** p, Clock * clock);
extern bool isCompactDate(const char * text);
extern bool parseLibraryText(const char * text, DatetimeText * t, Clock * clock);

#endif
