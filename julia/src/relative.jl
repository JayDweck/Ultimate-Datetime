# Relative datetime based on TAI ticks
#  Gigaday, day, hour, minute, second representation of
#    relative ticks.  Each element is measured in
#    TAI space, using a standard number of SI seconds,
#    e.g., day is 86400 seconds, hour is 3600 seconds.
struct TAIRelDatetime
    gigadays::UInt32
    days::UInt32
    hours::UInt8
    minutes::UInt8
    seconds::UInt8
    precision::Int8 #= 99=unspecified, 3=day, 2=hour, 1=minute, 0=second, -1=10^-1 second,
-n=10^-n second =#
    uncertainty::Int8 #= As a multiplier of precision - 0 = unspecified
For example, if precision=-3 and uncertainty=10, the time
is known to ± 10 milliseconds. =#
    relTicks::TAIRelTicks
    relInit::UInt8 #= Bit field indicating status of initialization and error codes
00h indicates initialized without error.
Other values indicate specification errors as follows, by bit number:
1 Relative datetime greater than max, 2 Days >= 1e9,
3 Hours > 23,                      4 Minutes > 59,
5 Seconds > 59,              6 Nano >= 1e9,
7 Atto >= 1e9, 8 Invalid Precision =#
end
# TAIRelDatetime constructors
#   The parts can be any whole numbers, and are added together: TAIRelDatetime(hours=36) is 1 day and 12 hours
function TAIRelDatetime(; gd=0, d=0, days=d, h=0, hours=h, m=0, minutes=m, s=0, seconds=s, ns=0, nanoseconds=ns, as=0, attoseconds=as,
                        dfrac=0.0, splusfrac=0.0, isneg=false, p=99, precision=p, u=0, uncertainty=u)
    code, size = lengthPrecision(precision), signedByte(uncertainty)
    # dfrac and splusfrac specify the entire length, so cannot be combined with the other elements
    hasParts = gd != 0 || days != 0 || hours != 0 || minutes != 0 || seconds != 0 || nanoseconds != 0 || attoseconds != 0
    if (dfrac != 0.0) + (splusfrac != 0.0) + hasParts > 1
        throw(ArgumentError(OVERSPECIFIED))
    elseif dfrac != 0.0
        return checked(ccall((:createTAIRelDatetimeFromDayFrac,UDTPath), TAIRelDatetime, (Float64, Int8, Int8), isneg ? -abs(dfrac) : dfrac, code, size))
    elseif splusfrac != 0.0
        return checked(ccall((:createTAIRelDatetimeFromSecondFrac,UDTPath), TAIRelDatetime, (Float64, Int8, Int8), isneg ? -abs(splusfrac) : splusfrac, code, size))
    end
    total = (((Int128(gd) * 10^9 + days) * 24 + hours) * 60 + minutes) * 60 + seconds
    part = Int128(nanoseconds) * 10^9 + attoseconds
    total, part = total + fld(part, 10^18), mod(part, 10^18)
    isneg && ((total, part) = part == 0 ? (-total, part) : (-total - 1, 10^18 - part))
    negative = total < 0
    negative && ((total, part) = part == 0 ? (-total, part) : (-total - 1, 10^18 - part))
    day = total ÷ 86400
    return checked(ccall((:createTAIRelDatetime,UDTPath), TAIRelDatetime,
            (UInt16, UInt32, UInt8, UInt8, UInt8, UInt32, UInt32, Cint, Int8, Int8),
            min(day ÷ 10^9, 65535), day % 10^9, total ÷ 3600 % 24, total ÷ 60 % 60, total % 60, part ÷ 10^9, part % 10^9, negative, code, size))
end
# Pretty print TAIRelDatetime
function show(io::IO, z::TAIRelDatetime)
    sbuf = Vector{UInt8}(undef,100)
    GC.@preserve sbuf begin
        buf = ccall((:asStringTAIRelDatetime,UDTPath), Cstring,
            (TAIRelDatetime, Ptr{UInt8}), z, sbuf)
        print(io, beautify(unsafe_string(buf)))
    end
end
# Negate TAIRelDatetime
function -(x::TAIRelDatetime)
  return (ccall((:negateRelDatetime,UDTPath), TAIRelDatetime,
                  (TAIRelDatetime, ),x))
end
# TAIRelDatetime comparison functions
function ==(x::TAIRelDatetime, y::TAIRelDatetime)
  return (ccall((:isEqualRelDatetimes,UDTPath), Bool,
                  (TAIRelDatetime, TAIRelDatetime),x,y))
end
function !=(x::TAIRelDatetime, y::TAIRelDatetime)
    return !(x == y)
end
function >(x::TAIRelDatetime, y::TAIRelDatetime)
    return (ccall((:isGreaterRelDatetimes,UDTPath), Bool,
                    (TAIRelDatetime, TAIRelDatetime),x,y))
end
function <=(x::TAIRelDatetime, y::TAIRelDatetime)
    return !(x > y)
end
function <(x::TAIRelDatetime, y::TAIRelDatetime)
    return (ccall((:isLessRelDatetimes,UDTPath), Bool,
                    (TAIRelDatetime, TAIRelDatetime),x,y))
end
function >=(x::TAIRelDatetime, y::TAIRelDatetime)
    return !(x < y)
end
# Add 2 TAIRelDatetimes
function +(x::TAIRelDatetime, y::TAIRelDatetime)
    return checked(ccall((:addRelDatetimes,UDTPath), TAIRelDatetime,
                    (TAIRelDatetime, TAIRelDatetime),x,y))
end
# Subtract 2 TAIRelDatetimes
function -(x::TAIRelDatetime, y::TAIRelDatetime)
    return checked(ccall((:subtractRelDatetimes,UDTPath), TAIRelDatetime,
                    (TAIRelDatetime, TAIRelDatetime),x,y))
end
# Multiply a TAIRelDatetime by a 32-bit integer
function *(x::Int, y::TAIRelDatetime)
    return checked(ccall((:intMultRelDatetime,UDTPath), TAIRelDatetime,
                    (Int32, TAIRelDatetime),x,y))
end
# Multiply a 32-bit integer by a TAIRelDatetimes
function *(x::TAIRelDatetime, y::Int)
    return y*x
end
