"""NumPy arrays of dates, times and lengths of time.  They work like single values, but on every element at once.

This needs NumPy, which the rest of the package does not use.  See MANUAL.md, chapter 15."""
import itertools
import os
from concurrent.futures import ThreadPoolExecutor

try:
    import numpy as np
except ImportError as _error:
    raise ImportError("ultimate_datetime.arrays needs NumPy.  Install it with: python -m pip install numpy") from _error

from . import _core, _native as _n
from ._core import (Calendar, DateRangeError, DatetimeError, EndOfMonth, Frame, FutureAdjust, LocalDatetime, Precision, RelCalCoords,
                    TAIRelDatetime, UncertainFloat, UTCDatetime)
from ._native import E9, E18, loc as _loc, udt as _udt

__all__ = ["LocalDatetimeArray", "RelCalCoordsArray", "TAIRelDatetimeArray", "UTCDatetimeArray"]

# Calling the C library ------------------------------------------------------------------------------------------


def _count_threads():
    """The number of threads for large arrays: ULTIMATE_DATETIME_THREADS, or one for each processor up to 8"""
    setting = os.environ.get("ULTIMATE_DATETIME_THREADS")
    if setting:
        if not setting.isdigit() or int(setting) == 0:
            raise ImportError("ULTIMATE_DATETIME_THREADS must be a number, such as 1")
        return int(setting)
    available = len(os.sched_getaffinity(0)) if hasattr(os, "sched_getaffinity") else os.cpu_count() or 1
    return min(available, 8)


_THREADS = _count_threads()
_PART = 10000  # The fewest elements that are worth a thread


