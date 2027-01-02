# Read lengths of time, convert to other counts of time, round, and combine uncertain times
@noinline throwReadingLength(text, form) = throw(InvalidDatetimeError("$(repr(text)) is not a length of time that can be read.  Use a form such as $form.", 0x0003))
"""
    TAIRelDatetime(text)

Read a length of time, such as "3d 4h ± 5 minutes", "90 min", "10:30:00", or "P3DT4H" from ISO 8601, or what `string` writes.  Without an
uncertainty it is exact.  For months and years, use `RelCalCoords`.
"""
function TAIRelDatetime(text::AbstractString)
    x = ccall((:readTAIRelDatetime,UDTPath), TAIRelDatetime, (Cstring,), wholeText(text))
    return x.relInit == 0x03 ? throwReadingLength(text, "3d 4h ± 5 minutes, or 90 min.  Months and years need a RelCalCoords") : checked(x)
end
"""
    RelCalCoords(text)

Read a period on the calendar, such as "1 year 2 months", or "P1Y2M" from ISO 8601, or what `string` writes.
"""
function RelCalCoords(text::AbstractString)
    x = ccall((:readRelCalCoords,UDTPath), RelCalCoords, (Cstring,), wholeText(text))
    return x.rccInit == 0x03 ? throwReadingLength(text, "1 year 2 months, or 3 days 4h") : checked(x)
end

const Instant = Union{UTCDatetime,LocalDatetime}
asUTC(x::UTCDatetime) = x
asUTC(x::LocalDatetime) = UTCDatetime(x)
# A LocalDatetime must not be converted to UTC to compare it.  E.g., a whole day with 23 hours would become 24 hours.
asLocal(x::UTCDatetime) = LocalDatetime(x, "Etc/UTC")
asLocal(x::LocalDatetime) = x

struct UnixTime
    seconds::Int64
    nanosecond::UInt32
    attosecond::UInt32
    init::UInt16
end
struct JulianDate
    day::Int64
    fraction::Float64
    init::UInt16
end
struct GPSTime
    week::Int64
    second::UInt32
    nanosecond::UInt32
    attosecond::UInt32
    init::UInt16
end
function unixUnits(unit)
    power = named(unit, PRECISIONS)
    power in (0, -3, -6, -9) || throw(ArgumentError("The unit of a Unix time must be :second, :millisecond, :microsecond or :nanosecond"))
    return 10^-power
end
# An exact number of attoseconds.  A floating point number is never exactly 0.1, so round it to some digits after the decimal point.
attoseconds(x::Integer, digits) = BigInt(x) * big(10)^18
attoseconds(x::Rational, digits) = round(BigInt, x * big(10)^18)
attoseconds(x::Real, digits) = isfinite(x) ? round(BigInt, big(x) * big(10)^digits) * big(10)^(18 - digits) : throw(ArgumentError("The number must be finite"))
large(x) = Int64(clamp(x, -2^62, 2^62)) # The library says which end it is beyond

"""
    toUnix(t, unit=:second)

The Unix time, which is the number of seconds since 1970 in UTC without leap seconds, as an integer that is rounded down.  `unit` can
be `:millisecond`, `:microsecond` or `:nanosecond`, for a number of those.
"""
function toUnix(t::Instant, unit=:second)
    units = unixUnits(unit)
    x = ccall((:unixTimeOfUTCDatetime,UDTPath), UnixTime, (UTCDatetime,), asUTC(t))
    total = Int128(x.seconds) * units + x.nanosecond ÷ (10^9 ÷ units)
    typemin(Int64) <= total <= typemax(Int64) || throw(DateRangeError("This Unix time does not fit in 64 bits.  Use a larger unit.", 0x0000))
    return Int64(total)
