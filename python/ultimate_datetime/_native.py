"""The C libraries: structures, functions and loading.  Not part of the public interface."""
import ctypes
import os
import sys
from ctypes import POINTER, Structure, c_char_p, c_double, c_int, c_int8, c_int32, c_int64, c_uint8, c_uint16, c_uint32, c_uint64
from pathlib import Path

E9 = 10**9
E18 = 10**18


class Ticks(Structure):
    """TAITicks and TAIRelTicks"""
    _fields_ = [("seconds", c_uint64), ("attoseconds", c_uint64)]


class UTC(Structure):
    _fields_ = [("dayOfMonth", c_uint8), ("month", c_uint8), ("year", c_int32), ("gigayear", c_int8),
                ("hour", c_uint8), ("minute", c_uint8), ("second", c_uint8), ("precision", c_int8),
                ("uncertainty", c_int8), ("futureAdjust", c_uint8), ("tai", Ticks), ("taiInit", c_uint16)]


class Local(Structure):
    _fields_ = [("dayOfMonth", c_uint8), ("month", c_uint8), ("year", c_int32), ("gigayear", c_int8),
                ("hour", c_uint8), ("minute", c_uint8), ("second", c_uint8), ("precision", c_int8),
                ("uncertainty", c_int8), ("tai", Ticks), ("calendar", c_uint32), ("tzFields", c_uint32),
                ("sToWMinutes", c_uint8), ("ldtInit", c_uint16)]


class Rel(Structure):
    _fields_ = [("gigadays", c_uint16), ("days", c_uint32), ("hours", c_uint8), ("minutes", c_uint8),
                ("seconds", c_uint8), ("precision", c_int8), ("uncertainty", c_int8), ("relTicks", Ticks),
                ("relInit", c_uint8)]


class Date(Structure):
    _fields_ = [("gigayear", c_int8), ("year", c_int32), ("month", c_uint8), ("dayOfMonth", c_uint8),
                ("calendar", c_uint32), ("dateInit", c_uint16)]


class Time(Structure):
    _fields_ = [("hour", c_uint8), ("minute", c_uint8), ("second", c_uint8), ("nanosecond", c_uint32),
                ("attosecond", c_uint32), ("timeInit", c_uint16)]


class Cal(Structure):
    _fields_ = [("date", Date), ("time", Time), ("ccInit", c_uint16)]


class RelCal(Structure):
    _fields_ = [("isNegative", c_uint8), ("gigayears", c_uint8), ("years", c_uint32), ("months", c_uint8),
                ("days", c_uint32), ("hours", c_uint8), ("minutes", c_uint8), ("seconds", c_uint8),
                ("nanoseconds", c_uint32), ("attoseconds", c_uint32), ("precision", c_int8),
                ("uncertainty", c_int8), ("rccInit", c_uint8), ("endOfMonth", c_uint8)]


class LocalCal(Structure):
    _fields_ = [("cc", Cal), ("timezone", ctypes.c_char * 33), ("frame", c_uint8), ("bOrA", c_uint8),
                ("ambigS", c_uint8), ("ambigW", c_uint8), ("beforeFlag", c_uint8), ("futureAdjust", c_uint8),
                ("timezoneIndex", c_uint32), ("periodIndex", c_uint8), ("sToWMinutes", c_uint8),
                ("lccInit", c_uint16)]


class Offset(Structure):
    _fields_ = [("isNegative", c_uint8), ("days", c_uint8), ("hours", c_uint8), ("minutes", c_uint8),
                ("seconds", c_uint8), ("hundredths", c_uint8), ("offsetType", c_uint8), ("uOffInit", c_uint8)]


class Uncertain(Structure):
    _fields_ = [("value", c_double), ("precision", c_double), ("uncertainty", c_double)]


class Unix(Structure):
    _fields_ = [("seconds", c_int64), ("nanosecond", c_uint32), ("attosecond", c_uint32), ("init", c_uint16)]


class Julian(Structure):
    _fields_ = [("day", c_int64), ("fraction", c_double), ("init", c_uint16)]


class GPS(Structure):
    _fields_ = [("week", c_int64), ("second", c_uint32), ("nanosecond", c_uint32), ("attosecond", c_uint32), ("init", c_uint16)]


def _file_name(name):
    if sys.platform == "win32":
        return name + ".dll"
    return "lib" + name + (".dylib" if sys.platform == "darwin" else ".so")


