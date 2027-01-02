# Define a struct for a Float64 with precision and uncertainty
#  Must deriver from Number so the promotion and conversion functions
#   can facilitate mixed mode arithmetic involving Integers and Floats
struct UncertainFloat64 <: Number
    value::Float64
    precision::Float64 #= Precision is 1 part per precision.  Max is 9.0073x10^15 which is
                            the limit for a double precision. =#
    uncertainty::Float64 # Actual value, not a multiplier on precision
end
# Construct an UncertainFloat64
function UncertainFloat64(x::Number; p=0., u=0.)
    return ccall((:createUncertainDouble,UDTPath), UncertainFloat64,
                (Float64, Float64, Float64),x, p, u)
end
# Convert an AbstractFloat to an UncertainFloat64
convert(::Type{UncertainFloat64}, x::AbstractFloat) =
     UncertainFloat64(x)
promote_rule(::Type{UncertainFloat64}, ::Type{Float16}) = UncertainFloat64
promote_rule(::Type{UncertainFloat64}, ::Type{Float32}) = UncertainFloat64
promote_rule(::Type{UncertainFloat64}, ::Type{Float64}) = UncertainFloat64
convert(::Type{UncertainFloat64}, x::Integer) =
     UncertainFloat64(Float64(x))
promote_rule(::Type{UncertainFloat64}, ::Type{Int8}) = UncertainFloat64
promote_rule(::Type{UncertainFloat64}, ::Type{Int16}) = UncertainFloat64
promote_rule(::Type{UncertainFloat64}, ::Type{Int32}) = UncertainFloat64
promote_rule(::Type{UncertainFloat64}, ::Type{Int64}) = UncertainFloat64
promote_rule(::Type{UncertainFloat64}, ::Type{Int128}) = UncertainFloat64
promote_rule(::Type{UncertainFloat64}, ::Type{UInt8}) = UncertainFloat64
promote_rule(::Type{UncertainFloat64}, ::Type{UInt16}) = UncertainFloat64
promote_rule(::Type{UncertainFloat64}, ::Type{UInt32}) = UncertainFloat64
promote_rule(::Type{UncertainFloat64}, ::Type{UInt64}) = UncertainFloat64
promote_rule(::Type{UncertainFloat64}, ::Type{UInt128}) = UncertainFloat64
# Pretty print an UncertainFloat64
function show(io::IO, z::UncertainFloat64)
    cbuf = ccall((:asStringUncertainDouble,UDTPath), Cstring,
                    (UncertainFloat64, ),z)
    print(io, beautify(unsafe_string(cbuf)))
    return
end
# Negate UncertainFloat64
function -(x::UncertainFloat64)
  return (ccall((:negateUncertainDouble,UDTPath), UncertainFloat64,
                  (UncertainFloat64, ),x))
end
# UncertainFloat64 comparison functions
function ==(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:mustEqualUncertainDoubles,UDTPath), Bool,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
function !=(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:mayNotEqualUncertainDoubles,UDTPath), Bool,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
function ==′(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:isEqualMidpointUncertainDoubles,UDTPath), Bool,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
function !=′(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:isNotEqualMidpointUncertainDoubles,UDTPath), Bool,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
function ==″(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:canEqualUncertainDoubles,UDTPath), Bool,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
function !=″(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:cannotEqualUncertainDoubles,UDTPath), Bool,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
function ==‴(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:isEqualRangeUncertainDoubles,UDTPath), Bool,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
function !=‴(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:isNotEqualRangeUncertainDoubles,UDTPath), Bool,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
function >(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:mustBeGreaterUncertainDoubles,UDTPath), Bool,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
function >′(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:isGreaterMidpointUncertainDoubles,UDTPath), Bool,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
function >″(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:canBeGreaterUncertainDoubles,UDTPath), Bool,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
function <(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:mustBeLessUncertainDoubles,UDTPath), Bool,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
function <′(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:isLessMidpointUncertainDoubles,UDTPath), Bool,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
function <″(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:canBeLessUncertainDoubles,UDTPath), Bool,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
function >=(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:mustBeGreaterOrEqualUncertainDoubles,UDTPath), Bool,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
function >=′(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:isGreaterOrEqualMidpointUncertainDoubles,UDTPath), Bool,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
function >=″(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:mayBeGreaterOrEqualUncertainDoubles,UDTPath), Bool,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
function <=(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:mustBeLessOrEqualUncertainDoubles,UDTPath), Bool,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
function <=′(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:isLessOrEqualMidpointUncertainDoubles,UDTPath), Bool,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
function <=″(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:mayBeLessOrEqualUncertainDoubles,UDTPath), Bool,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
# Add 2 UncertainDoubles
function +(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:addUncertainDoubles,UDTPath), UncertainFloat64,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
# Subtract 2 UncertainDoubles
function -(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:subtractUncertainDoubles,UDTPath), UncertainFloat64,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
# Multiply 2 UncertainDoubles
function *(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:multiplyUncertainDoubles,UDTPath), UncertainFloat64,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
# Divide 2 UncertainDoubles
function Base.:/(x::UncertainFloat64, y::UncertainFloat64)
    return (ccall((:divideUncertainDoubles,UDTPath), UncertainFloat64,
                    (UncertainFloat64, UncertainFloat64),x,y))
end
