/* The C demonstration.  It answers questions from the pages in the web folder, which it opens in a window.

     c_demo                       Show the window
     c_demo --port 8123 --serve   Only answer questions, for a test or another browser

   README.md says how to build it. */
#include "server.h"
#include "LocalDatetimeDLL/LocalDatetime.h"
#include <math.h>
#include <stdarg.h>
#include <time.h>

/* JSON that grows as it is written ----------------------------------------------------------------------------------- */

typedef struct { char * data; size_t used, size; } Json;

static void add(Json * json, const char * text)
{
	size_t length = strlen(text);
	if (json->used + length + 1 > json->size)
	{
		json->size = (json->used + length + 1) * 2;
		json->data = (char *)realloc(json->data, json->size);
		if (json->data == NULL) abort();
	}
	memcpy(json->data + json->used, text, length + 1);
	json->used += length;
}
static void addf(Json * json, const char * format, ...)
{
	char buffer[200];
	va_list arguments;
	va_start(arguments, format);
	vsnprintf(buffer, sizeof(buffer), format, arguments);
	va_end(arguments);
	add(json, buffer);
}
/* A string in quotation marks */
static void addText(Json * json, const char * text)
{
	char one[2] = { 0, 0 };
	add(json, "\"");
	for (; *text != '\0'; text++)
	{
		if (*text == '"' || *text == '\\') add(json, "\\");
		one[0] = *text;
		add(json, *text == '\n' ? "\\n" : one);
	}
	add(json, "\"");
}
/* A comma, except before the first item */
static void addComma(Json * json)
{
	char last = json->used > 0 ? json->data[json->used - 1] : '[';
	if (last != '[' && last != '{') add(json, ",");
}
static void addNamed(Json * json, const char * name, const char * value)
{
	addComma(json);
	addText(json, name);
	add(json, ":");
	addText(json, value);
}

/* Text --------------------------------------------------------------------------------------------------------------- */

/* The text of a value, or the reason that it is not valid */
typedef struct { int failed; char text[800]; } Result;

static void cut(char * text, const char * part)
{
	char * at = strstr(text, part);
	if (at != NULL) memmove(at, at + strlen(part), strlen(at + strlen(part)) + 1);
}
/* Use the plus or minus sign, as the other languages do */
static Result good(const char * text)
{
	Result result;
	char * at;
	result.failed = 0;
	snprintf(result.text, sizeof(result.text), "%s", text);
	at = strstr(result.text, "+/-");
	if (at != NULL)
	{
		memcpy(at, "\xC2\xB1", 2);
		memmove(at + 2, at + 3, strlen(at + 3) + 1);
	}
	return result;
}
static Result bad(const char * reason)
{
	Result result;
	size_t length;
	result.failed = 1;
	snprintf(result.text, sizeof(result.text), "%s", reason);
	cut(result.text, "FAILED ");
	for (length = strlen(result.text); length > 0 && strchr("\n ", result.text[length - 1]) != NULL; length--) result.text[length - 1] = '\0';
	return result;
}
static Result badTime(uint16_t code) { char s[1600]; return bad(reportUTCConstructionError(code, s, sizeof(s), 0)); }
static Result badLength(uint8_t code) { char s[1600]; return bad(reportTAIRelConstructionError(code, s, sizeof(s), 0)); }

static Result textUTC(UTCDatetime x) { char s[160]; return x.taiInit != 0 ? badTime(x.taiInit) : good(asStringUTCDatetime(x, s, 0)); }
static Result textLocal(LocalDatetime x) { char s[160]; return x.ldtInit != 0 ? badTime(x.ldtInit) : good(asStringLocalDatetime(x, s)); }
static Result textRel(TAIRelDatetime x) { char s[160]; return x.relInit != 0 ? badLength(x.relInit) : good(asStringTAIRelDatetime(x, s)); }
static Result textRelCal(RelCalCoords x) { char s[160]; return x.rccInit != 0 ? badLength(x.rccInit) : good(asStringRelCalCoords(x, s)); }
static Result textUncertain(UncertainDouble x) { return good(asStringUncertainDouble(x)); }
static Result textInt(int x) { char s[20]; snprintf(s, sizeof(s), "%d", x); return good(s); }
static Result textSize(size_t x) { return textInt((int)x); }
/* These have no time zone, so remove the one that the library adds */
static Result textCal(CalCoords x)
{
	char s[160];
	if (x.ccInit != 0) return badTime(x.ccInit);
	asStringCalCoords(x, s);
	cut(s, " UTC");
	cut(s, " Universal");
	return good(s);
}
static Result textDate(DateCoords x)
{
	char s[160];
	if (x.dateInit != 0) return badTime(x.dateInit);
	asStringDateCoords(x, s);
	cut(s, " 00:00:00.000000000 000000000");
	cut(s, " UTC");
	cut(s, " Universal");
	return good(s);
}
#define DESCRIBE(x) _Generic((x), UTCDatetime: textUTC, LocalDatetime: textLocal, TAIRelDatetime: textRel, RelCalCoords: textRelCal, CalCoords: textCal, \
	DateCoords: textDate, UncertainDouble: textUncertain, int: textInt, size_t: textSize)(x)

