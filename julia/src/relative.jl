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
function TAIRelDatetime(; gd = 0, d = 0, h = 0, m = 0, s = 0, ns = 0, as = 0,
                        dfrac = 0.0, splusfrac = 0.0, isneg=false, p = 99, u = 0)
# Call appropriate constructor based on arguments specified
    # Check for valid h, m, s, ns, as specification
    # Convert isneg to an integer
    isneg ? ineg = 1 : ineg = 0
    # dfrac and splusfrac specify the entire length, so cannot be combined with the other elements
    if (dfrac != 0.0 || splusfrac != 0.0) && (gd != 0 || d != 0 || h != 0 || m != 0)
        throw(ArgumentError(OVERSPECIFIED))
    end
    if isneg
        dfrac = -abs(dfrac)
        splusfrac = -abs(splusfrac)
    end
    if (s != 0 || ns != 0 || as != 0)
        if (dfrac != 0.0 || splusfrac != 0.0)
            throw(ArgumentError(OVERSPECIFIED))
        else
            rel = (ccall((:createTAIRelDatetime,UDTPath), TAIRelDatetime,
                    (UInt16, UInt32, UInt8, UInt8, UInt8, UInt32, UInt32, Int, Int8, Int8),
                    gd, d, h, m, s, ns, as, ineg, p, u))
        end
    # Check for valid day fraction specification
    elseif  (dfrac != 0)
        if (splusfrac != 0.0 || h != 0 || m != 0)
            throw(ArgumentError(OVERSPECIFIED))
        else
            rel = (ccall((:createTAIRelDatetimeFromDayFrac,UDTPath), TAIRelDatetime,
                    (Float64, Int8, Int8), dfrac, p, u))
        end
    # Check for valid second plus fraction specification
    elseif (splusfrac != 0.0)
        rel = (ccall((:createTAIRelDatetimeFromSecondFrac,UDTPath), TAIRelDatetime,
        (Float64, Int8, Int8), splusfrac, p, u))
    else
        # All calls will give equivalent results
        rel = (ccall((:createTAIRelDatetime,UDTPath), TAIRelDatetime,
                (UInt16, UInt32, UInt8, UInt8, UInt8, UInt32, UInt32, Int, Int8, Int8),
                gd, d, h, m, s, ns, as, ineg, p, u))
    end
    return checked(rel)
end
# Pretty print TAIRelDatetime
function show(io::IO, z::TAIRelDatetime)
    sbuf = Vector{UInt8}(undef,100)
    GC.@preserve sbuf begin
        buf = ccall((:asStringTAIRelDatetime,UDTPath), Cstring,
            (TAIRelDatetime, Ptr{UInt8}), z, sbuf)
        print(io, unsafe_string(buf))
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
