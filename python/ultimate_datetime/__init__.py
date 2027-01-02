"""Dates and times from the Big Bang to the year 100 billion, to a resolution of one attosecond,
with precision, uncertainty, leap seconds, time zones and historical calendars.

See MANUAL.md, chapter 15."""
from ._core import (
    LAST, CalCoords, Calendar, DateCoords, DateRangeError, DatetimeError, EndOfMonth, ErrorCode, Frame, FutureAdjust,
    LocalCalCoordsDT, LocalDatetime, Occurrence, Precision, RelCalCoords, RepeatedTimeError, SkippedTimeError,
    TAIRelDatetime, UncertainFloat, UTCDatetime, UTCOffset, Weekday, common_range, last_leap_second,
    library_version, time_zone_version, time_zones)

from ._native import compiled as _compiled_module

# "compiled", or "ctypes" if the compiled extension was not built.  Set the environment variable
# ULTIMATE_DATETIME_IMPLEMENTATION to one of these to choose.
implementation = "compiled" if _compiled_module else "ctypes"

LDOM, NDONM = EndOfMonth.LDOM, EndOfMonth.NDONM

# Show these as ultimate_datetime.UTCDatetime, and so on, in messages and help
for _name in (CalCoords, DateCoords, DateRangeError, DatetimeError, LocalCalCoordsDT, LocalDatetime, RelCalCoords,
              RepeatedTimeError, SkippedTimeError, TAIRelDatetime, UncertainFloat, UTCDatetime, UTCOffset):
    _name.__module__ = __name__
del _name

__version__ = "2.3.0"
__all__ = [
    "LAST", "LDOM", "NDONM", "CalCoords", "Calendar", "DateCoords", "DateRangeError", "DatetimeError", "EndOfMonth",
    "ErrorCode", "Frame", "FutureAdjust", "LocalCalCoordsDT", "LocalDatetime", "Occurrence", "Precision",
    "RelCalCoords", "RepeatedTimeError", "SkippedTimeError", "TAIRelDatetime", "UncertainFloat", "UTCDatetime",
    "UTCOffset", "Weekday", "common_range", "implementation", "last_leap_second", "library_version",
    "time_zone_version", "time_zones"]