/* The answers -------------------------------------------------------------------------------------------------------- */

static int byName(const void * a, const void * b) { return strcmp(*(char * const *)a, *(char * const *)b); }
static void info(Json * json, const Values * values)
{
	char * names[600];
	int count = 0, i;
	(void)values;
	for (; count < 600; count++)
	{
		const char * name = getTimeZoneName((uint32_t)count, 0);
		if (name[0] == '\0') break;
		names[count] = (char *)malloc(strlen(name) + 1);
		if (names[count] == NULL) abort();
		strcpy(names[count], name);
	}
	qsort(names, (size_t)count, sizeof(names[0]), byName);
	add(json, "{\"language\":\"C\",\"zones\":[");
	for (i = 0; i < count; i++)
	{
		addComma(json);
		addText(json, names[i]);
		free(names[i]);
	}
	add(json, "]}");
}

static void addStep(Json * json, const char * code, Result result)
{
	addComma(json);
	add(json, "{");
	addNamed(json, "code", code);
	addNamed(json, "result", result.text);
	addf(json, ",\"failed\":%s}", result.failed ? "true" : "false");
}
/* Run some code, and show it.  SET also keeps the result. */
#define SHOW(...) addStep(json, #__VA_ARGS__, DESCRIBE((__VA_ARGS__)));
#define SET(type, name, ...) type name = __VA_ARGS__; addStep(json, #type " " #name " = " #__VA_ARGS__, DESCRIBE(name));

