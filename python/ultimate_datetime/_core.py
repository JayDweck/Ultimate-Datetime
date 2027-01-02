"""The public types.  See MANUAL.md, chapter 15."""
import ctypes
import datetime as _dt
import enum
import fractions
import functools
import math
import operator
import re

from . import _native as _n
from ._native import E9, E18, loc as _loc, udt as _udt

# Constants ------------------------------------------------------------------------------------------------------


class Precision(enum.IntEnum):
    """The unit a value is given in.  -n is 10**-n second, and 6 to 15 are 10 to 10**10 years."""
    EXACT = 99
    GIGAYEAR = 14
    MEGAYEAR = 11
    MILLENNIUM = 8
    CENTURY = 7
    DECADE = 6
    YEAR = 5
    MONTH = 4
    DAY = 3
    HOUR = 2
    MINUTE = 1
    SECOND = 0
    MILLISECOND = -3
    MICROSECOND = -6
    NANOSECOND = -9
    PICOSECOND = -12
    FEMTOSECOND = -15
    ATTOSECOND = -18


class Calendar(enum.IntEnum):
    """Calendars.  Any other country is its last Julian date, as a number such as 17520902."""
    GREGORIAN = 0
    JULIAN = 1
    SWEDISH = 2
    BRITAIN = 17520902
    RUSSIA = 19180131
    GREECE = 19230215


class Frame(enum.IntEnum):
    """What a local time is measured in: wall clock time, standard time, or universal time."""
    UNIVERSAL = 0
    STANDARD = 1
    WALL = 2


class Occurrence(enum.IntEnum):
    """Which of two times, when the clocks go back and repeat them"""
    FIRST = 1
    SECOND = 2


class FutureAdjust(enum.IntEnum):
    """What adjust() keeps after a new leap second or time zone change"""
    KEEP_TIME = 1
    KEEP_INSTANT = 2


class EndOfMonth(enum.IntEnum):
    """What to do when a month does not have the day.  E.g., 31 January + 1 month."""
    LDOM = 0  # The last day of the month
    NDONM = 1  # Continue the missing days in the next month
    ERROR = 2


class Weekday(enum.IntEnum):
    SUNDAY = 0
    MONDAY = 1
    TUESDAY = 2
    WEDNESDAY = 3
    THURSDAY = 4
    FRIDAY = 5
    SATURDAY = 6


LAST = 6  # The last week, in a weekday rule

# Errors ---------------------------------------------------------------------------------------------------------


class ErrorCode(enum.IntFlag):
    """The reasons that a date or time is not valid"""
    BEFORE_BIG_BANG = 0x0001
    AFTER_LAST_DATE = 0x0002
    YEAR = 0x0004
    MONTH = 0x0008
    DAY = 0x0010
    CALENDAR = 0x0020
    TIME = 0x0040
    NANOSECOND = 0x0080
    ATTOSECOND = 0x0100
    NOT_A_LEAP_SECOND = 0x0200
    PRECISION = 0x0400
    FUTURE_ADJUST = 0x0800
    ZONE = 0x1000
    FRAME = 0x2000
    SKIPPED = 0x4000
    REPEATED = 0x8000
    UNREADABLE = 0x0003  # Text that is not a date.  A date cannot have both of these errors.


class DatetimeError(ValueError):
    """A date, time or length of time is not valid.  For a date or time, code is an ErrorCode."""

    def __init__(self, message, code=None):
        super().__init__(message)
        self.code = code


class SkippedTimeError(DatetimeError):
    """The clocks went forward and skipped this local time."""


class RepeatedTimeError(DatetimeError):
    """The clocks went back and repeated this local time, and occurrence was not given."""


class DateRangeError(DatetimeError):
    """The result is before the Big Bang or after the year 99,999,999,999."""


def _raise(code):
    code = ErrorCode(code)
    if code == ErrorCode.SKIPPED:
        raise SkippedTimeError("The clocks went forward and skipped this local time", code)
    if code == ErrorCode.REPEATED:
        raise RepeatedTimeError("The clocks went back, so this local time happened twice.  "
                                "Use occurrence=1 for the first or occurrence=2 for the second.", code)
    kind = DateRangeError if code in (ErrorCode.BEFORE_BIG_BANG, ErrorCode.AFTER_LAST_DATE) else DatetimeError
    message = _n.report(_udt.reportUTCConstructionError, int(code))
    raise kind(message + _PRECISION_HELP if code & ErrorCode.PRECISION else message, code)


def _raise_reading(code, text):
    """Raise an exception for text that could not be read"""
    if code == ErrorCode.UNREADABLE:
        raise DatetimeError("%r is not a date and time that can be read.  Use a form such as 20190304, 2019-03-04 10:00 "
                            "or 4-Mar-2019 10:00 ± 5 minutes." % (text,), ErrorCode.UNREADABLE)
    if code == ErrorCode.REPEATED:
        raise RepeatedTimeError("The clocks went back, so the local time in %r happened twice.  Add (-) for the first or (+) "
                                "for the second, or the offset from UTC, such as -04:00." % (text,), ErrorCode.REPEATED)
    _raise(code)


def _text(value):
    if not isinstance(value, str):
        raise TypeError("The date and time must be a string")
    # C would stop at a character of 0, and ignore the rest
    return b"" if "\0" in value else value.encode("utf-8", "replace")


def _raise_length(code, text, form):
    if code == 0x03:
        raise DatetimeError("%r is not a length of time that can be read.  Use a form such as %s." % (text, form), ErrorCode.UNREADABLE)


def _attoseconds(value, digits):
    """A number of seconds as an exact number of attoseconds.  A float is first rounded to some digits after the decimal point,
    since it is never exactly 0.1, for example."""
    if isinstance(value, float):
        value = fractions.Fraction(round(_finite(value) * 10**digits), 10**digits)
    elif not hasattr(value, "__index__"):
        value = fractions.Fraction(value)
    return round(value * E18)


def _limited(value):
    """An integer for C.  One that is too large is still too large."""
    return max(-2**62, min(2**62, value))


_PRECISION_HELP = (".  The largest uncertainty is 59 seconds, 59 minutes, 23 hours, 29 days or 11 months, and 9 of any "
                   "other unit.  E.g., for 50 megayears, use a precision of 12, which is 10 megayears, and 5.")


# Helpers --------------------------------------------------------------------------------------------------------

_SUPERSCRIPTS = str.maketrans("-0123456789", "⁻⁰¹²³⁴⁵⁶⁷⁸⁹")


def _clean(text):
    """Use ± and superscripts in place of +/- and ^"""
    text = re.sub(r"\^(-?)0*(\d+)", lambda m: (m.group(1) + m.group(2)).translate(_SUPERSCRIPTS), text)
    return text.replace("+/-", "±")


def _limit(value, low, high):
    """Check for an integer, and keep it within the range of a C type.

    The limits are never valid values, so the C library reports an error for anything outside of the range,
    instead of discarding the leading digits."""
    return max(low, min(high, operator.index(value)))


def _byte(value):
    value = operator.index(value)
    return value if 0 <= value < 255 else 255


def _signed(value):
    return _limit(value, -128, 127)


def _calendar(value):
    value = operator.index(value)
    return value if 0 <= value < E9 else 3  # 3 is not a calendar


def _split_year(year):
    """Convert a year to gigayears and years, which must have the same sign"""
    year = operator.index(year)
    gigayear, rest = divmod(abs(year), E9)
    return (_signed(-gigayear), -rest) if year < 0 else (_signed(gigayear), rest)


def _date(year, month, day):
    return (*_split_year(year), _byte(month), _byte(day))


def _time(hour, minute, second, nanosecond, attosecond):
    return (_byte(hour), _byte(minute), _byte(second), _fraction(nanosecond), _fraction(attosecond))


def _fraction(value):
    value = operator.index(value)
    return value if 0 <= value < E9 else E9


def _zone(zone):
    if not isinstance(zone, str):
        raise TypeError("The time zone must be a string, such as 'America/New_York'")
    try:
        return zone.encode("ascii")
    except UnicodeEncodeError:
        return b"?"


def _precise(value):
    """Convert a precision to an enum, if it has a name"""
    try:
        return Precision(value)
    except ValueError:
        return value


def _relative_ticks(ticks):
    """Convert the ticks of a length of time to attoseconds.  Negative values have 10**18 added."""
    if ticks.attoseconds >= E18:
        return -(ticks.seconds * E18 + ticks.attoseconds - E18)
    return ticks.seconds * E18 + ticks.attoseconds


def _wrap(cls, value):
    """Create an object from a C structure, or raise an exception if it is not valid"""
    code = getattr(value, cls._status)
    if code:
        cls._error(code)
    return _store(cls, value)


# Where the C structure of a value is kept.  _c is the structure for ctypes, and _store creates a value.
if _n.compiled:
    class _Storage(_n.compiled.Value):
        __slots__ = ()

        @property
        def _c(self):
            return self._struct.from_buffer_copy(self._data())

    def _store(cls, value):
        return _n.compiled.create(cls, _n.KINDS.index(cls._struct), value)