end
"""
    fromUnix(value, unit=:second; precision, uncertainty)

A `UTCDatetime` from a Unix time, as given by `toUnix`.  A floating point number is rounded to the nearest microsecond.
"""
function fromUnix(value::Real, unit=:second; p=99, precision=p, u=0, uncertainty=u, fa=1, futureAdjust=fa)
    units = unixUnits(unit)
    whole, rest = fldmod(attoseconds(value, units == 1 ? 6 : units == 1000 ? 3 : 0) ÷ units, big(10)^18)
    return checked(ccall((:createUTCDatetimeFromUnixTime,UDTPath), UTCDatetime, (Int64, UInt32, UInt32, Int8, Int8, UInt8),
        large(whole), rest ÷ 10^9, rest % 10^9, signedByte(named(precision, PRECISIONS)), signedByte(uncertainty), byte(futureAdjust)))
end
"""
    toJulianDate(t)

The Julian date in UTC, as astronomers use, such as 2451545.0 for noon on 1 January 2000.  A `Float64` has room for about 0.00004
seconds.  Subtract 2400000.5 for a modified Julian date.
"""
function toJulianDate(t::Instant)
    x = ccall((:julianDateOfUTCDatetime,UDTPath), JulianDate, (UTCDatetime,), asUTC(t))
    return x.day + x.fraction
end
"""
    fromJulianDate(date)
    fromJulianDate(day, fraction)

A `UTCDatetime` from a Julian date in UTC, rounded to the nearest millisecond, since a `Float64` has room for no more.  In two parts,
such as (2451545, 0.25), which are added, it is rounded to the nearest nanosecond.
"""
function fromJulianDate(date::Real, fraction::Union{Real,Nothing}=nothing; p=99, precision=p, u=0, uncertainty=u, fa=1, futureAdjust=fa)
    isfinite(date) && (fraction === nothing || isfinite(fraction)) || throw(ArgumentError("The number must be finite"))
    day = floor(BigInt, date)
    rest = Float64(date - day)
    rest = fraction === nothing ? round(rest * 86400000) / 86400000 : Float64(fraction) + rest
    return checked(ccall((:createUTCDatetimeFromJulianDate,UDTPath), UTCDatetime, (Int64, Float64, Int8, Int8, UInt8),
        large(day), rest, signedByte(named(precision, PRECISIONS)), signedByte(uncertainty), byte(futureAdjust)))
end
"""
    toGps(t)

The GPS time, as `(week, seconds)`: the number of weeks since 6 January 1980, which does not return to 0 after 1,024, and the seconds of the week.
"""
function toGps(t::Instant)
    x = ccall((:gpsTimeOfUTCDatetime,UDTPath), GPSTime, (UTCDatetime,), asUTC(t))
    return (week = x.week, seconds = x.second + (x.nanosecond + x.attosecond / 1e9) / 1e9)
end
"""
    fromGps(week, seconds=0)

A `UTCDatetime` from a GPS time, as given by `toGps`.  A receiver can give a week that returned to 0, to which you must add 1,024 or 2,048.
A floating point number of seconds is rounded to the nearest nanosecond.
"""
function fromGps(week::Integer, seconds::Real=0; p=99, precision=p, u=0, uncertainty=u, fa=1, futureAdjust=fa)
    whole, rest = fldmod(attoseconds(seconds, 9), big(10)^18)
    weeks, second = fldmod(whole, 604800)
    return checked(ccall((:createUTCDatetimeFromGPSTime,UDTPath), UTCDatetime, (Int64, UInt32, UInt32, UInt32, Int8, Int8, UInt8),
        large(week + weeks), second, rest ÷ 10^9, rest % 10^9, signedByte(named(precision, PRECISIONS)), signedByte(uncertainty), byte(futureAdjust)))
end

rounded(t::UTCDatetime, unit, count, mode) = checked(ccall((:roundUTCDatetime,UDTPath), UTCDatetime, (UTCDatetime, Int8, UInt8, UInt8),
    t, signedByte(named(unit, PRECISIONS)), byte(count), mode))
