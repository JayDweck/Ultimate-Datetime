# Define a struct for date coordinates
struct DateCoords
    gigayear:: Int8
    year:: Int32
    month:: UInt8
    dayOfMonth:: UInt8
    calendar:: UInt32 #= 0 indicates Gregorian calendar with earliest last Julian date
                               1 indicates Julian calendar, so no last Julian date
                               2 indicates Swedish calendar, so 2/17/1753 is last Julian date
                               > 10000000 indicates encoded last Julian date yyyymmdd =#
    dateInit:: UInt16 #= Bit field indicating status of initialization and error codes
                    0000b indicates initialized without error
                    Other values indicate specification errors as follows as per ccInit
                    =#
end
# DateCoords constructors
#   From month, day, year
function DateCoords(m::Number, d::Number, y::Number; cal=0, calendar=cal, gy=0)
    y = (ccall((:createDateCoords,UDTPath), DateCoords,
            (Int8, Int32, UInt8, UInt8, UInt32), gigayear(gy, y), yearPart(gy, y), byte(m), byte(d), named(calendar, CALENDARS)))
    return checked(y)
end
#   From year and day of year
function DateCoords(dayOfYear::Number, y::Number; cal=0, calendar=cal, gy=0)
    y = (ccall((:createDateCoordsFromDayOfYear,UDTPath), DateCoords,
            (Int8, Int32, UInt32, UInt32), gigayear(gy, y), yearPart(gy, y), dayOfYear, named(calendar, CALENDARS)))
    return checked(y)
end
#   From year and weekday rule
function DateCoords(y::Number, m::Number, w::Number, d::Number; cal=0, calendar=cal, gy=0, after=1)
    y = (ccall((:createDateCoordsFromWeekdayRule,UDTPath), DateCoords,
            (Int8, Int32, UInt8, UInt8, UInt8, UInt8, UInt32), gigayear(gy, y), yearPart(gy, y), byte(m), byte(after), byte(w), byte(d), named(calendar, CALENDARS)))
    return checked(y)
end
# Pretty print DateCoords
function show(io::IO, z::DateCoords)
    sbuf = Vector{UInt8}(undef,130)
    GC.@preserve sbuf begin
        buf = ccall((:asStringDateCoords,UDTPath), Cstring,
            (DateCoords, Ptr{UInt8}), z, sbuf)
        # The C library adds midnight and UTC, which a date does not have
        print(io, replace(unsafe_string(buf), r" 00:00:00\.0{9} 0{9} (UTC|Universal)" => ""))
    end
end
# DateCoords comparison functions
function ==(x::DateCoords, y::DateCoords)
  return (ccall((:isEqualDateCoords,UDTPath), Bool,
                  (DateCoords, DateCoords),x,y))
end
function !=(x::DateCoords, y::DateCoords)
    return !(x == y)
end
function >(x::DateCoords, y::DateCoords)
    return (ccall((:isGreaterDateCoords,UDTPath), Bool,
                    (DateCoords, DateCoords),x,y))
end
function <=(x::DateCoords, y::DateCoords)
    return !(x > y)
end
function <(x::DateCoords, y::DateCoords)
    return (ccall((:isLessDateCoords,UDTPath), Bool,
                    (DateCoords, DateCoords),x,y))
end
function >=(x::DateCoords, y::DateCoords)
    return !(x < y)
end
# Convert DateCoords between calendars
#   Convert to a date on the UTC Gregorian calendar
function asGregorian(x::DateCoords)
    return checked(ccall((:convertToUTCGregorian,UDTPath), DateCoords,
                    (DateCoords, ),x))
end
#  Convert to a date on the Julian calendar
function asJulian(x::DateCoords)
    return checked(ccall((:convertToJulian,UDTPath), DateCoords,
                    (DateCoords, ),x))
end
# Convert to a date on a specified calendar
function asCalendar(x::DateCoords, y::Union{Number, Symbol})
    return checked(ccall((:convertToCalendar,UDTPath), DateCoords,
                    (DateCoords, UInt32), x, named(y, CALENDARS)))
end
# Extract day of year from DateCoords
function dayOfYear(x::DateCoords)
    return (ccall((:dayOfYearFromDate,UDTPath), Int,
                    (DateCoords, ),x))
end
# Define a struct for time coordinates.  Only used as part of CalCoords struct.
struct TimeCoords
    hour:: UInt8
    minute:: UInt8
    second:: UInt8
    nanosecond:: UInt32
    attosecond:: UInt32
    timeInit:: UInt16