static void tour(Json * json, const Values * values)
{
	(void)values;
	add(json, "{\"steps\":[");
	SET(LocalDatetime, meet, createLocalDatetime(0, 2019, 7, 23, 10, 0, 0, 0, 0, 1, 1, 0, "America/New_York", 'w', ' ', 1))
	SHOW(translateLocalDatetime(meet, "Europe/London", 'w'))
	SHOW(translateLocalDatetime(meet, "Asia/Kathmandu", 'w'))
	SHOW(createUTCDatetimeFromLocalDatetime(meet))
	SHOW(sizeof(meet))
	SET(LocalDatetime, depart, createLocalDatetime(0, 2019, 7, 23, 19, 30, 0, 0, 0, 1, 5, 0, "America/New_York", 'w', ' ', 1))
	SET(LocalDatetime, arrive, createLocalDatetime(0, 2019, 7, 24, 7, 35, 0, 0, 0, 1, 5, 0, "Europe/London", 'w', ' ', 1))
	SHOW(diffLocalDatetimes(arrive, depart))
	SET(LocalDatetime, noon, createLocalDatetime(0, 2019, 11, 2, 12, 0, 0, 0, 0, 1, 1, 0, "America/New_York", 'w', ' ', 1))
	SHOW(addRelToLocalDatetime(noon, createTAIRelDatetime(0, 1, 0, 0, 0, 0, 0, 0, 99, 0), 1))
	SHOW(addRelCalToLocalDatetime(noon, createRelCalCoords(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 99, 0, LDOM), 1))
	SHOW(createLocalDatetime(0, 2019, 11, 3, 1, 30, 0, 0, 0, 99, 0, 0, "America/New_York", 'w', ' ', 1))
	SET(LocalDatetime, first, createLocalDatetime(0, 2019, 11, 3, 1, 30, 0, 0, 0, 99, 0, 0, "America/New_York", 'w', 'b', 1))
	SET(LocalDatetime, second, createLocalDatetime(0, 2019, 11, 3, 1, 30, 0, 0, 0, 99, 0, 0, "America/New_York", 'w', 'a', 1))
	SHOW(diffLocalDatetimes(second, first))
	SHOW(createLocalDatetime(0, 2019, 3, 10, 2, 30, 0, 0, 0, 99, 0, 0, "America/New_York", 'w', ' ', 1))
	SHOW(translateLocalDatetime(createLocalDatetime(0, 1870, 5, 15, 4, 0, 0, 0, 0, 99, 0, 0, "America/Chicago", 'w', ' ', 1), "America/New_York", 'w'))
	SHOW(addRelCalToCalCoords(createCalCoords(0, 2019, 1, 31, 0, 0, 0, 0, 0, 0), createRelCalCoords(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 99, 0, LDOM)))
	SHOW(addRelCalToCalCoords(createCalCoords(0, 2019, 1, 31, 0, 0, 0, 0, 0, 0), createRelCalCoords(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 99, 0, NDONM)))
	SHOW(diffCalCoords(createCalCoords(0, 2019, 7, 23, 0, 0, 0, 0, 0, 0), createCalCoords(0, 1776, 7, 4, 0, 0, 0, 0, 0, 0)))
	SHOW(createDateCoordsFromWeekdayRule(0, 2019, 11, 1, 4, 4, 0))
	SET(LocalDatetime, holiday, createLocalDatetime(0, 2019, 7, 4, 0, 0, 0, 0, 0, 3, 1, 0, "America/New_York", 'w', ' ', 1))
	SET(LocalDatetime, paris, createLocalDatetime(0, 2019, 7, 4, 15, 0, 0, 0, 0, 0, 1, 0, "Europe/Paris", 'w', ' ', 1))
	SHOW(canEqualLocalDatetimes(holiday, paris))
	SHOW(mustEqualLocalDatetimes(holiday, paris))
	SHOW(mustBeLessLocalDatetimes(holiday, paris))
	SHOW(canBeLessLocalDatetimes(holiday, paris))
	SET(UncertainDouble, a, createUncertainDouble(10, 1, 2))
	SET(UncertainDouble, b, createUncertainDouble(8, 1, 1))
	SHOW(addUncertainDoubles(a, b))
	SHOW(multiplyUncertainDoubles(a, b))
	SHOW(ratioRelDatetimes(createTAIRelDatetime(0, 0, 3, 0, 0, 0, 0, 0, 1, 1), createTAIRelDatetime(0, 0, 2, 0, 0, 0, 0, 0, 99, 0)))
	SHOW(addRelCalToUTCDatetime(createUTCDatetime(0, 1582, 10, 4, 12, 0, 0, 0, 0, 3, 0, 0, 1), createRelCalCoords(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 99, 0, LDOM), 1))
	SHOW(createUTCDatetime(0, 1582, 10, 5, 0, 0, 0, 0, 0, 99, 0, 0, 1))
	SHOW(addRelCalToCalCoords(createCalCoords(0, 1752, 9, 1, 0, 0, 0, 0, 0, 17520902), createRelCalCoords(0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 99, 0, LDOM)))
	SHOW(convertToUTCGregorian(createDateCoords(0, 1712, 2, 30, 2)))
	SHOW(convertToUTCGregorian(createDateCoords(0, 1917, 10, 25, 19180131)))
	SHOW(createUTCDatetime(0, 2016, 12, 31, 23, 59, 60, 0, 0, 99, 0, 0, 1))
	SHOW(diffUTCDatetimes(createUTCDatetime(0, 2017, 1, 1, 0, 0, 0, 0, 0, 99, 0, 0, 1), createUTCDatetime(0, 2016, 12, 31, 23, 59, 59, 0, 0, 99, 0, 0, 1)))
	SHOW(createUTCDatetime(0, 2016, 12, 31, 23, 58, 60, 0, 0, 99, 0, 0, 1))
	SET(UTCDatetime, before, createUTCDatetime(0, 1964, 3, 31, 23, 59, 59, 0, 0, 99, 0, 0, 1))
	SHOW(diffUTCDatetimes(createUTCDatetime(0, 1964, 4, 1, 0, 0, 0, 0, 0, 99, 0, 0, 1), before))
	SHOW(createUTCDatetime(-4, -539999999, 1, 1, 0, 0, 0, 0, 0, 12, 5, 0, 1))
	SHOW(createUTCDatetime(99, 999999999, 12, 31, 23, 59, 59, 999999999, 999999999, 99, 0, 0, 1))
	SHOW(createTAIRelDatetime(0, 0, 0, 0, 0, 0, 1, 0, 99, 0))
	add(json, "]}");
}

