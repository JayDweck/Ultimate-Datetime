# What Julia expects of a type: an order for sort, equality for Dict and unique, ranges, broadcasting, and conversion to and
#   from the types of Dates

# Ticks as one number, in attoseconds
if numTickBits == 64
    number(x::TAITicks) = Int128(x.seconds) * 10^18 + x.attoseconds
else
    number(x::TAITicks) = ((Int128(x.gigaseconds) * 10^9 + x.seconds) * 10^9 + x.nanoseconds) * 10^9 + x.attoseconds
end

struct TickRange
    minimum::TAITicks
    maximum::TAITicks
end
range(x::UTCDatetime) = ccall((:rangeOfUTCDatetime,UDTPath), TickRange, (UTCDatetime,), x)
range(x::LocalDatetime) = ccall((:rangeOfLocalDatetime,LocPath), TickRange, (LocalDatetime,), x)
midpoint(x::UTCDatetime) = ccall((:midpointOfUTCDatetime,UDTPath), TAITicks, (UTCDatetime,), x)
midpoint(x::LocalDatetime) = ccall((:midpointOfLocalDatetime,LocPath), TAITicks, (LocalDatetime,), x)
const Instant = Union{UTCDatetime, LocalDatetime}

# sort puts times in the order of their midpoints, and then the one with the larger uncertainty first.  < means "must be less", so
#   it can't put times that overlap in an order.  isequal means the same range, unlike ==, which is "must be equal", so that an
#   uncertain time can be found in a Dict or Set.
order(x::Instant) = (ticks = range(x); (number(midpoint(x)), number(ticks.minimum), number(ticks.maximum)))
Base.isless(x::T, y::T) where T<:Instant = isless(order(x), order(y))
Base.isequal(x::T, y::T) where T<:Instant = isequal(order(x), order(y))
Base.hash(x::Instant, h::UInt) = hash(order(x), hash(:Instant, h))

order(x::UncertainFloat64) = (x.value, -x.uncertainty, x.precision)
Base.isless(x::UncertainFloat64, y::UncertainFloat64) = isless(order(x), order(y))
Base.isequal(x::UncertainFloat64, y::UncertainFloat64) = isequal(order(x), order(y))
Base.hash(x::UncertainFloat64, h::UInt) = hash(order(x), h)

# These have no uncertainty in their comparisons, so == and < are enough
const Ordered = Union{TAITicks, TAIRelTicks, TAIRelDatetime, DateCoords, CalCoords}
Base.isless(x::T, y::T) where T<:Ordered = x < y
Base.hash(x::TAIRelDatetime, h::UInt) = hash(x.relTicks, hash(:TAIRelDatetime, h))
# Equal dates can be on different calendars, so use the Julian calendar, which has every day
function Base.hash(x::DateCoords, h::UInt)
    date = asJulian(x)
    return hash((date.gigayear, date.year, date.month, date.dayOfMonth), hash(:DateCoords, h))
end
Base.hash(x::CalCoords, h::UInt) = hash((x.time.hour, x.time.minute, x.time.second, x.time.nanosecond, x.time.attosecond), hash(x.date, h))

# With a dot, such as times .+ TAIRelDatetime(hours=1), each of these is one value
Base.broadcastable(x::Union{Instant, Ordered, RelCalCoords, UTCOffset, LocalCalCoordsDT}) = Ref(x)

# Lengths of time
Base.zero(::Type{TAIRelDatetime}) = TAIRelDatetime()
Base.zero(x::TAIRelDatetime) = TAIRelDatetime()
Base.iszero(x::TAIRelDatetime) = x == TAIRelDatetime()
Base.signbit(x::TAIRelDatetime) = x < TAIRelDatetime()
abs(x::TAIRelDatetime) = signbit(x) ? -x : x
"The seconds in a length of time, as a `Float64`, which has about 16 digits"
totalSeconds(x::TAIRelDatetime) = ccall((:doubleSecondsRelDatetime,UDTPath), Float64, (TAIRelDatetime,), x)
"The seconds of uncertainty on each side of a time.  For a whole unit, such as a day, this is half of it."
uncertaintySeconds(x::Instant) = (ticks = range(x); Float64(number(ticks.maximum) - number(ticks.minimum)) / 2e18)
# A period multiplied by a whole number, so that the third month after 31 January is 30 April
function *(n::Integer, x::RelCalCoords)
    k = (x.isNegative == 0 ? 1 : -1) * Int128(n)
    return RelCalCoords(y=k * (Int128(x.gigayears) * 10^9 + x.years), m=k * x.months, d=k * x.days, h=k * x.hours, min=k * x.minutes,
        s=k * x.seconds, ns=k * x.nanoseconds, as=k * x.attoseconds, p=x.precision, u=min(abs(n) * Int(x.uncertainty), 127), eom=x.endOfMonth)
