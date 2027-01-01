/* An optional faster implementation of the most used parts of the Python package.

   This only handles the usual cases that succeed.  For anything else, such as an invalid date or an argument of another
   type, it calls the Python function in _core.py that it replaces, which does the work again and raises any error.  So a
   function here must either return exactly what the Python one does, or return NOT_HANDLED.

   It does not link with the C libraries.  _native.py loads them with ctypes, and gives setup() the addresses of the
   functions. */
#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include <structmember.h>
#include "LocalDatetimeDLL/LocalDatetime.h"
#if PY_VERSION_HEX < 0x030A0000
static PyObject * newReference(PyObject * object) { Py_INCREF(object); return object; }
#undef Py_NewRef
#define Py_NewRef(object) newReference((PyObject *)(object))
#endif

/* The functions of the C libraries */
#define FUNCTIONS(F) \
	F(UTCDatetime, createUTCDatetime, (int8_t, int32_t, uint8_t, uint8_t, uint8_t, uint8_t, uint8_t, uint32_t, uint32_t, int8_t, int8_t, uint32_t, uint8_t)) \
	F(LocalDatetime, createLocalDatetime, (int8_t, int32_t, uint8_t, uint8_t, uint8_t, uint8_t, uint8_t, uint32_t, uint32_t, int8_t, int8_t, uint32_t, const char *, uint8_t, uint8_t, uint8_t)) \
	F(TAIRelDatetime, createTAIRelDatetime, (uint16_t, uint32_t, uint8_t, uint8_t, uint8_t, uint32_t, uint32_t, int, int8_t, int8_t)) \
	F(RelCalCoords, createRelCalCoords, (uint8_t, uint32_t, uint32_t, uint32_t, uint32_t, uint32_t, uint32_t, uint32_t, uint32_t, uint8_t, int8_t, int8_t, uint8_t)) \
	F(DateCoords, createDateCoords, (int8_t, int32_t, uint8_t, uint8_t, uint32_t)) \
	F(CalCoords, createCalCoords, (int8_t, int32_t, uint8_t, uint8_t, uint8_t, uint8_t, uint8_t, uint32_t, uint32_t, uint32_t)) \
	F(uint32_t, getUTCNanosecond, (UTCDatetime)) \
	F(TAITicks, midpointOfUTCDatetime, (UTCDatetime)) \
	F(uint32_t, getUTCAttosecond, (UTCDatetime)) \
	F(uint32_t, getLDTNanoSecond, (LocalDatetime)) \
	F(TAITicks, midpointOfLocalDatetime, (LocalDatetime)) \
	F(uint32_t, getLDTAttosecond, (LocalDatetime)) \
	F(const char *, getLDTTimeZoneName, (LocalDatetime)) \
	F(const char *, asStringUTCDatetime, (UTCDatetime, char *, uint32_t)) \
	F(const char *, asStringLocalDatetime, (LocalDatetime, char *)) \
	F(const char *, asStringTAIRelDatetime, (TAIRelDatetime, char *)) \
	F(TAIRelDatetime, diffUTCDatetimes, (UTCDatetime, UTCDatetime)) \
	F(TAIRelDatetime, diffLocalDatetimes, (LocalDatetime, LocalDatetime)) \
	F(UTCDatetime, addRelToUTCDatetime, (UTCDatetime, TAIRelDatetime, uint8_t)) \
	F(UTCDatetime, subtractRelFromUTCDatetime, (UTCDatetime, TAIRelDatetime, uint8_t)) \
	F(UTCDatetime, addRelCalToUTCDatetime, (UTCDatetime, RelCalCoords, uint8_t)) \
	F(UTCDatetime, subtractRelCalFromUTCDatetime, (UTCDatetime, RelCalCoords, uint8_t)) \
	F(LocalDatetime, addRelToLocalDatetime, (LocalDatetime, TAIRelDatetime, uint8_t)) \
	F(LocalDatetime, subtractRelFromLocalDatetime, (LocalDatetime, TAIRelDatetime, uint8_t)) \
	F(LocalDatetime, addRelCalToLocalDatetime, (LocalDatetime, RelCalCoords, uint8_t)) \
	F(LocalDatetime, subtractRelCalFromLocalDatetime, (LocalDatetime, RelCalCoords, uint8_t)) \
	F(CalCoords, addRelCalToCalCoords, (CalCoords, RelCalCoords)) \
	F(CalCoords, subtractRelCalFromCalCoords, (CalCoords, RelCalCoords)) \
	F(RelCalCoords, diffCalCoords, (CalCoords, CalCoords)) \
	F(RelCalCoords, calendarDifferenceUTCDatetimes, (UTCDatetime, UTCDatetime)) \
	F(RelCalCoords, calendarDifferenceLocalDatetimes, (LocalDatetime, LocalDatetime)) \
	F(TAIRelDatetime, utcOffsetOfLocalDatetime, (LocalDatetime)) \
	F(TAIRelDatetime, addRelDatetimes, (TAIRelDatetime, TAIRelDatetime)) \
	F(TAIRelDatetime, subtractRelDatetimes, (TAIRelDatetime, TAIRelDatetime)) \
	F(TAIRelDatetime, negateRelDatetime, (TAIRelDatetime)) \
	F(TAIRelDatetime, intMultRelDatetime, (int32_t, TAIRelDatetime)) \
	F(TAIRelDatetime, doubleMultRelDatetime, (UncertainDouble, TAIRelDatetime)) \
	F(UncertainDouble, createUncertainDouble, (double, double, double)) \
	F(double, doubleSecondsRelDatetime, (TAIRelDatetime)) \
	F(int, isLessRelDatetimes, (TAIRelDatetime, TAIRelDatetime)) \
	F(LocalDatetime, createLocalDatetimeFromUTCDatetime, (UTCDatetime, const char *, uint8_t, uint32_t, uint8_t)) \
	F(LocalDatetime, translateLocalDatetime, (LocalDatetime, const char *, uint8_t)) \
	F(UTCDatetime, createUTCDatetimeFromLocalDatetime, (LocalDatetime)) \
	F(UTCDatetime, createUTCDatetimeFromDayFrac, (int8_t, int32_t, uint8_t, uint8_t, double, int8_t, int8_t, uint32_t, uint8_t)) \
	F(UTCDatetime, createUTCDatetimeFromSecondFrac, (int8_t, int32_t, uint8_t, uint8_t, uint8_t, uint8_t, double, int8_t, int8_t, uint32_t, uint8_t)) \
	F(TAIRelDatetime, createTAIRelDatetimeFromDayFrac, (double, int8_t, int8_t)) \
	F(TAIRelDatetime, createTAIRelDatetimeFromSecondFrac, (double, int8_t, int8_t)) \
	F(UTCDatetime, adjustUTCDatetime, (UTCDatetime)) \
	F(LocalDatetime, adjustLocalDatetime, (LocalDatetime)) \
	F(RelCalCoords, negateRelCalCoords, (RelCalCoords)) \
	F(UncertainDouble, divideUncertainDoubles, (UncertainDouble, UncertainDouble)) \
	F(double, secondsUncertainty, (int8_t, int8_t, int8_t))
