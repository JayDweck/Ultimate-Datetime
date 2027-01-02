# Define datatypes
# Tick count from epoch either uses 2 @ 64-bit unsigned integers or 4 @ 32-bit unsigned integers
#   based on how UltimateDatetimeDLL was built
const numTickBits = Int(ccall((:getTickBits,UDTPath), Cint, ()))
const maxTZNameLength = Int(ccall((:getMaxTZNameLength,LocPath), Cint, ()))
if(numTickBits == 64)
    struct TAITicks
        seconds::UInt64
        attoseconds::UInt64
    end
elseif(numTickBits == 32)
    struct TAITicks
        gigaseconds::UInt32
        seconds::UInt32
        nanoseconds::UInt32
        attoseconds::UInt32
    end
else
    error("The size of the ticks in UltimateDatetimeDLL is not known")
end
# Constructor
function TAITicks(; gs = 0, s = 0, ns = 0, as = 0)
    return (ccall((:createTicks,UDTPath), TAITicks,
                (UInt32, UInt32, UInt32, UInt32), gs, s, ns, as))
end
function ==(x::TAITicks, y::TAITicks)
  return (ccall((:isEqualTicks,UDTPath), Bool,
              (TAITicks, TAITicks), x, y))
end
function !=(x::TAITicks, y::TAITicks)
    return !(x == y)
end
function >(x::TAITicks, y::TAITicks)
  return (ccall((:isGreaterTicks,UDTPath), Bool,
                  (TAITicks, TAITicks),x,y))
end
function <=(x::TAITicks, y::TAITicks)
    return !(x > y)
end
function <(x::TAITicks, y::TAITicks)
  return (ccall((:isLessTicks,UDTPath), Bool,
                  (TAITicks, TAITicks),x,y))
end
function >=(x::TAITicks, y::TAITicks)
    return !(x < y)
end
# Pretty print TAITicks
function show(io::IO, z::TAITicks)
    buf = ccall((:asStringTAITicks,UDTPath), Cstring,
                    (TAITicks,),z)
    print(io, unsafe_string(buf))
end
# Relative ticks using 2 @ 64-bit unsigned integers or 4 @ 32-bit unsigned integers
#   Since the maximum value for attoseconds is 1e18 -1, save bits
#   by representing negative relative tick values by adding 1e18
#   to the number of attoseconds
if(numTickBits == 64)
    struct TAIRelTicks
        seconds::UInt64
        attoseconds::UInt64
    end
elseif(numTickBits == 32)
    struct TAIRelTicks
        gigaseconds::UInt32
        seconds::UInt32
        nanoseconds::UInt32
        attoseconds::UInt32
    end
else
    error("The size of the ticks in UltimateDatetimeDLL is not known")
end
# Constructor
function TAIRelTicks(; gs = 0, s = 0, ns = 0, as = 0, isneg = false)
    # Convert isneg to an integer
    isneg ? ineg = 1 : ineg = 0
    return (ccall((:createRelTicks,UDTPath), TAIRelTicks,
                (UInt32, UInt32, UInt32, UInt32, Int), gs, s, ns, as, ineg))
end
function ==(x::TAIRelTicks, y::TAIRelTicks)
  return (ccall((:isEqualRelTicks,UDTPath), Bool,
                  (TAIRelTicks, TAIRelTicks),x,y))
end
function !=(x::TAIRelTicks, y::TAIRelTicks)
    return !(x == y)
end
function >(x::TAIRelTicks, y::TAIRelTicks)
    return (ccall((:isGreaterRelTicks,UDTPath), Bool,
                    (TAIRelTicks, TAIRelTicks),x,y))
end
function <=(x::TAIRelTicks, y::TAIRelTicks)
    return !(x > y)
end
function <(x::TAIRelTicks, y::TAIRelTicks)
    return (ccall((:isLessRelTicks,UDTPath), Bool,
                    (TAIRelTicks, TAIRelTicks),x,y))
end
function >=(x::TAIRelTicks, y::TAIRelTicks)
    return !(x < y)
end
# Negate TAIRelTicks
function -(x::TAIRelTicks)
    return (ccall((:negateRelTicks,UDTPath), TAIRelTicks,
                    (TAIRelTicks, ),x))
end
# Pretty print TAIRelTicks
function show(io::IO, z::TAIRelTicks)
    buf = ccall((:asStringTAIRelTicks,UDTPath), Cstring,
                    (TAIRelTicks,),z)
    print(io, unsafe_string(buf))
end
# Difference between 2 ticks
function -(x::TAITicks, y::TAITicks)
    return (ccall((:diffTicks,UDTPath), TAIRelTicks,
                    (TAITicks, TAITicks),x,y))
end
# Add relative ticks to ticks
function +(x::TAITicks, y::TAIRelTicks)
    return (ccall((:addRelTicksToTicks,UDTPath), TAITicks,
                    (TAITicks, TAIRelTicks),x,y))
end
# Add ticks to relative ticks
function +(x::TAIRelTicks, y::TAITicks)
    return (y + x)
end
# Subtract relative ticks from ticks
function -(x::TAITicks, y::TAIRelTicks)
    return (ccall((:subtractRelTicksFromTicks,UDTPath), TAITicks,
                    (TAITicks, TAIRelTicks),x,y))
end
# Add relative ticks to relative ticks
function +(x::TAIRelTicks, y::TAIRelTicks)
    return (ccall((:addRelTicks,UDTPath), TAIRelTicks,
                    (TAIRelTicks, TAIRelTicks),x,y))
end
# Subtract relative ticks from relative ticks
function -(x::TAIRelTicks, y::TAIRelTicks)
    return (ccall((:subtractRelTicks,UDTPath), TAIRelTicks,
                    (TAIRelTicks, TAIRelTicks),x,y))
end