def _load():
    """Load the C libraries from the first folder that has both of them."""
    names = [_file_name("UltimateDatetimeDLL"), _file_name("LocalDatetimeDLL")]
    package = Path(__file__).resolve().parent
    project = package.parent.parent
    built = [project / "x64" / "Release", project / "x64" / "Debug"] if sys.platform == "win32" else [project / "build"]
    setting = os.environ.get("ULTIMATE_DATETIME_LIBRARY")
    folders = [Path(setting)] if setting else [package / "lib"] + built
    for folder in folders:
        paths = [folder / name for name in names]
        if all(path.is_file() for path in paths):
            # LocalDatetimeDLL uses UltimateDatetimeDLL, so it must be loaded second
            return [ctypes.CDLL(str(path)) for path in paths]
    raise ImportError(
        "The Ultimate Datetime C libraries were not found.  On Windows, build the Release x64 configuration of "
        "Ultimate Datetime.sln.  On Linux or macOS, run build.sh.  Or set ULTIMATE_DATETIME_LIBRARY to the folder "
        "that contains them.  Looked in: " + ", ".join(str(folder) for folder in folders))


udt, loc = _load()

# The compiled extension is optional, and is much faster.  See _compiled.c.
compiled = None
if os.environ.get("ULTIMATE_DATETIME_IMPLEMENTATION") not in (None, "", "compiled", "ctypes"):
    raise ImportError("ULTIMATE_DATETIME_IMPLEMENTATION must be compiled or ctypes")
if os.environ.get("ULTIMATE_DATETIME_IMPLEMENTATION") != "ctypes":
    try:
        from . import _compiled as compiled
    except ImportError:
        if os.environ.get("ULTIMATE_DATETIME_IMPLEMENTATION") == "compiled":
            raise
KINDS = [UTC, Local, Rel, RelCal, Date, Cal, LocalCal, Offset, Uncertain]  # The order must be the same as in _compiled.c


def addresses():
    """The addresses of all the functions declared below, for the compiled extension"""
    return {name: ctypes.cast(function, ctypes.c_void_p).value
            for library in (udt, loc) for name, function in vars(library).items()
            if hasattr(function, "argtypes") and not isinstance(function, type)}

i8, i32, i64, u8, u16, u32, dbl, text = c_int8, c_int32, c_int64, c_uint8, c_uint16, c_uint32, c_double, c_char_p

DATE = [i8, i32, u8, u8]  # gigayear, year, month, day
TIME = [u8, u8, u8, u32, u32]  # hour, minute, second, nanosecond, attosecond
COMPARISONS = [
    "mustEqual", "mayNotEqual", "isEqualMidpoint", "isNotEqualMidpoint", "canEqual", "cannotEqual", "isEqualRange",
    "isNotEqualRange", "mustBeGreater", "mayBeLessOrEqual", "isGreaterMidpoint", "isLessOrEqualMidpoint",
    "canBeGreater", "mustBeLessOrEqual", "mustBeLess", "mayBeGreaterOrEqual", "isLessMidpoint",
    "isGreaterOrEqualMidpoint", "canBeLess", "mustBeGreaterOrEqual"]
ORDINARY = ["isEqual", "isLess", "isLessOrEqual", "isGreater", "isGreaterOrEqual"]


def _declare(library, functions):
    for name, (result, arguments) in functions.items():
        function = getattr(library, name)
        function.restype = result
        function.argtypes = arguments