end
*(x::RelCalCoords, n::Integer) = n * x

# Ranges, such as start:RelCalCoords(months=1):stop.  Each element is calculated from the start, so that months do not drift.
struct TimeRange{T<:Instant, S<:Union{TAIRelDatetime, RelCalCoords}} <: AbstractVector{T}
    start::T
    step::S
    length::Int
end
Base.size(r::TimeRange) = (r.length,)
Base.IndexStyle(::Type{<:TimeRange}) = IndexLinear()
Base.step(r::TimeRange) = r.step
element(r::TimeRange, n) = n == 0 ? r.start : r.start + n * r.step
Base.@propagate_inbounds function Base.getindex(r::TimeRange, i::Int)
    @boundscheck checkbounds(r, i)
    return element(r, i - 1)
end
function Base.:(:)(start::T, step::Union{TAIRelDatetime, RelCalCoords}, stop::T) where T<:Instant
    forward = number(midpoint(start + step)) - number(midpoint(start))
    forward == 0 && throw(ArgumentError("The step of a range cannot be zero"))
    steps = TimeRange(start, step, 0)
    # Whether a step is in the range.  One that is after the last year, or before the Big Bang, is not.
    inside(n) = try
        at = number(midpoint(element(steps, n)))
        forward > 0 ? at <= number(midpoint(stop)) : at >= number(midpoint(stop))
    catch problem
        problem isa DatetimeError || rethrow()
        false
    end
    inside(0) || return steps
    low, high = 0, 1
    while inside(high)
        low, high = high, 2high
        high > typemax(Int32) && throw(ArgumentError("The range has more than 2 billion elements"))
    end
    while high - low > 1
        middle = (low + high) ÷ 2
        inside(middle) ? (low = middle) : (high = middle)
    end
    return TimeRange(start, step, low + 1)
end
Base.:(:)(start::T, stop::T) where T<:Instant = throw(ArgumentError("Give a step, such as a:TAIRelDatetime(hours=1):b or a:RelCalCoords(months=1):b"))

# Dates ----------------------------------------------------------------------------------------------------------------
Dates.year(x::Union{Instant, DateCoords}) = x.gigayear * 10^9 + Int(x.year)
Dates.month(x::Union{Instant, DateCoords}) = Int(x.month)
Dates.day(x::Union{Instant, DateCoords}) = Int(x.dayOfMonth)
Dates.hour(x::Instant) = Int(x.hour)
Dates.minute(x::Instant) = Int(x.minute)
Dates.second(x::Instant) = Int(x.second) # 60 in a leap second
Dates.year(x::CalCoords) = Dates.year(x.date)
Dates.month(x::CalCoords) = Dates.month(x.date)
Dates.day(x::CalCoords) = Dates.day(x.date)
Dates.hour(x::CalCoords) = Int(x.time.hour)
Dates.minute(x::CalCoords) = Int(x.time.minute)
Dates.second(x::CalCoords) = Int(x.time.second)
# The date of a time.  A LocalDatetime has the one in its own time zone, on its own calendar.
DateCoords(x::CalCoords) = x.date
DateCoords(x::UTCDatetime) = DateCoords(x.month, x.dayOfMonth, x.year, gy=x.gigayear)
DateCoords(x::LocalDatetime) = DateCoords(x.month, x.dayOfMonth, x.year, gy=x.gigayear, cal=x.calendar)
CalCoords(x::LocalDatetime) = LocalCalCoordsDT(x).cc
# As in Dates, Monday is 1 and Sunday is 7
Dates.dayofweek(x::DateCoords) = (day = Int(ccall((:dayOfTheWeek,UDTPath), UInt8, (DateCoords,), x)); day == 0 ? 7 : day)
Dates.dayofyear(x::DateCoords) = Int(ccall((:dayOfYearFromDate,UDTPath), UInt32, (DateCoords,), x))
Dates.dayofweek(x::Union{Instant, CalCoords}) = Dates.dayofweek(DateCoords(x))
Dates.dayofyear(x::Union{Instant, CalCoords}) = Dates.dayofyear(DateCoords(x))