/* Anything that is out of range becomes a value that is never valid, instead of losing its first digits */
static uint8_t byte(long long n) { return (uint8_t)(n >= 0 && n < 255 ? n : 255); }
static int8_t signedByte(long long n) { return (int8_t)(n < -128 ? -128 : n > 127 ? 127 : n); }
#define E9 1000000000LL

/* The time from the page, and whether it happened twice */
static LocalDatetime readLocal(const char * text, int * repeated)
{
	long long n[8];
	char zone[80], * next;
	int i;
	LocalDatetime t;
	size_t length;
	for (i = 0; i < 8; i++)
	{
		n[i] = strtoll(text, &next, 10);
		text = *next == ',' ? next + 1 : next;
	}
	length = strcspn(text, ",");
	snprintf(zone, sizeof(zone), "%.*s", (int)(length < 70 ? length : 70), text);
	text += length;
#define CREATE(occurrence) createLocalDatetime(signedByte(n[0] / E9), (int32_t)(n[0] % E9), byte(n[1]), byte(n[2]), byte(n[3]), byte(n[4]), byte(n[5]), 0, 0, \
	signedByte(n[6]), signedByte(n[7]), 0, zone, 'w', occurrence, 1)
	t = CREATE(' ');
	*repeated = t.ldtInit == MissingBOrA;
	return *repeated ? CREATE(strcmp(text, ",2") == 0 ? 'a' : 'b') : t;
}
static DateCoords dateOfUTC(UTCDatetime t) { return createDateCoords(t.gigayear, t.year, t.month, t.dayOfMonth, 0); }
static DateCoords dateOfLocal(LocalDatetime t) { return createDateCoords(t.gigayear, t.year, t.month, t.dayOfMonth, 0); }
static int order(DateCoords a, DateCoords b) { return isGreaterDateCoords(a, b) - isLessDateCoords(a, b); }
static double difference(UTCDatetime b, UTCDatetime a)
{
	return (double)(int64_t)(b.tai.seconds - a.tai.seconds) + ((double)b.tai.attoseconds - (double)a.tai.attoseconds) * 1e-18;
}
static UTCDatetime utcNow(void)
{
	long long now = (long long)time(NULL);
	return addRelCalToUTCDatetime(createUTCDatetime(0, 1970, 1, 1, 0, 0, 0, 0, 0, 99, 0, 0, 1),
		createRelCalCoords(0, 0, 0, (uint32_t)(now / 86400), 0, 0, (uint32_t)(now % 86400), 0, 0, 0, 0, 1, LDOM), 1);
}
static void addError(Json * json, Result result, int withRepeated)
{
	add(json, "{");
	addNamed(json, "error", result.text);
	add(json, withRepeated ? ",\"repeated\":false}" : "}");
}

static void now(Json * json, const Values * values)
{
	LocalDatetime t = createLocalDatetimeFromUTCDatetime(utcNow(), getValue(values, "zone"), 'w', 0, 1);
	if (t.ldtInit != 0)
	{
		addError(json, textLocal(t), 0);
		return;
	}
	addf(json, "{\"time\":[%lld,%d,%d,%d,%d,%d,0,1,", t.gigayear * E9 + t.year, t.month, t.dayOfMonth, t.hour, t.minute, t.second);
	addText(json, getLDTTimeZoneName(t));
	addf(json, ",%d]}", getAmbigW(t.tzFields) && !getBeforeFlag(t.tzFields) ? 2 : 1);
}