else:
    class _Storage:
        __slots__ = ("_c",)

    def _store(cls, value):
        result = object.__new__(cls)
        object.__setattr__(result, "_c", value)
        return result


class _Value(_Storage):
    """A C structure that does not change"""
    __slots__ = ()
    _error = staticmethod(_raise)

    def __setattr__(self, name, value):
        raise AttributeError("A %s cannot be changed.  Create a new one instead." % type(self).__name__)

    def __delattr__(self, name):
        raise AttributeError("A %s cannot be changed.  Create a new one instead." % type(self).__name__)

    def __repr__(self):
        return "<%s %s>" % (type(self).__name__, self)

    def to_bytes(self):
        """The value as bytes, to save in a file.  Load it with from_bytes on the same kind of computer."""
        return bytes(self._c)

    @classmethod
    def from_bytes(cls, data):
        """Load a value saved with to_bytes"""
        if len(data) != ctypes.sizeof(cls._struct):
            raise ValueError("A saved %s has %d bytes, not %d" % (cls.__name__, ctypes.sizeof(cls._struct), len(data)))
        return _wrap(cls, cls._struct.from_buffer_copy(data))

    def __reduce__(self):
        return (_from_bytes, (type(self), self.to_bytes()))


def _from_bytes(cls, data):
    return cls.from_bytes(data)


def _ordering(name):
    """Define < <= > >= with the ordinary comparisons of a C type, whose functions end with name"""
    library = _udt if hasattr(_udt, "isLess" + name) else _loc

    def compare(prefix):
        function = getattr(library, prefix + name)

        def method(self, other):
            return bool(function(self._c, other._c)) if type(other) is type(self) else NotImplemented
        return method

    def decorate(cls):
        cls.__lt__, cls.__le__ = compare("isLess"), compare("isLessOrEqual")
        cls.__gt__, cls.__ge__ = compare("isGreater"), compare("isGreaterOrEqual")
        return cls
    return decorate


# The comparisons that consider uncertainty: method name, C name and description
_COMPARISONS = [
    ("must_equal", "mustEqual", "Whether they must be equal, which is only possible if both are exact"),
    ("may_not_equal", "mayNotEqual", "Whether they might not be equal"),
    ("is_equal_midpoint", "isEqualMidpoint", "Whether the midpoints are equal, ignoring uncertainty"),
    ("is_not_equal_midpoint", "isNotEqualMidpoint", "Whether the midpoints are different, ignoring uncertainty"),
    ("can_equal", "canEqual", "Whether they can be equal: the ranges overlap"),
    ("cannot_equal", "cannotEqual", "Whether they cannot be equal: the ranges do not overlap"),
    ("is_equal_range", "isEqualRange", "Whether the ranges are the same.  This is the same as =="),
    ("is_not_equal_range", "isNotEqualRange", "Whether the ranges are different.  This is the same as !="),
    ("must_be_greater", "mustBeGreater", "Whether this must be greater.  This is the same as >"),
    ("is_greater_midpoint", "isGreaterMidpoint", "Whether this has the greater midpoint"),
    ("can_be_greater", "canBeGreater", "Whether this can be greater"),
    ("must_be_less", "mustBeLess", "Whether this must be less.  This is the same as <"),
    ("is_less_midpoint", "isLessMidpoint", "Whether this has the lesser midpoint"),
    ("can_be_less", "canBeLess", "Whether this can be less"),
    ("must_be_greater_or_equal", "mustBeGreaterOrEqual", "Whether this must be greater or equal.  The same as >="),
    ("is_greater_or_equal_midpoint", "isGreaterOrEqualMidpoint", "Whether the midpoint is greater or equal"),
    ("may_be_greater_or_equal", "mayBeGreaterOrEqual", "Whether this can be greater or equal"),
    ("must_be_less_or_equal", "mustBeLessOrEqual", "Whether this must be less or equal.  This is the same as <="),
    ("is_less_or_equal_midpoint", "isLessOrEqualMidpoint", "Whether the midpoint is less or equal"),
    ("may_be_less_or_equal", "mayBeLessOrEqual", "Whether this can be less or equal"),
]


def _uncertain_comparisons(library, ending):
    """Define the 20 comparisons and the operators for a class.  _pair converts the other value, or returns None."""
    def decorate(cls):
        def define(name, c_name, description):
            function = getattr(library, c_name + ending)

            def method(self, other):
                if type(other) is not type(self) and isinstance(other, LocalDatetime) and isinstance(self, UTCDatetime):
                    return getattr(self.to_zone("Etc/UTC"), name)(other)
                pair = self._pair(other)
                if pair is None:
                    raise TypeError("Cannot compare a %s with a %s" % (type(self).__name__, type(other).__name__))
                return bool(function(*pair))
            method.__name__, method.__qualname__, method.__doc__ = name, cls.__name__ + "." + name, description
            setattr(cls, name, method)

            def operation(self, other):
                if type(other) is not type(self) and isinstance(other, LocalDatetime) and isinstance(self, UTCDatetime):
                    return getattr(self.to_zone("Etc/UTC"), name)(other)
                pair = self._pair(other)
                return NotImplemented if pair is None else bool(function(*pair))
            return operation
        methods = {name: define(name, c_name, description) for name, c_name, description in _COMPARISONS}
        cls.__eq__, cls.__ne__ = methods["is_equal_range"], methods["is_not_equal_range"]
        cls.__lt__, cls.__le__ = methods["must_be_less"], methods["must_be_less_or_equal"]
        cls.__gt__, cls.__ge__ = methods["must_be_greater"], methods["must_be_greater_or_equal"]
        return cls
    return decorate


def _compare_midpoints(a, b):
    return -1 if a.is_less_midpoint(b) else int(a.is_greater_midpoint(b))


_sort_key = functools.cmp_to_key(_compare_midpoints)


class _YearFields:
    __slots__ = ()

    @property
    def year(self):
        """The year, including billions.  0 is 1 BCE, -1 is 2 BCE."""
        return self._fields.gigayear * E9 + self._fields.year

    @property
    def month(self):
        return self._fields.month

    @property
    def day(self):
        """The day of the month"""
        return self._fields.dayOfMonth


# Lengths of time ------------------------------------------------------------------------------------------------


def _raise_relative(code):
    message = _n.report(_udt.reportTAIRelConstructionError, code)
    raise (DateRangeError if code == 1 else DatetimeError)(message)


