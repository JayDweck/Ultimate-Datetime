# A LocalDatetime is a compact local date and time, including a time zone, precision, uncertainty and ticks
#   The fields must be the same as the C struct
struct LocalDatetime
    dayOfMonth::UInt8
    month::UInt8 # 1 = Jan, 2 = Feb, ... 12 = Dec
    year::Int32 # Positive years = CE, 0 = 1BCE, -1 = 2 BCE, ... -n = n+1 BCE
    gigayear::Int8 # Number of billions of years
    hour::UInt8
    minute::UInt8
    second::UInt8 # nanosecond and attosecond are calculated from tai
    precision::Int8 # 99=unspecified, 3=day, 2=hour, 1=minute, 0=second, -n=10^-n second
    uncertainty::Int8 # As a multiplier of precision
    tai::TAITicks # The tick count, which identifies the instant in time
    calendar::UInt32 # 0 = Gregorian, 1 = Julian, 2 = Swedish, yyyymmdd = last Julian date
    tzFields::UInt32 # Packed time zone number, frame and related fields
    sToWMinutes::UInt8 # Daylight savings time offset
    ldtInit::UInt16 # 0 indicates initialized without error
end
# LocalDatetime constructors
#   From month, day, year.  The frame is wall time, unless specified.
function LocalDatetime(m::Number, d::Number, y::Number, tz::AbstractString, f::Number=2; cal=0, calendar=cal, gy=0,
    h=0, hour=h, min=0, minute=min, s=0, second=s, ns=0, nanosecond=ns, as=0, attosecond=as,
    p=99, precision=p, u=0, uncertainty=u, ba=0, occurrence=ba, fa=1, futureAdjust=fa)
    return checked(ccall((:createLocalDatetime,LocPath), LocalDatetime,
            (Int8, Int32, UInt8, UInt8, UInt8, UInt8, UInt8, UInt32, UInt32, Int8, Int8,
            UInt32, Cstring, UInt8, UInt8, UInt8), gigayear(gy, y), yearPart(gy, y), byte(m), byte(d), byte(hour), byte(minute), byte(second),
            nanosecond, attosecond, signedByte(named(precision, PRECISIONS)), signedByte(uncertainty), named(calendar, CALENDARS), tz, f, occurrence, futureAdjust))
end
#   From a UTCDatetime
function LocalDatetime(x::UTCDatetime, tz::AbstractString, f::Number=2; cal=0, calendar=cal, fa=1, futureAdjust=fa)
    return checked(ccall((:createLocalDatetimeFromUTCDatetime,LocPath), LocalDatetime,
            (UTCDatetime, Cstring, UInt8, UInt32, UInt8), x, tz, f, named(calendar, CALENDARS), futureAdjust))
end
#   From a LocalCalCoordsDT
function LocalDatetime(x::LocalCalCoordsDT; p=99, precision=p, u=0, uncertainty=u)
    return checked(ccall((:createLocalDatetimeFromLocalCalCoordsDT,LocPath), LocalDatetime,
            (LocalCalCoordsDT, Int8, Int8), x, signedByte(named(precision, PRECISIONS)), signedByte(uncertainty)))
end
# Convert a LocalDatetime to other types
function UTCDatetime(x::LocalDatetime)
    return checked(ccall((:createUTCDatetimeFromLocalDatetime,LocPath), UTCDatetime, (LocalDatetime,), x))
end
function LocalCalCoordsDT(x::LocalDatetime)
    return checked(ccall((:createLocalCalCoordsDTFromLocalDatetime,LocPath), LocalCalCoordsDT, (LocalDatetime,), x))
end
# Pretty print LocalDatetime
function show(io::IO, z::LocalDatetime)
    sbuf = Vector{UInt8}(undef,130)
    GC.@preserve sbuf begin
        buf = ccall((:asStringLocalDatetime,LocPath), Cstring, (LocalDatetime, Ptr{UInt8}), z, sbuf)
        print(io, beautify(unsafe_string(buf)))
    end
end
# Name of the time zone of a LocalDatetime
function timeZoneName(z::LocalDatetime)
    return unsafe_string(ccall((:getLDTTimeZoneName,LocPath), Cstring, (LocalDatetime,), z))
end
# Get nanoseconds and attoseconds from a LocalDatetime
function getNano(z::LocalDatetime)
    return ccall((:getLDTNanoSecond,LocPath), UInt32, (LocalDatetime,), z)
