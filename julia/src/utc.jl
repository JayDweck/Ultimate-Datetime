# A Datetime on the UTC calendar as described in the comment below
struct UTCDatetime
    dayOfMonth::UInt8
    month::UInt8 # 1 = Jan, 2 = Feb, ... 12 = Dec
    year::Int32  #= Positive years = CE, 0 = 1BCE, -1 = 2 BCE, ... -n = n+1 BCE
      Used a 32-bit value, even though years can go from 13e9 BCE
  to over 100e9 CE for 32-bit Ticks and 500e9 CE for 64-bit Ticks.
  The reason for this is to avoid creating two data strcutures,
  one that uses a 64-bit int for years and one that uses 2 32-bit
  ints.=#

    gigayear::Int8 #= Number of billions of years.  Using an 8-bit int limits
the value to 127 billion years. =#
    hour::UInt8 # Calendar hour
    minute::UInt8 # Calendar minute
    second::UInt8 #= Calendar second
                        nanosecond and attosecond have been removed from the utc data
                        structure, because they are large and quickly calculable from tai =#
    precision::Int8 #= 99=unspecified, 3=day, 2=hour, 1=minute, 0=second, -1=10^-1 second,
-n=10^-n second =#
    uncertainty::Int8 #= As a multiplier of precision - 0 = unspecified
For example, if precision=-3 and uncertainty=10, the time
is known to ± 10 milliseconds. =#
    futureAdjust::UInt8 #= If the value is nonzero, the tick count or datetime elements
are to be adjusted, if necessary, when leap seconds are added.
This is only applicable when a datetime past the end of the leap
second table is specified.  The tick count that is calculated for
this datetime will reflect the number of leap seconds known at the
time of specification.  If another leap second is added to the table
before the specified datetime, the tick count and the datetime elements
will be inconsistent.  I.e., the tick count will reflect the time one
second earlier.  If futureAdjust is 1, the tick count will be
recalculated to be consistent with the specified datetime on subsequent
calls to calcTicks.  If futureAdjust is 2, the datetime elements will
be adjusted to be consistent with the tick count on a subsequent
call to adjust.  If on a call to
calcTicks or adjust, the specified datetime is no longer
past the end of the table, futureAdjust will be set to 0,
indicating no further adjustments are required.   To avoid making
                            this data structure mutable, create a copy in these situations. =#
    tai::TAITicks # The tick count associated with this UTC datetime
    taiInit::UInt16 #= Bit field indicating status of initialization and error codes
0000h indicates initialized without error.
Other values indicate specification errors as per ccInit
=#
end
# UTCDatetime constructors
function UTCDatetime(; gy=0, y=0, year=y, m=1, month=m, d=1, day=d, h=0, hour=h, min=0, minute=min, s=0, second=s, ns=0, nanosecond=ns, as=0, attosecond=as,
                        dfrac=0.0, splusfrac=0.0, p=99, precision=p, u=0, uncertainty=u, c=0, calendar=c, f=1, futureAdjust=f)
    gyear, year, month, day, hour = gigayear(gy, year), yearPart(gy, year), byte(month), byte(day), byte(hour)
    precision, uncertainty, calendar = signedByte(named(precision, PRECISIONS)), signedByte(uncertainty), named(calendar, CALENDARS)