static void zones(Json * json, const Values * values)
{
	int repeated;
	LocalDatetime time = readLocal(getValue(values, "a"), &repeated);
	const char * names = getValue(values, "zones");
	if (time.ldtInit != 0)
	{
		addError(json, textLocal(time), 1);
		return;
	}
	add(json, "{");
	addNamed(json, "utc", textUTC(createUTCDatetimeFromLocalDatetime(time)).text);
	addf(json, ",\"repeated\":%s,\"cards\":[", repeated ? "true" : "false");
	while (*names != '\0')
	{
		char zone[80];
		size_t length = strcspn(names, ",");
		LocalDatetime t;
		UTCDatetime utc;
		double offset;
		snprintf(zone, sizeof(zone), "%.*s", (int)(length < 70 ? length : 70), names);
		names += length + (names[length] == ',');
		t = translateLocalDatetime(time, zone, 'w');
		if (t.ldtInit != 0) continue; /* There is no such zone, or it would be before the Big Bang or after the last year */
		utc = createUTCDatetimeFromLocalDatetime(t);
		offset = order(dateOfLocal(t), dateOfUTC(utc)) * 86400 + (t.hour - utc.hour) * 3600 + (t.minute - utc.minute) * 60 + (t.second - utc.second) +
			((double)getLDTNanoSecond(t) - (double)getUTCNanosecond(utc)) * 1e-9;
		addComma(json);
		add(json, "{");
		addNamed(json, "zone", getLDTTimeZoneName(t));
		addNamed(json, "date", textDate(dateOfLocal(t)).text);
		addf(json, ",\"hour\":%d,\"minute\":%d,\"second\":%d,\"day\":%d,\"offset\":%.10g,\"saving\":%d}", t.hour, t.minute, t.second,
			order(dateOfLocal(t), dateOfLocal(time)), offset, t.sToWMinutes);
	}
	add(json, "]}");
}

static void addResult(Json * json, const char * name, Result result)
{
	addComma(json);
	addf(json, "\"%s\":{", name);
	addNamed(json, result.failed ? "error" : "text", result.text);
	add(json, "}");
}
static void arithmetic(Json * json, const Values * values)
{
	static const struct { const char * name; long long seconds; } units[] = { { "seconds", 1 }, { "minutes", 60 }, { "hours", 3600 }, { "days", 86400 }, { "weeks", 604800 } };
	long long n = strtoll(getValue(values, "n"), NULL, 10), size = n < 0 ? -n : n, total = -1, days;
	const char * unit = getValue(values, "unit");
	uint8_t negative = n < 0, end = strcmp(getValue(values, "next"), "1") == 0 ? NDONM : LDOM;
	int repeatedA, repeatedB, i;
	LocalDatetime a = readLocal(getValue(values, "a"), &repeatedA), b = readLocal(getValue(values, "b"), &repeatedB);
	Result exact, period;
	for (i = 0; i < 5; i++) if (strcmp(unit, units[i].name) == 0) total = size * units[i].seconds;
	days = total / 86400;
	if (total < 0)
	{
		long long all = strcmp(unit, "years") == 0 ? size * 12 : size;
		exact = bad("A month or a year has no exact length");
		period = textLocal(addRelCalToLocalDatetime(a, createRelCalCoords((uint8_t)(all / 12 / E9), (uint32_t)(all / 12 % E9), (uint32_t)(all % 12), 0, 0, 0, 0, 0, 0,
			negative, 99, 0, end), 1));
	}
	else
	{
		exact = textLocal(addRelToLocalDatetime(a, createTAIRelDatetime((uint16_t)(days / E9), (uint32_t)(days % E9), (uint8_t)(total / 3600 % 24),
			(uint8_t)(total / 60 % 60), (uint8_t)(total % 60), 0, 0, negative, 99, 0), 1));
		period = a.ldtInit != 0 ? textLocal(a) : days >= 4294967295LL ? badLength(1) :
			textLocal(addRelCalToLocalDatetime(a, createRelCalCoords(0, 0, 0, (uint32_t)days, 0, 0, (uint32_t)(total % 86400), 0, 0, negative, 99, 0, end), 1));
	}
	add(json, "{");
	addResult(json, "exact", exact);
	addResult(json, "period", period);
	addResult(json, "exactBetween", b.ldtInit != 0 ? textLocal(b) : a.ldtInit != 0 ? textLocal(a) : textRel(diffLocalDatetimes(b, a)));
	addResult(json, "periodBetween", b.ldtInit != 0 ? textLocal(b) : a.ldtInit != 0 ? textLocal(a) :
		textRelCal(diffCalCoords(createLocalCalCoordsDTFromLocalDatetime(b).cc, createLocalCalCoordsDTFromLocalDatetime(a).cc)));
	addf(json, ",\"repeatedA\":%s,\"repeatedB\":%s}", repeatedA ? "true" : "false", repeatedB ? "true" : "false");
}

