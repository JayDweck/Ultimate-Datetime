# The arguments of the constructors.  Each has a short name and a long one, such as y and year.
const PRECISIONS = (exact=99, gigayear=14, megayear=11, millennium=8, century=7, decade=6, year=5, month=4, day=3, hour=2, minute=1, second=0,
    millisecond=-3, microsecond=-6, nanosecond=-9, picosecond=-12, femtosecond=-15, attosecond=-18)
const CALENDARS = (gregorian=0, julian=1, swedish=2, britain=17520902, russia=19180131, greece=19230215)
# A precision or calendar can also be a name, such as :minute or :julian
named(x::Integer, names) = x
named(x::Symbol, names) = haskey(names, x) ? names[x] : throw(ArgumentError("There is no :$x.  Use one of :$(join(keys(names), ", :"))."))
# The library says what is wrong with a part, such as an hour of 300, if it can hold it.  255 is never valid.
byte(x::Integer) = 0 <= x <= 254 ? x % UInt8 : 0xff
byte(x::Number) = byte(Integer(x))
signedByte(x) = -127 <= x <= 127 ? Int8(x) : Int8(-128)
# Billions of years are separate
gigayear(gy, y) = Int8(clamp(gy == 0 ? y ÷ 10^9 : gy, -128, 127)) # The library says which end a year is beyond
yearPart(gy, y) = gy == 0 ? Int32(y % 10^9) : Int32(y)
# An exact length has units of 10, 100 and more days in place of months and years
lengthPrecision(p) = p isa Symbol && named(p, PRECISIONS) in 4:14 ? throw(ArgumentError("A :$p has no exact length")) : signedByte(named(p, PRECISIONS))