# Call appropriate constructor based on arguments specified
    hasParts = second != 0 || nanosecond != 0 || attosecond != 0
    if (dfrac != 0.0) + (splusfrac != 0.0) + hasParts > 1 || (dfrac != 0.0 && (hour != 0 || minute != 0))
        throw(ArgumentError(OVERSPECIFIED))
    elseif dfrac != 0.0
        utc = (ccall((:createUTCDatetimeFromDayFrac,UDTPath), UTCDatetime,
                (Int8, Int32, UInt8, UInt8, Float64, Int8, Int8, UInt32, UInt8),
                gyear, year, month, day, dfrac, precision, uncertainty, calendar, futureAdjust))
    elseif splusfrac != 0.0
        utc = (ccall((:createUTCDatetimeFromSecondFrac,UDTPath), UTCDatetime,
                (Int8, Int32, UInt8, UInt8, UInt8, UInt8, Float64, Int8, Int8, UInt32, UInt8),
                gyear, year, month, day, hour, byte(minute), splusfrac, precision, uncertainty, calendar, futureAdjust))
    else
        utc = (ccall((:createUTCDatetime,UDTPath), UTCDatetime,
                (Int8, Int32, UInt8, UInt8, UInt8, UInt8, UInt8, UInt32, UInt32, Int8, Int8, UInt32, UInt8),
                gyear, year, month, day, hour, byte(minute), byte(second), nanosecond, attosecond, precision, uncertainty, calendar, futureAdjust))
    end
    return checked(utc)
end
# Construct UTCDatetime from TAITicks
function UTCDatetime(tai::TAITicks; p = 99, u = 0, f = 1)
    utc = ccall((:deriveUTCDatetime,UDTPath), UTCDatetime,
            (TAITicks, Int8, Int8, Int8), tai, p, u, f)
    return checked(utc)
end
# Pretty print UTCDatetime
function show(io::IO, z::UTCDatetime)
    sbuf = Vector{UInt8}(undef,130)
    GC.@preserve sbuf begin
        buf = ccall((:asStringUTCDatetime,UDTPath), Cstring,
            (UTCDatetime, Ptr{UInt8}, UInt32), z, sbuf, 0)
        print(io, beautify(unsafe_string(buf)))
    end
end
# Print a UTCDatetime on a specified calendar basis
function showWithCalendar(z::UTCDatetime, c::UInt32; io = stdout)
    sbuf = Vector{UInt8}(undef,130)
    GC.@preserve sbuf begin
        buf = ccall((:asStringUTCDatetime,UDTPath), Cstring,
            (UTCDatetime, Ptr{UInt8}, UInt32), z, sbuf, c)
        print(io, beautify(unsafe_string(buf)))
    end
end
# Check validity of UTCDatetime parameters
function checkDatetimeElements(; gy = 0, y = 0, m = 1, d = 1, h = 0, min = 0, s = 0, ns = 0, as = 0,
                                p = 99, u = 0, c = 0, f = 1)
    return (ccall((:checkDatetimeElements,UDTPath), UInt16,
      (Int8, Int32, UInt8, UInt8, UInt8, UInt8, UInt8, UInt32, UInt32, Int8, Int8, UInt32, UInt8),
      gy, y, m, d, h, min, s, ns, as, p, u, c, f))
end
# Get nanoseconds and attoseconds from a UTCDatetime
#   Must be computed as they are not stored in the data structure to save space
function getNano(utc::UTCDatetime)
    return ccall((:getUTCNanosecond,UDTPath), UInt32,
            (UTCDatetime,), utc)
end
#
function getAtto(utc::UTCDatetime)
    return ccall((:getUTCAttosecond,UDTPath), UInt32,
            (UTCDatetime,), utc)
end
# UTCDatetime comparison functions
function ==(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:mustEqualUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function !=(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:mayNotEqualUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function ==′(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:isEqualMidpointUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function !=′(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:isNotEqualMidpointUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function ==″(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:canEqualUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function !=″(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:cannotEqualUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function ==‴(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:isEqualRangeUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function !=‴(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:isNotEqualRangeUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function >(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:mustBeGreaterUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function >′(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:isGreaterMidpointUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function >″(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:canBeGreaterUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function <(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:mustBeLessUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function <′(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:isLessMidpointUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function <″(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:canBeLessUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function >=(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:mustBeGreaterOrEqualUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function >=′(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:isGreaterOrEqualMidpointUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function >=″(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:mayBeGreaterOrEqualUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function <=(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:mustBeLessOrEqualUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function <=′(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:isLessOrEqualMidpointUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function <=″(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:mayBeLessOrEqualUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