end
# Define a struct for calendar coordinates
struct CalCoords
    date:: DateCoords
    time:: TimeCoords
    ccInit:: UInt16 #= Bit field indicating status of initialization and error codes
                        0000h indicates initialized without error.
                        Other values indicate specification errors as follows, by bit number:
                        1 Date before the Big Bang, 2 GigaYear >= 100,
                        3 Invalid Year <= -1e9 || >= 1e9, 4 Invalid month,
                        5 Invalid day of the month, 6 Invalid calendar,
                        7 Hour > 23 or Min > 59 or Sec > 60, 8 Nanosecond >= 1e9,
                        9 Attosecond >= 1e9, 10 Not a leap second, but second == 60,
                        11 Invalid precision, 12 Invalid futureAdjust,
                        13 Invalid timezone, 14 Invalid frame of reference,
                        15 Invalid dateime (skipped period), 16 Missing disambiguation
=#
end
# CalCoords constructors
#   From month, day, year
function CalCoords(m::Number, d::Number, y::Number; cal=0, calendar=cal, gy=0, h=0, hour=h, min=0, minute=min, s=0, second=s, ns=0, nanosecond=ns, as=0, attosecond=as)
    y = (ccall((:createCalCoords,UDTPath), CalCoords,
            (Int8, Int32, UInt8, UInt8, UInt8, UInt8, UInt8,
            UInt32, UInt32, UInt32), gigayear(gy, y), yearPart(gy, y), byte(m), byte(d), byte(hour), byte(minute), byte(second),
            nanosecond, attosecond, named(calendar, CALENDARS)))
    return checked(y)
end
#   From year and day of year
function CalCoords(dayOfYear::Number, y::Number; cal=0, calendar=cal, gy=0, h=0, hour=h, min=0, minute=min, s=0, second=s, ns=0, nanosecond=ns, as=0, attosecond=as)
    y = (ccall((:createCalCoordsFromDayOfYear,UDTPath), CalCoords,
            (Int8, Int32, UInt32, UInt8, UInt8, UInt8, UInt32, UInt32, UInt32),
            gigayear(gy, y), yearPart(gy, y), dayOfYear, byte(hour), byte(minute), byte(second), nanosecond, attosecond, named(calendar, CALENDARS)))
    return checked(y)
end
#   From year and weekday rule
function CalCoords(y::Number, m::Number, w::Number, d::Number; cal=0, calendar=cal, gy=0, after=1,
    h=0, hour=h, min=0, minute=min, s=0, second=s, ns=0, nanosecond=ns, as=0, attosecond=as)
    y = (ccall((:createCalCoordsFromWeekdayRule,UDTPath), CalCoords,
            (Int8, Int32, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt32,
            UInt32, UInt32),
            gigayear(gy, y), yearPart(gy, y), byte(m), byte(after), byte(w), byte(d), byte(hour), byte(minute), byte(second), nanosecond, attosecond,
            named(calendar, CALENDARS)))
    return checked(y)
end
# Pretty print CalCoords
function show(io::IO, z::CalCoords)
    sbuf = Vector{UInt8}(undef,130)
    GC.@preserve sbuf begin
        buf = ccall((:asStringCalCoords,UDTPath), Cstring,
            (CalCoords, Ptr{UInt8}), z, sbuf)
        # The C library adds UTC, but this has no time zone
        print(io, replace(unsafe_string(buf), r" (UTC|Universal)(?= |$)" => ""))
    end
end
# CalCoords comparison functions
function ==(x::CalCoords, y::CalCoords)
  return (ccall((:isEqualCalCoords,UDTPath), Bool,
                  (CalCoords, CalCoords),x,y))
end
function !=(x::CalCoords, y::CalCoords)
    return !(x == y)
end
function >(x::CalCoords, y::CalCoords)
    return (ccall((:isGreaterCalCoords,UDTPath), Bool,
                    (CalCoords, CalCoords),x,y))
end
function <=(x::CalCoords, y::CalCoords)
    return !(x > y)
end
function <(x::CalCoords, y::CalCoords)
    return (ccall((:isLessCalCoords,UDTPath), Bool,
                    (CalCoords, CalCoords),x,y))
end
function >=(x::CalCoords, y::CalCoords)
    return !(x < y)
end
# Convert CalCoords between calendars
#   Convert to a datetime on the UTC Gregorian calendar
function asGregorian(x::CalCoords)
    return checked(ccall((:convertCalToUTCGregorian,UDTPath), CalCoords,
                    (CalCoords, ),x))
end
#  Convert to a datetime on the Julian calendar
function asJulian(x::CalCoords)
    return checked(ccall((:convertCalToJulian,UDTPath), CalCoords,
                    (CalCoords, ),x))
end
# Convert to a datetime on a specified calendar
function asCalendar(x::CalCoords, y::Union{Number, Symbol})
    return checked(ccall((:convertCalToCalendar,UDTPath), CalCoords,
                    (CalCoords, UInt32), x, named(y, CALENDARS)))