static void compare(Json * json, const Values * values)
{
	int repeated, i, answers[20];
	const char * names[20];
	LocalDatetime localA = readLocal(getValue(values, "a"), &repeated), localB = readLocal(getValue(values, "b"), &repeated);
	UTCDatetime a = createUTCDatetimeFromLocalDatetime(localA), b = createUTCDatetimeFromLocalDatetime(localB);
	if (localA.ldtInit != 0 || localB.ldtInit != 0)
	{
		addError(json, textLocal(localA.ldtInit != 0 ? localA : localB), 0);
		return;
	}
	i = 0;
#define TEST(name) names[i] = #name "UTCDatetimes(a, b)"; answers[i++] = name##UTCDatetimes(a, b);
	TEST(mustEqual) TEST(mayNotEqual) TEST(canEqual) TEST(cannotEqual) TEST(isEqualMidpoint) TEST(isNotEqualMidpoint) TEST(isEqualRange)
	TEST(isNotEqualRange) TEST(mustBeLess) TEST(mustBeGreater) TEST(canBeLess) TEST(canBeGreater) TEST(isLessMidpoint) TEST(isGreaterMidpoint)
	TEST(mustBeLessOrEqual) TEST(mustBeGreaterOrEqual) TEST(mayBeLessOrEqual) TEST(mayBeGreaterOrEqual) TEST(isLessOrEqualMidpoint)
	TEST(isGreaterOrEqualMidpoint)
	add(json, "{\"a\":{");
	addNamed(json, "text", textUTC(a).text);
	addf(json, ",\"size\":%.17g},\"b\":{", secondsUncertainty(a.uncertainty, a.precision, 0));
	addNamed(json, "text", textUTC(b).text);
	addf(json, ",\"size\":%.17g},\"difference\":%.17g,\"tests\":[", secondsUncertainty(b.uncertainty, b.precision, 0), difference(b, a));
	for (i = 0; i < 20; i++) addf(json, "%s%s", i > 0 ? "," : "", answers[i] ? "true" : "false");
	add(json, "],\"codes\":[");
	for (i = 0; i < 20; i++)
	{
		addComma(json);
		addText(json, names[i]);
	}
	add(json, "]}");
}

static void calendar(Json * json, const Values * values)
{
	static const uint32_t calendars[] = { 0, 1, 2, 17520902, 19180131, 19230215 };
	long long year = strtoll(getValue(values, "year"), NULL, 10);
	int month = atoi(getValue(values, "month")), chosen = atoi(getValue(values, "day")), i, count = 0;
	uint32_t which = (uint32_t)strtoul(getValue(values, "calendar"), NULL, 10);
	DateCoords date = createDateCoords(0, 2000, 1, 1, 0), d;
	add(json, "{\"days\":[");
	for (i = 1; i <= 31; i++)
	{
		d = createDateCoords(signedByte(year / E9), (int32_t)(year % E9), byte(month), byte(i), which);
		if (d.dateInit != 0) continue;
		if (count++ == 0 || i == chosen) date = d;
		addComma(json);
		addf(json, "[%d,%d]", i, dayOfTheWeek(d));
	}
	if (count == 0)
	{
		json->used = 0;
		addError(json, bad("This month is before the Big Bang or after the last year"), 0);
		return;
	}
	addf(json, "],\"day\":%d,\"weekday\":%d,\"dayOfYear\":%u", date.dayOfMonth, dayOfTheWeek(date), (unsigned)dayOfYearFromDate(date));
	addNamed(json, "text", textDate(date).text);
	add(json, ",\"others\":[");
	for (i = 0; i < 6; i++)
	{
		addComma(json);
		addText(json, textDate(convertToCalendar(date, calendars[i])).text);
	}
	add(json, "]}");
}

static void leaps(Json * json, const Values * values)
{
	int year, half, n;
	(void)values;
	add(json, "{\"leaps\":[");
	for (year = 1972; year < 2030; year++) for (half = 0; half < 2; half++)
	{
		int month = half == 0 ? 6 : 12;
		UTCDatetime leap = createUTCDatetime(0, year, (uint8_t)month, half == 0 ? 30 : 31, 23, 59, 60, 0, 0, 99, 0, 0, 1), start;
		if (leap.taiInit != 0) continue; /* An ordinary day */
		start = subtractRelFromUTCDatetime(leap, createTAIRelDatetime(0, 0, 0, 0, 3, 0, 0, 0, 99, 0), 1);
		addComma(json);
		add(json, "{");
		addNamed(json, "date", textDate(dateOfUTC(leap)).text);
		addf(json, ",\"year\":%d,\"month\":%d,\"ticks\":[", year, month);
		for (n = 0; n < 9; n++)
		{
			UTCDatetime t = addRelToUTCDatetime(start, createTAIRelDatetime(0, 0, 0, 0, (uint8_t)n, 0, 0, 0, 99, 0), 1);
			addComma(json);
			add(json, "[");
			addText(json, textDate(dateOfUTC(t)).text);
			addf(json, ",%d,%d,%d,%ld]", t.hour, t.minute, t.second, lround(doubleSecondsRelDatetime(diffUTCDatetimes(t, start))));
		}
		add(json, "]}");
	}
	add(json, "]}");
}

