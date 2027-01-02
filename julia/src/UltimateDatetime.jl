"""
Dates and times from the Big Bang to the year 100 billion, to a resolution of one attosecond, with precision, uncertainty, leap
seconds, time zones and historical calendars.  Chapter 14 of MANUAL.md describes it.
"""
module UltimateDatetime
using Artifacts, Libdl
import Dates
import Dates: adjust, now # Dates has these names too, so add methods to them
# The following is necessary to overload the operators for the new datatypes
import Base: ==, !=, >, <, >=, <=, +, -, *, /, abs, convert, promote_rule, show
export ==′, !=′, ==″, !=″, ==‴, !=‴, >′, >″, >=′, >=″, <′, <″, <=′, <=″
export TAITicks, TAIRelTicks, UTCDatetime, TAIRelDatetime, UncertainFloat64, DateCoords
export UTCOffset, CalCoords, RelCalCoords, LocalCalCoordsDT, LocalDatetime
export asJulian, asGregorian, asCalendar
export LDOM, NDONM, EOMError
export showDatetime, translate, adjust, calendarDifference, utcOffset, translateToUniversal, timeZoneName
export now, totalSeconds, uncertaintySeconds
export isoString, nextClockChange, previousClockChange, libraryVersion, timeZoneVersion, lastLeapSecond
export toUnix, fromUnix, toJulianDate, fromJulianDate, toGps, fromGps, roundTo, roundDown, roundUp, zoneAbbreviation, commonRange, probabilityBefore
export DatetimeError, InvalidDatetimeError, SkippedTimeError, RepeatedTimeError, DateRangeError

include("library.jl")
include("names.jl")
include("ticks.jl")
include("utc.jl")
include("relative.jl")
include("uncertain.jl")
include("arithmetic.jl")
include("calendar.jl")
include("offset.jl")
include("text.jl")
include("localcoords.jl")
include("local.jl")
include("errors.jl")
include("read.jl")
include("counts.jl")
include("base.jl")
end
