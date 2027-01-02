# Multiply a TAIRelDatetime by an uncertain floating point value
function *(x::UncertainFloat64, y::TAIRelDatetime)
    return checked(ccall((:doubleMultRelDatetime,UDTPath), TAIRelDatetime,
                    (UncertainFloat64, TAIRelDatetime),x,y))
end
# Multiply an uncertain floating point value by a TAIRelDatetime
function *(x::TAIRelDatetime, y::UncertainFloat64)
    return y * x
end
# Multiply a TAIRelDatetime by a floating point value
function *(x::Float64, y::TAIRelDatetime)
    # Use the uncertain multiplication function
    return UncertainFloat64(x) * y
end
# Multiply a floating point value by a TAIRelDatetime
function *(x::TAIRelDatetime, y::Float64)
    return y * x
end
# Divide a TAIRelDatetime by a TAIRelDatetime
function Base.:/(x::TAIRelDatetime, y::TAIRelDatetime)
    return (ccall((:ratioRelDatetimes,UDTPath), UncertainFloat64,
                    (TAIRelDatetime, TAIRelDatetime),x,y))
end
# Difference between 2 UTCDatetimes
function -(x::UTCDatetime, y::UTCDatetime)
    return checked(ccall((:diffUTCDatetimes,UDTPath), TAIRelDatetime,
                    (UTCDatetime, UTCDatetime),x,y))
end
# Add TAIRelDatetime to UTCDatetime
#    Set futureAdjust to 1
function +(x::UTCDatetime, y::TAIRelDatetime)
    z = ccall((:addRelToUTCDatetime,UDTPath), UTCDatetime,
                    (UTCDatetime, TAIRelDatetime, UInt8),x,y,1)
    return checked(z)
end
# Add UTCDatetime to TAIRelDatetime
function +(x::TAIRelDatetime, y::UTCDatetime)
    return (y + x)
end
# Subtract TAIRelDatetime from UTCDatetime
#    Set futureAdjust to 1
function -(x::UTCDatetime, y::TAIRelDatetime)
    z = ccall((:subtractRelFromUTCDatetime,UDTPath), UTCDatetime,
                    (UTCDatetime, TAIRelDatetime, UInt8),x,y,1)
    return checked(z)
end
# Adjust a UTCDatetime that was saved before leap seconds were added
#   If futureAdjust is 0 or 1, the calendar fields are preserved.  If it is 2, the instant is preserved.
function adjust(x::UTCDatetime)
    return checked(ccall((:adjustUTCDatetime,UDTPath), UTCDatetime, (UTCDatetime,), x))
end