#define COMPARISONS(F) \
	F(mustEqual) F(mayNotEqual) F(isEqualMidpoint) F(isNotEqualMidpoint) F(canEqual) F(cannotEqual) F(isEqualRange) \
	F(isNotEqualRange) F(mustBeGreater) F(mayBeLessOrEqual) F(isGreaterMidpoint) F(isLessOrEqualMidpoint) F(canBeGreater) \
	F(mustBeLessOrEqual) F(mustBeLess) F(mayBeGreaterOrEqual) F(isLessMidpoint) F(isGreaterOrEqualMidpoint) F(canBeLess) \
	F(mustBeGreaterOrEqual)

#define F(result, name, arguments) static result (*c_##name) arguments;
FUNCTIONS(F)
#undef F
#define F(name) \
	static int (*c_##name##UTCDatetimes)(UTCDatetime, UTCDatetime); \
	static int (*c_##name##LocalDatetimes)(LocalDatetime, LocalDatetime);
COMPARISONS(F)
#undef F

/* The base class of the Python classes, which holds a C structure ------------------------------------------------- */

/* The order must be the same as in _core.py */
enum Kind { UTC, LOCAL, REL, RELCAL, DATE, CAL, LOCALCAL, OFFSET, UNCERTAIN, KINDS };
static const size_t sizes[KINDS] = { sizeof(UTCDatetime), sizeof(LocalDatetime), sizeof(TAIRelDatetime), sizeof(RelCalCoords),
	sizeof(DateCoords), sizeof(CalCoords), sizeof(LocalCalCoordsDT), sizeof(UTCOffset), sizeof(UncertainDouble) };

typedef struct {
	PyObject_HEAD
	enum Kind kind;
	union {
		UTCDatetime utc;
		LocalDatetime local;
		TAIRelDatetime rel;
		RelCalCoords relCal;
		DateCoords date;
		CalCoords cal;
		LocalCalCoordsDT localCal;
		UTCOffset offset;
		UncertainDouble uncertain;
	} c;
} Value;

static PyTypeObject * classes[KINDS]; /* The Python classes */
static PyObject * precisions[256]; /* The Python objects for each precision, plus 128 */

static PyObject * valueData(PyObject * self, PyObject * unused)
{
	(void)unused;
	return PyBytes_FromStringAndSize((const char *)&((Value *)self)->c, (Py_ssize_t)sizes[((Value *)self)->kind]);
}
static PyMethodDef valueMethods[] = {
	{ "_data", valueData, METH_NOARGS, "The bytes of the C structure" },
	{ NULL, NULL, 0, NULL }
};
static PyTypeObject ValueType = {
	PyVarObject_HEAD_INIT(NULL, 0)
	.tp_name = "ultimate_datetime._compiled.Value",
	.tp_basicsize = sizeof(Value),
	.tp_flags = Py_TPFLAGS_DEFAULT | Py_TPFLAGS_BASETYPE,
	.tp_methods = valueMethods,
};

static Value * newValue(PyTypeObject * type, enum Kind kind)
{
	Value * value = (Value *)type->tp_alloc(type, 0);
	if (value != NULL) value->kind = kind;
	return value;
}
static int isKind(PyObject * object, enum Kind kind)
{
	return PyObject_TypeCheck(object, &ValueType) && ((Value *)object)->kind == kind;
}
#define C(object) (((Value *)(object))->c)

/* Replacements for Python functions ------------------------------------------------------------------------------- */

#define NOT_HANDLED NULL /* With no exception, or one that is ignored */
typedef PyObject * (*FastFunction)(PyObject * const * args, Py_ssize_t count, PyObject * names);

typedef struct {
	PyObject_HEAD
	vectorcallfunc vectorcall;
	FastFunction function;
	PyObject * original; /* The Python function */
} Fast;

static PyObject * fastCall(PyObject * self, PyObject * const * args, size_t flags, PyObject * names)
{
	PyObject * result = ((Fast *)self)->function(args, PyVectorcall_NARGS(flags), names);
	if (result != NULL) return result;
	PyErr_Clear();
	return PyObject_Vectorcall(((Fast *)self)->original, args, flags, names);
}
static PyObject * fastGet(PyObject * self, PyObject * object, PyObject * type)
{
	(void)type;
	if (object == NULL || object == Py_None) return Py_NewRef(self);
	return PyMethod_New(self, object);
}
static PyObject * fastAttribute(PyObject * self, void * name)
{
	return PyObject_GetAttrString(((Fast *)self)->original, (const char *)name);
}
static PyObject * fastWrapped(PyObject * self, void * unused)
{
	(void)unused;
	return Py_NewRef(((Fast *)self)->original);
}
static void fastDealloc(PyObject * self)
{
	Py_XDECREF(((Fast *)self)->original);
	Py_TYPE(self)->tp_free(self);
}
/* help() and inspect use these */
static PyGetSetDef fastAttributes[] = {
	{ "__name__", fastAttribute, NULL, NULL, "__name__" },
	{ "__qualname__", fastAttribute, NULL, NULL, "__qualname__" },
	{ "__module__", fastAttribute, NULL, NULL, "__module__" },
	{ "__doc__", fastAttribute, NULL, NULL, "__doc__" },
	{ "__wrapped__", fastWrapped, NULL, NULL, NULL },
	{ NULL, NULL, NULL, NULL, NULL }
};
static PyTypeObject FastType = {
	PyVarObject_HEAD_INIT(NULL, 0)
	.tp_name = "ultimate_datetime._compiled.Function",
	.tp_basicsize = sizeof(Fast),
	.tp_dealloc = fastDealloc,
	.tp_vectorcall_offset = offsetof(Fast, vectorcall),
	.tp_call = PyVectorcall_Call,
	.tp_flags = Py_TPFLAGS_DEFAULT | Py_TPFLAGS_HAVE_VECTORCALL | Py_TPFLAGS_METHOD_DESCRIPTOR,
	.tp_getset = fastAttributes,
	.tp_descr_get = fastGet,
};

/* Replacements for Python properties */
typedef PyObject * (*FastGetter)(Value * value);
typedef struct {
	PyObject_HEAD
	FastGetter getter;
	PyObject * original; /* The Python property */
} FastProperty;

static PyObject * propertyGet(PyObject * self, PyObject * object, PyObject * type)
{
	PyObject * result;
	(void)type;
	if (object == NULL || object == Py_None) return Py_NewRef(((FastProperty *)self)->original);
	result = PyObject_TypeCheck(object, &ValueType) ? ((FastProperty *)self)->getter((Value *)object) : NULL;
	if (result != NULL) return result;
	PyErr_Clear();
	return Py_TYPE(((FastProperty *)self)->original)->tp_descr_get(((FastProperty *)self)->original, object, type);
}
static int propertySet(PyObject * self, PyObject * object, PyObject * value)
{
	(void)self; (void)object; (void)value;
	PyErr_SetString(PyExc_AttributeError, "This cannot be changed");
	return -1;
}
static void propertyDealloc(PyObject * self)
{
	Py_XDECREF(((FastProperty *)self)->original);
	Py_TYPE(self)->tp_free(self);
}
static PyTypeObject FastPropertyType = {
	PyVarObject_HEAD_INIT(NULL, 0)
	.tp_name = "ultimate_datetime._compiled.Property",
	.tp_basicsize = sizeof(FastProperty),
	.tp_dealloc = propertyDealloc,
	.tp_flags = Py_TPFLAGS_DEFAULT,
	.tp_descr_get = propertyGet,
	.tp_descr_set = propertySet,
};

/* Arguments ------------------------------------------------------------------------------------------------------- */

/* The names of the arguments of the constructors, as Python strings.  The index is the enum. */
enum Name { YEAR, MONTH, DAY, HOUR, MINUTE, SECOND, NANOSECOND, ATTOSECOND, PRECISION, UNCERTAINTY, CALENDAR, FUTURE_ADJUST, ZONE,
	OCCURRENCE, FRAME, YEARS, MONTHS, DAYS, HOURS, MINUTES, SECONDS, NANOSECONDS, ATTOSECONDS, END_OF_MONTH, NAMES };
static const char * const nameText[NAMES] = { "year", "month", "day", "hour", "minute", "second", "nanosecond", "attosecond",
	"precision", "uncertainty", "calendar", "future_adjust", "zone", "occurrence", "frame", "years", "months", "days", "hours",
	"minutes", "seconds", "nanoseconds", "attoseconds", "end_of_month" };
static PyObject * nameObjects[NAMES];

static int integer(PyObject * object, long long * value)
{
	int overflow;
	if (!PyLong_Check(object)) return 0;
	*value = PyLong_AsLongLongAndOverflow(object, &overflow);
	return overflow == 0;
}
/* Read integer arguments into values, which has the defaults.  The first of the count positional arguments has the name
   first, and the others follow in the order of the enum.  Returns 0 if the Python function must be used. */
static int arguments(PyObject * const * args, Py_ssize_t count, PyObject * names, enum Name first, Py_ssize_t most, uint32_t allowed,
	long long values[NAMES], PyObject ** zone)
{
	Py_ssize_t i, named = names == NULL ? 0 : PyTuple_GET_SIZE(names);
	int name;
	if (count > most) return 0;
	for (i = 0; i < count; i++) if (!integer(args[i], &values[first + i])) return 0;
	for (i = 0; i < named; i++)
	{
		PyObject * key = PyTuple_GET_ITEM(names, i), * value = args[count + i];
		for (name = 0; name < NAMES; name++) if (key == nameObjects[name]) break; /* Names in source code are the same object */
		if (name == NAMES || !(allowed >> name & 1) || (name >= (int)first && name < (int)first + count)) return 0;
		if (name == ZONE) *zone = value;
		else if (name == OCCURRENCE && value == Py_None) values[name] = 0;
		else if (!integer(value, &values[name])) return 0;
	}
	return 1;
}
#define BIT(name) (1u << (name))
#define DATE_BITS (BIT(YEAR) | BIT(MONTH) | BIT(DAY))
#define TIME_BITS (BIT(HOUR) | BIT(MINUTE) | BIT(SECOND) | BIT(NANOSECOND) | BIT(ATTOSECOND))
#define PRECISION_BITS (BIT(PRECISION) | BIT(UNCERTAINTY))
#define IN(value, low, high) ((value) >= (low) && (value) <= (high))
static int dateInRange(const long long v[NAMES])
{
	return IN(v[YEAR], -100000000000LL, 100000000000LL) && IN(v[MONTH], 1, 12) && IN(v[DAY], 1, 31) && IN(v[HOUR], 0, 23) &&
		IN(v[MINUTE], 0, 59) && IN(v[SECOND], 0, 60) && IN(v[NANOSECOND], 0, 999999999) && IN(v[ATTOSECOND], 0, 999999999) &&
		IN(v[CALENDAR], 0, 41000228);
}
static int precisionInRange(const long long v[NAMES]) { return IN(v[PRECISION], -18, 99) && IN(v[UNCERTAINTY], -99, 99); }
#define DATE_ARGUMENTS (int8_t)(v[YEAR] / 1000000000), (int32_t)(v[YEAR] % 1000000000), (uint8_t)v[MONTH], (uint8_t)v[DAY]
#define TIME_ARGUMENTS (uint8_t)v[HOUR], (uint8_t)v[MINUTE], (uint8_t)v[SECOND], (uint32_t)v[NANOSECOND], (uint32_t)v[ATTOSECOND]
#define DEFAULTS { 0, 1, 1, 0, 0, 0, 0, 0, 99, 0, 0, 1, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0 }

/* Return a value, or let the Python function report an error */
#define RETURN(type, theKind, member, status, expression) \
	do { \
		Value * result_ = newValue(type, theKind); \
		if (result_ == NULL) return NULL; \
		result_->c.member = (expression); \
		if (result_->c.member.status == 0) return (PyObject *)result_; \
		Py_DECREF(result_); \
		return NOT_HANDLED; \
	} while (0)

static PyTypeObject * classArgument(PyObject * const * args, Py_ssize_t count)
{
	return count >= 1 && PyType_Check(args[0]) && PyType_IsSubtype((PyTypeObject *)args[0], &ValueType) ? (PyTypeObject *)args[0] : NULL;
}

static PyObject * newUTC(PyObject * const * args, Py_ssize_t count, PyObject * names)
{
	long long v[NAMES] = DEFAULTS;
	PyTypeObject * type = classArgument(args, count);
	if (type == NULL || (count < 2 && names == NULL)) return NOT_HANDLED;
	v[YEAR] = LLONG_MIN;
	if (!arguments(args + 1, count - 1, names, YEAR, 8, DATE_BITS | TIME_BITS | PRECISION_BITS | BIT(CALENDAR) | BIT(FUTURE_ADJUST), v, NULL) ||
		!dateInRange(v) || !precisionInRange(v) || !IN(v[FUTURE_ADJUST], 0, 2)) return NOT_HANDLED;
	RETURN(type, UTC, utc, taiInit, c_createUTCDatetime(DATE_ARGUMENTS, TIME_ARGUMENTS, (int8_t)v[PRECISION], (int8_t)v[UNCERTAINTY],
		(uint32_t)v[CALENDAR], (uint8_t)v[FUTURE_ADJUST]));
}

static const char * zoneText(PyObject * zone)
{
	/* The C library compares at most maxTZNameLength characters */
	Py_ssize_t length;
	const char * text;
	if (zone == NULL || !PyUnicode_Check(zone) || !PyUnicode_IS_ASCII(zone)) return NULL;
	text = PyUnicode_AsUTF8AndSize(zone, &length);
	return text != NULL && length < maxTZNameLength && strlen(text) == (size_t)length ? text : NULL;
}

static PyObject * newLocal(PyObject * const * args, Py_ssize_t count, PyObject * names)
{
	long long v[NAMES] = DEFAULTS;
	PyObject * zone = NULL;
	const char * text;
	PyTypeObject * type = classArgument(args, count);
	if (type == NULL || names == NULL) return NOT_HANDLED;
	v[YEAR] = LLONG_MIN;
	if (!arguments(args + 1, count - 1, names, YEAR, 8, DATE_BITS | TIME_BITS | PRECISION_BITS | BIT(CALENDAR) | BIT(FUTURE_ADJUST) |
		BIT(ZONE) | BIT(OCCURRENCE) | BIT(FRAME), v, &zone) || (text = zoneText(zone)) == NULL || !dateInRange(v) || !precisionInRange(v) ||
		!IN(v[FUTURE_ADJUST], 0, 2) || !IN(v[OCCURRENCE], 0, 2) || !IN(v[FRAME], 0, 2)) return NOT_HANDLED;
	RETURN(type, LOCAL, local, ldtInit, c_createLocalDatetime(DATE_ARGUMENTS, TIME_ARGUMENTS, (int8_t)v[PRECISION], (int8_t)v[UNCERTAINTY],
		(uint32_t)v[CALENDAR], text, (uint8_t)v[FRAME], (uint8_t)v[OCCURRENCE], (uint8_t)v[FUTURE_ADJUST]));
}

static PyObject * newDate(PyObject * const * args, Py_ssize_t count, PyObject * names)
{
	long long v[NAMES] = DEFAULTS;
	PyTypeObject * type = classArgument(args, count);
	if (type == NULL || count != 4) return NOT_HANDLED;
	if (!arguments(args + 1, count - 1, names, YEAR, 3, DATE_BITS | BIT(CALENDAR), v, NULL) || !dateInRange(v)) return NOT_HANDLED;
	RETURN(type, DATE, date, dateInit, c_createDateCoords(DATE_ARGUMENTS, (uint32_t)v[CALENDAR]));
}
static PyObject * newCal(PyObject * const * args, Py_ssize_t count, PyObject * names)
{
	long long v[NAMES] = DEFAULTS;
	PyTypeObject * type = classArgument(args, count);
	if (type == NULL || count < 4) return NOT_HANDLED;
	if (!arguments(args + 1, count - 1, names, YEAR, 8, DATE_BITS | TIME_BITS | BIT(CALENDAR), v, NULL) || !dateInRange(v)) return NOT_HANDLED;
	RETURN(type, CAL, cal, ccInit, c_createCalCoords(DATE_ARGUMENTS, TIME_ARGUMENTS, (uint32_t)v[CALENDAR]));
}

#define LENGTH_BITS (BIT(DAYS) | BIT(HOURS) | BIT(MINUTES) | BIT(SECONDS) | BIT(NANOSECONDS) | BIT(ATTOSECONDS))
/* Lengths of up to about 300 years, so that nothing can overflow */
static int lengthInRange(const long long v[NAMES], long long low)
{
	int i;
	for (i = DAYS; i <= ATTOSECONDS; i++) if (!IN(v[i], low, i == DAYS ? 100000 : 1000000000)) return 0;
	return 1;
}
static PyObject * newRel(PyObject * const * args, Py_ssize_t count, PyObject * names)
{
	long long v[NAMES] = DEFAULTS, seconds, nano, atto;
	int negative;
	PyTypeObject * type = classArgument(args, count);
	if (type == NULL) return NOT_HANDLED;
	if (!arguments(args + 1, count - 1, names, DAYS, 6, LENGTH_BITS | PRECISION_BITS, v, NULL) || !lengthInRange(v, -1000000000) ||
		v[DAYS] < -100000 || !precisionInRange(v)) return NOT_HANDLED;
	seconds = ((v[DAYS] * 24 + v[HOURS]) * 60 + v[MINUTES]) * 60 + v[SECONDS];
	nano = v[NANOSECONDS];
	atto = v[ATTOSECONDS];
	negative = seconds < 0 || (seconds == 0 && (nano < 0 || (nano == 0 && atto < 0)));
	if (negative)
	{
		seconds = -seconds;
		nano = -nano;
		atto = -atto;
	}
	/* Only add the parts if they need no carrying, which the Python function does */
	if (!IN(nano, 0, 999999999) || !IN(atto, 0, 999999999)) return NOT_HANDLED;
	RETURN(type, REL, rel, relInit, c_createTAIRelDatetime(0, (uint32_t)(seconds / 86400), (uint8_t)(seconds / 3600 % 24),
		(uint8_t)(seconds / 60 % 60), (uint8_t)(seconds % 60), (uint32_t)nano, (uint32_t)atto, negative, (int8_t)v[PRECISION],
		(int8_t)v[UNCERTAINTY]));
}
static PyObject * newRelCal(PyObject * const * args, Py_ssize_t count, PyObject * names)
{
	long long v[NAMES] = DEFAULTS;
	int i, negative = 0, positive = 0;
	PyTypeObject * type = classArgument(args, count);
	if (type == NULL) return NOT_HANDLED;
	if (!arguments(args + 1, count - 1, names, YEARS, 8, BIT(YEARS) | BIT(MONTHS) | LENGTH_BITS | PRECISION_BITS | BIT(END_OF_MONTH), v, NULL) ||
		!precisionInRange(v) || !IN(v[END_OF_MONTH], 0, 2)) return NOT_HANDLED;
	for (i = YEARS; i <= ATTOSECONDS; i++)
	{
		if (!IN(v[i], -999999, 999999)) return NOT_HANDLED;
		negative |= v[i] < 0;
		positive |= v[i] > 0;
		if (v[i] < 0) v[i] = -v[i];
	}
	if (negative && positive) return NOT_HANDLED;
	RETURN(type, RELCAL, relCal, rccInit, c_createRelCalCoords(0, (uint32_t)v[YEARS], (uint32_t)v[MONTHS], (uint32_t)v[DAYS], (uint32_t)v[HOURS],
		(uint32_t)v[MINUTES], (uint32_t)v[SECONDS], (uint32_t)v[NANOSECONDS], (uint32_t)v[ATTOSECONDS], (uint8_t)negative,
		(int8_t)v[PRECISION], (int8_t)v[UNCERTAINTY], (uint8_t)v[END_OF_MONTH]));
}

/* Arithmetic ------------------------------------------------------------------------------------------------------ */

#define TWO_VALUES(a, b) \
	PyObject * a, * b; \
	if (count != 2 || names != NULL) return NOT_HANDLED; \
	a = args[0]; \
	b = args[1]; \
	if (!PyObject_TypeCheck(a, &ValueType) || !PyObject_TypeCheck(b, &ValueType)) return NOT_HANDLED;
#define ONE_VALUE(a, theKind) \
	PyObject * a; \
	if (count != 1 || names != NULL || !isKind(args[0], theKind)) return NOT_HANDLED; \
	a = args[0];
#define UTC_NEXT(a) (C(a).utc.futureAdjust == 2 ? 2 : 1)
#define LOCAL_NEXT(a) (getFutureAdjust(C(a).local.tzFields) == 2 ? 2 : 1)

static PyObject * add(PyObject * const * args, Py_ssize_t count, PyObject * names)
{
	TWO_VALUES(a, b)
	switch (((Value *)a)->kind * 16 + ((Value *)b)->kind)
	{
	case UTC * 16 + REL: RETURN(classes[UTC], UTC, utc, taiInit, c_addRelToUTCDatetime(C(a).utc, C(b).rel, UTC_NEXT(a)));
	case UTC * 16 + RELCAL: RETURN(classes[UTC], UTC, utc, taiInit, c_addRelCalToUTCDatetime(C(a).utc, C(b).relCal, UTC_NEXT(a)));
	case LOCAL * 16 + REL: RETURN(classes[LOCAL], LOCAL, local, ldtInit, c_addRelToLocalDatetime(C(a).local, C(b).rel, LOCAL_NEXT(a)));
	case LOCAL * 16 + RELCAL: RETURN(classes[LOCAL], LOCAL, local, ldtInit, c_addRelCalToLocalDatetime(C(a).local, C(b).relCal, LOCAL_NEXT(a)));
	case CAL * 16 + RELCAL: RETURN(classes[CAL], CAL, cal, ccInit, c_addRelCalToCalCoords(C(a).cal, C(b).relCal));
	case REL * 16 + REL: RETURN(classes[REL], REL, rel, relInit, c_addRelDatetimes(C(a).rel, C(b).rel));
	/* Python then tries the other value */
	case REL * 16 + UTC: case REL * 16 + LOCAL: Py_RETURN_NOTIMPLEMENTED;
	default: return NOT_HANDLED;
	}
}
/* A LocalDatetime must not be converted to UTC to compare it.  E.g., a whole day with 23 hours would become 24 hours. */
static LocalDatetime localOf(PyObject * a) { return ((Value *)a)->kind == LOCAL ? C(a).local : c_createLocalDatetimeFromUTCDatetime(C(a).utc, "Etc/UTC", 2, 0, 1); }
static PyObject * subtract(PyObject * const * args, Py_ssize_t count, PyObject * names)
{
	TWO_VALUES(a, b)
	switch (((Value *)a)->kind * 16 + ((Value *)b)->kind)
	{
	case UTC * 16 + REL: RETURN(classes[UTC], UTC, utc, taiInit, c_subtractRelFromUTCDatetime(C(a).utc, C(b).rel, UTC_NEXT(a)));
	case UTC * 16 + RELCAL: RETURN(classes[UTC], UTC, utc, taiInit, c_subtractRelCalFromUTCDatetime(C(a).utc, C(b).relCal, UTC_NEXT(a)));
	case LOCAL * 16 + REL: RETURN(classes[LOCAL], LOCAL, local, ldtInit, c_subtractRelFromLocalDatetime(C(a).local, C(b).rel, LOCAL_NEXT(a)));
	case LOCAL * 16 + RELCAL: RETURN(classes[LOCAL], LOCAL, local, ldtInit, c_subtractRelCalFromLocalDatetime(C(a).local, C(b).relCal, LOCAL_NEXT(a)));
	case CAL * 16 + RELCAL: RETURN(classes[CAL], CAL, cal, ccInit, c_subtractRelCalFromCalCoords(C(a).cal, C(b).relCal));
	case CAL * 16 + CAL: RETURN(classes[RELCAL], RELCAL, relCal, rccInit, c_diffCalCoords(C(a).cal, C(b).cal));
	case REL * 16 + REL: RETURN(classes[REL], REL, rel, relInit, c_subtractRelDatetimes(C(a).rel, C(b).rel));
	case UTC * 16 + UTC: RETURN(classes[REL], REL, rel, relInit, c_diffUTCDatetimes(C(a).utc, C(b).utc));
	case UTC * 16 + LOCAL: case LOCAL * 16 + UTC: case LOCAL * 16 + LOCAL:
		RETURN(classes[REL], REL, rel, relInit, c_diffLocalDatetimes(localOf(a), localOf(b)));
	default: return NOT_HANDLED;
	}
}
static PyObject * reflectedAdd(PyObject * const * args, Py_ssize_t count, PyObject * names)
{
	return add(args, count, names); /* The date is still the first argument */
}
static PyObject * negate(PyObject * const * args, Py_ssize_t count, PyObject * names)
{
	ONE_VALUE(a, REL)
	RETURN(classes[REL], REL, rel, relInit, c_negateRelDatetime(C(a).rel));
}
static PyObject * multiply(PyObject * const * args, Py_ssize_t count, PyObject * names)
{
	long long n;
	if (count != 2 || names != NULL || !isKind(args[0], REL)) return NOT_HANDLED;
	if (integer(args[1], &n) && IN(n, -2147483647LL, 2147483647LL))
		RETURN(classes[REL], REL, rel, relInit, c_intMultRelDatetime((int32_t)n, C(args[0]).rel));
	if (PyFloat_Check(args[1]) && isfinite(PyFloat_AS_DOUBLE(args[1])))
		RETURN(classes[REL], REL, rel, relInit, c_doubleMultRelDatetime(c_createUncertainDouble(PyFloat_AS_DOUBLE(args[1]), 0, 0), C(args[0]).rel));
	return NOT_HANDLED;
}
static PyObject * totalSeconds(PyObject * const * args, Py_ssize_t count, PyObject * names)
{
	ONE_VALUE(a, REL)
	return PyFloat_FromDouble(c_doubleSecondsRelDatetime(C(a).rel));
}

/* Conversions ----------------------------------------------------------------------------------------------------- */

static PyObject * toUTC(PyObject * const * args, Py_ssize_t count, PyObject * names)
{
	ONE_VALUE(a, LOCAL)
	RETURN(classes[UTC], UTC, utc, taiInit, c_createUTCDatetimeFromLocalDatetime(C(a).local));
}
static PyObject * toZone(PyObject * const * args, Py_ssize_t count, PyObject * names)
{
	const char * zone;
	if (count != 2 || names != NULL || (zone = zoneText(args[1])) == NULL) return NOT_HANDLED;
	if (isKind(args[0], LOCAL))
		RETURN(classes[LOCAL], LOCAL, local, ldtInit, c_translateLocalDatetime(C(args[0]).local, zone, getFrame(C(args[0]).local.tzFields)));
	if (isKind(args[0], UTC))
		RETURN(classes[LOCAL], LOCAL, local, ldtInit, c_createLocalDatetimeFromUTCDatetime(C(args[0]).utc, zone, 2, 0, UTC_NEXT(args[0])));
	return NOT_HANDLED;
}
static PyObject * text(PyObject * const * args, Py_ssize_t count, PyObject * names)
{
	/* The Python function also changes powers of 10 to superscripts */
	char buffer[160];
	const char * s, * sign;
	size_t length, before;
	PyObject * result;
	Py_UCS1 * characters;
	if (count != 1 || names != NULL || !PyObject_TypeCheck(args[0], &ValueType)) return NOT_HANDLED;
	switch (((Value *)args[0])->kind)
	{
	case UTC: s = c_asStringUTCDatetime(C(args[0]).utc, buffer, 0); break;
	case LOCAL: s = c_asStringLocalDatetime(C(args[0]).local, buffer); break;
	case REL: s = c_asStringTAIRelDatetime(C(args[0]).rel, buffer); break;
	default: return NOT_HANDLED;
	}
	if (strchr(s, '^') != NULL) return NOT_HANDLED;
	length = strlen(s);
	sign = strstr(s, "+/-");
	if (sign == NULL) return PyUnicode_DecodeASCII(s, (Py_ssize_t)length, NULL);
	result = PyUnicode_New((Py_ssize_t)length - 2, 0xB1);
	if (result == NULL) return NULL;
	characters = PyUnicode_1BYTE_DATA(result);
	before = (size_t)(sign - s);
	memcpy(characters, s, before);
	characters[before] = 0xB1; /* The plus or minus sign */
	memcpy(characters + before + 1, sign + 3, length - before - 3);
	return result;
}
static PyObject * hash(PyObject * const * args, Py_ssize_t count, PyObject * names)
{
	/* A UTCDatetime and a LocalDatetime that are equal have the same ticks, so must have the same hash */
	TAITicks ticks;
	uint64_t h;
	if (count != 1 || names != NULL) return NOT_HANDLED;
	if (isKind(args[0], UTC)) ticks = C(args[0]).utc.tai;
	else if (isKind(args[0], LOCAL)) ticks = C(args[0]).local.tai;
	else return NOT_HANDLED;
	h = (ticks.seconds ^ (ticks.seconds >> 32)) * 0x9E3779B97F4A7C15ULL;
	h = (h ^ (h >> 29) ^ ticks.attoseconds) * 0xBF58476D1CE4E5B9ULL;
	return PyLong_FromLongLong((long long)((h ^ (h >> 32)) >> 3));
}

/* Comparisons ----------------------------------------------------------------------------------------------------- */

#define F(name) \
	static PyObject * name(PyObject * const * args, Py_ssize_t count, PyObject * names) \
	{ \
		int answer; \
		TWO_VALUES(a, b) \
		if (((Value *)a)->kind > LOCAL || ((Value *)b)->kind > LOCAL) return NOT_HANDLED; \
		if (((Value *)a)->kind == UTC && ((Value *)b)->kind == UTC) answer = c_##name##UTCDatetimes(C(a).utc, C(b).utc); \
		else answer = c_##name##LocalDatetimes(localOf(a), localOf(b)); \
		return PyBool_FromLong(answer); \
	}
COMPARISONS(F)
#undef F
#define ORDER(name, expression) \
	static PyObject * name(PyObject * const * args, Py_ssize_t count, PyObject * names) \
	{ \
		TWO_VALUES(a, b) \
		if (((Value *)a)->kind != REL || ((Value *)b)->kind != REL || Py_TYPE(a) != Py_TYPE(b)) return NOT_HANDLED; \
		return PyBool_FromLong(expression); \
	}
ORDER(relLess, c_isLessRelDatetimes(C(a).rel, C(b).rel))
ORDER(relLessOrEqual, !c_isLessRelDatetimes(C(b).rel, C(a).rel))
ORDER(relGreater, c_isLessRelDatetimes(C(b).rel, C(a).rel))
ORDER(relGreaterOrEqual, !c_isLessRelDatetimes(C(a).rel, C(b).rel))

/* Fields ---------------------------------------------------------------------------------------------------------- */

#define FIELD(name, utcValue, localValue) \
	static PyObject * name(Value * v) \
	{ \
		if (v->kind == UTC) return PyLong_FromLongLong(utcValue); \
		if (v->kind == LOCAL) return PyLong_FromLongLong(localValue); \
		return NOT_HANDLED; \
	}
#define SAME(name, field) FIELD(name, v->c.utc.field, v->c.local.field)
FIELD(getYear, v->c.utc.gigayear * 1000000000LL + v->c.utc.year, v->c.local.gigayear * 1000000000LL + v->c.local.year)
SAME(getMonth, month)
SAME(getDay, dayOfMonth)
SAME(getHour, hour)
SAME(getMinute, minute)
SAME(getSecond_, second)
SAME(getUncertainty, uncertainty)
FIELD(getNanosecond_, c_getUTCNanosecond(v->c.utc), c_getLDTNanoSecond(v->c.local))
FIELD(getAttosecond_, c_getUTCAttosecond(v->c.utc), c_getLDTAttosecond(v->c.local))
static PyObject * getPrecision(Value * v)
{
	int precision;
	if (v->kind != UTC && v->kind != LOCAL) return NOT_HANDLED;
	precision = v->kind == UTC ? v->c.utc.precision : v->c.local.precision;
	return Py_NewRef(precisions[precision + 128]);
}
static PyObject * getZone(Value * v)
{
	return v->kind == LOCAL ? PyUnicode_FromString(c_getLDTTimeZoneName(v->c.local)) : NOT_HANDLED;
}

/* Loops over arrays ----------------------------------------------------------------------------------------------- */

/* Each calls a C function for every element.  arrays.py calls these, and converts the arguments to the types here. */
typedef void (*Loop)(char * out, char * const * in, const Py_ssize_t * step, Py_ssize_t count);
#define A(type, i) (*(const type *)(in[i] + step[i] * k))
#define TEXT(i) (in[i] + step[i] * k)
#define DATE_4 A(int8_t, 0), A(int32_t, 1), A(uint8_t, 2), A(uint8_t, 3)
#define TIME_5(i) A(uint8_t, i), A(uint8_t, i + 1), A(uint8_t, i + 2), A(uint32_t, i + 3), A(uint32_t, i + 4)
#define PRECISION_2(i) A(int8_t, i), A(int8_t, i + 1)
#define LOOPS(L) \
	L(createUTCDatetime, UTCDatetime, 13, (DATE_4, TIME_5(4), PRECISION_2(9), A(uint32_t, 11), A(uint8_t, 12))) \
	L(createUTCDatetimeFromDayFrac, UTCDatetime, 9, (DATE_4, A(double, 4), PRECISION_2(5), A(uint32_t, 7), A(uint8_t, 8))) \
	L(createUTCDatetimeFromSecondFrac, UTCDatetime, 11, (DATE_4, A(uint8_t, 4), A(uint8_t, 5), A(double, 6), PRECISION_2(7), A(uint32_t, 9), \
		A(uint8_t, 10))) \
	L(createLocalDatetime, LocalDatetime, 16, (DATE_4, TIME_5(4), PRECISION_2(9), A(uint32_t, 11), TEXT(12), A(uint8_t, 13), A(uint8_t, 14), \
		A(uint8_t, 15))) \
	L(createTAIRelDatetime, TAIRelDatetime, 10, (A(uint16_t, 0), A(uint32_t, 1), TIME_5(2), A(int, 7), PRECISION_2(8))) \
	L(createTAIRelDatetimeFromDayFrac, TAIRelDatetime, 3, (A(double, 0), PRECISION_2(1))) \
	L(createTAIRelDatetimeFromSecondFrac, TAIRelDatetime, 3, (A(double, 0), PRECISION_2(1))) \
	L(createRelCalCoords, RelCalCoords, 13, (A(uint8_t, 0), A(uint32_t, 1), A(uint32_t, 2), A(uint32_t, 3), A(uint32_t, 4), A(uint32_t, 5), \
		A(uint32_t, 6), A(uint32_t, 7), A(uint32_t, 8), A(uint8_t, 9), PRECISION_2(10), A(uint8_t, 12))) \
	L(createUncertainDouble, UncertainDouble, 3, (A(double, 0), A(double, 1), A(double, 2))) \
	L(createLocalDatetimeFromUTCDatetime, LocalDatetime, 5, (A(UTCDatetime, 0), TEXT(1), A(uint8_t, 2), A(uint32_t, 3), A(uint8_t, 4))) \
	L(translateLocalDatetime, LocalDatetime, 3, (A(LocalDatetime, 0), TEXT(1), A(uint8_t, 2))) \
	L(createUTCDatetimeFromLocalDatetime, UTCDatetime, 1, (A(LocalDatetime, 0))) \
	L(adjustUTCDatetime, UTCDatetime, 1, (A(UTCDatetime, 0))) \
	L(adjustLocalDatetime, LocalDatetime, 1, (A(LocalDatetime, 0))) \
	L(getUTCNanosecond, uint32_t, 1, (A(UTCDatetime, 0))) \
	L(midpointOfUTCDatetime, TAITicks, 1, (A(UTCDatetime, 0))) \
	L(getUTCAttosecond, uint32_t, 1, (A(UTCDatetime, 0))) \
	L(getLDTNanoSecond, uint32_t, 1, (A(LocalDatetime, 0))) \
	L(midpointOfLocalDatetime, TAITicks, 1, (A(LocalDatetime, 0))) \
	L(getLDTAttosecond, uint32_t, 1, (A(LocalDatetime, 0))) \
	L(diffUTCDatetimes, TAIRelDatetime, 2, (A(UTCDatetime, 0), A(UTCDatetime, 1))) \
	L(diffLocalDatetimes, TAIRelDatetime, 2, (A(LocalDatetime, 0), A(LocalDatetime, 1))) \
	L(calendarDifferenceUTCDatetimes, RelCalCoords, 2, (A(UTCDatetime, 0), A(UTCDatetime, 1))) \
	L(calendarDifferenceLocalDatetimes, RelCalCoords, 2, (A(LocalDatetime, 0), A(LocalDatetime, 1))) \
	L(utcOffsetOfLocalDatetime, TAIRelDatetime, 1, (A(LocalDatetime, 0))) \
	L(addRelToUTCDatetime, UTCDatetime, 3, (A(UTCDatetime, 0), A(TAIRelDatetime, 1), A(uint8_t, 2))) \
	L(subtractRelFromUTCDatetime, UTCDatetime, 3, (A(UTCDatetime, 0), A(TAIRelDatetime, 1), A(uint8_t, 2))) \
	L(addRelCalToUTCDatetime, UTCDatetime, 3, (A(UTCDatetime, 0), A(RelCalCoords, 1), A(uint8_t, 2))) \
	L(subtractRelCalFromUTCDatetime, UTCDatetime, 3, (A(UTCDatetime, 0), A(RelCalCoords, 1), A(uint8_t, 2))) \
	L(addRelToLocalDatetime, LocalDatetime, 3, (A(LocalDatetime, 0), A(TAIRelDatetime, 1), A(uint8_t, 2))) \
	L(subtractRelFromLocalDatetime, LocalDatetime, 3, (A(LocalDatetime, 0), A(TAIRelDatetime, 1), A(uint8_t, 2))) \
	L(addRelCalToLocalDatetime, LocalDatetime, 3, (A(LocalDatetime, 0), A(RelCalCoords, 1), A(uint8_t, 2))) \
	L(subtractRelCalFromLocalDatetime, LocalDatetime, 3, (A(LocalDatetime, 0), A(RelCalCoords, 1), A(uint8_t, 2))) \
	L(addRelDatetimes, TAIRelDatetime, 2, (A(TAIRelDatetime, 0), A(TAIRelDatetime, 1))) \
	L(subtractRelDatetimes, TAIRelDatetime, 2, (A(TAIRelDatetime, 0), A(TAIRelDatetime, 1))) \
	L(negateRelDatetime, TAIRelDatetime, 1, (A(TAIRelDatetime, 0))) \
	L(negateRelCalCoords, RelCalCoords, 1, (A(RelCalCoords, 0))) \
	L(intMultRelDatetime, TAIRelDatetime, 2, (A(int32_t, 0), A(TAIRelDatetime, 1))) \
	L(doubleMultRelDatetime, TAIRelDatetime, 2, (A(UncertainDouble, 0), A(TAIRelDatetime, 1))) \
	L(divideUncertainDoubles, UncertainDouble, 2, (A(UncertainDouble, 0), A(UncertainDouble, 1))) \
	L(doubleSecondsRelDatetime, double, 1, (A(TAIRelDatetime, 0))) \
	L(secondsUncertainty, double, 3, (A(int8_t, 0), A(int8_t, 1), A(int8_t, 2))) \
	L(isLessRelDatetimes, int, 2, (A(TAIRelDatetime, 0), A(TAIRelDatetime, 1)))
#define L(name, result, arguments, call) \
	static void loop_##name(char * out, char * const * in, const Py_ssize_t * step, Py_ssize_t count) \
	{ \
		Py_ssize_t k; \
		for (k = 0; k < count; k++) ((result *)out)[k] = c_##name call; \
	}
LOOPS(L)
#undef L
#define F(name) \
	static void loop_##name(char * out, char * const * in, const Py_ssize_t * step, Py_ssize_t count) \
	{ \
		Py_ssize_t k; \
		for (k = 0; k < count; k++) ((int *)out)[k] = c_##name##UTCDatetimes(A(UTCDatetime, 0), A(UTCDatetime, 1)); \
	} \
	static void loop_local_##name(char * out, char * const * in, const Py_ssize_t * step, Py_ssize_t count) \
	{ \
		Py_ssize_t k; \
		for (k = 0; k < count; k++) ((int *)out)[k] = c_##name##LocalDatetimes(A(LocalDatetime, 0), A(LocalDatetime, 1)); \
	}
COMPARISONS(F)
#undef F
#define MOST_ARGUMENTS 16
static const struct { const char * name; Loop loop; int arguments; size_t size; } loops[] = {
#define L(name, result, arguments, call) { #name, loop_##name, arguments, sizeof(result) },
	LOOPS(L)
#undef L
#define F(name) { #name "UTCDatetimes", loop_##name, 2, sizeof(int) }, { #name "LocalDatetimes", loop_local_##name, 2, sizeof(int) },
	COMPARISONS(F)
#undef F
};

static PyObject * loop(PyObject * module, PyObject * args)
{
	/* loop(name, result, argument, ...): the arguments are arrays with the length of the result, or 1 */
	Py_buffer buffers[1 + MOST_ARGUMENTS];
	char * in[MOST_ARGUMENTS] = { NULL };
	Py_ssize_t step[MOST_ARGUMENTS] = { 0 }, count, length;
	int i, used = 0, arguments = (int)PyTuple_GET_SIZE(args) - 2, good = 0;
	size_t j;
	const char * name = arguments < 1 ? NULL : PyUnicode_AsUTF8(PyTuple_GET_ITEM(args, 0));
	(void)module;
	if (name == NULL) return PyErr_Occurred() ? NULL : PyErr_Format(PyExc_TypeError, "loop needs a name, a result and arguments");
	for (j = 0; j < sizeof(loops) / sizeof(loops[0]); j++) if (strcmp(loops[j].name, name) == 0) break;
	if (j == sizeof(loops) / sizeof(loops[0])) return PyErr_Format(PyExc_LookupError, "There is no compiled loop for %s", name);
	if (arguments != loops[j].arguments) return PyErr_Format(PyExc_TypeError, "%s has %d arguments", name, loops[j].arguments);
	for (i = 0; i <= arguments; i++, used++)
		if (PyObject_GetBuffer(PyTuple_GET_ITEM(args, i + 1), &buffers[i], i == 0 ? PyBUF_CONTIG : PyBUF_CONTIG_RO) < 0) goto done;
	if (buffers[0].itemsize != (Py_ssize_t)loops[j].size)
	{
		PyErr_Format(PyExc_ValueError, "The result does not match %s", name);
		goto done;
	}
	count = buffers[0].len / buffers[0].itemsize;
	for (i = 0; i < arguments; i++)
	{
		length = buffers[i + 1].len / buffers[i + 1].itemsize;
		if (length != 1 && length != count)
		{
			PyErr_Format(PyExc_ValueError, "The arrays have different lengths");
			goto done;
		}
		in[i] = (char *)buffers[i + 1].buf;
		step[i] = length == 1 ? 0 : buffers[i + 1].itemsize;
	}
	Py_BEGIN_ALLOW_THREADS
	loops[j].loop((char *)buffers[0].buf, in, step, count);
	Py_END_ALLOW_THREADS
	good = 1;
done:
	for (i = 0; i < used; i++) PyBuffer_Release(&buffers[i]);
	if (good) Py_RETURN_NONE;
	return NULL;
}

/* The module ------------------------------------------------------------------------------------------------------ */

static const struct { const char * name; FastFunction function; } functions[] = {
	{ "newUTC", newUTC }, { "newLocal", newLocal }, { "newDate", newDate }, { "newCal", newCal }, { "newRel", newRel }, { "newRelCal", newRelCal },
	{ "add", add }, { "subtract", subtract }, { "reflectedAdd", reflectedAdd }, { "negate", negate }, { "multiply", multiply },
	{ "totalSeconds", totalSeconds }, { "toUTC", toUTC }, { "toZone", toZone }, { "text", text }, { "hash", hash },
	{ "relLess", relLess }, { "relLessOrEqual", relLessOrEqual }, { "relGreater", relGreater }, { "relGreaterOrEqual", relGreaterOrEqual },
#define F(name) { #name, name },
	COMPARISONS(F)
#undef F
};
static const struct { const char * name; FastGetter getter; } getters[] = {
	{ "year", getYear }, { "month", getMonth }, { "day", getDay }, { "hour", getHour }, { "minute", getMinute }, { "second", getSecond_ },
	{ "nanosecond", getNanosecond_ }, { "attosecond", getAttosecond_ }, { "uncertainty", getUncertainty }, { "precision", getPrecision },
	{ "zone", getZone },
};

static PyObject * replaceFunction(PyObject * module, PyObject * args)
{
	const char * name;
	PyObject * original;
	size_t i;
	(void)module;
	if (!PyArg_ParseTuple(args, "sO", &name, &original)) return NULL;
	for (i = 0; i < sizeof(functions) / sizeof(functions[0]); i++)
		if (strcmp(functions[i].name, name) == 0)
		{
			Fast * fast = PyObject_New(Fast, &FastType);
			if (fast == NULL) return NULL;
			fast->vectorcall = fastCall;
			fast->function = functions[i].function;
			fast->original = Py_NewRef(original);
			return (PyObject *)fast;
		}
	return PyErr_Format(PyExc_LookupError, "There is no compiled function %s", name);
}
static PyObject * replaceProperty(PyObject * module, PyObject * args)
{
	const char * name;
	PyObject * original;
	size_t i;
	(void)module;
	if (!PyArg_ParseTuple(args, "sO!", &name, &PyProperty_Type, &original)) return NULL;
	for (i = 0; i < sizeof(getters) / sizeof(getters[0]); i++)
		if (strcmp(getters[i].name, name) == 0)
		{
			FastProperty * fast = PyObject_New(FastProperty, &FastPropertyType);
			if (fast == NULL) return NULL;
			fast->getter = getters[i].getter;
			fast->original = Py_NewRef(original);
			return (PyObject *)fast;
		}
	return PyErr_Format(PyExc_LookupError, "There is no compiled property %s", name);
}
static PyObject * create(PyObject * module, PyObject * args)
{
	/* Create a value of a Python class from the bytes of a C structure */
	PyTypeObject * type;
	int kind;
	Py_buffer data;
	Value * value = NULL;
	(void)module;
	if (!PyArg_ParseTuple(args, "O!iy*", &PyType_Type, &type, &kind, &data)) return NULL;
	if (!PyType_IsSubtype(type, &ValueType) || kind < 0 || kind >= KINDS || data.len != (Py_ssize_t)sizes[kind])
		PyErr_SetString(PyExc_ValueError, "The data does not match the class");
	else if ((value = newValue(type, (enum Kind)kind)) != NULL) memcpy(&value->c, data.buf, sizes[kind]);
	PyBuffer_Release(&data);
	return (PyObject *)value;
}
static int address(PyObject * addresses, const char * name, void * function, size_t size)
{
	PyObject * item = PyDict_GetItemString(addresses, name);
	void * pointer = item == NULL ? NULL : PyLong_AsVoidPtr(item);
	if (pointer == NULL)
	{
		if (!PyErr_Occurred()) PyErr_Format(PyExc_LookupError, "The C libraries have no function %s", name);
		return 0;
	}
	memcpy(function, &pointer, size);
	return 1;
}
static PyObject * setup(PyObject * module, PyObject * args)
{
	/* The addresses of the C functions, the class of each kind, and the Python object for each precision from -128 */
	PyObject * addresses, * classList, * precisionList;
	int i;
	(void)module;
	if (!PyArg_ParseTuple(args, "O!O!O!", &PyDict_Type, &addresses, &PyList_Type, &classList, &PyList_Type, &precisionList)) return NULL;
	if (PyList_GET_SIZE(classList) != KINDS || PyList_GET_SIZE(precisionList) != 256)
		return PyErr_Format(PyExc_ValueError, "This does not match _core.py");
#define F(result, name, arguments) if (!address(addresses, #name, (void *)&c_##name, sizeof(c_##name))) return NULL;
	FUNCTIONS(F)
#undef F
#define F(name) if (!address(addresses, #name "UTCDatetimes", (void *)&c_##name##UTCDatetimes, sizeof(void *)) || \
	!address(addresses, #name "LocalDatetimes", (void *)&c_##name##LocalDatetimes, sizeof(void *))) return NULL;
	COMPARISONS(F)
#undef F
	for (i = 0; i < KINDS; i++)
	{
		PyObject * type = PyList_GET_ITEM(classList, i);
		if (!PyType_Check(type) || !PyType_IsSubtype((PyTypeObject *)type, &ValueType)) return PyErr_Format(PyExc_TypeError, "Not a class of values");
		classes[i] = (PyTypeObject *)Py_NewRef(type);
	}
	for (i = 0; i < 256; i++) precisions[i] = Py_NewRef(PyList_GET_ITEM(precisionList, i));
	Py_RETURN_NONE;
}

static PyMethodDef moduleMethods[] = {
	{ "setup", setup, METH_VARARGS, NULL },
	{ "create", create, METH_VARARGS, NULL },
	{ "function", replaceFunction, METH_VARARGS, NULL },
	{ "property", replaceProperty, METH_VARARGS, NULL },
	{ "loop", loop, METH_VARARGS, NULL },
	{ NULL, NULL, 0, NULL }
};
static struct PyModuleDef moduleDefinition = { PyModuleDef_HEAD_INIT, "_compiled", NULL, -1, moduleMethods, NULL, NULL, NULL, NULL };

PyMODINIT_FUNC PyInit__compiled(void)
{
	PyObject * module;
	int i;
	for (i = 0; i < NAMES; i++) if ((nameObjects[i] = PyUnicode_InternFromString(nameText[i])) == NULL) return NULL;
	if (PyType_Ready(&ValueType) < 0 || PyType_Ready(&FastType) < 0 || PyType_Ready(&FastPropertyType) < 0) return NULL;
	module = PyModule_Create(&moduleDefinition);
	if (module == NULL) return NULL;
	if (PyModule_AddObject(module, "Value", Py_NewRef(&ValueType)) < 0 || PyModule_AddObject(module, "Function", Py_NewRef(&FastType)) < 0)
	{
		Py_DECREF(module);
		return NULL;
	}
	return module;
}
