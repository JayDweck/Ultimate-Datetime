struct UTCOffset
#= A UTCOffset is used to translate from local time coordinates to UTC.
The elements are specified as calendar coordinates, instead of as
a relative datetime, since the local time cannot be converted to
ticks prior to the conversion to UTC =#
isNegative:: UInt8 # 0 for positive, 1 for negative
days:: UInt8  # allow offsets with 0 or 1 day.  Used for offsets >= 24 hours.
hours:: UInt8 # hours in the offset.  If >=24 hours, set days to 1.
minutes:: UInt8 # minutes in the offset
seconds:: UInt8 # seconds in the offset.  Seconds only allowed prior to
# the advent of legal time zones
hundredths:: UInt8 # hundredths of a second in the offset
    offsetType:: UInt8 # Offset type: 0 = u to s, 1 = s to w, 2 = u to w, 3 = w to w
   #    Type 3 represents a jump from the end of one period to the beginning of the next
uOffInit:: UInt8 #= Bit field indicating status of initialization and error codes
0000h indicates initialized without error.
Other values indicate specification errors as follows, by bit number:
1 Invalid isNegative, 2 Days > 1,
3 Hours > 23, 4 Minutes > 59,
5 Seconds > 59, 6 Hundredths > 99
                     7 Type > 3, 8 Invalid Operation - attempt to generate
an offset via an invalid operation
=#
end
# UTCOffset constructor
function UTCOffset(; isneg = 0, d = 0, h = 0, m = 0, s = 0, hnd = 0, typ = "u-s")
    y = (ccall((:createUTCOffset,LocPath), UTCOffset,
            (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, Cstring),isneg, d, h, m, s, hnd, typ))
    return checked(y)
end
# Pretty print UTCOffset
function show(io::IO, z::UTCOffset)
    buf = ccall((:asStringUTCOffset,LocPath), Cstring,
            (UTCOffset,), z)
    print(io, unsafe_string(buf))
end
# UTCOffset comparison functions
function ==(x::UTCOffset, y::UTCOffset)
  return (ccall((:isEqualUTCOffsets,LocPath), Bool,
                  (UTCOffset, UTCOffset),x,y))
end
function !=(x::UTCOffset, y::UTCOffset)
    return !(x == y)
end
function >(x::UTCOffset, y::UTCOffset)
    return (ccall((:isGreaterUTCOffsets,LocPath), Bool,
                    (UTCOffset, UTCOffset),x,y))
end
function <=(x::UTCOffset, y::UTCOffset)
    return !(x > y)
end
function <(x::UTCOffset, y::UTCOffset)
    return (ccall((:isLessUTCOffsets,LocPath), Bool,
                    (UTCOffset, UTCOffset),x,y))
end
function >=(x::UTCOffset, y::UTCOffset)
    return !(x < y)
end
# Negate UTCOffset
function -(x::UTCOffset)
  return (ccall((:negateUTCOffset,LocPath), UTCOffset,
                  (UTCOffset, ),x))
end
# Absolute value of a UTCOffset
function abs(x::UTCOffset)
  return (ccall((:absValueUTCOffset,LocPath), UTCOffset,
                  (UTCOffset, ),x))
end
# Add 2 UTCOffsets
function +(x::UTCOffset, y::UTCOffset)
    z = ccall((:addUTCOffsets,LocPath), UTCOffset,
                    (UTCOffset, UTCOffset),x,y)
    return checked(z)
end
# Subtract 2 UTCOffsets
function -(x::UTCOffset, y::UTCOffset)
    z = ccall((:subtractUTCOffsets,LocPath), UTCOffset,
                    (UTCOffset, UTCOffset),x,y)
    return checked(z)
end
# Offset a CalCoords by a UTCOffset
function +(x::CalCoords, y::UTCOffset)
    z = ccall((:offsetCalCoords,LocPath), CalCoords,
                    (CalCoords, UTCOffset),x,y)
    return checked(z)
end
