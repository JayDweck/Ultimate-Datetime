# Errors
"""A date, time or length of time is not valid.  `code` has the reasons, as in Appendix G of the manual."""
abstract type DatetimeError <: Exception end
struct InvalidDatetimeError <: DatetimeError
    message::String
    code::UInt16
end
"The clocks went forward and skipped this local time"
struct SkippedTimeError <: DatetimeError
    message::String
    code::UInt16
end
"The clocks went back and repeated this local time, and `occurrence`, or `ba`, was not given"
struct RepeatedTimeError <: DatetimeError
    message::String
    code::UInt16
end
"The result is before the Big Bang or after the year 99,999,999,999"
struct DateRangeError <: DatetimeError
    message::String
    code::UInt16
end
Base.showerror(io::IO, e::DatetimeError) = print(io, nameof(typeof(e)), ": ", e.message)

const OVERSPECIFIED = "Give the time in only one way: as hours, minutes and seconds, as dfrac, or as splusfrac"
const PRECISION_HELP = ".  The largest uncertainty is 59 seconds, 59 minutes, 23 hours, 29 days or 11 months, and 9 of any " *
    "other unit.  E.g., for 50 megayears, use p=12, which is 10 megayears, and u=5."

# The reasons as text, from the C library
function reasons(report, code)
    sbuf = Vector{UInt8}(undef,800)
    text = GC.@preserve sbuf unsafe_string(report(code, sbuf))
    return join(filter(!isempty, strip.(replace.(split(text, "\n"), "FAILED " => ""))), ".  ")
end
dateReasons(code) = reasons((code, sbuf) -> ccall((:reportUTCConstructionError,UDTPath), Cstring, (UInt16, Ptr{UInt8}, Cint, Cint), code, sbuf, 800, 0), code)
lengthReasons(code) = reasons((code, sbuf) -> ccall((:reportTAIRelConstructionError,UDTPath), Cstring, (UInt8, Ptr{UInt8}, Cint, Cint), code, sbuf, 800, 0), code)
offsetReasons(code) = reasons((code, sbuf) -> ccall((:reportUTCOffsetConstructionError,LocPath), Cstring, (UInt16, Ptr{UInt8}, Cint, Cint), code, sbuf, 800, 0), code)

@noinline function throwDate(code)
    code == 0x4000 && throw(SkippedTimeError("The clocks went forward and skipped this local time", code))
    code == 0x8000 && throw(RepeatedTimeError("The clocks went back, so this local time happened twice.  Use occurrence=1 for the first or occurrence=2 for the second.", code))
    message = dateReasons(code) * (code & 0x0400 != 0 ? PRECISION_HELP : "")
    throw((code == 0x0001 || code == 0x0002 ? DateRangeError : InvalidDatetimeError)(message, code))
end
@noinline function throwLength(code)
    code == 0x40 && throw(InvalidDatetimeError("Invalid end of month convention", code))
    throw((code == 0x01 ? DateRangeError : InvalidDatetimeError)(lengthReasons(code), code))
end
@noinline throwOffset(code) = throw(InvalidDatetimeError(offsetReasons(code), code))

# Return a value from the C library, or throw an exception if it is not valid
checked(x::UTCDatetime) = x.taiInit == 0 ? x : throwDate(x.taiInit)
checked(x::LocalDatetime) = x.ldtInit == 0 ? x : throwDate(x.ldtInit)
checked(x::LocalCalCoordsDT) = x.lccInit == 0 ? x : throwDate(x.lccInit)
checked(x::CalCoords) = x.ccInit == 0 ? x : throwDate(x.ccInit)
checked(x::DateCoords) = x.dateInit == 0 ? x : throwDate(x.dateInit)
checked(x::TAIRelDatetime) = x.relInit == 0 ? x : throwLength(x.relInit)
checked(x::RelCalCoords) = x.rccInit == 0 ? x : throwLength(x.rccInit)
checked(x::UTCOffset) = x.uOffInit == 0 ? x : throwOffset(x.uOffInit)
