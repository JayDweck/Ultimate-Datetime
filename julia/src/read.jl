# Read dates and times from text, write ISO 8601, and find clock changes and versions
@noinline function throwReading(code, text)
    code == 0x0003 && throw(InvalidDatetimeError("$(repr(text)) is not a date and time that can be read.  Use a form such as 20190304, " *
        "2019-03-04 10:00 or 4-Mar-2019 10:00 ± 5 minutes.", code))
    code == 0x8000 && throw(RepeatedTimeError("The clocks went back, so the local time in $(repr(text)) happened twice.  Add (-) for the first " *
        "or (+) for the second, or the offset from UTC, such as -04:00.", code))
    throwDate(code)
end
# C would stop at a character of 0, and ignore the rest
wholeText(text::AbstractString) = '\0' in text ? "" : String(text)
"""
    UTCDatetime(text)

Read a UTC time, such as "2019-03-04 10:00 ± 5 minutes", or what `string` and `isoString` write.  20190304, 2019-03-04 and 4-Mar-2019
are clear.  Avoid 03/04/2019, which is 4 March, as in the US, and 03.04.2019, which is 3 April, as in the UK.  Without an uncertainty,
the digits are the precision: 20190304 is the whole day.
"""
function UTCDatetime(text::AbstractString; fa=1, futureAdjust=fa)
    x = ccall((:readUTCDatetime,UDTPath), UTCDatetime, (Cstring, UInt8), wholeText(text), byte(futureAdjust))
    return x.taiInit == 0 ? x : throwReading(x.taiInit, text)
end
"""
    LocalDatetime(text, zone="")

Read a local time, such as "2019-03-04 10:00 America/New_York".  `zone` is for text that has no time zone.  If that text has an offset
from UTC, or is in UTC, it is converted to `zone`.  See `UTCDatetime(text)` for the forms of dates.
"""
function LocalDatetime(text::AbstractString, zone::AbstractString=""; fa=1, futureAdjust=fa)
    x = ccall((:readLocalDatetime,LocPath), LocalDatetime, (Cstring, Cstring, UInt8), wholeText(text), zone, byte(futureAdjust))
    return x.ldtInit == 0 ? x : throwReading(x.ldtInit, text)
end
"ISO 8601 text, such as 2019-03-04T10:00:00-05:00, without the uncertainty or the name of the time zone"
function isoString(x::UTCDatetime)
    sbuf = Vector{UInt8}(undef,130)
    return GC.@preserve sbuf unsafe_string(ccall((:asISOUTCDatetime,UDTPath), Cstring, (UTCDatetime, Ptr{UInt8}), x, sbuf))
end
function isoString(x::LocalDatetime)
    sbuf = Vector{UInt8}(undef,130)
    return GC.@preserve sbuf unsafe_string(ccall((:asISOLocalDatetime,LocPath), Cstring, (LocalDatetime, Ptr{UInt8}), x, sbuf))
end
"The first instant after the clocks next change in this time zone, or `nothing` if there is no later change"
function nextClockChange(x::LocalDatetime)
    y = ccall((:nextClockChange,LocPath), LocalDatetime, (LocalDatetime,), x)
    return y.ldtInit == 0x0002 ? nothing : checked(y)
end
"The first instant after the clocks last changed before this time, or `nothing` if there is no earlier change"
function previousClockChange(x::LocalDatetime)
    y = ccall((:previousClockChange,LocPath), LocalDatetime, (LocalDatetime,), x)
    return y.ldtInit == 0x0001 ? nothing : checked(y)
end
# What the C library has.  Saved times may need adjust after any of these changes.
"The version of the C library, such as 2.2.0"
libraryVersion() = unsafe_string(ccall((:getLibraryVersion,UDTPath), Cstring, ()))
"The release of the IANA time zones in the C library, such as 2026f"
timeZoneVersion() = unsafe_string(ccall((:getTimeZoneDataVersion,LocPath), Cstring, ()))
"The date of the last leap second that the C library knows"
lastLeapSecond() = checked(ccall((:getLastLeapSecond,UDTPath), DateCoords, ()))