@_ordering("RelDatetimes")
class TAIRelDatetime(_Value):
    """An exact length of time.  A day is always 86,400 seconds.

    The parts can be any integers, including negative ones, and are added together."""
    __slots__ = ()
    _struct, _status, _error = _n.Rel, "relInit", staticmethod(_raise_relative)

    def __new__(cls, days=0, hours=0, minutes=0, seconds=0, nanoseconds=0, attoseconds=0, *,
                precision=Precision.EXACT, uncertainty=0):
        index = operator.index
        total = ((index(days) * 24 + index(hours)) * 60 + index(minutes)) * 60 + index(seconds)
        total = (total * E9 + index(nanoseconds)) * E9 + index(attoseconds)
        return cls._from_total(total, precision, uncertainty)

    @classmethod
    def _from_total(cls, total, precision, uncertainty):
        whole, attosecond = divmod(abs(total), E9)
        whole, nanosecond = divmod(whole, E9)
        whole, second = divmod(whole, 60)
        whole, minute = divmod(whole, 60)
        day, hour = divmod(whole, 24)
        if day >= 65536 * E9:
            _raise_relative(1)
        return _wrap(cls, _udt.createTAIRelDatetime(
            day // E9, day % E9, hour, minute, second, nanosecond, attosecond, total < 0,
            _signed(precision), _signed(uncertainty)))

    @classmethod
    def from_text(cls, text):
        """Read a length of time, such as "3d 4h ± 5 minutes", "90 min", "10:30:00", or "P3DT4H" from ISO 8601, or what str() writes.

        Without an uncertainty it is exact.  For months and years, use RelCalCoords."""
        value = _udt.readTAIRelDatetime(_text(text))
        _raise_length(value.relInit, text, "3d 4h ± 5 minutes, or 90 min.  Months and years need a RelCalCoords")
        return _wrap(cls, value)

    @classmethod
    def from_seconds(cls, seconds, *, precision=Precision.EXACT, uncertainty=0):
        """Create from a number of seconds, which can have a fraction.

        If the precision is not given, the uncertainty is that of a floating point number, about 16 digits."""
        return _wrap(cls, _udt.createTAIRelDatetimeFromSecondFrac(
            _finite(seconds), _signed(precision), _signed(uncertainty)))

    @classmethod
    def from_days(cls, days, *, precision=Precision.EXACT, uncertainty=0):
        """Create from a number of days, which can have a fraction.  See from_seconds about the uncertainty."""
        return _wrap(cls, _udt.createTAIRelDatetimeFromDayFrac(
            _finite(days), _signed(precision), _signed(uncertainty)))

    @classmethod
    def from_timedelta(cls, delta, *, precision=Precision.EXACT, uncertainty=0):
        """Create from a datetime.timedelta"""
        return cls(delta.days, 0, 0, delta.seconds, delta.microseconds * 1000,
                   precision=precision, uncertainty=uncertainty)

    def to_timedelta(self):
        """Convert to a datetime.timedelta, which has no uncertainty, dropping anything under a microsecond"""
        total = self.total_attoseconds
        micro = abs(total) // 10**12
        return _dt.timedelta(microseconds=-micro if total < 0 else micro)

    @property
    def total_attoseconds(self):
        """The length as an exact integer"""
        return _relative_ticks(self._c.relTicks)

    def total_seconds(self):
        """The length in seconds, as a floating point number"""
        return _udt.doubleSecondsRelDatetime(self._c)

    @property
    def precision(self):
        return _precise(self._c.precision)

    @property
    def uncertainty(self):
        """The uncertainty, in units of the precision.  A negative number is in the next smaller unit."""
        return self._c.uncertainty

    def uncertainty_seconds(self):
        """The uncertainty in seconds"""
        return _udt.secondsUncertainty(self._c.uncertainty, self._c.precision, 1)

    def __str__(self):
        return _clean(_n.string(_udt.asStringTAIRelDatetime, self._c))

    def __eq__(self, other):
        if not isinstance(other, TAIRelDatetime):
            return NotImplemented
        return (self.total_attoseconds == other.total_attoseconds and
                self.uncertainty_seconds() == other.uncertainty_seconds())

    def __hash__(self):
        return hash(self.total_attoseconds)

    def __bool__(self):
        return self.total_attoseconds != 0

    def __neg__(self):
        return _wrap(TAIRelDatetime, _udt.negateRelDatetime(self._c))

    def __pos__(self):
        return self

    def __abs__(self):
        return -self if self.total_attoseconds < 0 else self

    def __add__(self, other):
        if isinstance(other, TAIRelDatetime):
            return _wrap(TAIRelDatetime, _udt.addRelDatetimes(self._c, other._c))
        return NotImplemented

    def __sub__(self, other):
        if isinstance(other, TAIRelDatetime):
            return _wrap(TAIRelDatetime, _udt.subtractRelDatetimes(self._c, other._c))
        return NotImplemented

    def __mul__(self, other):
        if isinstance(other, int):
            if abs(other) >= 2**31:
                raise OverflowError("A length of time can be multiplied by an integer from -2147483647 to 2147483647")
            return _wrap(TAIRelDatetime, _udt.intMultRelDatetime(other, self._c))
        if isinstance(other, (float, UncertainFloat)):
            return _wrap(TAIRelDatetime, _udt.doubleMultRelDatetime(_uncertain(other)._c, self._c))
        return NotImplemented

    __rmul__ = __mul__

    def __truediv__(self, other):
        if isinstance(other, TAIRelDatetime):
            if not other:
                raise ZeroDivisionError("division by a length of time of zero")
            return UncertainFloat._make(_udt.ratioRelDatetimes(self._c, other._c))
        if isinstance(other, (int, float, UncertainFloat)):
            return self * (UncertainFloat(1) / other)
        return NotImplemented


def _finite(value):
    value = float(value)
    if not math.isfinite(value):
        raise DatetimeError("The number must be finite")
    return value


class RelCalCoords(_Value):
    """A period on a calendar, such as 1 year and 2 months.  Its length depends on where it starts.

    The parts can be any integers, but cannot have different signs.  Days do not become months."""
    __slots__ = ()
    _struct, _status = _n.RelCal, "rccInit"

    @staticmethod
    def _error(code):
        if code == 0x40:
            raise DatetimeError("Invalid end of month convention")
        _raise_relative(code)

    def __new__(cls, years=0, months=0, days=0, hours=0, minutes=0, seconds=0, nanoseconds=0, attoseconds=0, *,
                precision=Precision.EXACT, uncertainty=0, end_of_month=EndOfMonth.LDOM):
        parts = [operator.index(part) for part in
                 (years, months, days, hours, minutes, seconds, nanoseconds, attoseconds)]
        negative = any(part < 0 for part in parts)
        if negative and any(part > 0 for part in parts):
            raise DatetimeError("The parts of a RelCalCoords cannot have different signs")
        years, months, days, hours, minutes, seconds, nanoseconds, attoseconds = map(abs, parts)
        years, months = years + months // 12, months % 12
        total = ((hours * 60 + minutes) * 60 + seconds) * E18 + nanoseconds * E9 + attoseconds
        days, total = days + total // (86400 * E18), total % (86400 * E18)
        if years >= 256 * E9 or days >= 2**32 - 1:
            _raise_relative(1)
        return _wrap(cls, _udt.createRelCalCoords(
            years // E9, years % E9, months, days, 0, 0, total // E18, total // E9 % E9, total % E9, negative,
            _signed(precision), _signed(uncertainty), _byte(end_of_month)))

    @classmethod
    def from_text(cls, text):
        """Read a period on the calendar, such as "1 year 2 months", or "P1Y2M" from ISO 8601, or what str() writes"""
        value = _udt.readRelCalCoords(_text(text))
        _raise_length(value.rccInit, text, "1 year 2 months, or 3 days 4h")
        return _wrap(cls, value)

    def _part(self, value):
        return -value if self._c.isNegative else value

    @property
    def years(self):
        return self._part(self._c.gigayears * E9 + self._c.years)

    @property
    def months(self):
        return self._part(self._c.months)

    @property
    def days(self):
        return self._part(self._c.days)

    @property
    def hours(self):
        return self._part(self._c.hours)

    @property
    def minutes(self):
        return self._part(self._c.minutes)

    @property
    def seconds(self):
        return self._part(self._c.seconds)

    @property
    def nanoseconds(self):
        return self._part(self._c.nanoseconds)

    @property
    def attoseconds(self):
        return self._part(self._c.attoseconds)

    @property
    def precision(self):
        return _precise(self._c.precision)

    @property
    def uncertainty(self):
        return self._c.uncertainty

    @property
    def end_of_month(self):
        return EndOfMonth(self._c.endOfMonth)

    def _key(self):
        return (self.years, self.months, self.days, self.hours, self.minutes, self.seconds, self.nanoseconds,
                self.attoseconds, self._c.precision, self._c.uncertainty, self._c.endOfMonth)

    def __eq__(self, other):
        return self._key() == other._key() if isinstance(other, RelCalCoords) else NotImplemented

    def __hash__(self):
        return hash(self._key())

    def __str__(self):
        return _clean(_n.string(_udt.asStringRelCalCoords, self._c))

    def __neg__(self):
        return _wrap(RelCalCoords, _udt.negateRelCalCoords(self._c))


# Dates on a calendar --------------------------------------------------------------------------------------------


def _calendar_text(function, value):
    """Format a date without the "UTC" or "Universal" from the C library, since it has no time zone"""
    return re.sub(" (UTC|Universal)(?= |$)", "", _n.string(function, value))


def _calendar_name(calendar):
    calendar %= E9  # Without the marker for a day next to a change of calendar
    try:
        return Calendar(calendar)
    except ValueError:
        return calendar


@_ordering("DateCoords")
class DateCoords(_Value, _YearFields):
    """A date on a calendar"""
    __slots__ = ()
    _struct, _status = _n.Date, "dateInit"

    def __new__(cls, year, month, day, *, calendar=Calendar.GREGORIAN):
        return _wrap(cls, _udt.createDateCoords(*_date(year, month, day), _calendar(calendar)))

    @classmethod
    def from_day_of_year(cls, year, day_of_year, *, calendar=Calendar.GREGORIAN):
        return _wrap(cls, _udt.createDateCoordsFromDayOfYear(
            *_split_year(year), _limit(day_of_year, 0, 1000), _calendar(calendar)))

    @classmethod
    def from_weekday_rule(cls, year, month, week, weekday, *, after=1, calendar=Calendar.GREGORIAN):
        """Find a date such as the 4th Thursday in November.

        week is 1 to 5, or LAST.  weekday is a Weekday, or 0 for Sunday to 6 for Saturday.
        after is the earliest day of the month to consider."""
        return _wrap(cls, _udt.createDateCoordsFromWeekdayRule(
            *_split_year(year), _byte(month), _byte(after), _byte(week), _byte(weekday), _calendar(calendar)))

    @classmethod
    def from_date(cls, date):
        """Create from a datetime.date, which must be on or after 15 October 1582"""
        _check_gregorian(date)
        return cls(date.year, date.month, date.day)

    def to_date(self):
        """Convert to a datetime.date, which must be on or after 15 October 1582"""
        d = self.to_gregorian()
        if not (1582, 10, 15) <= (d.year, d.month, d.day) <= (9999, 12, 31):
            raise DatetimeError(_PYTHON_RANGE)
        return _dt.date(d.year, d.month, d.day)

    @property
    def _fields(self):
        return self._c

    @property
    def calendar(self):
        return _calendar_name(self._c.calendar)

    @property
    def day_of_week(self):
        return Weekday(_udt.dayOfTheWeek(self._c))

    @property
    def day_of_year(self):
        return _udt.dayOfYearFromDate(self._c)

    def to_calendar(self, calendar):
        """The same day on another calendar"""
        return _wrap(DateCoords, _udt.convertToCalendar(self._c, _checked_calendar(calendar)))

    def to_gregorian(self):
        return self.to_calendar(Calendar.GREGORIAN)

    def to_julian(self):
        return self.to_calendar(Calendar.JULIAN)

    def __eq__(self, other):
        return bool(_udt.isEqualDateCoords(self._c, other._c)) if isinstance(other, DateCoords) else NotImplemented

    def __hash__(self):
        # Dates on different calendars can be equal
        d = self.to_julian()
        return hash((d.year, d.month, d.day))

    def __str__(self):
        return _calendar_text(_udt.asStringDateCoords, self._c).replace(" 00:00:00.000000000 000000000", "")