rounded(t::LocalDatetime, unit, count, mode) = checked(ccall((:roundLocalDatetime,LocPath), LocalDatetime, (LocalDatetime, Int8, UInt8, UInt8),
    t, signedByte(named(unit, PRECISIONS)), byte(count), mode))
"""
    roundTo(t, unit, count=1)

The nearest start of a unit, such as `:hour`, or the later one if it is halfway.  The result is exact.  `count` is how many units:
`roundTo(t, :minute, 15)` is to a quarter of an hour, and `roundTo(t, :month, 3)` is to a quarter of a year.  It must divide 60 seconds or
minutes, 24 hours or 12 months, and is 1 for other units.  A local time is rounded in its time zone.  The uncertainty is not used.
"""
roundTo(t::Instant, unit, count=1) = rounded(t, unit, count, 0)
"The start of the unit that a time is in, such as midnight for `:day`.  See `roundTo`."
roundDown(t::Instant, unit, count=1) = rounded(t, unit, count, 1)
"The start of the next unit, unless the time is at the start of one.  See `roundTo`."
roundUp(t::Instant, unit, count=1) = rounded(t, unit, count, 2)
"""
    zoneAbbreviation(t)

What the clocks of a time zone are called at a time, such as EST, or EDT in summer.  Different places can use the same one, and some have
only numbers, such as +03, so use `timeZoneName` to identify a place.
"""
function zoneAbbreviation(t::LocalDatetime)
    sbuf = Vector{UInt8}(undef,20)
    return GC.@preserve sbuf unsafe_string(ccall((:getTimeZoneAbbreviation,LocPath), Cstring, (LocalDatetime, Ptr{UInt8}), t, sbuf))
end
function commonOf(times::Vector{UTCDatetime})
    first, last = Ref{UTCDatetime}(), Ref{UTCDatetime}()
    any = ccall((:commonRangeUTCDatetimes,UDTPath), Cint, (Ptr{UTCDatetime}, Cint, Ref{UTCDatetime}, Ref{UTCDatetime}), times, length(times), first, last)
    return any == 0 ? nothing : (earliest = checked(first[]), latest = checked(last[]))
end
function commonOf(times::Vector{LocalDatetime})
    first, last = Ref{LocalDatetime}(), Ref{LocalDatetime}()
    any = ccall((:commonRangeLocalDatetimes,LocPath), Cint, (Ptr{LocalDatetime}, Cint, Ref{LocalDatetime}, Ref{LocalDatetime}), times, length(times), first, last)
    return any == 0 ? nothing : (earliest = checked(first[]), latest = checked(last[]))
end
"""
    commonRange(times...)

The earliest and latest times that are possible for all of several uncertain times, or `nothing` if they do not agree.  E.g., 10:00 ± 10
minutes and 10:15 ± 10 minutes have 10:05 to 10:10 in common.  The results are exact, and are in the time zone of the first one.  With one
time, they are the ends of its range.
"""
commonRange(t::UTCDatetime, others::UTCDatetime...) = commonOf([t, others...])
function commonRange(t::Instant, others::Instant...)
    both = commonOf(LocalDatetime[asLocal(x) for x in (t, others...)])
    return both === nothing || t isa LocalDatetime ? both : (earliest = UTCDatetime(both.earliest), latest = UTCDatetime(both.latest))
end
"""
    probabilityBefore(a, b)

The probability that `a` is before `b`, from 0 to 1.  Every time in a range is equally likely, and the two errors are separate, which they
are not if both times came from the same clock.  It is 0 for two exact times that are equal.
"""
probabilityBefore(a::UTCDatetime, b::UTCDatetime) = ccall((:probabilityLessUTCDatetimes,UDTPath), Cdouble, (UTCDatetime, UTCDatetime), a, b)
probabilityBefore(a::Instant, b::Instant) = ccall((:probabilityLessLocalDatetimes,LocPath), Cdouble, (LocalDatetime, LocalDatetime), asLocal(a), asLocal(b))