static void addEvent(Json * json, const char * code, UTCDatetime t, UTCDatetime today)
{
	double years = difference(t, today) / (365.2425 * 86400);
	char tai[60];
	snprintf(tai, sizeof(tai), "%llu%018llu", (unsigned long long)t.tai.seconds, (unsigned long long)t.tai.attoseconds);
	addComma(json);
	add(json, "{");
	addNamed(json, "code", code);
	addNamed(json, "text", textUTC(t).text);
	addNamed(json, "distance", textRel(years < 0 ? diffUTCDatetimes(today, t) : diffUTCDatetimes(t, today)).text);
	addNamed(json, "tai", tai);
	addf(json, ",\"years\":%.17g}", years);
}
static void timeline(Json * json, const Values * values)
{
	UTCDatetime today = utcNow();
	(void)values;
	add(json, "{\"events\":[");
#define EVENT(...) addEvent(json, #__VA_ARGS__, __VA_ARGS__, today);
	/* The dates and uncertainties of the oldest events are approximate */
	EVENT(createUTCDatetime(-13, -400000000, 1, 1, 0, 0, 0, 0, 0, 13, 2, 0, 1))
	EVENT(createUTCDatetime(-4, -539999999, 1, 1, 0, 0, 0, 0, 0, 12, 5, 0, 1))
	EVENT(createUTCDatetime(0, -574999999, 1, 1, 0, 0, 0, 0, 0, 12, 3, 0, 1))
	EVENT(createUTCDatetime(0, -65999999, 1, 1, 0, 0, 0, 0, 0, 11, 1, 0, 1))
	EVENT(createUTCDatetime(0, -299999, 1, 1, 0, 0, 0, 0, 0, 9, 3, 0, 1))
	EVENT(createUTCDatetime(0, -9499, 1, 1, 0, 0, 0, 0, 0, 7, 5, 0, 1))
	EVENT(createUTCDatetime(0, -2559, 1, 1, 0, 0, 0, 0, 0, 6, 3, 0, 1))
	EVENT(createUTCDatetime(0, 1450, 1, 1, 0, 0, 0, 0, 0, 5, 5, 0, 1))
	EVENT(createUTCDatetime(0, 1903, 12, 17, 15, 35, 0, 0, 0, 1, 1, 0, 1))
	EVENT(createUTCDatetime(0, 1969, 7, 20, 20, 17, 40, 0, 0, 0, 1, 0, 1))
	EVENT(createUTCDatetime(0, 2016, 12, 31, 23, 59, 60, 0, 0, 99, 0, 0, 1))
	EVENT(createUTCDatetime(0, 2061, 7, 28, 0, 0, 0, 0, 0, 3, 1, 0, 1))
	EVENT(createUTCDatetime(5, 0, 1, 1, 0, 0, 0, 0, 0, 14, 1, 0, 1))
	EVENT(createUTCDatetime(99, 999999999, 12, 31, 0, 0, 0, 0, 0, 99, 0, 0, 1))
	add(json, "]}");
}
static void ping(Json * json, const Values * values)
{
	(void)values;
	add(json, "{}");
}

static char * answer(const char * name, const Values * values)
{
	static const struct { const char * name; void (*function)(Json *, const Values *); } answers[] = { { "ping", ping }, { "info", info }, { "tour", tour },
		{ "now", now }, { "zones", zones }, { "arithmetic", arithmetic }, { "compare", compare }, { "calendar", calendar }, { "leaps", leaps }, { "timeline", timeline } };
	Json json = { NULL, 0, 0 };
	size_t i;
	for (i = 0; i < sizeof(answers) / sizeof(answers[0]); i++) if (strcmp(answers[i].name, name) == 0) answers[i].function(&json, values);
	return json.data;
}

int main(int count, char ** arguments) { return runDemonstration(count, arguments, WEB_FOLDER, answer); }