_PYTHON_RANGE = ("Python's dates can only be converted from 15 October 1582 to the end of 9999, since they use the "
                 "Gregorian calendar for all dates")


def _check_gregorian(date):
    if (date.year, date.month, date.day) < (1582, 10, 15):
        raise DatetimeError(_PYTHON_RANGE)


def _checked_calendar(calendar):
    value = _calendar(calendar)
    if not _udt.isValidCalendar(value):
        _raise(ErrorCode.CALENDAR)
    return value


@_ordering("CalCoords")
class CalCoords(_Value, _YearFields):
    """A date and time on a calendar, with no time zone"""
    __slots__ = ()
    _struct, _status = _n.Cal, "ccInit"

    def __new__(cls, year, month, day, hour=0, minute=0, second=0, nanosecond=0, attosecond=0, *,
                calendar=Calendar.GREGORIAN):
        return _wrap(cls, _udt.createCalCoords(
            *_date(year, month, day), *_time(hour, minute, second, nanosecond, attosecond), _calendar(calendar)))

    @classmethod
    def from_date(cls, date, hour=0, minute=0, second=0, nanosecond=0, attosecond=0):
        """Create from a DateCoords and a time"""
        if not isinstance(date, DateCoords):
            raise TypeError("The date must be a DateCoords")
        return cls(date.year, date.month, date.day, hour, minute, second, nanosecond, attosecond,
                   calendar=date.calendar)

    @property
    def _fields(self):
        return self._c.date

    @property
    def date(self):
        return _wrap(DateCoords, _n.Date.from_buffer_copy(self._c.date))

    @property
    def hour(self):
        return self._c.time.hour

    @property
    def minute(self):
        return self._c.time.minute

    @property
    def second(self):
        return self._c.time.second

    @property
    def nanosecond(self):
        return self._c.time.nanosecond

    @property
    def attosecond(self):
        return self._c.time.attosecond

    @property
    def calendar(self):
        return _calendar_name(self._c.date.calendar)

    def to_calendar(self, calendar):
        """The same date and time on another calendar"""
        return _wrap(CalCoords, _udt.convertCalToCalendar(self._c, _checked_calendar(calendar)))

    def to_gregorian(self):
        return self.to_calendar(Calendar.GREGORIAN)

    def to_julian(self):
        return self.to_calendar(Calendar.JULIAN)

    def __eq__(self, other):
        return bool(_udt.isEqualCalCoords(self._c, other._c)) if isinstance(other, CalCoords) else NotImplemented

    def __hash__(self):
        return hash((self.date, self.hour, self.minute, self.second, self.nanosecond, self.attosecond))

    def __str__(self):
        return _calendar_text(_udt.asStringCalCoords, self._c)

    def __add__(self, other):
        if isinstance(other, RelCalCoords):
            return _wrap(CalCoords, _udt.addRelCalToCalCoords(self._c, other._c))
        if isinstance(other, UTCOffset):
            return _wrap(CalCoords, _loc.offsetCalCoords(self._c, other._c))
        return NotImplemented

    __radd__ = __add__

    def __sub__(self, other):
        if isinstance(other, CalCoords):
            return _wrap(RelCalCoords, _udt.diffCalCoords(self._c, other._c))
        if isinstance(other, RelCalCoords):
            return _wrap(CalCoords, _udt.subtractRelCalFromCalCoords(self._c, other._c))
        return NotImplemented