Dates.dayname(x::Union{Instant, CalCoords, DateCoords}) = Dates.dayname(Dates.dayofweek(x))
Dates.monthname(x::Union{Instant, CalCoords, DateCoords}) = Dates.monthname(Dates.month(x))

const DATES_RANGE = "Dates uses the Gregorian calendar for every date, so only those from 15 October 1582 to the end of 9999 can be converted"
inDates(y, m, d) = (1582, 10, 15) <= (y, m, d) <= (9999, 12, 31) || throw(ArgumentError(DATES_RANGE))

Dates.Date(x::DateCoords) = (g = asGregorian(x); inDates(Dates.year(g), g.month, g.dayOfMonth); Dates.Date(g.year, g.month, g.dayOfMonth))
Dates.Date(x::Union{Instant, CalCoords}) = Dates.Date(DateCoords(x))
"The date and time, without the time zone, the uncertainty, or anything under a millisecond"
function Dates.DateTime(x::Instant)
    x.second == 60 && throw(ArgumentError("Dates does not have leap seconds"))
    return Dates.DateTime(Dates.Date(x)) + Dates.Hour(x.hour) + Dates.Minute(x.minute) + Dates.Second(x.second) + Dates.Millisecond(getNano(x) ÷ 10^6)
end
function DateCoords(x::Dates.Date)
    inDates(Dates.yearmonthday(x)...)
    return DateCoords(Dates.month(x), Dates.day(x), Dates.year(x))
end
function UTCDatetime(x::Dates.DateTime; options...)
    inDates(Dates.yearmonthday(x)...)
    return UTCDatetime(; y=Dates.year(x), m=Dates.month(x), d=Dates.day(x), h=Dates.hour(x), min=Dates.minute(x), s=Dates.second(x),
        ns=Dates.millisecond(x) * 10^6, options...)
end
function LocalDatetime(x::Dates.DateTime, tz::AbstractString, f::Number=2; options...)
    inDates(Dates.yearmonthday(x)...)
    return LocalDatetime(Dates.month(x), Dates.day(x), Dates.year(x), tz, f; h=Dates.hour(x), min=Dates.minute(x), s=Dates.second(x),
        ns=Dates.millisecond(x) * 10^6, options...)
end
UTCDatetime(x::Dates.Date; options...) = UTCDatetime(Dates.DateTime(x); p=3, options...)
LocalDatetime(x::Dates.Date, tz::AbstractString, f::Number=2; options...) = LocalDatetime(Dates.DateTime(x), tz, f; p=3, options...)
# Periods of a fixed length are exact, and any of them can be a period on the calendar
TAIRelDatetime(x::Union{Dates.Week, Dates.Day}) = TAIRelDatetime(d=Dates.days(x))
TAIRelDatetime(x::Dates.TimePeriod) = TAIRelDatetime(ns=Int128(Dates.value(x)) * Dates.tons(oneunit(x)))
RelCalCoords(x::Dates.Year; options...) = RelCalCoords(; y=Dates.value(x), options...)
RelCalCoords(x::Dates.Quarter; options...) = RelCalCoords(; m=3Dates.value(x), options...)
RelCalCoords(x::Dates.Month; options...) = RelCalCoords(; m=Dates.value(x), options...)
RelCalCoords(x::Union{Dates.Week, Dates.Day}; options...) = RelCalCoords(; d=Dates.days(x), options...)
RelCalCoords(x::Dates.TimePeriod; options...) = RelCalCoords(; ns=Int128(Dates.value(x)) * Dates.tons(oneunit(x)), options...)
"""The time of the computer's clock: `now(UTCDatetime)`, or `now(LocalDatetime, "America/New_York")`"""
function Dates.now(::Type{UTCDatetime}; p=-6, precision=p, u=0, uncertainty=u)
    seconds = time() # To about a microsecond
    whole = floor(Int, seconds)
    return UTCDatetime(Dates.unix2datetime(whole); ns=round(Int, (seconds - whole) * 10^6) * 1000, p=precision, u=uncertainty)
end
Dates.now(::Type{LocalDatetime}, tz::AbstractString; options...) = LocalDatetime(Dates.now(UTCDatetime; options...), tz)