end
# End of month conventions, for when adding or subtracting years and months results in a day that does not exist
const LDOM = 0x00 # Last day of the month: 31 Jan 2019 + 1 month = 28 Feb 2019.  This is the default.
const NDONM = 0x01 # Continue the missing days in the next month: 31 Jan 2019 + 1 month = 3 Mar 2019
const EOMError = 0x02 # Report an error
# Relative calendar coordinates, e.g., 1 year, 2 months and 3 days
struct RelCalCoords
    isNegative::UInt8 # 1 for negative, which applies to all of the elements
    gigayears::UInt8
    years::UInt32
    months::UInt8 # 0 - 11.  12 or more months are converted to years.
    days::UInt32 # Days are not converted to months, as there is no exact conversion
    hours::UInt8 # 24 hours are converted to a day
    minutes::UInt8
    seconds::UInt8
    nanoseconds::UInt32
    attoseconds::UInt32
    precision::Int8 # As for a UTCDatetime
    uncertainty::Int8
    rccInit::UInt8 # 0 indicates initialized without error.  The error codes are the same as for a TAIRelDatetime.
    endOfMonth::UInt8 # The end of month convention
end
# RelCalCoords constructor
#   The parts can be any whole numbers of the same sign.  Days do not become months.
function RelCalCoords(; gy=0, y=0, years=y, m=0, months=m, d=0, days=d, h=0, hours=h, min=0, minutes=min, s=0, seconds=s, ns=0, nanoseconds=ns,
    as=0, attoseconds=as, isneg=false, p=99, precision=p, u=0, uncertainty=u, eom=LDOM, endOfMonth=eom)
    all = (gy, years, months, days, hours, minutes, seconds, nanoseconds, attoseconds)
    any(<(0), all) && any(>(0), all) && throw(ArgumentError("The parts of a RelCalCoords cannot have different signs"))
    negative = any(<(0), all) != isneg
    month = abs((Int128(gy) * 10^9 + years) * 12 + months)
    part = abs(Int128(nanoseconds) * 10^9 + attoseconds)
    total = abs(((Int128(days) * 24 + hours) * 60 + minutes) * 60 + seconds) + part ÷ 10^18
    part %= 10^18
    (month ÷ 12 ÷ 10^9 > 255 || total ÷ 86400 > typemax(UInt32)) && throw(DateRangeError("The period is longer than all of time", 0x01))
    return checked(ccall((:createRelCalCoords,UDTPath), RelCalCoords,
            (UInt8, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt8, Int8, Int8, UInt8),
            month ÷ 12 ÷ 10^9, month ÷ 12 % 10^9, month % 12, total ÷ 86400, total ÷ 3600 % 24, total ÷ 60 % 60, total % 60, part ÷ 10^9, part % 10^9,
            negative, signedByte(named(precision, PRECISIONS)), signedByte(uncertainty), endOfMonth))
end
# Pretty print RelCalCoords
function show(io::IO, z::RelCalCoords)
    sbuf = Vector{UInt8}(undef,130)
    GC.@preserve sbuf begin
        buf = ccall((:asStringRelCalCoords,UDTPath), Cstring, (RelCalCoords, Ptr{UInt8}), z, sbuf)
        print(io, beautify(unsafe_string(buf)))
    end
end
# Negate RelCalCoords
function -(x::RelCalCoords)
    return ccall((:negateRelCalCoords,UDTPath), RelCalCoords, (RelCalCoords,), x)
end
# Add RelCalCoords to CalCoords
function +(x::CalCoords, y::RelCalCoords)
    z = ccall((:addRelCalToCalCoords,UDTPath), CalCoords, (CalCoords, RelCalCoords), x, y)
    return checked(z)
end
# Subtract CalCoords.  The result is the RelCalCoords to add to y to obtain x.
function -(x::CalCoords, y::CalCoords)
    return checked(ccall((:diffCalCoords,UDTPath), RelCalCoords, (CalCoords, CalCoords), x, y))
end
# Add RelCalCoords to UTCDatetime
#    Set futureAdjust to 1
function +(x::UTCDatetime, y::RelCalCoords)
    z = ccall((:addRelCalToUTCDatetime,UDTPath), UTCDatetime, (UTCDatetime, RelCalCoords, UInt8), x, y, 1)
    return checked(z)
end
# Add in the opposite order
+(x::RelCalCoords, y::Union{CalCoords, UTCDatetime}) = y + x
# Subtract RelCalCoords
-(x::Union{CalCoords, UTCDatetime}, y::RelCalCoords) = x + (-y)