class UTCOffset(_Value):
    """The difference between two frames of reference.

    kind is "u-s" for universal to standard time, "s-w" for standard to wall time, "u-w" for universal to wall time,
    or one of these in the opposite direction, such as "s-u"."""
    __slots__ = ()
    _struct, _status = _n.Offset, "uOffInit"

    @staticmethod
    def _error(code):
        raise DatetimeError(_n.report(_loc.reportUTCOffsetConstructionError, code))

    def __new__(cls, hours=0, minutes=0, seconds=0, hundredths=0, *, kind="u-s"):
        parts = [operator.index(part) for part in (hours, minutes, seconds, hundredths)]
        negative = any(part < 0 for part in parts)
        if negative and any(part > 0 for part in parts):
            raise DatetimeError("The parts of a UTCOffset cannot have different signs")
        hours, minutes, seconds, hundredths = map(abs, parts)
        return _wrap(cls, _loc.createUTCOffset(negative, _byte(hours // 24), hours % 24, _byte(minutes),
                                               _byte(seconds), _byte(hundredths), _zone(kind)))

    @property
    def kind(self):
        return str(self).split(" ")[-1]

    def total_seconds(self):
        """The offset in seconds"""
        c = self._c
        total = ((c.days * 24 + c.hours) * 60 + c.minutes) * 60 + c.seconds + c.hundredths / 100
        return -total if c.isNegative else total

    def __str__(self):
        return _loc.asStringUTCOffset(self._c).decode("ascii")

    def __eq__(self, other):
        return str(self) == str(other) if isinstance(other, UTCOffset) else NotImplemented

    def __hash__(self):
        return hash(str(self))

    def __add__(self, other):
        if isinstance(other, UTCOffset):
            return _wrap(UTCOffset, _loc.addUTCOffsets(self._c, other._c))
        return NotImplemented

    def __sub__(self, other):
        if isinstance(other, UTCOffset):
            return _wrap(UTCOffset, _loc.subtractUTCOffsets(self._c, other._c))
        return NotImplemented

    def __neg__(self):
        return _wrap(UTCOffset, _loc.negateUTCOffset(self._c))


# Uncertain numbers ----------------------------------------------------------------------------------------------


def _uncertain(value):
    """Convert a number to an UncertainFloat, or return None"""
    if isinstance(value, UncertainFloat):
        return value
    return UncertainFloat(value) if isinstance(value, (int, float)) else None


@_uncertain_comparisons(_udt, "UncertainDoubles")
class UncertainFloat(_Value):
    """A number with an uncertainty.

    precision is the unit, such as 0.1, and uncertainty is a number of those units.  If neither is given, an integer
    is exact, and any other number has the uncertainty of a floating point number, about 16 digits."""
    __slots__ = ()
    _struct = _n.Uncertain

    def __new__(cls, value, *, precision=0.0, uncertainty=0.0):
        if isinstance(value, UncertainFloat):
            return value
        return cls._make(_udt.createUncertainDouble(_finite(value), _finite(precision), _finite(uncertainty)))

    @classmethod
    def _make(cls, value):
        return _store(cls, value)

    @classmethod
    def from_bytes(cls, data):
        if len(data) != ctypes.sizeof(cls._struct):
            raise ValueError("A saved UncertainFloat has 24 bytes, not %d" % len(data))
        return cls._make(cls._struct.from_buffer_copy(data))

    @property
    def value(self):
        return self._c.value

    @property
    def precision(self):
        return self._c.precision

    @property
    def uncertainty(self):
        """The uncertainty, in units of the precision"""
        return self._c.uncertainty

    @property
    def error(self):
        """The uncertainty as a number: precision * uncertainty"""
        return self._c.precision * self._c.uncertainty

    def _pair(self, other):
        other = _uncertain(other)
        return None if other is None else (self._c, other._c)

    def __hash__(self):
        return hash(self.value)

    def __float__(self):
        return self.value

    def __str__(self):
        return _clean(_udt.asStringUncertainDouble(self._c).decode("ascii"))

    def __neg__(self):
        return self._make(_udt.negateUncertainDouble(self._c))

    def __abs__(self):
        return -self if self.value < 0 else self


def _arithmetic(name):
    function = getattr(_udt, name)

    def forward(self, other):
        pair = self._pair(other)
        return NotImplemented if pair is None else UncertainFloat._make(function(*pair))

    def reflected(self, other):
        pair = self._pair(other)
        return NotImplemented if pair is None else UncertainFloat._make(function(pair[1], pair[0]))
    return forward, reflected


UncertainFloat.__add__, UncertainFloat.__radd__ = _arithmetic("addUncertainDoubles")
UncertainFloat.__sub__, UncertainFloat.__rsub__ = _arithmetic("subtractUncertainDoubles")
UncertainFloat.__mul__, UncertainFloat.__rmul__ = _arithmetic("multiplyUncertainDoubles")
_divide, _divide_reflected = _arithmetic("divideUncertainDoubles")


def _truediv(self, other):
    if isinstance(other, (int, float, UncertainFloat)) and float(other) == 0:
        raise ZeroDivisionError("division by zero")
    return _divide(self, other)


def _rtruediv(self, other):
    if self.value == 0:
        raise ZeroDivisionError("division by zero")
    return _divide_reflected(self, other)


UncertainFloat.__truediv__, UncertainFloat.__rtruediv__ = _truediv, _rtruediv

# Dates and times ------------------------------------------------------------------------------------------------


class _Instant(_Value, _YearFields):
    """What UTCDatetime and LocalDatetime have in common"""
    __slots__ = ()

    @property
    def _fields(self):
        return self._c

    @property
    def hour(self):
        return self._c.hour

    @property
    def minute(self):
        return self._c.minute

    @property
    def second(self):
        """The second, which is 60 for a leap second"""
        return self._c.second

    @property
    def precision(self):
        return _precise(self._c.precision)

    @property
    def uncertainty(self):
        """The uncertainty, in units of the precision.  A negative number is in the next smaller unit."""
        return self._c.uncertainty

    def uncertainty_seconds(self):
        """The uncertainty in seconds"""
        return _udt.secondsUncertainty(self._c.uncertainty, self._c.precision, 0)

    @property
    def tai(self):
        """International Atomic Time: an integer number of attoseconds since the Big Bang, as the library defines it"""
        return self._c.tai.seconds * E18 + self._c.tai.attoseconds

    @property
    def sort_key(self):
        """A key to sort by midpoint.  E.g., sorted(times, key=lambda t: t.sort_key)"""
        return _sort_key(self)

    @property
    def _next_adjust(self):
        """The futureAdjust for the result of arithmetic"""
        return FutureAdjust.KEEP_INSTANT if self.future_adjust == FutureAdjust.KEEP_INSTANT else FutureAdjust.KEEP_TIME

    def __hash__(self):
        # Values that are equal always have the same ticks
        return hash(self.tai)

    def __radd__(self, other):
        return self.__add__(other)

    def round_to(self, unit, count=1):
        """The nearest start of a unit, such as Precision.HOUR, or the later one if it is halfway.  The result is exact.

        count is how many units.  E.g., round_to(Precision.MINUTE, 15) is to a quarter of an hour, and round_to(Precision.MONTH, 3) is
        to a quarter of a year.  It must divide 60 seconds or minutes, 24 hours or 12 months, and is 1 for other units.
        A local time is rounded in its time zone.  The uncertainty is not used."""
        return self._round(unit, count, 0)

    def round_down(self, unit, count=1):
        """The start of the unit that this is in, such as midnight for Precision.DAY.  See round_to."""
        return self._round(unit, count, 1)

    def round_up(self, unit, count=1):
        """The start of the next unit, unless this is the start of one.  See round_to."""
        return self._round(unit, count, 2)

    def probability_before(self, other):
        """The probability that this is before another time, from 0 to 1.

        Every time in a range is equally likely, and the two errors are separate.  They are not if both times came from the same
        clock.  If two exact times are equal, neither is before the other, so it is 0."""
        if not isinstance(other, _Instant):
            raise TypeError("Cannot compare a %s with a %s" % (type(self).__name__, type(other).__name__))
        if isinstance(self, UTCDatetime) and isinstance(other, UTCDatetime):
            return _udt.probabilityLessUTCDatetimes(self._c, other._c)
        return _loc.probabilityLessLocalDatetimes(_local_of(self), _local_of(other))

    def _utc_c(self):
        return self._c if isinstance(self, UTCDatetime) else _loc.createUTCDatetimeFromLocalDatetime(self._c)

    def to_unix(self, unit=Precision.SECOND):
        """The Unix time, which is the number of seconds since 1970 in UTC without leap seconds, as an integer that is rounded down.

        unit can be Precision.MILLISECOND, MICROSECOND or NANOSECOND, for a number of those."""
        value = _udt.unixTimeOfUTCDatetime(self._utc_c())
        return ((value.seconds * E9 + value.nanosecond) * E9 + value.attosecond) // 10**(18 + _unix_unit(unit))

    def to_julian_date(self):
        """The Julian date in UTC, as astronomers use, such as 2451545.0 for noon on 1 January 2000.  A float has room for about
        0.00004 seconds.  Subtract 2400000.5 for a modified Julian date."""
        value = _udt.julianDateOfUTCDatetime(self._utc_c())
        return value.day + value.fraction

    def to_gps(self):
        """The GPS time: the number of weeks since 6 January 1980, which does not return to 0 after 1,024, and the seconds of the week"""
        value = _udt.gpsTimeOfUTCDatetime(self._utc_c())
        return value.week, value.second + (value.nanosecond + value.attosecond / E9) / E9

    def calendar_difference(self, other):
        """This time minus another, as a RelCalCoords, such as 1 year, 2 months and 5 days.  The uncertainties are added.

        With local times, both are on the clock and the calendar of the other one."""
        if not isinstance(other, _Instant):
            raise TypeError("Cannot subtract a %s from a %s" % (type(other).__name__, type(self).__name__))
        if isinstance(self, UTCDatetime) and isinstance(other, UTCDatetime):
            return _wrap(RelCalCoords, _udt.calendarDifferenceUTCDatetimes(self._c, other._c))
        return _wrap(RelCalCoords, _loc.calendarDifferenceLocalDatetimes(_local_of(self), _local_of(other)))


def _unix_unit(unit):
    if unit not in (0, -3, -6, -9):
        raise ValueError("The unit of a Unix time must be Precision.SECOND, MILLISECOND, MICROSECOND or NANOSECOND")
    return int(unit)


def _local_of(value):
    """The structure of a LocalDatetime, or of a UTCDatetime in a zone that is the same as UTC, or None.

    A LocalDatetime must not be converted to UTC to compare it.  E.g., a whole day with 23 hours would become 24 hours."""
    if isinstance(value, LocalDatetime):
        return value._c
    return value.to_zone("Etc/UTC")._c if isinstance(value, UTCDatetime) else None


@_uncertain_comparisons(_udt, "UTCDatetimes")
class UTCDatetime(_Instant):
    """An instant in UTC, with a precision and an uncertainty.

    The date is on the Gregorian calendar, unless calendar is given.  It is always displayed on the Gregorian calendar,
    except by format."""
    __slots__ = ()
    _struct, _status = _n.UTC, "taiInit"

    def __new__(cls, year, month=1, day=1, hour=0, minute=0, second=0, nanosecond=0, attosecond=0, *,
                precision=Precision.EXACT, uncertainty=0, calendar=Calendar.GREGORIAN,
                future_adjust=FutureAdjust.KEEP_TIME):
        return _wrap(cls, _udt.createUTCDatetime(
            *_date(year, month, day), *_time(hour, minute, second, nanosecond, attosecond),
            _signed(precision), _signed(uncertainty), _calendar(calendar), _byte(future_adjust)))

    @classmethod
    def from_day_fraction(cls, year, month, day, fraction, *, precision=Precision.EXACT, uncertainty=0,
                          calendar=Calendar.GREGORIAN, future_adjust=FutureAdjust.KEEP_TIME):
        """Create from a date and a fraction of the day.  E.g., 0.75 is 18:00."""
        return _wrap(cls, _udt.createUTCDatetimeFromDayFrac(
            *_date(year, month, day), _finite(fraction), _signed(precision), _signed(uncertainty),
            _calendar(calendar), _byte(future_adjust)))

    @classmethod
    def from_second_fraction(cls, year, month, day, hour, minute, seconds, *, precision=Precision.EXACT, uncertainty=0,
                             calendar=Calendar.GREGORIAN, future_adjust=FutureAdjust.KEEP_TIME):
        """Create from a date and time, in which the seconds can have a fraction"""
        return _wrap(cls, _udt.createUTCDatetimeFromSecondFrac(
            *_date(year, month, day), _byte(hour), _byte(minute), _finite(seconds), _signed(precision),
            _signed(uncertainty), _calendar(calendar), _byte(future_adjust)))

    @classmethod
    def from_cal_coords(cls, coords, *, precision=Precision.EXACT, uncertainty=0, future_adjust=FutureAdjust.KEEP_TIME):
        """Create from a CalCoords, as a time in UTC"""
        return _wrap(cls, _udt.createUTCDatetimeFromCalCoords(
            coords._c, _signed(precision), _signed(uncertainty), _byte(future_adjust)))

    @classmethod
    def from_tai(cls, attoseconds, *, precision=Precision.EXACT, uncertainty=0, future_adjust=FutureAdjust.KEEP_TIME):
        """Create from a TAI count, as given by tai"""
        attoseconds = operator.index(attoseconds)
        if attoseconds < 0:
            _raise(ErrorCode.BEFORE_BIG_BANG)
        if attoseconds >= 2**64 * E18:
            _raise(ErrorCode.AFTER_LAST_DATE)
        return _wrap(cls, _udt.deriveUTCDatetime(_n.Ticks(*divmod(attoseconds, E18)), _signed(precision),
                                                 _signed(uncertainty), _byte(future_adjust)))

    @classmethod
    def from_unix(cls, value, unit=Precision.SECOND, *, precision=Precision.EXACT, uncertainty=0, future_adjust=FutureAdjust.KEEP_TIME):
        """Create from a Unix time, as given by to_unix.  A float is rounded to the nearest microsecond."""
        unit = _unix_unit(unit)
        second, attosecond = divmod(_attoseconds(value, 6 + unit if unit >= -6 else 0) * 10**18 // 10**(18 - unit), E18)
        return _wrap(cls, _udt.createUTCDatetimeFromUnixTime(
            _limited(second), attosecond // E9, attosecond % E9, _signed(precision), _signed(uncertainty), _byte(future_adjust)))

    @classmethod
    def from_julian_date(cls, date, fraction=None, *, precision=Precision.EXACT, uncertainty=0, future_adjust=FutureAdjust.KEEP_TIME):
        """Create from a Julian date in UTC, rounded to the nearest millisecond, since a float has room for no more.

        For more, give it in two parts, such as (2451545, 0.25), which are added and rounded to the nearest nanosecond."""
        day = math.floor(date)
        if fraction is None:
            fraction = round(float(date - day) * 86400000) / 86400000
        else:
            fraction = _finite(fraction) + float(date - day)
        return _wrap(cls, _udt.createUTCDatetimeFromJulianDate(
            _limited(day), fraction, _signed(precision), _signed(uncertainty), _byte(future_adjust)))

    @classmethod
    def from_gps(cls, week, seconds=0, *, precision=Precision.EXACT, uncertainty=0, future_adjust=FutureAdjust.KEEP_TIME):
        """Create from a GPS time, as given by to_gps.  A receiver can give a week that returned to 0, to which you must add 1,024 or
        2,048.  A float is rounded to the nearest nanosecond."""
        second, attosecond = divmod(_attoseconds(seconds, 9), E18)
        weeks, second = divmod(second, 604800)
        return _wrap(cls, _udt.createUTCDatetimeFromGPSTime(
            _limited(operator.index(week) + weeks), second, attosecond // E9, attosecond % E9, _signed(precision), _signed(uncertainty),
            _byte(future_adjust)))

    @classmethod
    def from_datetime(cls, value, *, precision=Precision.EXACT, uncertainty=0, future_adjust=FutureAdjust.KEEP_TIME):
        """Create from a datetime.datetime, which must have a time zone"""
        if value.utcoffset() is None:
            raise DatetimeError("The datetime has no time zone.  Add one, such as tzinfo=datetime.timezone.utc.")
        value = value.astimezone(_dt.timezone.utc)
        _check_gregorian(value)
        return cls(value.year, value.month, value.day, value.hour, value.minute, value.second,
                   value.microsecond * 1000, precision=precision, uncertainty=uncertainty, future_adjust=future_adjust)

    @classmethod
    def now(cls, *, precision=Precision.MICROSECOND, uncertainty=0):
        """The time of the computer's clock"""
        import time
        seconds, nanosecond = divmod(time.time_ns(), E9)
        value = _dt.datetime(1970, 1, 1) + _dt.timedelta(seconds=seconds)
        return cls(value.year, value.month, value.day, value.hour, value.minute, value.second, nanosecond,
                   precision=precision, uncertainty=uncertainty)

    def to_datetime(self):
        """Convert to a datetime.datetime in UTC, dropping the uncertainty and anything under a microsecond"""
        if not (1582, 10, 15) <= (self.year, self.month, self.day) <= (9999, 12, 31):
            raise DatetimeError(_PYTHON_RANGE)
        if self.second == 60:
            raise DatetimeError("Python's datetime cannot represent a leap second")
        return _dt.datetime(self.year, self.month, self.day, self.hour, self.minute, self.second,
                            self.nanosecond // 1000, tzinfo=_dt.timezone.utc)

    def to_zone(self, zone, *, frame=Frame.WALL, calendar=Calendar.GREGORIAN, future_adjust=None):
        """The same instant as a LocalDatetime"""
        adjust = self._next_adjust if future_adjust is None else future_adjust
        return _wrap(LocalDatetime, _loc.createLocalDatetimeFromUTCDatetime(
            self._c, _zone(zone), _byte(frame), _calendar(calendar), _byte(adjust)))

    @property
    def nanosecond(self):
        return _udt.getUTCNanosecond(self._c)

    @property
    def attosecond(self):
        return _udt.getUTCAttosecond(self._c)

    @property
    def future_adjust(self):
        """What adjust() keeps, or None if no leap second can be added before this time"""
        return FutureAdjust(self._c.futureAdjust) if self._c.futureAdjust else None

    @property
    def cal_coords(self):
        """The date and time, without the time zone"""
        return CalCoords(self.year, self.month, self.day, self.hour, self.minute, self.second, self.nanosecond,
                         self.attosecond)

    @classmethod
    def from_text(cls, text, *, future_adjust=FutureAdjust.KEEP_TIME):
        """Read a UTC time, such as "2019-03-04 10:00 ± 5 minutes", or what str() and to_iso() write.

        20190304, 2019-03-04 and 4-Mar-2019 are clear.  Avoid 03/04/2019, which is 4 March, as in the US, and 03.04.2019, which
        is 3 April, as in the UK.  Without an uncertainty, the digits are the precision: 20190304 is the whole day."""
        value = _udt.readUTCDatetime(_text(text), _byte(future_adjust))
        if value.taiInit:
            _raise_reading(value.taiInit, text)
        return _store(cls, value)

    def to_iso(self):
        """Format as ISO 8601, such as 2019-03-04T10:00:00Z, which does not include the uncertainty"""
        return _n.string(_udt.asISOUTCDatetime, self._c)

    def _round(self, unit, count, mode):
        return _wrap(UTCDatetime, _udt.roundUTCDatetime(self._c, _signed(unit), _byte(count), mode))

    def adjust(self):
        """Update a value that was saved before leap seconds were added to the library"""
        return _wrap(UTCDatetime, _udt.adjustUTCDatetime(self._c))

    def format(self, calendar):
        """Format on a calendar.  str() uses the Gregorian calendar."""
        return _clean(_n.string(_udt.asStringUTCDatetime, self._c, _checked_calendar(calendar)))

    def __str__(self):
        return self.format(Calendar.GREGORIAN)

    def _pair(self, other):
        return (self._c, other._c) if isinstance(other, UTCDatetime) else None

    def __add__(self, other):
        if isinstance(other, TAIRelDatetime):
            return _wrap(UTCDatetime, _udt.addRelToUTCDatetime(self._c, other._c, self._next_adjust))
        if isinstance(other, RelCalCoords):
            return _wrap(UTCDatetime, _udt.addRelCalToUTCDatetime(self._c, other._c, self._next_adjust))
        return NotImplemented

    def __sub__(self, other):
        if isinstance(other, TAIRelDatetime):
            return _wrap(UTCDatetime, _udt.subtractRelFromUTCDatetime(self._c, other._c, self._next_adjust))
        if isinstance(other, RelCalCoords):
            return _wrap(UTCDatetime, _udt.subtractRelCalFromUTCDatetime(self._c, other._c, self._next_adjust))
        if isinstance(other, LocalDatetime):
            return self.to_zone("Etc/UTC") - other
        pair = self._pair(other)
        return NotImplemented if pair is None else _wrap(TAIRelDatetime, _udt.diffUTCDatetimes(*pair))


def _occurrence(frame, ambiguous_standard, ambiguous_wall, before):
    if (frame == 1 and ambiguous_standard) or (frame == 2 and ambiguous_wall):
        return Occurrence.FIRST if before else Occurrence.SECOND
    return None


def _python_zone(value):
    """The name of the time zone of a datetime.datetime, if it is from zoneinfo or pytz"""
    zone = value.tzinfo
    return getattr(zone, "key", None) or getattr(zone, "zone", None)


@_uncertain_comparisons(_loc, "LocalDatetimes")
class LocalDatetime(_Instant):
    """An instant in a time zone, with a precision and an uncertainty.

    zone is a name from the IANA database, such as "America/New_York".  If the clocks went back and the time happened
    twice, occurrence says which one it is."""
    __slots__ = ()
    _struct, _status = _n.Local, "ldtInit"

    def __new__(cls, year, month=1, day=1, hour=0, minute=0, second=0, nanosecond=0, attosecond=0, *, zone,
                occurrence=None, frame=Frame.WALL, precision=Precision.EXACT, uncertainty=0,
                calendar=Calendar.GREGORIAN, future_adjust=FutureAdjust.KEEP_TIME):
        return _wrap(cls, _loc.createLocalDatetime(
            *_date(year, month, day), *_time(hour, minute, second, nanosecond, attosecond),
            _signed(precision), _signed(uncertainty), _calendar(calendar), _zone(zone), _byte(frame),
            0 if occurrence is None else _byte(occurrence), _byte(future_adjust)))

    @classmethod
    def from_datetime(cls, value, *, zone=None, precision=Precision.EXACT, uncertainty=0,
                      future_adjust=FutureAdjust.KEEP_TIME):
        """Create from a datetime.datetime.

        If the datetime has no time zone, it is a local time in zone.  If it has one, the result is the same instant
        in zone, or in the datetime's own zone if zone is not given."""
        options = dict(precision=precision, uncertainty=uncertainty, future_adjust=future_adjust)
        name = _python_zone(value)
        if value.tzinfo is not None and zone is not None and zone != name:
            return UTCDatetime.from_datetime(value, **options).to_zone(zone, future_adjust=future_adjust)
        zone = zone or name
        if zone is None:
            raise DatetimeError("Give the name of the time zone, such as zone='America/New_York'")
        _check_gregorian(value)
        return cls(value.year, value.month, value.day, value.hour, value.minute, value.second,
                   value.microsecond * 1000, zone=zone, occurrence=value.fold + 1, **options)

    @classmethod
    def now(cls, zone, *, precision=Precision.MICROSECOND, uncertainty=0):
        """The time of the computer's clock, in a time zone"""
        return UTCDatetime.now(precision=precision, uncertainty=uncertainty).to_zone(zone)

    def to_datetime(self):
        """Convert to a datetime.datetime with a zoneinfo time zone, dropping the uncertainty and anything under a
        microsecond"""
        import zoneinfo
        local = self.to_zone(self.zone, frame=Frame.WALL)
        day = local.date.to_date()
        if local.second == 60:
            raise DatetimeError("Python's datetime cannot represent a leap second")
        return _dt.datetime(day.year, day.month, day.day, local.hour, local.minute, local.second,
                            local.nanosecond // 1000, tzinfo=zoneinfo.ZoneInfo(local.zone),
                            fold=int(local.occurrence == Occurrence.SECOND))

    def to_utc(self):
        """The same instant as a UTCDatetime"""
        return _wrap(UTCDatetime, _loc.createUTCDatetimeFromLocalDatetime(self._c))

    def to_zone(self, zone, *, frame=None):
        """The same instant in another time zone"""
        return _wrap(LocalDatetime, _loc.translateLocalDatetime(
            self._c, _zone(zone), _byte(self.frame if frame is None else frame)))

    def to_frame(self, frame):
        """The same instant in another frame of reference, such as Frame.STANDARD"""
        return self.to_zone(self.zone, frame=frame)

    def to_local_cal_coords(self):
        """The same date, time and zone as a LocalCalCoordsDT"""
        return _wrap(LocalCalCoordsDT, _loc.createLocalCalCoordsDTFromLocalDatetime(self._c))

    @property
    def zone(self):
        return _loc.getLDTTimeZoneName(self._c).decode("ascii")

    @property
    def frame(self):
        return Frame(self._c.tzFields >> 16 & 3)

    @property
    def occurrence(self):
        """Which of two repeated times this is, or None if it was not repeated"""
        bits = self._c.tzFields
        return _occurrence(self.frame, bits >> 18 & 1, bits >> 19 & 1, bits >> 20 & 1)

    @property
    def future_adjust(self):
        """What adjust() keeps"""
        value = self._c.tzFields >> 21 & 3
        return FutureAdjust(value) if value else None

    @property
    def daylight_saving_minutes(self):
        """The minutes that daylight saving time adds to standard time at this instant"""
        return self._c.sToWMinutes

    @property
    def utc_offset(self):
        """The TAIRelDatetime to subtract from this local time to get UTC"""
        return _wrap(TAIRelDatetime, _loc.utcOffsetOfLocalDatetime(self._c))

    @property
    def nanosecond(self):
        return _loc.getLDTNanoSecond(self._c)

    @property
    def attosecond(self):
        return _loc.getLDTAttosecond(self._c)

    @property
    def calendar(self):
        return _calendar_name(self._c.calendar)

    @property
    def cal_coords(self):
        """The date and time, without the time zone"""
        return _wrap(CalCoords, _n.Cal.from_buffer_copy(self.to_local_cal_coords()._c.cc))

    @property
    def date(self):
        return self.cal_coords.date

    @classmethod
    def from_text(cls, text, zone=None, *, future_adjust=FutureAdjust.KEEP_TIME):
        """Read a local time, such as "2019-03-04 10:00 America/New_York ± 5 minutes", or what str() and to_iso() write.

        zone is for text that has no time zone.  If that text has an offset from UTC, or is in UTC, it is converted to zone.
        See UTCDatetime.from_text for the forms of dates."""
        value = _loc.readLocalDatetime(_text(text), b"" if zone is None else _zone(zone), _byte(future_adjust))
        if value.ldtInit == ErrorCode.ZONE and zone is None:
            raise DatetimeError("%r does not have a time zone that is known.  Add one, such as America/New_York, or give zone."
                                % (text,), ErrorCode.ZONE)
        if value.ldtInit:
            _raise_reading(value.ldtInit, text)
        return _store(cls, value)

    def to_iso(self):
        """Format as ISO 8601, such as 2019-03-04T10:00:00-05:00, which does not include the time zone or the uncertainty"""
        return _n.string(_loc.asISOLocalDatetime, self._c)

    def next_clock_change(self):
        """The first instant after the clocks next change in this time zone, or None if there is no later change"""
        value = _loc.nextClockChange(self._c)
        return None if value.ldtInit == ErrorCode.AFTER_LAST_DATE else _wrap(LocalDatetime, value)

    def previous_clock_change(self):
        """The first instant after the clocks last changed before this time, or None if there is no earlier change"""
        value = _loc.previousClockChange(self._c)
        return None if value.ldtInit == ErrorCode.BEFORE_BIG_BANG else _wrap(LocalDatetime, value)

    def _round(self, unit, count, mode):
        return _wrap(LocalDatetime, _loc.roundLocalDatetime(self._c, _signed(unit), _byte(count), mode))

    @property
    def zone_abbreviation(self):
        """What the clocks of this time zone are called at this time, such as EST, or EDT in summer.  Different places can use the same
        one, and some have only numbers, such as +03, so use zone to identify a place."""
        buffer = ctypes.create_string_buffer(20)
        return _loc.getTimeZoneAbbreviation(self._c, buffer).decode("ascii")

    def adjust(self):
        """Update a value that was saved before the leap seconds or time zones in the library were changed"""
        return _wrap(LocalDatetime, _loc.adjustLocalDatetime(self._c))

    def __str__(self):
        return _clean(_n.string(_loc.asStringLocalDatetime, self._c))

    def _pair(self, other):
        other = _local_of(other)
        return None if other is None else (self._c, other)

    def __add__(self, other):
        if isinstance(other, TAIRelDatetime):
            return _wrap(LocalDatetime, _loc.addRelToLocalDatetime(self._c, other._c, self._next_adjust))
        if isinstance(other, RelCalCoords):
            return _wrap(LocalDatetime, _loc.addRelCalToLocalDatetime(self._c, other._c, self._next_adjust))
        return NotImplemented

    def __sub__(self, other):
        if isinstance(other, TAIRelDatetime):
            return _wrap(LocalDatetime, _loc.subtractRelFromLocalDatetime(self._c, other._c, self._next_adjust))
        if isinstance(other, RelCalCoords):
            return _wrap(LocalDatetime, _loc.subtractRelCalFromLocalDatetime(self._c, other._c, self._next_adjust))
        pair = self._pair(other)
        return NotImplemented if pair is None else _wrap(TAIRelDatetime, _loc.diffLocalDatetimes(*pair))


@_ordering("LocalCalCoordsDT")
class LocalCalCoordsDT(_Value, _YearFields):
    """A date and time in a time zone, without a precision.  LocalDatetime is better for most purposes."""
    __slots__ = ()
    _struct, _status = _n.LocalCal, "lccInit"

    def __new__(cls, year, month=1, day=1, hour=0, minute=0, second=0, nanosecond=0, attosecond=0, *, zone,
                occurrence=None, frame=Frame.WALL, calendar=Calendar.GREGORIAN, future_adjust=FutureAdjust.KEEP_TIME):
        return cls.from_cal_coords(CalCoords(year, month, day, hour, minute, second, nanosecond, attosecond,
                                             calendar=calendar),
                                   zone=zone, occurrence=occurrence, frame=frame, future_adjust=future_adjust)

    @classmethod
    def from_cal_coords(cls, coords, *, zone, occurrence=None, frame=Frame.WALL, future_adjust=FutureAdjust.KEEP_TIME):
        """Create from a CalCoords, as a local time in a time zone"""
        return _wrap(cls, _loc.createLocalCalCoordsDTFromCalCoords(
            coords._c, _zone(zone), _byte(frame), 0 if occurrence is None else _byte(occurrence), _byte(future_adjust)))

    def to_local_datetime(self, *, precision=Precision.EXACT, uncertainty=0):
        return _wrap(LocalDatetime, _loc.createLocalDatetimeFromLocalCalCoordsDT(
            self._c, _signed(precision), _signed(uncertainty)))

    def to_utc(self, *, precision=Precision.EXACT, uncertainty=0):
        return _wrap(UTCDatetime, _loc.createUTCDatetimeFromLocalCalCoordsDT(
            self._c, _signed(precision), _signed(uncertainty)))

    def to_zone(self, zone, *, frame=None):
        """The same instant in another time zone"""
        return _wrap(LocalCalCoordsDT, _loc.translateLocalCalCoordsDT(
            self._c, _zone(zone), _byte(self.frame if frame is None else frame)))

    def to_frame(self, frame):
        """The same instant in another frame of reference, such as Frame.STANDARD"""
        return self.to_zone(self.zone, frame=frame)

    @property
    def cal_coords(self):
        """The date and time, without the time zone"""
        return _wrap(CalCoords, _n.Cal.from_buffer_copy(self._c.cc))

    @property
    def _fields(self):
        return self._c.cc.date

    @property
    def hour(self):
        return self._c.cc.time.hour

    @property
    def minute(self):
        return self._c.cc.time.minute

    @property
    def second(self):
        return self._c.cc.time.second

    @property
    def nanosecond(self):
        return self._c.cc.time.nanosecond

    @property
    def attosecond(self):
        return self._c.cc.time.attosecond

    @property
    def calendar(self):
        return _calendar_name(self._c.cc.date.calendar)

    @property
    def zone(self):
        return self._c.timezone.decode("ascii")

    @property
    def frame(self):
        return Frame(self._c.frame)

    @property
    def occurrence(self):
        """Which of two repeated times this is, or None if it was not repeated"""
        c = self._c
        return _occurrence(c.frame, c.ambigS == 1, c.ambigW == 1, c.beforeFlag == 1)

    @property
    def daylight_saving_minutes(self):
        """The minutes that daylight saving time adds to standard time at this instant"""
        return self._c.sToWMinutes

    @property
    def _next_adjust(self):
        return FutureAdjust.KEEP_INSTANT if self._c.futureAdjust == 2 else FutureAdjust.KEEP_TIME

    def __eq__(self, other):
        if not isinstance(other, LocalCalCoordsDT):
            return NotImplemented
        return bool(_loc.isEqualLocalCalCoordsDT(self._c, other._c))

    def __hash__(self):
        return hash(self.to_utc().tai)

    def __str__(self):
        return _clean(_n.string(_loc.asStringLocalCalCoordsDT, self._c))

    def __add__(self, other):
        if isinstance(other, TAIRelDatetime):
            return _wrap(LocalCalCoordsDT, _loc.addRelToLocalCalCoordsDT(self._c, other._c, self._next_adjust))
        if isinstance(other, RelCalCoords):
            return _wrap(LocalCalCoordsDT, _loc.addRelCalToLocalCalCoordsDT(self._c, other._c, self._next_adjust))
        return NotImplemented

    __radd__ = __add__

    def __sub__(self, other):
        if isinstance(other, LocalCalCoordsDT):
            return _wrap(TAIRelDatetime, _loc.diffLocalCalCoordsDTs(self._c, other._c))
        if isinstance(other, TAIRelDatetime):
            return _wrap(LocalCalCoordsDT, _loc.subtractRelFromLocalCalCoordsDT(self._c, other._c, self._next_adjust))
        if isinstance(other, RelCalCoords):
            return _wrap(LocalCalCoordsDT, _loc.subtractRelCalFromLocalCalCoordsDT(
                self._c, other._c, self._next_adjust))
        return NotImplemented


def time_zones(*, older_names=False):
    """The names of the time zones, in order.  older_names adds names such as US/Eastern, which can also be used."""
    names, zone = [], 0
    while True:
        name = _loc.getTimeZoneName(zone, 0).decode("ascii")
        if not name:
            return sorted(names)
        index = 0
        while name and (older_names or index == 0):
            names.append(name)
            index += 1
            name = _loc.getTimeZoneName(zone, index).decode("ascii")
        zone += 1


def common_range(*times):
    """The earliest and latest times that are possible for all of several uncertain times, or None if they do not agree.

    E.g., 10:00 ± 10 minutes and 10:15 ± 10 minutes have 10:05 to 10:10 in common.  The results are exact, and are in the time zone of
    the first one.  With one time, they are the ends of its range."""
    if not times or not all(isinstance(t, _Instant) for t in times):
        raise TypeError("common_range needs one or more UTCDatetimes or LocalDatetimes")
    cls = UTCDatetime if all(isinstance(t, UTCDatetime) for t in times) else LocalDatetime
    values = [t._c if cls is UTCDatetime else _local_of(t) for t in times]
    function = _udt.commonRangeUTCDatetimes if cls is UTCDatetime else _loc.commonRangeLocalDatetimes
    earliest, latest = cls._struct(), cls._struct()
    if not function((cls._struct * len(values))(*values), len(values), ctypes.byref(earliest), ctypes.byref(latest)):
        return None
    result = _wrap(cls, earliest), _wrap(cls, latest)
    return tuple(t.to_utc() for t in result) if cls is LocalDatetime and isinstance(times[0], UTCDatetime) else result


# What the C library has.  Saved times may need adjust() after any of these changes.
library_version = _udt.getLibraryVersion().decode("ascii")
time_zone_version = _loc.getTimeZoneDataVersion().decode("ascii")
last_leap_second = _wrap(DateCoords, _udt.getLastLeapSecond())


# The compiled extension ------------------------------------------------------------------------------------------------


def _accelerate():
    """Replace the most used functions with compiled ones, which call these for anything unusual"""
    compiled = _n.compiled
    classes = [UTCDatetime, LocalDatetime, TAIRelDatetime, RelCalCoords, DateCoords, CalCoords, LocalCalCoordsDT, UTCOffset,
               UncertainFloat]
    compiled.setup(_n.addresses(), classes, [_precise(value) for value in range(-128, 128)])

    def function(cls, name, compiled_name):
        setattr(cls, name, compiled.function(compiled_name, getattr(cls, name)))

    for cls, name in zip(classes, ("newUTC", "newLocal", "newRel", "newRelCal", "newDate", "newCal")):
        cls.__new__ = staticmethod(compiled.function(name, cls.__new__))
    for cls in (UTCDatetime, LocalDatetime, TAIRelDatetime, CalCoords):
        function(cls, "__add__", "add")
        function(cls, "__sub__", "subtract")
    for cls in (UTCDatetime, LocalDatetime):
        function(cls, "__radd__", "reflectedAdd")
        function(cls, "__hash__", "hash")
        function(cls, "to_zone", "toZone")
        for name, c_name, _ in _COMPARISONS:
            function(cls, name, c_name)
        for name, c_name in (("__eq__", "isEqualRange"), ("__ne__", "isNotEqualRange"), ("__lt__", "mustBeLess"),
                             ("__le__", "mustBeLessOrEqual"), ("__gt__", "mustBeGreater"), ("__ge__", "mustBeGreaterOrEqual")):
            function(cls, name, c_name)
        names = ["year", "month", "day", "hour", "minute", "second", "nanosecond", "attosecond", "precision", "uncertainty"]
        for name in names + ["zone"] * (cls is LocalDatetime):
            original = next(vars(parent)[name] for parent in cls.__mro__ if name in vars(parent))
            setattr(cls, name, compiled.property(name, original))
    for cls in (UTCDatetime, LocalDatetime, TAIRelDatetime):
        function(cls, "__str__", "text")
    function(LocalDatetime, "to_utc", "toUTC")
    function(TAIRelDatetime, "__neg__", "negate")
    function(TAIRelDatetime, "__mul__", "multiply")
    function(TAIRelDatetime, "__rmul__", "multiply")
    function(TAIRelDatetime, "total_seconds", "totalSeconds")
    for name, compiled_name in (("__lt__", "relLess"), ("__le__", "relLessOrEqual"), ("__gt__", "relGreater"),
                                ("__ge__", "relGreaterOrEqual")):
        function(TAIRelDatetime, name, compiled_name)


if _n.compiled:
    _accelerate()