end
function getAtto(z::LocalDatetime)
    return ccall((:getLDTAttosecond,LocPath), UInt32, (LocalDatetime,), z)
end
# Translate a LocalDatetime to a specified time zone and frame of reference
#   If either is not specified, it is unchanged
function translate(z::LocalDatetime; tz="", f=3)
    if tz == ""
        tz = timeZoneName(z)
    end
    if f == 3
        f = (z.tzFields >> 16) & 3
    end
    return checked(ccall((:translateLocalDatetime,LocPath), LocalDatetime,
            (LocalDatetime, Cstring, UInt8), z, tz, f))
end
# The time between two instants as a period on the calendar, such as 1 year, 2 months and 5 days.  The uncertainties are added.
#   With local times, both are on the clock and the calendar of the second.
function calendarDifference(x::UTCDatetime, y::UTCDatetime)
    return checked(ccall((:calendarDifferenceUTCDatetimes,UDTPath), RelCalCoords, (UTCDatetime, UTCDatetime), x, y))
end
# The length of time to subtract from a local time to get UTC
function utcOffset(x::LocalDatetime)
    return checked(ccall((:utcOffsetOfLocalDatetime,LocPath), TAIRelDatetime, (LocalDatetime,), x))
end
function calendarDifference(x::LocalDatetime, y::LocalDatetime)
    return checked(ccall((:calendarDifferenceLocalDatetimes,LocPath), RelCalCoords, (LocalDatetime, LocalDatetime), x, y))
end
# Adjust a LocalDatetime that was saved before leap seconds were added or the time zones were changed
#   If it was created with fa=1, the local time is preserved.  If fa=2, the instant is preserved.
function adjust(z::LocalDatetime)
    return checked(ccall((:adjustLocalDatetime,LocPath), LocalDatetime, (LocalDatetime,), z))
end
# LocalDatetime comparison functions.  The meanings are the same as for UTCDatetimes.
#   These compare instants in time, so the time zones can be different.
function ==(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:mustEqualLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function !=(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:mayNotEqualLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function ==′(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:isEqualMidpointLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function !=′(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:isNotEqualMidpointLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function ==″(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:canEqualLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function !=″(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:cannotEqualLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function ==‴(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:isEqualRangeLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function !=‴(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:isNotEqualRangeLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function >(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:mustBeGreaterLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function >′(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:isGreaterMidpointLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function >″(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:canBeGreaterLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function <(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:mustBeLessLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function <′(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:isLessMidpointLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function <″(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:canBeLessLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function >=(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:mustBeGreaterOrEqualLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function >=′(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:isGreaterOrEqualMidpointLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function >=″(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:mayBeGreaterOrEqualLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function <=(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:mustBeLessOrEqualLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function <=′(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:isLessOrEqualMidpointLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function <=″(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:mayBeLessOrEqualLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
# Difference between 2 LocalDatetimes
function -(x::LocalDatetime, y::LocalDatetime)
    return checked(ccall((:diffLocalDatetimes,LocPath), TAIRelDatetime,
                    (LocalDatetime, LocalDatetime),x,y))
end
# Add TAIRelDatetime to LocalDatetime
#    Set futureAdjust to 1
function +(x::LocalDatetime, y::TAIRelDatetime)
    return checked(ccall((:addRelToLocalDatetime,LocPath), LocalDatetime,
                    (LocalDatetime, TAIRelDatetime, UInt8),x,y,1))
end
# Add LocalDatetime to TAIRelDatetime
function +(x::TAIRelDatetime, y::LocalDatetime)
    return (y + x)
end
# Subtract TAIRelDatetime from LocalDatetime
#    Set futureAdjust to 1
function -(x::LocalDatetime, y::TAIRelDatetime)
    return checked(ccall((:subtractRelFromLocalDatetime,LocPath), LocalDatetime,
                    (LocalDatetime, TAIRelDatetime, UInt8),x,y,1))
end
# Add RelCalCoords to LocalDatetime, or subtract it.  The time of day is kept when the clocks change.
#    Set futureAdjust to 1
function +(x::LocalDatetime, y::RelCalCoords)
    return checked(ccall((:addRelCalToLocalDatetime,LocPath), LocalDatetime,
            (LocalDatetime, RelCalCoords, UInt8), x, y, 1))
end
+(x::RelCalCoords, y::LocalDatetime) = y + x
-(x::LocalDatetime, y::RelCalCoords) = x + (-y)