_declare(udt, {
    "getTickBits": (c_int, []),
    "createUTCDatetime": (UTC, DATE + TIME + [i8, i8, u32, u8]),
    "createUTCDatetimeFromDayFrac": (UTC, DATE + [dbl, i8, i8, u32, u8]),
    "createUTCDatetimeFromSecondFrac": (UTC, DATE + [u8, u8, dbl, i8, i8, u32, u8]),
    "createUTCDatetimeFromCalCoords": (UTC, [Cal, i8, i8, u8]),
    "deriveUTCDatetime": (UTC, [Ticks, i8, i8, u8]),
    "asStringUTCDatetime": (text, [UTC, text, u32]),
    "getUTCNanosecond": (u32, [UTC]),
    "midpointOfUTCDatetime": (Ticks, [UTC]),
    "getUTCAttosecond": (u32, [UTC]),
    "adjustUTCDatetime": (UTC, [UTC]),
    "diffUTCDatetimes": (Rel, [UTC, UTC]),
    "addRelToUTCDatetime": (UTC, [UTC, Rel, u8]),
    "subtractRelFromUTCDatetime": (UTC, [UTC, Rel, u8]),
    "addRelCalToUTCDatetime": (UTC, [UTC, RelCal, u8]),
    "subtractRelCalFromUTCDatetime": (UTC, [UTC, RelCal, u8]),
    "createTAIRelDatetime": (Rel, [u16, u32, u8, u8, u8, u32, u32, c_int, i8, i8]),
    "createTAIRelDatetimeFromDayFrac": (Rel, [dbl, i8, i8]),
    "createTAIRelDatetimeFromSecondFrac": (Rel, [dbl, i8, i8]),
    "asStringTAIRelDatetime": (text, [Rel, text]),
    "doubleSecondsRelDatetime": (dbl, [Rel]),
    "secondsUncertainty": (dbl, [i8, i8, i8]),
    "addRelDatetimes": (Rel, [Rel, Rel]),
    "subtractRelDatetimes": (Rel, [Rel, Rel]),
    "negateRelDatetime": (Rel, [Rel]),
    "intMultRelDatetime": (Rel, [i32, Rel]),
    "doubleMultRelDatetime": (Rel, [Uncertain, Rel]),
    "ratioRelDatetimes": (Uncertain, [Rel, Rel]),
    "createRelCalCoords": (RelCal, [u8] + [u32] * 8 + [u8, i8, i8, u8]),
    "asStringRelCalCoords": (text, [RelCal, text]),
    "negateRelCalCoords": (RelCal, [RelCal]),
    "createDateCoords": (Date, DATE + [u32]),
    "createDateCoordsFromDayOfYear": (Date, [i8, i32, u32, u32]),
    "createDateCoordsFromWeekdayRule": (Date, [i8, i32, u8, u8, u8, u8, u32]),
    "isValidCalendar": (c_int, [u32]),
    "convertToCalendar": (Date, [Date, u32]),
    "dayOfTheWeek": (u8, [Date]),
    "dayOfYearFromDate": (u32, [Date]),
    "asStringDateCoords": (text, [Date, text]),
    "asStringCalCoords": (text, [Cal, text]),
    "createCalCoords": (Cal, DATE + TIME + [u32]),
    "convertCalToCalendar": (Cal, [Cal, u32]),
    "addRelCalToCalCoords": (Cal, [Cal, RelCal]),
    "subtractRelCalFromCalCoords": (Cal, [Cal, RelCal]),
    "diffCalCoords": (RelCal, [Cal, Cal]),
    "calendarDifferenceUTCDatetimes": (RelCal, [UTC, UTC]),
    "createUncertainDouble": (Uncertain, [dbl, dbl, dbl]),
    "asStringUncertainDouble": (text, [Uncertain]),
    "negateUncertainDouble": (Uncertain, [Uncertain]),
    "addUncertainDoubles": (Uncertain, [Uncertain, Uncertain]),
    "subtractUncertainDoubles": (Uncertain, [Uncertain, Uncertain]),
    "multiplyUncertainDoubles": (Uncertain, [Uncertain, Uncertain]),
    "divideUncertainDoubles": (Uncertain, [Uncertain, Uncertain]),
    "readUTCDatetime": (UTC, [text, u8]),
    "asISOUTCDatetime": (text, [UTC, text]),
    "getLibraryVersion": (text, []),
    "readTAIRelDatetime": (Rel, [text]),
    "readRelCalCoords": (RelCal, [text]),
    "unixTimeOfUTCDatetime": (Unix, [UTC]),
    "createUTCDatetimeFromUnixTime": (UTC, [i64, u32, u32, i8, i8, u8]),
    "julianDateOfUTCDatetime": (Julian, [UTC]),
    "createUTCDatetimeFromJulianDate": (UTC, [i64, dbl, i8, i8, u8]),
    "gpsTimeOfUTCDatetime": (GPS, [UTC]),
    "createUTCDatetimeFromGPSTime": (UTC, [i64, u32, u32, u32, i8, i8, u8]),
    "roundUTCDatetime": (UTC, [UTC, i8, u8, u8]),
    "commonRangeUTCDatetimes": (c_int, [POINTER(UTC), c_int, POINTER(UTC), POINTER(UTC)]),
    "probabilityLessUTCDatetimes": (dbl, [UTC, UTC]),
    "getLastLeapSecond": (Date, []),
    "reportUTCConstructionError": (text, [u16, text, c_int, c_int]),
    "reportTAIRelConstructionError": (text, [u8, text, c_int, c_int]),
})
_declare(loc, {
    "getMaxTZNameLength": (c_int, []),
    "getTimeZoneName": (text, [u32, u32]),
    "createLocalDatetime": (Local, DATE + TIME + [i8, i8, u32, text, u8, u8, u8]),
    "createLocalDatetimeFromUTCDatetime": (Local, [UTC, text, u8, u32, u8]),
    "createLocalDatetimeFromLocalCalCoordsDT": (Local, [LocalCal, i8, i8]),
    "createUTCDatetimeFromLocalDatetime": (UTC, [Local]),
    "createLocalCalCoordsDTFromLocalDatetime": (LocalCal, [Local]),
    "readLocalDatetime": (Local, [text, text, u8]),
    "asISOLocalDatetime": (text, [Local, text]),
    "nextClockChange": (Local, [Local]),
    "previousClockChange": (Local, [Local]),
    "getTimeZoneDataVersion": (text, []),
    "getTimeZoneAbbreviation": (text, [Local, text]),
    "roundLocalDatetime": (Local, [Local, i8, u8, u8]),
    "commonRangeLocalDatetimes": (c_int, [POINTER(Local), c_int, POINTER(Local), POINTER(Local)]),
    "probabilityLessLocalDatetimes": (dbl, [Local, Local]),
    "translateLocalDatetime": (Local, [Local, text, u8]),
    "asStringLocalDatetime": (text, [Local, text]),
    "getLDTTimeZoneName": (text, [Local]),
    "getLDTNanoSecond": (u32, [Local]),
    "midpointOfLocalDatetime": (Ticks, [Local]),
    "getLDTAttosecond": (u32, [Local]),
    "adjustLocalDatetime": (Local, [Local]),
    "diffLocalDatetimes": (Rel, [Local, Local]),
    "calendarDifferenceLocalDatetimes": (RelCal, [Local, Local]),
    "utcOffsetOfLocalDatetime": (Rel, [Local]),
    "addRelToLocalDatetime": (Local, [Local, Rel, u8]),
    "subtractRelFromLocalDatetime": (Local, [Local, Rel, u8]),
    "addRelCalToLocalDatetime": (Local, [Local, RelCal, u8]),
    "subtractRelCalFromLocalDatetime": (Local, [Local, RelCal, u8]),
    "createLocalCalCoordsDTFromCalCoords": (LocalCal, [Cal, text, u8, u8, u8]),
    "createUTCDatetimeFromLocalCalCoordsDT": (UTC, [LocalCal, i8, i8]),
    "translateLocalCalCoordsDT": (LocalCal, [LocalCal, text, u8]),
    "asStringLocalCalCoordsDT": (text, [LocalCal, text]),
    "diffLocalCalCoordsDTs": (Rel, [LocalCal, LocalCal]),
    "addRelToLocalCalCoordsDT": (LocalCal, [LocalCal, Rel, u8]),
    "subtractRelFromLocalCalCoordsDT": (LocalCal, [LocalCal, Rel, u8]),
    "addRelCalToLocalCalCoordsDT": (LocalCal, [LocalCal, RelCal, u8]),
    "subtractRelCalFromLocalCalCoordsDT": (LocalCal, [LocalCal, RelCal, u8]),
    "createUTCOffset": (Offset, [u8, u8, u8, u8, u8, u8, text]),
    "asStringUTCOffset": (text, [Offset]),
    "addUTCOffsets": (Offset, [Offset, Offset]),
    "subtractUTCOffsets": (Offset, [Offset, Offset]),
    "negateUTCOffset": (Offset, [Offset]),
    "offsetCalCoords": (Cal, [Cal, Offset]),
    "reportUTCOffsetConstructionError": (text, [u8, text, c_int, c_int]),
})
for _name in COMPARISONS:
    _declare(udt, {_name + "UTCDatetimes": (c_int, [UTC, UTC]), _name + "UncertainDoubles": (c_int, [Uncertain] * 2)})
    _declare(loc, {_name + "LocalDatetimes": (c_int, [Local, Local])})
for _name in ORDINARY:
    _declare(udt, {_name + "RelDatetimes": (c_int, [Rel, Rel]), _name + "DateCoords": (c_int, [Date, Date]),
                   _name + "CalCoords": (c_int, [Cal, Cal])})
    _declare(loc, {_name + "LocalCalCoordsDT": (c_int, [LocalCal, LocalCal]),
                   _name + "UTCOffsets": (c_int, [Offset, Offset])})
if udt.getTickBits() != 64 or loc.getMaxTZNameLength() != LocalCal.timezone.size:
    raise ImportError("These Ultimate Datetime C libraries do not match this version of the Python package.")


def string(function, *arguments):
    """Call a function that formats into a buffer, and return the text."""
    buffer = ctypes.create_string_buffer(160)
    return function(arguments[0], buffer, *arguments[1:]).decode("ascii")


def report(function, code):
    buffer = ctypes.create_string_buffer(1600)
    message = function(code, buffer, 1600, 0).decode("ascii").strip()
    return message[len("FAILED "):] if message.startswith("FAILED ") else message