def _apply(library, name, *arguments):
    """Call a C function for each element of the arguments, which are arrays, and return an array of the results"""
    function = getattr(library, name)
    shape = np.broadcast_shapes((1,), *(np.shape(argument) for argument in arguments))
    size, columns = int(np.prod(shape)), []
    for argument, kind in zip(arguments, function.argtypes):
        argument = np.asarray(argument)
        if kind is not _n.text:
            argument = argument.astype(np.dtype(kind), copy=False)
        if argument.size != 1:
            argument = np.broadcast_to(argument, shape)
        columns.append(np.require(argument, None, ["C", "A"]).reshape(-1))
    if _n.compiled:
        result = np.zeros(size, np.dtype(function.restype))
        threads = min(_THREADS, size // _PART)
        if threads > 1:
            ends = [size * i // threads for i in range(threads + 1)]
            with ThreadPoolExecutor(threads) as pool:
                list(pool.map(lambda start, end: _n.compiled.loop(
                    name, result[start:end], *(column if len(column) == 1 else column[start:end] for column in columns)), ends, ends[1:]))
        else:
            _n.compiled.loop(name, result, *columns)
    else:
        result = _loop(function, size, columns)
    return result.reshape(shape)


def _loop(function, size, columns):
    """The same as the loop function of the compiled extension"""
    values = []
    for column, kind in zip(columns, function.argtypes):
        column_values = (kind * len(column)).from_buffer_copy(column) if column.dtype.names else column.tolist()
        values.append(itertools.repeat(column_values[0], size) if len(column) == 1 else column_values)
    results, dtype = [function(*row) for row in zip(*values)], np.dtype(function.restype)
    if dtype.names:
        return np.frombuffer((function.restype * size)(*results), dtype).copy() if size else np.zeros(0, dtype)
    return np.array(results, dtype)


def _raise_at(error, bad):
    """Raise an error that says which elements it is about"""
    positions = np.flatnonzero(bad)
    more = "" if len(positions) == 1 else " (and %d more)" % (len(positions) - 1)
    error.args = ("Element %d%s: %s" % (positions[0], more, error),)
    error.positions = positions
    raise error


def _check(cls, data):
    """Create an array from C structures, or raise an exception if any are not valid"""
    codes = data[cls._scalar._status]
    if codes.any():
        first = int(codes.reshape(-1)[np.flatnonzero(codes)[0]])
        try:
            cls._scalar._error(first)
        except DatetimeError as error:
            problem = error
        _raise_at(problem, codes)
    return _create(cls, data)


def _create(cls, data):
    result = object.__new__(cls)
    data.flags.writeable = False
    object.__setattr__(result, "data", data)
    return result


# Arguments ------------------------------------------------------------------------------------------------------

_LARGE = 2**62  # Never valid, except as the nanoseconds or attoseconds of a length


def _integers(value):
    """Convert to an array of 64-bit integers.  Any that are larger than _LARGE become _LARGE."""
    array = np.asarray(value)
    if array.dtype.kind == "O":  # Such as Python integers that are too large for NumPy
        numbers = [max(-_LARGE, min(_LARGE, _core.operator.index(number))) for number in array.reshape(-1)]
        return np.array(numbers, np.int64).reshape(array.shape)
    if array.size == 0 and array.dtype.kind == "f":
        return array.astype(np.int64)  # An empty list
    if array.dtype.kind not in "iub":
        raise TypeError("These must be integers, not %s" % array.dtype)
    if array.dtype == np.uint64:
        array = np.minimum(array, np.uint64(_LARGE))
    return np.clip(array.astype(np.int64, copy=False), -_LARGE, _LARGE)


def _floats(value):
    array = np.asarray(value)
    if array.dtype.kind not in "iubfO":
        raise TypeError("These must be numbers, not %s" % array.dtype)
    array = array.astype(np.float64, copy=False)
    if not np.isfinite(array).all():
        _raise_at(DatetimeError("The number must be finite"), ~np.isfinite(array))
    return array


# The following match the functions with the same names in _core.py


def _byte(value):
    value = _integers(value)
    return np.where((value >= 0) & (value < 255), value, 255)


def _signed(value):
    return np.clip(_integers(value), -128, 127)


def _calendar(value):
    value = _integers(value)
    return np.where((value >= 0) & (value < E9), value, 3)


def _date(year, month, day):
    year = _integers(year)
    size, sign = np.abs(year), np.sign(year)
    return np.clip(sign * (size // E9), -128, 127), sign * (size % E9), _byte(month), _byte(day)


def _fraction(value):
    value = _integers(value)
    return np.where((value >= 0) & (value < E9), value, E9)


def _time(hour, minute, second, nanosecond, attosecond):
    return _byte(hour), _byte(minute), _byte(second), _fraction(nanosecond), _fraction(attosecond)


def _zone(zone):
    """Convert names of time zones to an array of bytes, with a zero at the end of each"""
    if isinstance(zone, str):
        zone = _core._zone(zone)
        return np.array(zone, "S%d" % (len(zone) + 1))
    array = np.asarray(zone)
    if array.dtype.kind == "O" and all(isinstance(name, str) for name in array.reshape(-1)):
        array = array.astype(str)
    if array.dtype.kind != "U" and array.size:
        raise TypeError("The time zones must be strings, such as 'America/New_York'")
    width = "S%d" % (array.dtype.itemsize // 4 + 1)
    try:
        return array.astype(width)
    except UnicodeEncodeError:
        names = [name.encode("ascii", "replace") for name in array.reshape(-1).tolist()]
        return np.array(names, width).reshape(array.shape)


# NumPy's dates --------------------------------------------------------------------------------------------------

_SECONDS = {"W": 604800, "D": 86400, "h": 3600, "m": 60, "s": 1}  # In each unit
_DIGITS = {"ms": 3, "us": 6, "ns": 9, "ps": 12, "fs": 15, "as": 18}  # After the decimal point


def _from_numpy(values, kind):
    """The unit and integers of an array of datetime64 (M) or timedelta64 (m)"""
    name = {"M": "datetime64", "m": "timedelta64"}[kind]
    values = np.asarray(values)
    if values.dtype.kind != kind:
        raise TypeError("This must be an array of %s, not %s" % (name, values.dtype))
    if np.isnat(values).any():
        _raise_at(DatetimeError("NaT is not a date or time.  Remove it first, with values[~np.isnat(values)]."), np.isnat(values))
    unit, count = np.datetime_data(values.dtype)
    integers = values.astype(np.int64)
    if count != 1:
        bad = np.abs(integers) > (2**63 - 1) // count
        if bad.any():
            _raise_at(DateRangeError("This %s is too large" % name), bad)
        integers = integers * count
    return unit, integers


def _split(unit, integers):
    """Convert integers in a unit to seconds, nanoseconds and attoseconds.  Only the seconds can be negative."""
    if unit in _SECONDS:
        bad = np.abs(integers) > (2**63 - 1) // _SECONDS[unit]
        if bad.any():
            _raise_at(DateRangeError("This is too large"), bad)
        return integers * _SECONDS[unit], 0, 0
    if unit not in _DIGITS:
        raise DatetimeError("The unit %s does not have a fixed length" % unit)
    seconds, rest = np.divmod(integers, 10**_DIGITS[unit])
    rest = rest * 10**(18 - _DIGITS[unit])
    return seconds, rest // E9, rest % E9


def _join(unit, seconds, attoseconds, name):
    """The opposite of _split, for seconds that can be negative.  Drops anything smaller than the unit."""
    if unit in _SECONDS:
        return seconds // _SECONDS[unit]
    if unit not in _DIGITS:
        raise ValueError("The unit must be one of: " + ", ".join([*_SECONDS, *_DIGITS]))
    each = 10**_DIGITS[unit]
    bad = (seconds >= 2**63 // each) | (seconds < -(2**63 // each))
    if bad.any():
        _raise_at(DateRangeError("This is out of the range of %s[%s].  Use a larger unit, such as s." % (name, unit)), bad)
    return seconds * each + attoseconds // 10**(18 - _DIGITS[unit])


_FIRST_DAY = np.datetime64("1582-10-15", "D")


def _date_from_numpy(values):
    """The arguments of a constructor, from year to attosecond"""
    unit, integers = _from_numpy(values, "M")
    if unit in ("Y", "M", "W", "D"):
        if (np.abs(integers) > 10**14).any():
            _raise_at(DateRangeError("The date is after the year 99,999,999,999 or before the Big Bang"), np.abs(integers) > 10**14)
        days, second, nanosecond, attosecond = integers.astype("M8[%s]" % unit).astype("M8[D]"), 0, 0, 0
    else:
        seconds, nanosecond, attosecond = _split(unit, integers)
        day, second = np.divmod(seconds, 86400)
        days = day.astype("M8[D]")
    if (days < _FIRST_DAY).any():
        _raise_at(DatetimeError(_core._PYTHON_RANGE.replace("Python", "NumPy").replace(" to the end of 9999", "")), days < _FIRST_DAY)
    years, months = days.astype("M8[Y]"), days.astype("M8[M]")
    return (years.astype(np.int64) + 1970, (months - years.astype("M8[M]")).astype(np.int64) + 1,
            (days - months.astype("M8[D]")).astype(np.int64) + 1, second // 3600, second // 60 % 60, second % 60, nanosecond, attosecond)


# The arrays -----------------------------------------------------------------------------------------------------


def _lift(value):
    """Convert a single value to an array.  Returns None for anything else that is not one of these arrays."""
    if isinstance(value, _Array):
        return value
    for cls in _CLASSES:
        if isinstance(value, cls._scalar):
            return _create(cls, np.frombuffer(value.to_bytes(), cls._dtype).copy())
    return None


def _operation(method):
    """Convert the other value to an array first"""
    def operation(self, other):
        other = _lift(other)
        return NotImplemented if other is None else method(self, other)
    operation.__name__, operation.__doc__ = method.__name__, method.__doc__
    return operation


class _Array:
    """An array of C structures that does not change"""
    __slots__ = ("data",)
    __array_ufunc__ = None  # NumPy arrays let these classes do any arithmetic with them

    def __setattr__(self, name, value):
        raise AttributeError("A %s cannot be changed.  Create a new one instead." % type(self).__name__)

    def __delattr__(self, name):
        raise AttributeError("A %s cannot be changed.  Create a new one instead." % type(self).__name__)

    @classmethod
    def from_values(cls, values):
        """Create from a list, or anything else that has single values of the same type"""
        values = list(values)
        for position, value in enumerate(values):
            if not isinstance(value, cls._scalar):
                raise TypeError("Element %d is a %s, not a %s" % (position, type(value).__name__, cls._scalar.__name__))
        return _create(cls, np.frombuffer(bytearray(b"".join(value.to_bytes() for value in values)), cls._dtype).copy())

    @classmethod
    def from_data(cls, data):
        """Create from an array like data, such as one that was saved with numpy.save on the same kind of computer"""
        data = np.asarray(data)
        if data.dtype != cls._dtype:
            raise TypeError("This is not the data of a %s" % cls.__name__)
        return _check(cls, np.array(data, order="C", ndmin=1))

    def __reduce__(self):
        return (_load, (type(self), np.asarray(self.data)))

    @property
    def shape(self):
        return self.data.shape

    @property
    def size(self):
        return self.data.size

    def reshape(self, *shape):
        return _create(type(self), np.atleast_1d(self.data.reshape(*shape)))

    def __len__(self):
        return len(self.data)

    def _value(self, data):
        return _core._store(self._scalar, self._scalar._struct.from_buffer_copy(data))

    def __getitem__(self, index):
        """A single value, or an array if index is a slice, an array of positions or an array of true and false"""
        result = self.data[index]
        return self._value(result.tobytes()) if isinstance(result, np.void) else _create(type(self), result.view())

    def __iter__(self):
        return (self[i] for i in range(len(self)))

    def to_strings(self):
        """An array of the text of each value"""
        flat = self.reshape(-1)
        return np.array([str(value) for value in flat], dtype=str).reshape(self.shape)

    def __repr__(self):
        flat, name = self.reshape(-1), type(self).__name__
        texts = list(map(str, flat)) if self.size <= 6 else [*map(str, flat[:3]), "...", *map(str, flat[-3:])]
        size = str(self.size) if self.data.ndim == 1 else " x ".join(map(str, self.shape))
        return "<%s of %s%s>" % (name, size, "".join("\n " + text for text in texts))

    def _field(self, name):
        # 64 bits, so that arithmetic with the fields does not overflow
        return self.data[name].astype(np.int64)

    @property
    def precision(self):
        return self._field("precision")

    @property
    def uncertainty(self):
        """The uncertainty of each value, in units of the precision.  A negative number is in the next smaller unit."""
        return self._field("uncertainty")

    def _uncertainty_seconds(self, relative):
        return _apply(_udt, "secondsUncertainty", self.data["uncertainty"], self.data["precision"], relative)


def _load(cls, data):
    return cls.from_data(data)


def _next_adjust(future_adjust):
    """The futureAdjust for the results of arithmetic"""
    return np.where(future_adjust == FutureAdjust.KEEP_INSTANT, 2, 1)


def _comparison(c_name, description):
    def compare(self, other):
        other = _lift(other)
        if not isinstance(other, _InstantArray):
            return None
        if isinstance(self, UTCDatetimeArray) and isinstance(other, UTCDatetimeArray):
            return _apply(_udt, c_name + "UTCDatetimes", self.data, other.data) != 0
        return _apply(_loc, c_name + "LocalDatetimes", self._local(), other._local()) != 0
    compare.__doc__ = description
    return compare


class _InstantArray(_Array):
    """What UTCDatetimeArray and LocalDatetimeArray have in common"""
    __slots__ = ()
    __hash__ = None

    @property
    def year(self):
        """The years, including billions.  0 is 1 BCE, -1 is 2 BCE."""
        return self._field("gigayear") * E9 + self._field("year")

    @property
    def month(self):
        return self._field("month")

    @property
    def day(self):
        """The days of the month"""
        return self._field("dayOfMonth")

    @property
    def hour(self):
        return self._field("hour")

    @property
    def minute(self):
        return self._field("minute")

    @property
    def second(self):
        """The seconds, which are 60 for a leap second"""
        return self._field("second")

    def uncertainty_seconds(self):
        """The uncertainty of each value in seconds"""
        return self._uncertainty_seconds(0)

    def calendar_difference(self, other):
        """These times minus others, as a RelCalCoordsArray.  other can be an array or a single value."""
        lifted = _lift(other)
        if not isinstance(lifted, _InstantArray):
            raise TypeError("Cannot subtract a %s from a %s" % (type(other).__name__, type(self).__name__))
        if isinstance(self, UTCDatetimeArray) and isinstance(lifted, UTCDatetimeArray):
            return _check(RelCalCoordsArray, _apply(_udt, "calendarDifferenceUTCDatetimes", self.data, lifted.data))
        return _check(RelCalCoordsArray, _apply(_loc, "calendarDifferenceLocalDatetimes", self._local(), lifted._local()))

    def argsort(self):
        """The positions that put a one-dimensional array in order of midpoint.  E.g., times[times.argsort()]"""
        if self.data.ndim != 1:
            raise ValueError("Only an array with one dimension can be sorted")
        utc = self if isinstance(self, UTCDatetimeArray) else self.to_utc()
        middle = self.data["tai"]
        if ((self.data["uncertainty"] == 0) & (self.data["precision"] != 99)).any():
            # The TAI count of a whole unit, such as a day, is its start
            middle = (_apply(_udt, "midpointOfUTCDatetime", self.data) if utc is self else
                      _apply(_loc, "midpointOfLocalDatetime", self.data))
        order = np.lexsort((middle["attoseconds"], middle["seconds"]))
        years = utc.year
        early = np.flatnonzero((years[order] >= 1960) & (years[order] <= 1972))
        if len(early):
            # UTC was set back several times in the 1960s, so the order of TAI is slightly different
            part = order[early[0]:early[-1] + 1]
            keys = [value.sort_key for value in self[part]]
            order[early[0]:early[-1] + 1] = part[sorted(range(len(part)), key=keys.__getitem__)]
        return order

    def to_datetime64(self, unit="us"):
        """Convert to an array of datetime64, dropping the uncertainty and anything smaller than the unit"""
        months = (self.year - 1970).astype("M8[Y]").astype("M8[M]") + (self.month - 1).astype("m8[M]")
        days = months.astype("M8[D]") + (self.day - 1).astype("m8[D]")
        if (days < _FIRST_DAY).any():
            _raise_at(DatetimeError(_core._PYTHON_RANGE.replace("Python", "NumPy").replace(" to the end of 9999", "")), days < _FIRST_DAY)
        if (self.second == 60).any():
            _raise_at(DatetimeError("NumPy's datetime64 cannot represent a leap second"), self.second == 60)
        seconds = ((days.astype(np.int64) * 24 + self.hour) * 60 + self.minute) * 60 + self.second
        return _join(unit, seconds, self.nanosecond * E9 + self.attosecond, "datetime64").astype("M8[%s]" % unit)

    def _arithmetic(self, prefix, other):
        """Add or subtract lengths or periods"""
        library, ending = (_udt, "UTCDatetime") if isinstance(self, UTCDatetimeArray) else (_loc, "LocalDatetime")
        kind = "RelCal" if isinstance(other, RelCalCoordsArray) else "Rel"
        return _check(type(self), _apply(library, prefix % kind + ending, self.data, other.data, _next_adjust(self._future_adjust)))

    @_operation
    def __add__(self, other):
        return self._arithmetic("add%sTo", other) if isinstance(other, _PERIODS) else NotImplemented

    __radd__ = __add__

    @_operation
    def __sub__(self, other):
        if isinstance(other, _PERIODS):
            return self._arithmetic("subtract%sFrom", other)
        if isinstance(self, UTCDatetimeArray) and isinstance(other, UTCDatetimeArray):
            return _check(TAIRelDatetimeArray, _apply(_udt, "diffUTCDatetimes", self.data, other.data))
        return _check(TAIRelDatetimeArray, _apply(_loc, "diffLocalDatetimes", self._local(), other._local()))

    @_operation
    def __rsub__(self, other):
        return other - self if isinstance(other, _InstantArray) else NotImplemented


def _add_comparisons():
    def method(name, compare):
        def result(self, other):
            answer = compare(self, other)
            if answer is None:
                raise TypeError("Cannot compare a %s with a %s" % (type(self).__name__, type(other).__name__))
            return answer
        result.__name__, result.__doc__ = name, compare.__doc__
        return result

    def operator(compare):
        def result(self, other):
            answer = compare(self, other)
            return NotImplemented if answer is None else answer
        return result
    operators = {"isEqualRange": "__eq__", "isNotEqualRange": "__ne__", "mustBeLess": "__lt__", "mustBeLessOrEqual": "__le__",
                 "mustBeGreater": "__gt__", "mustBeGreaterOrEqual": "__ge__"}
    for name, c_name, description in _core._COMPARISONS:
        compare = _comparison(c_name, description)
        setattr(_InstantArray, name, method(name, compare))
        if c_name in operators:
            setattr(_InstantArray, operators[c_name], operator(compare))


_add_comparisons()


class UTCDatetimeArray(_InstantArray):
    """An array of UTCDatetime.

    The arguments are the same as for a UTCDatetime, and any of them can be an array.  Those that are not apply to every
    element."""
    __slots__ = ()
    _scalar, _dtype = UTCDatetime, np.dtype(UTCDatetime._struct)

    def __new__(cls, year, month=1, day=1, hour=0, minute=0, second=0, nanosecond=0, attosecond=0, *, precision=Precision.EXACT,
                uncertainty=0, calendar=Calendar.GREGORIAN, future_adjust=FutureAdjust.KEEP_TIME):
        return _check(cls, _apply(
            _udt, "createUTCDatetime", *_date(year, month, day), *_time(hour, minute, second, nanosecond, attosecond),
            _signed(precision), _signed(uncertainty), _calendar(calendar), _byte(future_adjust)))

    @classmethod
    def from_day_fraction(cls, year, month, day, fraction, *, precision=Precision.EXACT, uncertainty=0, calendar=Calendar.GREGORIAN,
                          future_adjust=FutureAdjust.KEEP_TIME):
        """Create from dates and fractions of the day.  E.g., 0.75 is 18:00."""
        return _check(cls, _apply(
            _udt, "createUTCDatetimeFromDayFrac", *_date(year, month, day), _floats(fraction), _signed(precision), _signed(uncertainty),
            _calendar(calendar), _byte(future_adjust)))

    @classmethod
    def from_second_fraction(cls, year, month, day, hour, minute, seconds, *, precision=Precision.EXACT, uncertainty=0,
                             calendar=Calendar.GREGORIAN, future_adjust=FutureAdjust.KEEP_TIME):
        """Create from dates and times, in which the seconds can have fractions"""
        return _check(cls, _apply(
            _udt, "createUTCDatetimeFromSecondFrac", *_date(year, month, day), _byte(hour), _byte(minute), _floats(seconds),
            _signed(precision), _signed(uncertainty), _calendar(calendar), _byte(future_adjust)))

    @classmethod
    def from_datetime64(cls, values, *, precision=Precision.EXACT, uncertainty=0, future_adjust=FutureAdjust.KEEP_TIME):
        """Create from an array of datetime64, which are times in UTC"""
        return cls(*_date_from_numpy(values), precision=precision, uncertainty=uncertainty, future_adjust=future_adjust)

    def _local(self):
        """In a zone that is the same as UTC, to compare with a LocalDatetimeArray without changing the length of its days"""
        return self.to_zone("Etc/UTC").data

    @property
    def _future_adjust(self):
        return self.data["futureAdjust"]

    @property
    def nanosecond(self):
        return _apply(_udt, "getUTCNanosecond", self.data).astype(np.int64)

    @property
    def attosecond(self):
        return _apply(_udt, "getUTCAttosecond", self.data).astype(np.int64)

    def to_zone(self, zone, *, frame=Frame.WALL, calendar=Calendar.GREGORIAN, future_adjust=None):
        """The same instants as a LocalDatetimeArray.  zone can be an array."""
        adjust = _next_adjust(self._future_adjust) if future_adjust is None else future_adjust
        return _check(LocalDatetimeArray, _apply(_loc, "createLocalDatetimeFromUTCDatetime", self.data, _zone(zone), _byte(frame),
                                                 _calendar(calendar), _byte(adjust)))

    def adjust(self):
        """Update values that were saved before leap seconds were added to the library"""
        return _check(UTCDatetimeArray, _apply(_udt, "adjustUTCDatetime", self.data))


class LocalDatetimeArray(_InstantArray):
    """An array of LocalDatetime.

    The arguments are the same as for a LocalDatetime, and any of them can be an array, including zone.  An occurrence
    of 0 is the same as None."""
    __slots__ = ()
    _scalar, _dtype = LocalDatetime, np.dtype(LocalDatetime._struct)

    def __new__(cls, year, month=1, day=1, hour=0, minute=0, second=0, nanosecond=0, attosecond=0, *, zone, occurrence=None,
                frame=Frame.WALL, precision=Precision.EXACT, uncertainty=0, calendar=Calendar.GREGORIAN,
                future_adjust=FutureAdjust.KEEP_TIME):
        return _check(cls, _apply(
            _loc, "createLocalDatetime", *_date(year, month, day), *_time(hour, minute, second, nanosecond, attosecond),
            _signed(precision), _signed(uncertainty), _calendar(calendar), _zone(zone), _byte(frame),
            0 if occurrence is None else _byte(occurrence), _byte(future_adjust)))

    @classmethod
    def from_datetime64(cls, values, *, zone, occurrence=None, precision=Precision.EXACT, uncertainty=0,
                        future_adjust=FutureAdjust.KEEP_TIME):
        """Create from an array of datetime64, which are local times in zone.

        If they are in UTC, use UTCDatetimeArray.from_datetime64(values).to_zone(zone)."""
        return cls(*_date_from_numpy(values), zone=zone, occurrence=occurrence, precision=precision, uncertainty=uncertainty,
                   future_adjust=future_adjust)

    def _local(self):
        return self.data

    def to_utc(self):
        """The same instants as a UTCDatetimeArray"""
        return _check(UTCDatetimeArray, _apply(_loc, "createUTCDatetimeFromLocalDatetime", self.data))

    def to_zone(self, zone, *, frame=None):
        """The same instants in another time zone.  zone can be an array."""
        return _check(LocalDatetimeArray, _apply(_loc, "translateLocalDatetime", self.data, _zone(zone),
                                                 self.frame if frame is None else _byte(frame)))

    def to_datetime64(self, unit="us"):
        """Convert to an array of datetime64 that has the local times on the wall clock, dropping the uncertainty and
        anything smaller than the unit"""
        wall = self
        if (self.frame != Frame.WALL).any() or self.data["calendar"].any():
            wall = self.to_utc().to_zone(self.zone)
        return super(LocalDatetimeArray, wall).to_datetime64(unit)

    def _bits(self, first, count):
        return (self._field("tzFields") >> first) & ((1 << count) - 1)

    @property
    def _future_adjust(self):
        return self._bits(21, 2)

    @property
    def nanosecond(self):
        return _apply(_loc, "getLDTNanoSecond", self.data).astype(np.int64)

    @property
    def attosecond(self):
        return _apply(_loc, "getLDTAttosecond", self.data).astype(np.int64)

    @property
    def zone(self):
        """The names of the time zones"""
        numbers, first, positions = np.unique(self._bits(0, 9).reshape(-1), return_index=True, return_inverse=True)
        flat = self.reshape(-1)
        return np.array([flat[int(i)].zone for i in first], dtype=str)[positions].reshape(self.shape)

    @property
    def frame(self):
        """What each time is measured in: a Frame, as a number"""
        return self._bits(16, 2)

    @property
    def occurrence(self):
        """Which of two repeated times each is, or 0 if it was not repeated"""
        repeated = np.where(self.frame == Frame.STANDARD, self._bits(18, 1), np.where(self.frame == Frame.WALL, self._bits(19, 1), 0))
        return repeated * (2 - self._bits(20, 1))

    @property
    def calendar(self):
        return self._field("calendar") % E9

    @property
    def daylight_saving_minutes(self):
        """The minutes that daylight saving time adds to standard time at each instant"""
        return self._field("sToWMinutes")

    def adjust(self):
        """Update values that were saved before the leap seconds or time zones in the library were changed"""
        return _check(LocalDatetimeArray, _apply(_loc, "adjustLocalDatetime", self.data))


def _lengths(value, unit):
    """Integers, or an error for any that are too large"""
    value = _integers(value)
    bad = np.abs(value) > (_LARGE - 1) // unit
    if bad.any():
        _raise_at(DateRangeError("This length of time is too large"), bad)
    return value


class TAIRelDatetimeArray(_Array):
    """An array of TAIRelDatetime, which are exact lengths of time.

    The arguments are the same as for a TAIRelDatetime, and any of them can be an array."""
    __slots__ = ()
    _scalar, _dtype = TAIRelDatetime, np.dtype(TAIRelDatetime._struct)
    __hash__ = None

    def __new__(cls, days=0, hours=0, minutes=0, seconds=0, nanoseconds=0, attoseconds=0, *, precision=Precision.EXACT, uncertainty=0):
        carry, attosecond = np.divmod(_lengths(attoseconds, 1), E9)
        carry, nanosecond = np.divmod(_lengths(nanoseconds, 1) + carry, E9)
        parts = [_lengths(value, 1) for value in (days, hours, minutes, seconds)]
        size = sum(np.abs(part.astype(np.float64)) * unit for part, unit in zip(parts, (86400, 3600, 60, 1)))
        if (size > 9e18).any():
            _raise_at(DateRangeError("This length of time is too large"), size > 9e18)
        day, hour, minute, second = parts
        second = ((day * 24 + hour) * 60 + minute) * 60 + second + carry
        negative, fraction = second < 0, nanosecond * E9 + attosecond
        borrow = negative & (fraction > 0)
        second = np.where(negative, -second - borrow, second)
        fraction = np.where(borrow, E18 - fraction, fraction)
        day = second // 86400
        if (day >= 65536 * E9).any():
            _raise_at(DateRangeError("This length of time is too large"), day >= 65536 * E9)
        return _check(cls, _apply(
            _udt, "createTAIRelDatetime", day // E9, day % E9, second // 3600 % 24, second // 60 % 60, second % 60, fraction // E9,
            fraction % E9, negative, _signed(precision), _signed(uncertainty)))

    @classmethod
    def from_seconds(cls, seconds, *, precision=Precision.EXACT, uncertainty=0):
        """Create from numbers of seconds, which can have fractions.

        If the precision is not given, the uncertainty is that of a floating point number, about 16 digits."""
        return _check(cls, _apply(_udt, "createTAIRelDatetimeFromSecondFrac", _floats(seconds), _signed(precision), _signed(uncertainty)))

    @classmethod
    def from_days(cls, days, *, precision=Precision.EXACT, uncertainty=0):
        """Create from numbers of days, which can have fractions.  See from_seconds about the uncertainty."""
        return _check(cls, _apply(_udt, "createTAIRelDatetimeFromDayFrac", _floats(days), _signed(precision), _signed(uncertainty)))

    @classmethod
    def from_timedelta64(cls, values, *, precision=Precision.EXACT, uncertainty=0):
        """Create from an array of timedelta64"""
        seconds, nanoseconds, attoseconds = _split(*_from_numpy(values, "m"))
        day, second = np.divmod(seconds, 86400)
        return cls(day, 0, 0, second, nanoseconds, attoseconds, precision=precision, uncertainty=uncertainty)

    def _parts(self):
        """Whether each length is negative, and its size in seconds and attoseconds"""
        ticks = self.data["relTicks"]
        negative = ticks["attoseconds"] >= E18
        attoseconds = ticks["attoseconds"].astype(np.int64)
        return negative, ticks["seconds"].astype(np.int64), np.where(negative, attoseconds - E18, attoseconds)

    def to_timedelta64(self, unit="us"):
        """Convert to an array of timedelta64, which have no uncertainty, dropping anything smaller than the unit"""
        negative, seconds, attoseconds = self._parts()
        size = _join(unit, seconds, attoseconds, "timedelta64")
        return np.where(negative, -size, size).astype("m8[%s]" % unit)

    def total_seconds(self):
        """The lengths in seconds, as floating point numbers"""
        return _apply(_udt, "doubleSecondsRelDatetime", self.data)

    def uncertainty_seconds(self):
        """The uncertainty of each value in seconds"""
        return self._uncertainty_seconds(1)

    def __neg__(self):
        return _check(TAIRelDatetimeArray, _apply(_udt, "negateRelDatetime", self.data))

    def __pos__(self):
        return self

    def __abs__(self):
        return _create(TAIRelDatetimeArray, np.where(self._parts()[0], (-self).data, self.data))

    @_operation
    def __add__(self, other):
        if isinstance(other, TAIRelDatetimeArray):
            return _check(TAIRelDatetimeArray, _apply(_udt, "addRelDatetimes", self.data, other.data))
        return other + self if isinstance(other, _InstantArray) else NotImplemented

    @_operation
    def __radd__(self, other):
        return other + self if isinstance(other, (TAIRelDatetimeArray, _InstantArray)) else NotImplemented

    @_operation
    def __sub__(self, other):
        if isinstance(other, TAIRelDatetimeArray):
            return _check(TAIRelDatetimeArray, _apply(_udt, "subtractRelDatetimes", self.data, other.data))
        return NotImplemented

    @_operation
    def __rsub__(self, other):
        return other - self if isinstance(other, (TAIRelDatetimeArray, _InstantArray)) else NotImplemented

    def __mul__(self, other):
        if isinstance(other, UncertainFloat):
            factor = np.frombuffer(other.to_bytes(), np.dtype(UncertainFloat._struct))
        elif isinstance(other, _Array) or np.asarray(other).dtype.kind not in "iuf":
            return NotImplemented
        elif np.asarray(other).dtype.kind in "iu":
            factor = _integers(other)
            if (np.abs(factor) >= 2**31).any():
                raise OverflowError("A length of time can be multiplied by an integer from -2147483647 to 2147483647")
            return _check(TAIRelDatetimeArray, _apply(_udt, "intMultRelDatetime", factor, self.data))
        else:
            factor = _apply(_udt, "createUncertainDouble", _floats(other), 0.0, 0.0)
        return _check(TAIRelDatetimeArray, _apply(_udt, "doubleMultRelDatetime", factor, self.data))

    __rmul__ = __mul__

    def __truediv__(self, other):
        if isinstance(other, (TAIRelDatetime, TAIRelDatetimeArray)):
            raise TypeError("To divide lengths of time in arrays, use a.total_seconds() / b.total_seconds()")
        if isinstance(other, UncertainFloat):
            return self * (UncertainFloat(1) / other)
        if isinstance(other, _Array) or np.asarray(other).dtype.kind not in "iuf":
            return NotImplemented
        divisor = _floats(other)
        if (divisor == 0).any():
            raise ZeroDivisionError("division by zero")
        one, divisor = (_apply(_udt, "createUncertainDouble", number, 0.0, 0.0) for number in (1.0, divisor))
        factor = _apply(_udt, "divideUncertainDoubles", one, divisor)
        return _check(TAIRelDatetimeArray, _apply(_udt, "doubleMultRelDatetime", factor, self.data))

    @_operation
    def __eq__(self, other):
        if not isinstance(other, TAIRelDatetimeArray):
            return NotImplemented
        (sign, seconds, attoseconds), (other_sign, other_seconds, other_attoseconds) = self._parts(), other._parts()
        same = (seconds == other_seconds) & (attoseconds == other_attoseconds)
        same &= (sign == other_sign) | ((seconds == 0) & (attoseconds == 0))
        return same & (self.uncertainty_seconds() == other.uncertainty_seconds())

    def __ne__(self, other):
        same = self.__eq__(other)
        return NotImplemented if same is NotImplemented else ~same

    def _less(self, other):
        return _apply(_udt, "isLessRelDatetimes", self.data, other.data) != 0

    @_operation
    def __lt__(self, other):
        return self._less(other) if isinstance(other, TAIRelDatetimeArray) else NotImplemented

    @_operation
    def __gt__(self, other):
        return other._less(self) if isinstance(other, TAIRelDatetimeArray) else NotImplemented

    @_operation
    def __le__(self, other):
        return ~other._less(self) if isinstance(other, TAIRelDatetimeArray) else NotImplemented

    @_operation
    def __ge__(self, other):
        return ~self._less(other) if isinstance(other, TAIRelDatetimeArray) else NotImplemented


class RelCalCoordsArray(_Array):
    """An array of RelCalCoords, which are periods on a calendar, such as 1 year and 2 months.

    The arguments are the same as for a RelCalCoords, and any of them can be an array."""
    __slots__ = ()
    _scalar, _dtype = RelCalCoords, np.dtype(RelCalCoords._struct)

    def __new__(cls, years=0, months=0, days=0, hours=0, minutes=0, seconds=0, nanoseconds=0, attoseconds=0, *,
                precision=Precision.EXACT, uncertainty=0, end_of_month=EndOfMonth.LDOM):
        units = (1, 1, 1, 3600, 60, 1, 1, 1)
        parts = np.broadcast_arrays(*(_lengths(part, unit * 4) for part, unit in zip(
            (years, months, days, hours, minutes, seconds, nanoseconds, attoseconds), units)))
        negative = np.any([part < 0 for part in parts], axis=0)
        mixed = negative & np.any([part > 0 for part in parts], axis=0)
        if mixed.any():
            _raise_at(DatetimeError("The parts of a RelCalCoords cannot have different signs"), mixed)
        year, month, day, hour, minute, second, nanosecond, attosecond = map(np.abs, parts)
        year, month = year + month // 12, month % 12
        nanosecond, attosecond = nanosecond + attosecond // E9, attosecond % E9
        second, nanosecond = second + minute * 60 + hour * 3600 + nanosecond // E9, nanosecond % E9
        day, second = day + second // 86400, second % 86400
        bad = (year >= 256 * E9) | (day >= 2**32 - 1)
        if bad.any():
            _raise_at(DateRangeError("This period is too long"), bad)
        return _check(cls, _apply(
            _udt, "createRelCalCoords", year // E9, year % E9, month, day, 0, 0, second, nanosecond, attosecond, negative,
            _signed(precision), _signed(uncertainty), _byte(end_of_month)))

    def __neg__(self):
        return _check(RelCalCoordsArray, _apply(_udt, "negateRelCalCoords", self.data))

    @_operation
    def __add__(self, other):
        return other + self if isinstance(other, _InstantArray) else NotImplemented

    __radd__ = __add__

    @_operation
    def __rsub__(self, other):
        return other - self if isinstance(other, _InstantArray) else NotImplemented


_CLASSES = (UTCDatetimeArray, LocalDatetimeArray, TAIRelDatetimeArray, RelCalCoordsArray)
_PERIODS = (TAIRelDatetimeArray, RelCalCoordsArray)
