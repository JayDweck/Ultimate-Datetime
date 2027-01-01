# Implementation of Ultimate Datetime
# module UltimateDateTime
module UltimateDatetime # Clears definitions
# The following is necessary to overload the operators for the new datatypes
using Base
using Nullables
using Libdl
import Base: ==, !=, >, <, >=, <=, +, -, >>>, >>, <<
import Base.show
import Base.abs
import Base.*
import Base.promote_rule  # Need to import this to add promotoe_rules
export ==′, !=′, ==″, !=″, ==‴, !=‴, >′, >″, >=′, >=″, <′, <″, <=′, <=″
export TAITicks, TAIRelTicks, UTCDatetime, TAIRelDatetime, UncertainFloat64, DateCoords
export UTCOffset, UTCDatetime, CalCoords, RelCalCoords, LocalCalCoordsDT, LocalDatetime
export asJulian, asGregorian, asCalendar
export LDOM, NDONM, EOMError
export showDatetime, translate, adjust, calendarDifference, utcOffset, translateToUniversal, timeZoneName
# Open the C libraries
libraryPrefix = Sys.iswindows() ? "" : "lib"
libraryPath(folder, name) = joinpath(folder, libraryPrefix * name * "." * Libdl.dlext)
# Time the newest library in a folder was built, or 0 if either is missing
function buildTime(folder)
  paths = [libraryPath(folder, "UltimateDatetimeDLL"), libraryPath(folder, "LocalDatetimeDLL")]
  return all(isfile, paths) ? maximum(mtime, paths) : 0.0
end
# On Windows, use the Release build, which is several times faster, unless the Debug build is newer
function windowsFolder(project)
  release = joinpath(project, "x64", "Release")
  debug = joinpath(project, "x64", "Debug")
  if buildTime(release) == 0.0 || buildTime(debug) > buildTime(release)
    if buildTime(release) > 0.0
      println("Using the Debug build, since it is newer than the Release build.  Build Release for the best speed.")
    end
    return debug
  end
  return release
end
# Look first in the project folder that contains this file, then in other places where the project has been kept
libraryFolders = [
  Sys.iswindows() ? windowsFolder(joinpath(@__DIR__, "..")) : joinpath(@__DIR__, "..", "build"),
  "D:\\Ultimate-Datetime\\x64\\Debug",
  "C:\\Users\\jay\\Documents\\Ultimate Datetime Datatype\\Ultimate Datetime\\x64\\Debug",
  "/Volumes/Shared/Ultimate Datetime Datatype/Ultimate Datetime/Debug"]
folderIndex = findfirst(folder -> buildTime(folder) > 0.0, libraryFolders)
if folderIndex === nothing
  error("The C libraries were not found.  On Windows, build the Release x64 configuration of Ultimate Datetime.sln.  " *
    "On Linux or macOS, run build.sh.")
end
# These must be constants, so that each ccall only finds its function the first time it is called
const UDTPath = abspath(libraryPath(libraryFolders[folderIndex], "UltimateDatetimeDLL"))
const LocPath = abspath(libraryPath(libraryFolders[folderIndex], "LocalDatetimeDLL"))
Libdl.dlopen(UDTPath) # Required by LocalDatetimeDLL, so must be opened first
Libdl.dlopen(LocPath)
# Define datatypes
# Tick count from epoch either uses 2 @ 64-bit unsigned integers or 4 @ 32-bit unsigned integers
#   based on how UltimateDatetimeDLL was built
numTickBits = Int(ccall((:getTickBits,UDTPath), Cint, ()))
maxTZNameLength = Int(ccall((:getMaxTZNameLength,LocPath), Cint, ()))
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
    println("Error - unable to retrieve size of tick fields from UltimateDatetimeDLL")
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
    println("Error - unable to retrieve size of tick fields from UltimateDatetimeDLL")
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
# A Datetime on the UTC calendar as described in the comment below
struct UTCDatetime
    dayOfMonth::UInt8
    month::UInt8 # 1 = Jan, 2 = Feb, ... 12 = Dec
    year::Int32  #= Positive years = CE, 0 = 1BCE, -1 = 2 BCE, ... -n = n+1 BCE
      Used a 32-bit value, even though years can go from 13e9 BCE
  to over 100e9 CE for 32-bit Ticks and 500e9 CE for 64-bit Ticks.
  The reason for this is to avoid creating two data strcutures,
  one that uses a 64-bit int for years and one that uses 2 32-bit
  ints.=#

    gigayear::Int8 #= Number of billions of years.  Using an 8-bit int limits
the value to 127 billion years. =#
    hour::UInt8 # Calendar hour
    minute::UInt8 # Calendar minute
    second::UInt8 #= Calendar second
                        nanosecond and attosecond have been removed from the utc data
                        structure, because they are large and quickly calculable from tai =#
    precision::Int8 #= 99=unspecified, 3=day, 2=hour, 1=minute, 0=second, -1=10^-1 second,
-n=10^-n second =#
    uncertainty::Int8 #= As a multiplier of precision - 0 = unspecified
For example, if precision=-3 and uncertainty=10, the time
is known to ± 10 milliseconds. =#
    futureAdjust::UInt8 #= If the value is nonzero, the tick count or datetime elements
are to be adjusted, if necessary, when leap seconds are added.
This is only applicable when a datetime past the end of the leap
second table is specified.  The tick count that is calculated for
this datetime will reflect the number of leap seconds known at the
time of specification.  If another leap second is added to the table
before the specified datetime, the tick count and the datetime elements
will be inconsistent.  I.e., the tick count will reflect the time one
second earlier.  If futureAdjust is 1, the tick count will be
recalculated to be consistent with the specified datetime on subsequent
calls to calcTicks.  If futureAdjust is 2, the datetime elements will
be adjusted to be consistent with the tick count on a subsequent
call to adjust.  If on a call to
calcTicks or adjust, the specified datetime is no longer
past the end of the table, futureAdjust will be set to 0,
indicating no further adjustments are required.   To avoid making
                            this data structure mutable, create a copy in these situations. =#
    tai::TAITicks # The tick count associated with this UTC datetime
    taiInit::UInt16 #= Bit field indicating status of initialization and error codes
0000h indicates initialized without error.
Other values indicate specification errors as per ccInit
=#
end
# UTCDatetime constructors
function UTCDatetime(; gy = 0, y = 0, m = 1, d = 1, h = 0, min = 0, s = 0, ns = 0, as = 0,
                        dfrac = 0.0, splusfrac = 0.0, p = 99, u = 0, c = 0, f = 1)
# Call appropriate constructor based on arguments specified
    # Check for valid h, m, s, ns, as specification
    if (s != 0 || ns != 0 || as != 0)
        if (dfrac != 0.0 || splusfrac != 0.0)
            println("Over specification")
            return Nullable{UTCDatetime}()
        else
            utc = (ccall((:createUTCDatetime,UDTPath), UTCDatetime,
                    (Int8, Int32, UInt8, UInt8, UInt8, UInt8, UInt8, UInt32, UInt32, Int8, Int8, UInt32, UInt8),
                    gy, y, m, d, h, min, s, ns, as, p, u, c, f))
        end
    # Check for valid day fraction specification
    elseif  (dfrac != 0)
        if (splusfrac != 0.0 || h != 0 || min != 0)
            println("Over specification")
            return Nullable{UTCDatetime}()
        else
            utc = (ccall((:createUTCDatetimeFromDayFrac,UDTPath), UTCDatetime,
                    (Int8, Int32, UInt8, UInt8, Float64, Int8, Int8, UInt32, UInt8),
                    gy, y, m, d, dfrac, p, u, c, f))
        end
    # Check for valid second plus fraction specification
    elseif (splusfrac != 0.0)
        utc = (ccall((:createUTCDatetimeFromSecondFrac,UDTPath), UTCDatetime,
                (Int8, Int32, UInt8, UInt8, UInt8, UInt8, Float64, Int8, Int8, UInt32, UInt8),
                 gy, y, m, d, h, min, splusfrac, p, u, c, f))
    else
        # All calls will give equivalent results
        utc = (ccall((:createUTCDatetime,UDTPath), UTCDatetime,
                (Int8, Int32, UInt8, UInt8, UInt8, UInt8, UInt8, UInt32, UInt32, Int8, Int8, UInt32, UInt8),
                gy, y, m, d, h, min, s, ns, as, p, u, c, f))
    end
    # Check taiInit
    if utc.taiInit != 0
        reportUTCConstructionError(stdout, utc)
        return Nullable{UTCDatetime}()
    else
        return utc
    end
end
# Construct UTCDatetime from TAITicks
function UTCDatetime(tai::TAITicks; p = 99, u = 0, f = 1)
    utc = ccall((:deriveUTCDatetime,UDTPath), UTCDatetime,
            (TAITicks, Int8, Int8, Int8), tai, p, u, f)
    # Check taiInit
    if utc.taiInit != 0
        reportUTCConstructionError(stdout, utc)
        return Nullable{UTCDatetime}()
    else
        return utc
    end
end
# Pretty print UTCDatetime
function show(io::IO, z::UTCDatetime)
    sbuf = Vector{UInt8}(undef,130)
    buf = ccall((:asStringUTCDatetime,UDTPath), Cstring,
            (UTCDatetime, Ptr{UInt8}, UInt32), z, sbuf, 0)
    print(io, beautify(unsafe_string(buf)))
end
# Print a UTCDatetime on a specified calendar basis
function showWithCalendar(z::UTCDatetime, c::UInt32; io = stdout)
    sbuf = Vector{UInt8}(undef,130)
    buf = ccall((:asStringUTCDatetime,UDTPath), Cstring,
            (UTCDatetime, Ptr{UInt8}, UInt32), z, sbuf, c)
    print(io, beautify(unsafe_string(buf)))
end
# Check validity of UTCDatetime parameters
function checkDatetimeElements(; gy = 0, y = 0, m = 1, d = 1, h = 0, min = 0, s = 0, ns = 0, as = 0,
                                p = 99, u = 0, c = 0, f = 1)
    return (ccall((:checkDatetimeElements,UDTPath), UInt16,
      (Int8, Int32, UInt8, UInt8, UInt8, UInt8, UInt8, UInt32, UInt32, Int8, Int8, UInt32, UInt8),
      gy, y, m, d, h, min, s, ns, as, p, u, c, f))
end
# Report errors found during construction of a UTCDatetime
function reportUTCConstructionError(io::IO,utc::UTCDatetime)
    sbuf = Vector{UInt8}(undef,800)
    buf = ccall((:reportUTCConstructionError,UDTPath), Cstring,
            (UInt16, Ptr{UInt8}, Int, Int), utc.taiInit, sbuf, 800, 0)
    print(io, unsafe_string(buf),"\n")
end
# Get nanoseconds and attoseconds from a UTCDatetime
#   Must be computed as they are not stored in the data structure to save space
function getNano(utc::UTCDatetime)
    return ccall((:getUTCNanosecond,UDTPath), UInt32,
            (UTCDatetime,), utc)
end
#
function getAtto(utc::UTCDatetime)
    return ccall((:getUTCAttosecond,UDTPath), UInt32,
            (UTCDatetime,), utc)
end
# UTCDatetime comparison functions
function ==(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:mustEqualUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function !=(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:mayNotEqualUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function ==′(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:isEqualMidpointUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function !=′(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:isNotEqualMidpointUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function ==″(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:canEqualUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function !=″(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:cannotEqualUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function ==‴(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:isEqualRangeUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function !=‴(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:isNotEqualRangeUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function >(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:mustBeGreaterUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function >′(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:isGreaterMidpointUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function >″(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:canBeGreaterUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function <(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:mustBeLessUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function <′(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:isLessMidpointUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function <″(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:canBeLessUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function >=(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:mustBeGreaterOrEqualUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function >=′(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:isGreaterOrEqualMidpointUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function >=″(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:mayBeGreaterOrEqualUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function <=(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:mustBeLessOrEqualUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function <=′(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:isLessOrEqualMidpointUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
function <=″(x::UTCDatetime, y::UTCDatetime)
    return (ccall((:mayBeLessOrEqualUTCDatetimes,UDTPath), Bool,
                    (UTCDatetime, UTCDatetime),x,y))
end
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
        println("Over specification")
        return Nullable{TAIRelDatetime}()
    end
    if isneg
        dfrac = -abs(dfrac)
        splusfrac = -abs(splusfrac)
    end
    if (s != 0 || ns != 0 || as != 0)
        if (dfrac != 0.0 || splusfrac != 0.0)
            println("Over specification")
            return Nullable{TAIRelDatetime}()
        else
            rel = (ccall((:createTAIRelDatetime,UDTPath), TAIRelDatetime,
                    (UInt16, UInt32, UInt8, UInt8, UInt8, UInt32, UInt32, Int, Int8, Int8),
                    gd, d, h, m, s, ns, as, ineg, p, u))
        end
    # Check for valid day fraction specification
    elseif  (dfrac != 0)
        if (splusfrac != 0.0 || h != 0 || m != 0)
            println("Over specification")
            return Nullable{TAIRelDatetime}()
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
    # Check taiInit
    if rel.relInit != 0
        reportTAIRelConstructionError(stdout, rel)
        return Nullable{TAIRelDatetime}()
    else
        return rel
    end
end
# Report an error or return a valid TAIRelDatetime.  E.g., the result of a multiplication can be too large.
function checkTAIRelDatetime(rel::TAIRelDatetime)
    if rel.relInit != 0
        reportTAIRelConstructionError(stdout, rel)
        return Nullable{TAIRelDatetime}()
    end
    return rel
end
# Report errors found during construction of a TAIRelDatetime
function reportTAIRelConstructionError(io::IO,rel::TAIRelDatetime)
    sbuf = Vector{UInt8}(undef,800)
    buf = ccall((:reportTAIRelConstructionError,UDTPath), Cstring,
            (UInt8, Ptr{UInt8}, Int, Int), rel.relInit, sbuf, 800, 0)
    print(io, unsafe_string(buf),"\n")
end
# Pretty print TAIRelDatetime
function show(io::IO, z::TAIRelDatetime)
    sbuf = Vector{UInt8}(undef,100)
    buf = ccall((:asStringTAIRelDatetime,UDTPath), Cstring,
            (TAIRelDatetime, Ptr{UInt8}), z, sbuf)
    print(io, unsafe_string(buf))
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
    return checkTAIRelDatetime(ccall((:addRelDatetimes,UDTPath), TAIRelDatetime,
                    (TAIRelDatetime, TAIRelDatetime),x,y))
end
# Subtract 2 TAIRelDatetimes
function -(x::TAIRelDatetime, y::TAIRelDatetime)
    return checkTAIRelDatetime(ccall((:subtractRelDatetimes,UDTPath), TAIRelDatetime,
                    (TAIRelDatetime, TAIRelDatetime),x,y))
end
# Multiply a TAIRelDatetime by a 32-bit integer
function *(x::Int, y::TAIRelDatetime)
    return checkTAIRelDatetime(ccall((:intMultRelDatetime,UDTPath), TAIRelDatetime,
                    (Int32, TAIRelDatetime),x,y))
end
# Multiply a 32-bit integer by a TAIRelDatetimes
function *(x::TAIRelDatetime, y::Int)
    return y*x
end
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
# Multiply a TAIRelDatetime by an uncertain floating point value
function *(x::UncertainFloat64, y::TAIRelDatetime)
    return checkTAIRelDatetime(ccall((:doubleMultRelDatetime,UDTPath), TAIRelDatetime,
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
    return (ccall((:diffUTCDatetimes,UDTPath), TAIRelDatetime,
                    (UTCDatetime, UTCDatetime),x,y))
end
# Add TAIRelDatetime to UTCDatetime
#    Set futureAdjust to 1
function +(x::UTCDatetime, y::TAIRelDatetime)
    z = ccall((:addRelToUTCDatetime,UDTPath), UTCDatetime,
                    (UTCDatetime, TAIRelDatetime, UInt8),x,y,1)
    return checkRelCalResult(z, z.taiInit)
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
    return checkRelCalResult(z, z.taiInit)
end
# Adjust a UTCDatetime that was saved before leap seconds were added
#   If futureAdjust is 0 or 1, the calendar fields are preserved.  If it is 2, the instant is preserved.
function adjust(x::UTCDatetime)
    return ccall((:adjustUTCDatetime,UDTPath), UTCDatetime, (UTCDatetime,), x)
end
# Define a struct for date coordinates
struct DateCoords
    gigayear:: Int8
    year:: Int32
    month:: UInt8
    dayOfMonth:: UInt8
    calendar:: UInt32 #= 0 indicates Gregorian calendar with earliest last Julian date
                               1 indicates Julian calendar, so no last Julian date
                               2 indicates Swedish calendar, so 2/17/1753 is last Julian date
                               > 10000000 indicates encoded last Julian date yyyymmdd =#
    dateInit:: UInt16 #= Bit field indicating status of initialization and error codes
                    0000b indicates initialized without error
                    Other values indicate specification errors as follows as per ccInit
                    =#
end
# DateCoords constructors
#   From month, day, year
function DateCoords(m::Number, d::Number, y::Number; cal=0, gy=0)
    y = (ccall((:createDateCoords,UDTPath), DateCoords,
            (Int8, Int32, UInt8, UInt8, UInt32),gy, y, m, d, cal))
    # Check dateInit
    if y.dateInit != 0
        reportUTCConstructionError(stdout, y)
        return Nullable{DateCoords}()
    else
        return y
    end
end
#   From year and day of year
function DateCoords(dayOfYear::Number, y::Number; cal=0, gy=0)
    y = (ccall((:createDateCoordsFromDayOfYear,UDTPath), DateCoords,
            (Int8, Int32, UInt32, UInt32),gy, y, dayOfYear, cal))
    # Check dateInit
    if y.dateInit != 0
        reportUTCConstructionError(stdout, y)
        return Nullable{DateCoords}()
    else
        return y
    end
end
#   From year and weekday rule
function DateCoords(y::Number, m::Number, w::Number, d::Number; cal=0, gy=0, after=1)
    y = (ccall((:createDateCoordsFromWeekdayRule,UDTPath), DateCoords,
            (Int8, Int32, UInt8, UInt8, UInt8, UInt8, UInt32),gy, y, m, after, w, d, cal))
    # Check dateInit
    if y.dateInit != 0
        reportUTCConstructionError(stdout, y)
        return Nullable{DateCoords}()
    else
        return y
    end
end
# Pretty print DateCoords
function show(io::IO, z::DateCoords)
    sbuf = Vector{UInt8}(undef,130)
    buf = ccall((:asStringDateCoords,UDTPath), Cstring,
            (DateCoords, Ptr{UInt8}), z, sbuf)
    print(io, unsafe_string(buf))
end
# Report errors found during construction of a DateCoords
function reportUTCConstructionError(io::IO,date::DateCoords)
    sbuf = Vector{UInt8}(undef,800)
    buf = ccall((:reportUTCConstructionError,UDTPath), Cstring,
            (UInt16, Ptr{UInt8}, Int, Int), date.dateInit , sbuf, 800, 0)
    print(io, unsafe_string(buf),"\n")
end
# DateCoords comparison functions
function ==(x::DateCoords, y::DateCoords)
  return (ccall((:isEqualDateCoords,UDTPath), Bool,
                  (DateCoords, DateCoords),x,y))
end
function !=(x::DateCoords, y::DateCoords)
    return !(x == y)
end
function >(x::DateCoords, y::DateCoords)
    return (ccall((:isGreaterDateCoords,UDTPath), Bool,
                    (DateCoords, DateCoords),x,y))
end
function <=(x::DateCoords, y::DateCoords)
    return !(x > y)
end
function <(x::DateCoords, y::DateCoords)
    return (ccall((:isLessDateCoords,UDTPath), Bool,
                    (DateCoords, DateCoords),x,y))
end
function >=(x::DateCoords, y::DateCoords)
    return !(x < y)
end
# Convert DateCoords between calendars
#   Convert to a date on the UTC Gregorian calendar
function asGregorian(x::DateCoords)
    return (ccall((:convertToUTCGregorian,UDTPath), DateCoords,
                    (DateCoords, ),x))
end
#  Convert to a date on the Julian calendar
function asJulian(x::DateCoords)
    return (ccall((:convertToJulian,UDTPath), DateCoords,
                    (DateCoords, ),x))
end
# Convert to a date on a specified calendar
function asCalendar(x::DateCoords, y::Number)
    return (ccall((:convertToCalendar,UDTPath), DateCoords,
                    (DateCoords, UInt32),x,y))
end
# Extract day of year from DateCoords
function dayOfYear(x::DateCoords)
    return (ccall((:dayOfYearFromDate,UDTPath), Int,
                    (DateCoords, ),x))
end
# Define a struct for time coordinates.  Only used as part of CalCoords struct.
struct TimeCoords
    hour:: UInt8
    minute:: UInt8
    second:: UInt8
    nanosecond:: UInt32
    attosecond:: UInt32
    timeInit:: UInt16
end
# Define a struct for calendar coordinates
struct CalCoords
    date:: DateCoords
    time:: TimeCoords
    ccInit:: UInt16 #= Bit field indicating status of initialization and error codes
                        0000h indicates initialized without error.
                        Other values indicate specification errors as follows, by bit number:
                        1 Date before the Big Bang, 2 GigaYear >= 100,
                        3 Invalid Year <= -1e9 || >= 1e9, 4 Invalid month,
                        5 Invalid day of the month, 6 Invalid calendar,
                        7 Hour > 23 or Min > 59 or Sec > 60, 8 Nanosecond >= 1e9,
                        9 Attosecond >= 1e9, 10 Not a leap second, but second == 60,
                        11 Invalid precision, 12 Invalid futureAdjust,
                        13 Invalid timezone, 14 Invalid frame of reference,
                        15 Invalid dateime (skipped period), 16 Missing disambiguation
=#
end
# CalCoords constructors
#   From month, day, year
function CalCoords(m::Number, d::Number, y::Number; cal=0, gy=0, h=0,
    min=0, s=0, ns=0, as=0)
    y = (ccall((:createCalCoords,UDTPath), CalCoords,
            (Int8, Int32, UInt8, UInt8, UInt8, UInt8, UInt8,
            UInt32, UInt32, UInt32),gy, y, m, d, h, min, s,
            ns, as, cal))
    # Check ccInit
    if y.ccInit != 0
        reportUTCConstructionError(stdout, y)
        return Nullable{CalCoords}()
    else
        return y
    end
end
#   From year and day of year
function CalCoords(dayOfYear::Number, y::Number; cal=0, gy=0, h=0,
    min=0, s=0, ns=0, as=0)
    y = (ccall((:createCalCoordsFromDayOfYear,UDTPath), CalCoords,
            (Int8, Int32, UInt32, UInt8, UInt8, UInt8, UInt32, UInt32, UInt32),
            gy, y, dayOfYear, h, min, s, ns, as, cal))
    # Check ccInit
    if y.ccInit != 0
        reportUTCConstructionError(stdout, y)
        return Nullable{CalCoords}()
    else
        return y
    end
end
#   From year and weekday rule
function CalCoords(y::Number, m::Number, w::Number, d::Number; cal=0, gy=0, after=1,
    h=0, min=0, s=0, ns=0, as=0)
    y = (ccall((:createCalCoordsFromWeekdayRule,UDTPath), CalCoords,
            (Int8, Int32, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt32,
            UInt32, UInt32),
            gy, y, m, after, w, d, h, min, s, ns, as, cal))
    # Check ccInit
    if y.ccInit != 0
        reportUTCConstructionError(stdout, y)
        return Nullable{CalCoords}()
    else
        return y
    end
end
# Pretty print CalCoords
function show(io::IO, z::CalCoords)
    sbuf = Vector{UInt8}(undef,130)
    buf = ccall((:asStringCalCoords,UDTPath), Cstring,
            (CalCoords, Ptr{UInt8}), z, sbuf)
    print(io, unsafe_string(buf))
end
# Report errors found during construction of a CalCoords
function reportUTCConstructionError(io::IO,cc::CalCoords)
    sbuf = Vector{UInt8}(undef,800)
    buf = ccall((:reportUTCConstructionError,UDTPath), Cstring,
            (UInt16, Ptr{UInt8}, Int, Int), cc.ccInit , sbuf, 800, 0)
    print(io, unsafe_string(buf),"\n")
end
# CalCoords comparison functions
function ==(x::CalCoords, y::CalCoords)
  return (ccall((:isEqualCalCoords,UDTPath), Bool,
                  (CalCoords, CalCoords),x,y))
end
function !=(x::CalCoords, y::CalCoords)
    return !(x == y)
end
function >(x::CalCoords, y::CalCoords)
    return (ccall((:isGreaterCalCoords,UDTPath), Bool,
                    (CalCoords, CalCoords),x,y))
end
function <=(x::CalCoords, y::CalCoords)
    return !(x > y)
end
function <(x::CalCoords, y::CalCoords)
    return (ccall((:isLessCalCoords,UDTPath), Bool,
                    (CalCoords, CalCoords),x,y))
end
function >=(x::CalCoords, y::CalCoords)
    return !(x < y)
end
# Convert CalCoords between calendars
#   Convert to a datetime on the UTC Gregorian calendar
function asGregorian(x::CalCoords)
    return (ccall((:convertCalToUTCGregorian,UDTPath), CalCoords,
                    (CalCoords, ),x))
end
#  Convert to a datetime on the Julian calendar
function asJulian(x::CalCoords)
    return (ccall((:convertCalToJulian,UDTPath), CalCoords,
                    (CalCoords, ),x))
end
# Convert to a datetime on a specified calendar
function asCalendar(x::CalCoords, y::Number)
    return (ccall((:convertCalToCalendar,UDTPath), CalCoords,
                    (CalCoords, UInt32),x,y))
end
# Define a struct for UncertainFloat64s
# End of month conventions, for when adding or subtracting years and months results in a day that does not exist
const LDOM = 0x00 # Last day of the month: 31 Jan 2019 + 1 month = 28 Feb 2019.  This is the default.
const NDONM = 0x01 # Continue the missing days in the next month: 31 Jan 2019 + 1 month = 3 Mar 2019
const EOMError = 0x02 # Report an error
# Relative calendar coordinates, e.g., 1 year, 2 months and 3 days
struct RelCalCoords
    isNegative::UInt8 # 1 for negative, which applies to all of the elements
    gigayears::UInt8
    years::UInt32
    months::UInt8 # 0 - 11.  12 or more months are converted to years.
    days::UInt32 # Days are not converted to months, as there is no exact conversion
    hours::UInt8 # 24 hours are converted to a day
    minutes::UInt8
    seconds::UInt8
    nanoseconds::UInt32
    attoseconds::UInt32
    precision::Int8 # As for a UTCDatetime
    uncertainty::Int8
    rccInit::UInt8 # 0 indicates initialized without error.  The error codes are the same as for a TAIRelDatetime.
    endOfMonth::UInt8 # The end of month convention
end
# RelCalCoords constructor
function RelCalCoords(; gy=0, y=0, m=0, d=0, h=0, min=0, s=0, ns=0, as=0, isneg=false, p=99, u=0,
    eom=LDOM)
    z = ccall((:createRelCalCoords,UDTPath), RelCalCoords,
            (UInt8, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt8, Int8, Int8, UInt8),
            gy, y, m, d, h, min, s, ns, as, isneg ? 1 : 0, p, u, eom)
    if z.rccInit == 0x40
        println("Invalid end of month convention")
        return Nullable{RelCalCoords}()
    elseif z.rccInit != 0
        sbuf = Vector{UInt8}(undef,800)
        GC.@preserve sbuf begin
            buf = ccall((:reportTAIRelConstructionError,UDTPath), Cstring,
                (UInt8, Ptr{UInt8}, Cint, Cint), z.rccInit, sbuf, 800, 0)
            print(stdout, unsafe_string(buf), "\n")
        end
        return Nullable{RelCalCoords}()
    end
    return z
end
# Pretty print RelCalCoords
function show(io::IO, z::RelCalCoords)
    sbuf = Vector{UInt8}(undef,130)
    GC.@preserve sbuf begin
        buf = ccall((:asStringRelCalCoords,UDTPath), Cstring, (RelCalCoords, Ptr{UInt8}), z, sbuf)
        print(io, beautify(unsafe_string(buf)))
    end
end
# Negate RelCalCoords
function -(x::RelCalCoords)
    return ccall((:negateRelCalCoords,UDTPath), RelCalCoords, (RelCalCoords,), x)
end
# Report an error or return a valid result.  E.g., January 31st plus 1 month does not exist for EOMError.
function checkRelCalResult(z::T, init) where T
    if init != 0
        sbuf = Vector{UInt8}(undef,800)
        GC.@preserve sbuf begin
            buf = ccall((:reportUTCConstructionError,UDTPath), Cstring,
                (UInt16, Ptr{UInt8}, Cint, Cint), init, sbuf, 800, 0)
            print(stdout, unsafe_string(buf), "\n")
        end
        return Nullable{T}()
    end
    return z
end
# Add RelCalCoords to CalCoords
function +(x::CalCoords, y::RelCalCoords)
    z = ccall((:addRelCalToCalCoords,UDTPath), CalCoords, (CalCoords, RelCalCoords), x, y)
    return checkRelCalResult(z, z.ccInit)
end
# Subtract CalCoords.  The result is the RelCalCoords to add to y to obtain x.
function -(x::CalCoords, y::CalCoords)
    return ccall((:diffCalCoords,UDTPath), RelCalCoords, (CalCoords, CalCoords), x, y)
end
# Add RelCalCoords to UTCDatetime
#    Set futureAdjust to 1
function +(x::UTCDatetime, y::RelCalCoords)
    z = ccall((:addRelCalToUTCDatetime,UDTPath), UTCDatetime, (UTCDatetime, RelCalCoords, UInt8), x, y, 1)
    return checkRelCalResult(z, z.taiInit)
end
# Add in the opposite order
+(x::RelCalCoords, y::Union{CalCoords, UTCDatetime}) = y + x
# Subtract RelCalCoords
-(x::Union{CalCoords, UTCDatetime}, y::RelCalCoords) = x + (-y)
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
    # Check dateInit
    if y.uOffInit != 0
        reportUTCOffsetConstructionError(stdout, y)
        return Nullable{UTCOffset}()
    else
        return y
    end
end
# Pretty print UTCOffset
function show(io::IO, z::UTCOffset)
    buf = ccall((:asStringUTCOffset,LocPath), Cstring,
            (UTCOffset,), z)
    print(io, unsafe_string(buf))
end
# Report errors found during construction of a UTCOffset
function reportUTCOffsetConstructionError(io::IO,off::UTCOffset)
    sbuf = Vector{UInt8}(undef,800)
    buf = ccall((:reportUTCOffsetConstructionError,LocPath), Cstring,
            (UInt16, Ptr{UInt8}, Int, Int), off.uOffInit , sbuf, 800, 0)
    print(io, unsafe_string(buf),"\n")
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
    # Check for invalid operation
    if z.uOffInit != 0
        reportUTCOffsetConstructionError(stdout, z)
        return Nullable{UTCOffset}()
    else
        return z
    end
end
# Subtract 2 UTCOffsets
function -(x::UTCOffset, y::UTCOffset)
    z = ccall((:subtractUTCOffsets,LocPath), UTCOffset,
                    (UTCOffset, UTCOffset),x,y)
    # Check for invalid operation
    if z.uOffInit != 0
        reportUTCOffsetConstructionError(stdout, z)
        return Nullable{UTCOffset}()
    else
        return z
    end
end
# Offset a CalCoords by a UTCOffset
function +(x::CalCoords, y::UTCOffset)
    z = ccall((:offsetCalCoords,LocPath), CalCoords,
                    (CalCoords, UTCOffset),x,y)
    # Check for invalid operation
    if z.ccInit != 0
        reportUTCConstructionError(stdout, z)
        return Nullable{CalCoords}()
    else
        return z
    end
end
# Replace ASCII characters with superscripts to express exponents
function superscript(z::String)
    asc = "-0123456789"
    sup = "⁻⁰¹²³⁴⁵⁶⁷⁸⁹"
    y = Array{String}(undef,12)
    y[1] = z
    ind = nextind(sup,0)
    for i = 1:length(asc)
        y[i+1] = replace(y[i], asc[i] => sup[ind])
        ind = nextind(sup, ind)
    end
    return y[12]
end
# Beautify string representations of dates and times by levering Unicode
function beautify(inputString::String)
    # The C routine formats exponents as 10^-15.
    # Julia supports Unicode, so reformat exponents as 10⁻¹⁵
    # Find the first exponent field
    # The C routine alwyas provides a minimum of 2 digits for the exponent
    #  Delete leading 0's
    #  First handle 10^0i
    tmpbuf = replace(inputString, "^0" => "^")
    #  Now handle 10^-0i
    buf = replace(tmpbuf, "^-0" => "^-")
    #  Now handle 10^0i
    ind = something(findnext(isequal('^'), buf, 1),0)
    if (ind != 0)
        # Extract the exponent string
        # The exponent is either followed by a blank or is at the end of the string
        expend = something(findnext(isequal(' '), buf, ind),0)
        if (expend == 0)
            expend = length(buf)
        end
        expstr = buf[ind+1:expend]
        # Create the replacement string
        repexp = superscript(expstr)
        # Replace the exponent string
        y = replace(buf, "^"*expstr => repexp, count=1)
        # Search for a second exponent field (i.e., for the uncertainty)
        ind2 = something(findnext(isequal('^'), buf, ind + 1),0)
        if (ind2 != 0)
            expend2 = length(buf) # Second exponent ends at the end of the string
            expstr2 = buf[ind2 + 1:expend2]
            repexp2 = superscript(expstr2)
            z = replace(y, "^"*expstr2 => repexp2)
            # The C routine precedes the uncertainty with +/-.
            # Julia supports Unicode, so replace with ±
            # This replacement must be done after the expoents are replaced, since if it is done
            #   before the superscripts, the logic for finding the exponents in the string will
            #   be flawed, since the unicode character ± occupies more than 1 byte.  For example,
            #   this means the last character is not located at len(buf).
            z = replace(z, "+/-" => "±")
            return z
        end
        # The C routine precedes the uncertainty with +/-.
        # Julia supports Unicode, so replace with ±
        y = replace(y, "+/-" => "±")
        return y
    end
    # The C routine precedes the uncertainty with +/-.
    # Julia supports Unicode, so replace with ±
    buf = replace(buf, "+/-" => "±")
    return buf
end
# Print datetime given the full range of elements
function showDatetime(m::Number, d::Number, y::Number; cal=0, gy=0, h=0,
    min=0, s=0, ns=0, as=0, f='w', p=99, u=0, tz="", bora=2)
    sbuf = Vector{UInt8}(undef,130)
    buf = ccall((:asStringDatetime,UDTPath), Cstring,
            (Int8, Int32, UInt8, UInt8, UInt8, UInt8, UInt8,
            UInt32, UInt32, UInt32, UInt8, Int8, Int8, Cstring,
            UInt8, Ptr{UInt8}),
            gy, y, m, d, h, min, s, ns, as, cal, f, p, u, tz, bora, sbuf)
#    print(stdout, unsafe_string(buf))
    return unsafe_string(buf)
end
# Define a struct to represent calendar coordinates for a local datetime
struct LocalCalCoordsDT
#
# A local datetime expressed in terms of calendar coordinates without a tick count
cc:: CalCoords #= The calendar coordinates - gigayear through attosecond, plus calendar.=#
timezone:: NTuple{maxTZNameLength,UInt8} #= The name of a timezone from the IANA time zone database.
   It is storage inefficient to use the name, but if it is
   replaced by an index, care must be taken to not change
   index values when updating the time zone database. =#
frame:: UInt8 # Frame of reference.  0 = universal, 1 = standard and 2 = wall.
#   Wall is daylight savings time when a DSTR is in effect
#   and standard time when there is no effective DSTR.
bOrA:: UInt8 #= Flag indicating whether a specified time is before a negative jump
  in u-w or after.  The most common requirement for this specification is
  for the 1 or 2 hours after the time is reset to standard time.  For
  example, in the eastern time zone at 2 am on the first Sunday
  in November, the time resets to 1 am.  Thus all of the times
  between 1:00:00 and 1:59:59 are repeated, so, to avoid
  ambiguity, a 'B' or 'A' needs to be specified.

  The value may be either ' ', 'a', 'A', 'b', 'B', 0, 1 or 2.
  ' ' or 0 indicates unspecified, which will result in an error if
this is an amibuguous time.
  'b', 'B', or 1 indicates before the jump.
  'a', 'A', or 2 indicates after the jump.

  This specification also could be required to disambiguate standard
  times, in the case of a negative jump in u-s, which occurs when
  there is a negative change in GMT Offset. =#
    ambigS:: UInt8 #= A flag indicating whether the LocalCalCoordsDT is an ambiguous region when
              translated to a standard time.
              Ambiguous regions can occur for standard times, when there is a negative
              change in GMT offset, or for wall times, when there is negative jump in
              GMT offset + S-W offset.  When a LocalCalCoordsDT is translated to either
              a standard or wall frame of reference, a check must be made for ambiguous
              regions and the appropriate value of bOrA assigned.  This check can be
              complex, requiring much of the logic in computeOffsets.  To avoid these
              calculations upon every translation, ambigS and ambigW are computed
              in the computeOffsets call and saved within the LocalCalCoordsDT struct. =#
    ambigW:: UInt8 #= A flag indicating whether the LocalCalCoordsDT is an ambiguous region when
              translated to a wall time. =#
    beforeFlag:: UInt8 #= For a LocalCalCoordsDT created in the universal frame of reference,
              or for a LocalCalCoordsDT created in an unambiguous region for
              a standard or wall frame of reference.
              bOrA will be 0.  As such, there is no indication when the
              LocalCalCoordsDT is translated to standard or wall frame of
              reference, and there is ambiguity, whether bOrA is before
              or after.  This flag provides that indication.
              One could conceive of a pathological case where a before value
              in standard frame of reference is actually an after value in
              wall frame of reference.  This case does not exist in practice
              and would likely cause problems in other sections of the algorithem.
              Thus, we will assume that whenever there is ambiguity in both the
              standard and wall frames of reference, both are before the jump
              or both are after the jump.=#
futureAdjust:: UInt8 #= Same concept as for UTC, except for time zone and/or rules.  Ie, if
  the datetime is within the last time zone period, provision must be made
  for future changes to the GMTOffset or DSTR, which can occur when
  new IANA timezone files are received.  If futureAdjust == 1, the
  CalCoords values will be preserved for standard and wall frames of
  reference.  This has the effect of adjusting the associated Universal time.
  (futureAdjust is not relevant for CalCoords with a Universal
  time frame.)  If futureAdjust == 2, the CalCoords will be adjusted to
  preserve the associated Universal time.
  If the datetime is before the last time zone period, either when
  created or on a subsequent call to adjustCalCoords after a change
  to GMTOffset or DSTR, futureAdjust is set to 0. =#
    timezoneIndex:: UInt32 # The index of the time zone in the PeriodTimeZones array
    periodIndex:: UInt8 #= The index of the period in the PeriodTimeZones array.
                      GMT Offset can be retrieved:
                      PeriodTimeZones[timezoneIndex].periods[periodIndex].gMTOffset
                      Could have stored GMTOffset, but that is 64 bits, as opposed to 40 bits =#
    sToWMinutes:: UInt8 #= The DST (aka S-W) offset based on the time zone and DSTR in minutes.
                      All DST offsets are in even number of minutes, with the largest
                      in the IANA files being 2 hours.  Could have stored sToWOffset, but
                      that is 64 bits.
                      S-W offset can be computed by calling:
                      createUTCOffset(0, 0, sToWMinutes/60, sToWMinutes % 60, ....) =#
lccInit:: UInt16  #= Bit field indicating status of initialization and error codes
0000h indicates initialized without error.
Other values indicate specification errors as per ccInit
   =#
end
# LocalCalCoordsDT constructors
#   From month, day, year
function LocalCalCoordsDT(m::Number, d::Number, y::Number, tz::String, f::Number; cal=0, gy=0, h=0,
    min=0, s=0, ns=0, as=0, ba=0, fa=2)
    y = (ccall((:createLocalCalCoordsDT,LocPath), LocalCalCoordsDT,
            (Int8, Int32, UInt8, UInt8, UInt8, UInt8, UInt8,
            UInt32, UInt32, UInt32, Ptr{UInt8}, UInt8, UInt8, UInt8),gy, y, m, d, h, min, s,
            ns, as, cal, tz, f, ba, fa))
    # Check lccInit
    if y.lccInit != 0
        reportLCCConstructionError(stdout, y)
        return Nullable{LocalCalCoordsDT}()
    else
        return y
    end
end
# Pretty print LocalCalCoordsDT
function show(io::IO, z::LocalCalCoordsDT)
    sbuf = Vector{UInt8}(undef,130)
    buf = ccall((:asStringLocalCalCoordsDT,LocPath), Cstring,
            (LocalCalCoordsDT, Ptr{UInt8}), z, sbuf)
    print(io, beautify(unsafe_string(buf)))
end
# Report errors found during construction of a LocalCalCoordsDT
function reportLCCConstructionError(io::IO,lcc::LocalCalCoordsDT)
    sbuf = Vector{UInt8}(undef,800)
    buf = ccall((:reportUTCConstructionError,UDTPath), Cstring,
            (UInt16, Ptr{UInt8}, Int, Int), lcc.lccInit, sbuf, 800, 0)
    print(io, unsafe_string(buf),"\n")
end
# LocalCalCoordsDT comparison functions
function ==(x::LocalCalCoordsDT, y::LocalCalCoordsDT)
  return (ccall((:isEqualLocalCalCoordsDT,LocPath), Bool,
                  (LocalCalCoordsDT, LocalCalCoordsDT),x,y))
end
function !=(x::LocalCalCoordsDT, y::LocalCalCoordsDT)
  return (ccall((:isNotEqualLocalCalCoordsDT,LocPath), Bool,
                  (LocalCalCoordsDT, LocalCalCoordsDT),x,y))
end
function >(x::LocalCalCoordsDT, y::LocalCalCoordsDT)
  return (ccall((:isGreaterLocalCalCoordsDT,LocPath), Bool,
                  (LocalCalCoordsDT, LocalCalCoordsDT),x,y))
end
function <=(x::LocalCalCoordsDT, y::LocalCalCoordsDT)
  return (ccall((:isLessOrEqualLocalCalCoordsDT,LocPath), Bool,
                  (LocalCalCoordsDT, LocalCalCoordsDT),x,y))
end
function <(x::LocalCalCoordsDT, y::LocalCalCoordsDT)
  return (ccall((:isLessLocalCalCoordsDT,LocPath), Bool,
                  (LocalCalCoordsDT, LocalCalCoordsDT),x,y))
end
function >=(x::LocalCalCoordsDT, y::LocalCalCoordsDT)
  return (ccall((:isGreaterOrEqualLocalCalCoordsDT,LocPath), Bool,
                  (LocalCalCoordsDT, LocalCalCoordsDT),x,y))
end
# Difference between 2 LocalCalCoordsDTs
function -(x::LocalCalCoordsDT, y::LocalCalCoordsDT)
    return (ccall((:diffLocalCalCoordsDTs,LocPath), TAIRelDatetime,
                    (LocalCalCoordsDT, LocalCalCoordsDT),x,y))
end
# Add TAIRelDatetime to LocalCalCoordsDT
#    Set futureAdjust to 1
function +(x::LocalCalCoordsDT, y::TAIRelDatetime)
    z = ccall((:addRelToLocalCalCoordsDT,LocPath), LocalCalCoordsDT,
                    (LocalCalCoordsDT, TAIRelDatetime, UInt8),x,y,1)
    return checkRelCalResult(z, z.lccInit)
end
# Add LocalCalCoordsDT to TAIRelDatetime
function +(x::TAIRelDatetime, y::LocalCalCoordsDT)
    return (y + x)
end
# Subtract TAIRelDatetime from LocalCalCoordsDT
#    Set futureAdjust to 1
function -(x::LocalCalCoordsDT, y::TAIRelDatetime)
    z = ccall((:subtractRelFromLocalCalCoordsDT,LocPath), LocalCalCoordsDT,
                    (LocalCalCoordsDT, TAIRelDatetime, UInt8),x,y,1)
    return checkRelCalResult(z, z.lccInit)
end
# Add RelCalCoords to LocalCalCoordsDT, or subtract it
#    Set futureAdjust to 1
function +(x::LocalCalCoordsDT, y::RelCalCoords)
    z = ccall((:addRelCalToLocalCalCoordsDT,LocPath), LocalCalCoordsDT, (LocalCalCoordsDT, RelCalCoords, UInt8), x, y, 1)
    return checkRelCalResult(z, z.lccInit)
end
+(x::RelCalCoords, y::LocalCalCoordsDT) = y + x
-(x::LocalCalCoordsDT, y::RelCalCoords) = x + (-y)
# Translate a LocalCalCoordsDT to universal frame of reference
function translateToUniversal(z::LocalCalCoordsDT)
#    tzIndex = Ref{Cuint}(0)
#    perIndex = Ref{Cuchar}(0)
    y = ccall((:translateToUniversal,LocPath), LocalCalCoordsDT,
#    (LocalCalCoordsDT, Ref{Cuint}, Ref{Cuchar}), z, tzIndex, perIndex)
    (LocalCalCoordsDT,), z)
#    print(tzIndex[], " ", perIndex[])
    # Check lccInit
    if y.lccInit != 0
        reportLCCConstructionError(stdout, y)
        return Nullable{LocalCalCoordsDT}()
    else
        return y
    end
end
# Translate a LocalCalCoordsDT from universal frame of reference
function translateFromUniversal(z::LocalCalCoordsDT, tz::String, f::Number)
#    tzIndex = Ref{Cuint}(0)
#    perIndex = Ref{Cuchar}(0)
    ctz = Cstring
    ctz = tz
    y = ccall((:translateFromUniversal,LocPath), LocalCalCoordsDT,
#    (LocalCalCoordsDT, Cstring, UInt8, Ref{Cuint}, Ref{Cuchar}), z, tz, f, tzIndex, perIndex)
    (LocalCalCoordsDT, Cstring, UInt8), z, tz, f)
#    print(tzIndex[], " ", perIndex[])
    # Check lccInit
    if y.lccInit != 0
        reportLCCConstructionError(stdout, y)
        return Nullable{LocalCalCoordsDT}()
    else
        return y
    end
end
# Translate a LocalCalCoordsDT to a specified time zone and frame of reference
function translate(z::LocalCalCoordsDT; tz="", f=3)
    # If either tz or f is defaulted, pass the value from z
    cBuf = Vector{Char}(undef,length(z.timezone))
    if tz == ""
        lenString = 1
        for i = 1:length(z.timezone)
            if z.timezone[i] == 0
                lenString = i - 1
                break
            end
            cBuf[i] = Char(z.timezone[i])
        end
        tz = String(cBuf)[1:lenString]
    end
    if f == 3
        f = z.frame
    end
    y = ccall((:translateLocalCalCoordsDT,LocPath), LocalCalCoordsDT,
    (LocalCalCoordsDT, Cstring, UInt8), z, tz, f)
    # Check lccInit
    if y.lccInit != 0
        reportLCCConstructionError(stdout, y)
        return Nullable{LocalCalCoordsDT}()
    else
        return y
    end
end
#
function julianUntil(cal::Number, tz::Number, f::Number)
    return ccall((:julianUntilCoords,LocPath), LocalCalCoordsDT,
    (UInt32, UInt32, UInt8), cal, tz, f)
end
#
function gregorianFrom(cal::Number, tz::Number, f::Number)
    return ccall((:gregorianFromCoords,LocPath), LocalCalCoordsDT,
    (UInt32, UInt32, UInt8), cal, tz, f)
end
# A LocalDatetime is a compact local date and time, including a time zone, precision, uncertainty and ticks
#   The fields must be the same as the C struct
struct LocalDatetime
    dayOfMonth::UInt8
    month::UInt8 # 1 = Jan, 2 = Feb, ... 12 = Dec
    year::Int32 # Positive years = CE, 0 = 1BCE, -1 = 2 BCE, ... -n = n+1 BCE
    gigayear::Int8 # Number of billions of years
    hour::UInt8
    minute::UInt8
    second::UInt8 # nanosecond and attosecond are calculated from tai
    precision::Int8 # 99=unspecified, 3=day, 2=hour, 1=minute, 0=second, -n=10^-n second
    uncertainty::Int8 # As a multiplier of precision
    tai::TAITicks # The tick count, which identifies the instant in time
    calendar::UInt32 # 0 = Gregorian, 1 = Julian, 2 = Swedish, yyyymmdd = last Julian date
    tzFields::UInt32 # Packed time zone number, frame and related fields
    sToWMinutes::UInt8 # Daylight savings time offset
    ldtInit::UInt16 # 0 indicates initialized without error
end
# Report an error or return a valid LocalDatetime
function checkLocalDatetime(z::LocalDatetime)
    if z.ldtInit != 0
        sbuf = Vector{UInt8}(undef,800)
        GC.@preserve sbuf begin
            buf = ccall((:reportUTCConstructionError,UDTPath), Cstring,
                (UInt16, Ptr{UInt8}, Int, Int), z.ldtInit, sbuf, 800, 0)
            print(stdout, unsafe_string(buf), "\n")
        end
        return Nullable{LocalDatetime}()
    end
    return z
end
# LocalDatetime constructors
#   From month, day, year.  The frame is wall time, unless specified.
function LocalDatetime(m::Number, d::Number, y::Number, tz::String, f::Number=2; cal=0, gy=0, h=0,
    min=0, s=0, ns=0, as=0, p=99, u=0, ba=0, fa=1)
    return checkLocalDatetime(ccall((:createLocalDatetime,LocPath), LocalDatetime,
            (Int8, Int32, UInt8, UInt8, UInt8, UInt8, UInt8, UInt32, UInt32, Int8, Int8,
            UInt32, Cstring, UInt8, UInt8, UInt8), gy, y, m, d, h, min, s, ns, as, p, u,
            cal, tz, f, ba, fa))
end
#   From a UTCDatetime
function LocalDatetime(x::UTCDatetime, tz::String, f::Number=2; cal=0, fa=1)
    return checkLocalDatetime(ccall((:createLocalDatetimeFromUTCDatetime,LocPath), LocalDatetime,
            (UTCDatetime, Cstring, UInt8, UInt32, UInt8), x, tz, f, cal, fa))
end
#   From a LocalCalCoordsDT
function LocalDatetime(x::LocalCalCoordsDT; p=99, u=0)
    return checkLocalDatetime(ccall((:createLocalDatetimeFromLocalCalCoordsDT,LocPath), LocalDatetime,
            (LocalCalCoordsDT, Int8, Int8), x, p, u))
end
# Convert a LocalDatetime to other types
function UTCDatetime(x::LocalDatetime)
    return ccall((:createUTCDatetimeFromLocalDatetime,LocPath), UTCDatetime, (LocalDatetime,), x)
end
function LocalCalCoordsDT(x::LocalDatetime)
    return ccall((:createLocalCalCoordsDTFromLocalDatetime,LocPath), LocalCalCoordsDT, (LocalDatetime,), x)
end
# Pretty print LocalDatetime
function show(io::IO, z::LocalDatetime)
    sbuf = Vector{UInt8}(undef,130)
    GC.@preserve sbuf begin
        buf = ccall((:asStringLocalDatetime,LocPath), Cstring, (LocalDatetime, Ptr{UInt8}), z, sbuf)
        print(io, beautify(unsafe_string(buf)))
    end
end
# Name of the time zone of a LocalDatetime
function timeZoneName(z::LocalDatetime)
    return unsafe_string(ccall((:getLDTTimeZoneName,LocPath), Cstring, (LocalDatetime,), z))
end
# Get nanoseconds and attoseconds from a LocalDatetime
function getNano(z::LocalDatetime)
    return ccall((:getLDTNanoSecond,LocPath), UInt32, (LocalDatetime,), z)
end
function getAtto(z::LocalDatetime)
    return ccall((:getLDTAttosecond,LocPath), UInt32, (LocalDatetime,), z)
end
# Translate a LocalDatetime to a specified time zone and frame of reference
#   If either is not specified, it is unchanged
function translate(z::LocalDatetime; tz="", f=3)
    if tz == ""
        tz = timeZoneName(z)
    end
    if f == 3
        f = (z.tzFields >> 16) & 3
    end
    return checkLocalDatetime(ccall((:translateLocalDatetime,LocPath), LocalDatetime,
            (LocalDatetime, Cstring, UInt8), z, tz, f))
end
# The time between two instants as a period on the calendar, such as 1 year, 2 months and 5 days.  The uncertainties are added.
#   With local times, both are on the clock and the calendar of the second.
function calendarDifference(x::UTCDatetime, y::UTCDatetime)
    return ccall((:calendarDifferenceUTCDatetimes,UDTPath), RelCalCoords, (UTCDatetime, UTCDatetime), x, y)
end
# The length of time to subtract from a local time to get UTC
function utcOffset(x::LocalDatetime)
    return ccall((:utcOffsetOfLocalDatetime,LocPath), TAIRelDatetime, (LocalDatetime,), x)
end
function calendarDifference(x::LocalDatetime, y::LocalDatetime)
    return ccall((:calendarDifferenceLocalDatetimes,LocPath), RelCalCoords, (LocalDatetime, LocalDatetime), x, y)
end
# Adjust a LocalDatetime that was saved before leap seconds were added or the time zones were changed
#   If it was created with fa=1, the local time is preserved.  If fa=2, the instant is preserved.
function adjust(z::LocalDatetime)
    return checkLocalDatetime(ccall((:adjustLocalDatetime,LocPath), LocalDatetime, (LocalDatetime,), z))
end
# LocalDatetime comparison functions.  The meanings are the same as for UTCDatetimes.
#   These compare instants in time, so the time zones can be different.
function ==(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:mustEqualLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function !=(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:mayNotEqualLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function ==′(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:isEqualMidpointLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function !=′(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:isNotEqualMidpointLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function ==″(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:canEqualLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function !=″(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:cannotEqualLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function ==‴(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:isEqualRangeLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function !=‴(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:isNotEqualRangeLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function >(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:mustBeGreaterLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function >′(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:isGreaterMidpointLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function >″(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:canBeGreaterLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function <(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:mustBeLessLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function <′(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:isLessMidpointLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function <″(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:canBeLessLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function >=(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:mustBeGreaterOrEqualLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function >=′(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:isGreaterOrEqualMidpointLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function >=″(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:mayBeGreaterOrEqualLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function <=(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:mustBeLessOrEqualLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function <=′(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:isLessOrEqualMidpointLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
function <=″(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:mayBeLessOrEqualLocalDatetimes,LocPath), Cint,
                    (LocalDatetime, LocalDatetime),x,y)) != 0
end
# Difference between 2 LocalDatetimes
function -(x::LocalDatetime, y::LocalDatetime)
    return (ccall((:diffLocalDatetimes,LocPath), TAIRelDatetime,
                    (LocalDatetime, LocalDatetime),x,y))
end
# Add TAIRelDatetime to LocalDatetime
#    Set futureAdjust to 1
function +(x::LocalDatetime, y::TAIRelDatetime)
    return checkLocalDatetime(ccall((:addRelToLocalDatetime,LocPath), LocalDatetime,
                    (LocalDatetime, TAIRelDatetime, UInt8),x,y,1))
end
# Add LocalDatetime to TAIRelDatetime
function +(x::TAIRelDatetime, y::LocalDatetime)
    return (y + x)
end
# Subtract TAIRelDatetime from LocalDatetime
#    Set futureAdjust to 1
function -(x::LocalDatetime, y::TAIRelDatetime)
    return checkLocalDatetime(ccall((:subtractRelFromLocalDatetime,LocPath), LocalDatetime,
                    (LocalDatetime, TAIRelDatetime, UInt8),x,y,1))
end
# Add RelCalCoords to LocalDatetime, or subtract it.  The time of day is kept when the clocks change.
#    Set futureAdjust to 1
function +(x::LocalDatetime, y::RelCalCoords)
    return checkLocalDatetime(ccall((:addRelCalToLocalDatetime,LocPath), LocalDatetime,
            (LocalDatetime, RelCalCoords, UInt8), x, y, 1))
end
+(x::RelCalCoords, y::LocalDatetime) = y + x
-(x::LocalDatetime, y::RelCalCoords) = x + (-y)
end # End module UltimateDatetime
# Unit Tests
using .UltimateDatetime
using Test
relTAI1 = TAIRelTicks(s=3,as=4)
tAI1 = TAITicks(s=5,as=10)
tAI2 = TAITicks(s=5,as=10)
tAI3 = TAITicks(s=3,as=4)
relTAI2 = TAIRelTicks(s=3,as=4,isneg=true)
@testset "TAITicks formatting function" begin
    @test string(TAITicks(gs=15,s=12,ns=3,as=100)) == "15000000012.000000003000000100"
end
@testset "TAIRelTicks formatting function" begin
    @test string(TAIRelTicks(gs=15,s=12,ns=3,as=100,isneg=true)) == "-15000000012.000000003000000100"
end
@testset "TAITicks comparison functions" begin
    @test tAI1 == tAI2
    @test !(tAI1 == tAI3)
    @test !(tAI1 != tAI2)
    @test tAI1 != tAI3
    @test tAI1 > tAI3
    @test !(tAI3 > tAI1)
    @test !(tAI1 > tAI2)
end
@testset "TAIRelTicks comparison functions" begin
    @test (relTAI1 == -relTAI2)
end
utc1 = UTCDatetime(y=2016,m=6,d=30)
utc2 = UTCDatetime(y=2017,m=6,d=30,h=5,min=4,s=3,ns=2,as=1)
creation = UTCDatetime(gy=-13,y=-826151188,m=12,d=25,h=12)
endOfTime = UTCDatetime(gy=99,y=999999999,m=12,d=31,h=23,min=59,s=59,ns=999999999,as=999999999)
rel1 = utc2 - utc1
rel2 = utc1 - utc2
rel3 = utc1 - utc1
rel4 = TAIRelDatetime(m=10,p=0,u=3)
rel5 = TAIRelDatetime(m=10,p=1,u=2)
rel6 = TAIRelDatetime(h=10,p=2,u=3)
rel7 = TAIRelDatetime(h=0)
rel8 = TAIRelDatetime(h=0,p=0,u=2)
rel9 = TAIRelDatetime(h=0,p=2,u=1)
@testset "UTCDatetime and TAIRelDatetime comparisons" begin
    @test !(utc2 == utc1)
    @test utc2 != utc1
    @test utc2 > utc1
    @test utc2 >= utc1
    @test !(utc2 < utc1)
    @test !(utc2 <= utc1)
    @test rel4 == rel5
    @test !(rel4 != rel5)
    @test rel1 == -rel2
    @test rel1 > rel4
    @test rel1 >= rel4
    @test !(rel1 < rel4)
    @test !(rel1 <= rel4)
end
@testset "TAIRelDatetime ratios and multiplication by uncertain float" begin
end
uCons = Array{UTCDatetime}(undef,34)
uConsNeg = Array{UTCDatetime}(undef,34)
uConsNeg2 = Array{UTCDatetime}(undef,34)
uConsUpperBound = Array{UTCDatetime}(undef,34)
uConsLowerBound = Array{UTCDatetime}(undef,34)
for ind = 1:34
    uCons[ind] =
        UTCDatetime(gy=46,y=123456789,m=10,d=30,h=5,min=14,s=20,ns=123456789,as=123456789,p=ind-19,u=2)
    uConsNeg[ind] =
        UTCDatetime(gy=-12,y=-999999999,m=10,d=30,h=5,min=14,s=20,ns=123456789,as=123456789,p=ind-19,u=2)
    uConsNeg2[ind] =
        UTCDatetime(gy=-12,y=-999999998,m=10,d=30,h=5,min=14,s=20,ns=123456789,as=123456789,p=ind-19,u=2)
    uConsUpperBound[ind] =
        UTCDatetime(gy=99,y=999999999,m=12,d=31,h=23,min=59,s=59,ns=999999999,as=999999999,p=ind-19,u=2)
    uConsLowerBound[ind] =
        UTCDatetime(gy=-13,y=-826151188,m=12,d=25,h=12,min=0,s=0,ns=0,as=0,p=ind-19,u=2)
end
@testset "UTCDatetime construction with truncation" begin
    @test string(uCons[1].tai) == "1891835860690257297.123456789123456789"
    @test string(uCons[2].tai) == "1891835860690257297.123456789123456780"
    @test string(uCons[3].tai) == "1891835860690257297.123456789123456700"
    @test string(uCons[4].tai) == "1891835860690257297.123456789123456000"
    @test string(uCons[5].tai) == "1891835860690257297.123456789123450000"
    @test string(uCons[6].tai) == "1891835860690257297.123456789123400000"
    @test string(uCons[7].tai) == "1891835860690257297.123456789123000000"
    @test string(uCons[8].tai) == "1891835860690257297.123456789120000000"
    @test string(uCons[9].tai) == "1891835860690257297.123456789100000000"
    @test string(uCons[10].tai) == "1891835860690257297.123456789000000000"
    @test string(uCons[11].tai) == "1891835860690257297.123456780000000000"
    @test string(uCons[12].tai) == "1891835860690257297.123456700000000000"
    @test string(uCons[13].tai) == "1891835860690257297.123456000000000000"
    @test string(uCons[14].tai) == "1891835860690257297.123450000000000000"
    @test string(uCons[15].tai) == "1891835860690257297.123400000000000000"
    @test string(uCons[16].tai) == "1891835860690257297.123000000000000000"
    @test string(uCons[17].tai) == "1891835860690257297.120000000000000000"
    @test string(uCons[18].tai) == "1891835860690257297.100000000000000000"
    @test string(uCons[19].tai) == "1891835860690257297.000000000000000000"
    @test string(uCons[20].tai) == "1891835860690257277.000000000000000000"
    @test string(uCons[21].tai) == "1891835860690256437.000000000000000000"
    @test string(uCons[22].tai) == "1891835860690238437.000000000000000000"
    @test string(uCons[23].tai) == "1891835860687732837.000000000000000000"
    @test uCons[24].month == 1
    @test uCons[25].year == 123456790
    @test uCons[26].year == 123456800
    @test uCons[27].year == 123457000
    @test uCons[28].year == 123460000
    @test uCons[29].year == 123500000
    @test uCons[30].year == 123000000
    @test uCons[31].year == 120000000
    @test uCons[32].year == 100000000
    @test uCons[33].year == 0
    @test uCons[33].gigayear == 46
    @test uCons[34].gigayear == 50
    @test string(uConsNeg[1].tai) == "26071348757102060.123456789123456789"
    @test string(uConsNeg[2].tai) == "26071348757102060.123456789123456780"
    @test string(uConsNeg[3].tai) == "26071348757102060.123456789123456700"
    @test string(uConsNeg[4].tai) == "26071348757102060.123456789123456000"
    @test string(uConsNeg[5].tai) == "26071348757102060.123456789123450000"
    @test string(uConsNeg[6].tai) == "26071348757102060.123456789123400000"
    @test string(uConsNeg[7].tai) == "26071348757102060.123456789123000000"
    @test string(uConsNeg[8].tai) == "26071348757102060.123456789120000000"
    @test string(uConsNeg[9].tai) == "26071348757102060.123456789100000000"
    @test string(uConsNeg[10].tai) == "26071348757102060.123456789000000000"
    @test string(uConsNeg[11].tai) == "26071348757102060.123456780000000000"
    @test string(uConsNeg[12].tai) == "26071348757102060.123456700000000000"
    @test string(uConsNeg[13].tai) == "26071348757102060.123456000000000000"
    @test string(uConsNeg[14].tai) == "26071348757102060.123450000000000000"
    @test string(uConsNeg[15].tai) == "26071348757102060.123400000000000000"
    @test string(uConsNeg[16].tai) == "26071348757102060.123000000000000000"
    @test string(uConsNeg[17].tai) == "26071348757102060.120000000000000000"
    @test string(uConsNeg[18].tai) == "26071348757102060.100000000000000000"
    @test string(uConsNeg[19].tai) == "26071348757102060.000000000000000000"
    @test string(uConsNeg[20].tai) == "26071348757102040.000000000000000000"
    @test string(uConsNeg[21].tai) == "26071348757101200.000000000000000000"
    @test string(uConsNeg[22].tai) == "26071348757083200.000000000000000000"
    @test string(uConsNeg[23].tai) == "26071348754577600.000000000000000000"
    @test uConsNeg[24].month == 1
    @test uConsNeg[25].year == -999999999
    @test uConsNeg[33].year == -999999999
    @test uConsNeg[33].gigayear == -12
    @test uConsNeg[34].gigayear == -9
    @test string(uConsNeg[26]) == "13,000,000,000 BCE ± 200 years UTC"
    @test uConsNeg2[24].year == -999999998
    @test uConsNeg2[25].year == -999999999
    @test string(uConsNeg2[24]) == "12,999,999,999 BCE ± 2 years UTC"
    @test string(uConsNeg2[25]) == "13,000,000,000 BCE ± 20 years UTC"
    @test string(uConsLowerBound[1].tai) == "0.000000000000000000"
    @test string(uConsLowerBound[10].tai) == "0.000000000000000000"
    @test string(uConsLowerBound[20].tai) == "0.000000000000000000"
    @test string(uConsLowerBound[21]) == "25-Dec-13,826,151,189 BCE 12h ± 2 hours UTC"
    @test string(uConsLowerBound[22]) == "26-Dec-13,826,151,189 BCE ± 2 days UTC"
    @test string(uConsLowerBound[23]) == "Jan-13,826,151,188 BCE ± 2 months UTC"
    @test 1 - uConsLowerBound[24].year == 826151188
    @test string(uConsLowerBound[24]) == "13,826,151,188 BCE ± 2 years UTC"
    @test 1 - uConsLowerBound[25].year == 826151180
    @test string(uConsLowerBound[25]) == "13,826,151,180 BCE ± 20 years UTC"
    @test 1 - uConsLowerBound[26].year == 826151100
    @test string(uConsLowerBound[26]) == "13,826,151,100 BCE ± 200 years UTC"
    @test 1 - uConsLowerBound[27].year == 826151000
    @test string(uConsLowerBound[27]) == "13,826,151,000 BCE ± 2 kiloyears UTC"
    @test 1 - uConsLowerBound[28].year == 826150000
    @test string(uConsLowerBound[28]) == "13,826,150,000 BCE ± 20 kiloyears UTC"
    @test 1 - uConsLowerBound[29].year == 826100000
    @test string(uConsLowerBound[29]) == "13,826,100,000 BCE ± 200 kiloyears UTC"
    @test 1 - uConsLowerBound[30].year == 826000000
    @test string(uConsLowerBound[30]) == "13,826,000,000 BCE ± 2 megayears UTC"
    @test 1 - uConsLowerBound[31].year == 820000000
    @test string(uConsLowerBound[31]) == "13,820,000,000 BCE ± 20 megayears UTC"
    @test 1 - uConsLowerBound[32].year == 800000000
    @test string(uConsLowerBound[32]) == "13,800,000,000 BCE ± 200 megayears UTC"
    @test 1 - uConsLowerBound[33].year == 1000000000
    @test string(uConsLowerBound[33]) == "13,000,000,000 BCE ± 2 gigayears UTC"
    @test 1 - uConsLowerBound[34].year == 1000000000
    @test string(uConsLowerBound[34]) == "10,000,000,000 BCE ± 20 gigayears UTC"
    @test uConsUpperBound[24].year == 999999999
    @test string(uConsUpperBound[24]) == "99,999,999,999 ± 2 years UTC"
    @test uConsUpperBound[25].year == 999999990
    @test string(uConsUpperBound[25]) == "99,999,999,990 ± 20 years UTC"
    @test uConsUpperBound[26].year == 999999900
    @test string(uConsUpperBound[26]) == "99,999,999,900 ± 200 years UTC"
    @test uConsUpperBound[27].year == 999999000
    @test string(uConsUpperBound[27]) == "99,999,999,000 ± 2 kiloyears UTC"
    @test uConsUpperBound[28].year == 999990000
    @test string(uConsUpperBound[28]) == "99,999,990,000 ± 20 kiloyears UTC"
    @test uConsUpperBound[29].year == 999900000
    @test string(uConsUpperBound[29]) == "99,999,900,000 ± 200 kiloyears UTC"
    @test uConsUpperBound[30].year == 999000000
    @test string(uConsUpperBound[30]) == "99,999,000,000 ± 2 megayears UTC"
    @test uConsUpperBound[31].year == 990000000
    @test string(uConsUpperBound[31]) == "99,990,000,000 ± 20 megayears UTC"
    @test uConsUpperBound[32].year == 900000000
    @test string(uConsUpperBound[32]) == "99,900,000,000 ± 200 megayears UTC"
    @test uConsUpperBound[33].year == 0
    @test string(uConsUpperBound[33]) == "99,000,000,000 ± 2 gigayears UTC"
    @test uConsUpperBound[34].year == 0
    @test string(uConsUpperBound[34]) == "90,000,000,000 ± 20 gigayears UTC"
end
@testset "UTCDatetime / TAIRelDatetime arithmetic" begin
    @test rel1 + rel2 == TAIRelDatetime(d=0)
    @test rel1 == TAIRelDatetime(d=365,h=5,m=4,s=4,ns=2,as=1)  # Test addition of the 12-31-2016 leap second
    @test utc2 + rel4 ==‴ UTCDatetime(y=2017,m=6,d=30,h=5,min=14,s=3,ns=2,as=1,p=0,u=3)
    @test utc2 + rel6 ==‴ UTCDatetime(y=2017,m=6,d=30,h=15,min=4,s=3,ns=2,as=1,p=2,u=3)
end
u1 = UncertainFloat64(0.;p=0.1,u=3.) # Zero with specified Precision and Uncertainty
u2 = UncertainFloat64(0.;p=0.02,u=3.) # Zero with specified Precision and Uncertainty
u3 = UncertainFloat64(0.;p=0.,u=0.)  # Zero with unspecified Precision and Uncertainty
u4 = UncertainFloat64(0.;p=1.e40,u=5.)  # Zero with large specified Precision and Uncertainty
u5 = UncertainFloat64(0.;p=1.e40,u=100.)  # Zero with large specified Precision and Uncertainty > 10
u6 = UncertainFloat64(0.;p=0.01,u=0.) # Zero with specified Precision, but unspecied Uncertainty
u7 = UncertainFloat64(1500.;p=-3.1, u=-2.4) # Negative precision and uncertainty
u8 = UncertainFloat64(-99999.;p=100.,u=1.) # Negative value with specified precision and uncertainty.  Requires value rounding.
u9 = UncertainFloat64(-99999.;p=1.,u=1.) # Negative value with specified precision and uncertainty
u10 = UncertainFloat64(-30.;p=100.,u=1.)  #Negative value with magnitude of precision > magnitude of value
u11 = UncertainFloat64(30.;p=10.,u=20.) # Magnitude of precision becomes greater than value after adjutment due to large uncertainty
u12 = UncertainFloat64(54.;p=.01, u=.01) # Uncertainty too small so adjusted
u13 = UncertainFloat64(1234567.0123456789) # 17 signficant digits specified
u14 = UncertainFloat64(0.12345678901234567) # 17 significant digits specified, value < 1
u15 = UncertainFloat64(12345678901234567.) # 17 significant digits specified, value > 1e16
u16 = UncertainFloat64(9007199254740992.;p=1.,u=0.) # Maximum guaranteed exact value
u17 = UncertainFloat64(9007199254740993.;p=1.,u=0.) # Maximum guaranteed exact value + 1, but represented as maximum exact value
u18 = UncertainFloat64(9007199254740994.;p=1.,u=0.) # Maximum guaranteed exact value + 2
u19 = UncertainFloat64(9999999999999999.;p=1.,u=0.) # Representation is 10000000000000000.
u20 = UncertainFloat64(1234567.0123456789; p=1.e7,u=1) # 17 significant digits, precision > value
u21 = UncertainFloat64(1234567.0123456789; p=1.e6,u=1)
u22 = UncertainFloat64(1234567.0123456789; p=1.e5,u=1)
u23 = UncertainFloat64(1234567.0123456789; p=1.e4,u=1)
u24 = UncertainFloat64(1234567.0123456789; p=1.e3,u=1)
u25 = UncertainFloat64(1234567.0123456789; p=1.e2,u=1)
u26 = UncertainFloat64(1234567.0123456789; p=1.e1,u=1)
u27 = UncertainFloat64(1234567.0123456789; p=1.e0,u=1)
u28 = UncertainFloat64(1234567.0123456789; p=1.e-1,u=1)
u29 = UncertainFloat64(1234567.0123456789; p=1.e-2,u=1)
u30 = UncertainFloat64(1234567.0123456789; p=1.e-3,u=1)
u31 = UncertainFloat64(1234567.0123456789; p=1.e-4,u=1)
u32 = UncertainFloat64(1234567.0123456789; p=1.e-5,u=1)
u33 = UncertainFloat64(1234567.0123456789; p=1.e-6,u=1)
u34 = UncertainFloat64(1234567.0123456789; p=1.e-7,u=1)
u35 = UncertainFloat64(1234567.0123456789; p=1.e-8,u=1)
u36 = UncertainFloat64(1234567.0123456789; p=1.e-9,u=1)
u37 = UncertainFloat64(1234567.0123456789; p=1.e-10,u=1) # 17 significant digits, precision constrained by minimum
u38 = UncertainFloat64(-1234567.0123456789; p=1.e-11,u=1) # 17 significant digits, precision constrained by minimum
u39 = UncertainFloat64(-0.12345678901234567; p=1.,u=2) # 17 significant digits, precision > value
u40 = UncertainFloat64(-0.12345678901234567; p=1.e-1,u=2)
u41 = UncertainFloat64(-0.12345678901234567; p=1.e-4,u=2)
u42 = UncertainFloat64(-0.12345678901234567; p=1.e-8,u=2)
u43 = UncertainFloat64(-0.12345678901234567; p=1.e-17,u=2)
u44 = UncertainFloat64(-0.12345678901234567)
u45 = UncertainFloat64(945.) # Exact value
u46 = UncertainFloat64(-945.) # Exact value
u47 = UncertainFloat64(945.1)
u48 = UncertainFloat64(-945.1)
u49 = UncertainFloat64(451.1)
u50 = UncertainFloat64(2000000000000000.) # Exact values
@testset "UncertainFloat64 validity checks and associated adjustments" begin
    @test string(u1) == "0.0 ± 0.3"
    @test string(u2) == "0.00 ± 0.06"
    @test string(u3) == "0"
    @test string(u4) == "0 x 10⁴⁰ ± 5 x 10⁴⁰"
    @test string(u5) == "0 x 10⁴² ± 1 x 10⁴²"
    @test string(u6) == "0.00 ± 0.005"
    @test string(u7) == "1,500.000 000 000 000 ± 0.000 000 000 000 3"
    @test string(u8) == "-100,000 ± 100"
    @test string(u9) == "-99,999 ± 1"
    @test string(u10) == "0 x 10² ± 100"
    @test string(u11) == "0 x 10² ± 200"
    @test string(u12) == "54.00 ± 0.005"
    @test string(u13) == "1,234,567.012 345 679 ± 0.000 000 000 2"
    @test string(u14) == "1.234 567 890 123 457 x 10⁻¹ ± 2 x 10⁻¹⁷"
    @test string(u15) == "1.234 567 890 123 457 x 10¹⁶ ± 2"
    @test string(u16) == "9,007,199,254,740,992"
    @test string(u17) == "9,007,199,254,740,992"
    @test string(u18) == "9,007,199,254,740,994 ± 0.5"
    @test string(u19) == "1.000 000 000 000 000 x 10¹⁶ ± 2"
    @test string(u20) == "0 x 10⁷ ± 10,000,000"
    @test string(u21) == "1,000,000 ± 1,000,000"
    @test string(u22) == "1,200,000 ± 100,000"
    @test string(u23) == "1,230,000 ± 10,000"
    @test string(u24) == "1,235,000 ± 1,000"
    @test string(u25) == "1,234,600 ± 100"
    @test string(u26) == "1,234,570 ± 10"
    @test string(u27) == "1,234,567 ± 1"
    @test string(u28) == "1,234,567.0 ± 0.1"
    @test string(u29) == "1,234,567.01 ± 0.01"
    @test string(u30) == "1,234,567.012 ± 0.001"
    @test string(u31) == "1,234,567.012 3 ± 0.000 1"
    @test string(u32) == "1,234,567.012 35 ± 0.000 01"
    @test string(u33) == "1,234,567.012 346 ± 0.000 001"
    @test string(u34) == "1,234,567.012 345 7 ± 0.000 000 1"
    @test string(u35) == "1,234,567.012 345 68 ± 0.000 000 01"
    @test string(u36) == "1,234,567.012 345 679 ± 0.000 000 001"
    @test string(u37) == "1,234,567.012 345 679 ± 0.000 000 000 2"
    @test string(u38) == "-1,234,567.012 345 679 ± 0.000 000 000 2"
    @test string(u39) == "0 ± 2"
    @test string(u40) == "-0.1 ± 0.2"
    @test string(u41) == "-0.123 5 ± 0.000 2"
    @test string(u42) == "-0.123 456 79 ± 0.000 000 02"
    @test string(u43) == "-1.234 567 890 123 457 x 10⁻¹ ± 2 x 10⁻¹⁷"
    @test string(u44) == "-1.234 567 890 123 457 x 10⁻¹ ± 2 x 10⁻¹⁷"
    @test string(u45) == "945"
    @test string(u46) == "-945"
    @test string(u47) == "945.100 000 000 000 0 ± 0.000 000 000 000 2"
    @test string(u48) == "-945.100 000 000 000 0 ± 0.000 000 000 000 2"
    @test string(u49) == "451.100 000 000 000 0 ± 0.000 000 000 000 09"
end
@testset "UncertainFloat64 comparison functions" begin
    @test !(u43 == u44) # Midpoint values are equal, uncertainties are not zero, so false
    @test u43 != u44 # May not be equal
    @test u43 ==′ u44  # Midpoint values are equal
    @test !(u43 !=′ u44) # Midpoint values are equal, so false
    @test u43 ==″ u44 # Can be equal
    @test !(u43 !=″ u44) # Cannot be equal - false
    @test u43 ==‴ u44 # Midpoint valnes and uncertaities are equal
    @test !(u43 !=‴ u44) # Midpoint values and uncertainties are equal, so false
    @test !(u43 > u44) # Must be greater - false
    @test u43 <=″ u44 # May be less than or equal
    @test !(u43 >′ u44) # Has greater midpoint - false
    @test u43 <=′ u44 # Has less than or equal midoint
    @test u43 >″ u44 # Can be greater or equal
    @test !(u43 <= u44) # Is always less than or equal - false
    @test !(u43 >= u44) # Is always greater than or equal - false
    @test u43 <″ u44 # Can be less than or equal
    @test u43 >=′ u44 # Midpoint is greater than or equal
    @test !(u43 <′ u44) # Midpoint is less - false
    @test u43 >=″ u44 # Can be greater than or equal
    @test !(u43 < u44) # Must be less - false
end
@testset "UncertainFloat64 arithmetic" begin
# Multiply 2 exact numbers where the product is in range
    @test string(u45*u46) == "-893,025"
# Multiply 2 exact numbers where the product is not in range
    @test string(u50*u46) == "-1.890 000 000 000 000 x 10¹⁸ ± 400"
# Multiply an exact number by an uncertain number
    @test string(u22*u45) == "1,130,000,000 ± 90,000,000"
# Multiply 2, positive non-zero uncertain numbers
# Multiply 2, negative non-zero uncertain numbers
# Multiply a positive, non-zero uncertain number by a negative, non-zero uncertain number
# Multiply a zero uncertain number by a positive, non-zero uncertain number
# Multiply a positive, non-zero uncertain number by a zero uncertain number
# Multiply a zero uncertain number by a negative, non-zero uncertain number
# Multiply a negative, non-zero uncertain number by a zero uncertain number
# Multiply 2 zero uncertain numbers
# Divide 2 numbers where the denominator is zero
# Divide 2 exact numbers where the result is an exact number
# Divide 2 exact numbers where the result is not an exact number
# Divide an exact number by an uncertain number
# Divide an uncertain zero  by an exact number
# Divide an uncertain non-zero number by an exact number
# Divide an uncertain number by an uncertain number
# Divide an uncertain zero by an uncertain number
end
@testset "DateCoords calendar conversions" begin
    # Last UTC Gregorian date, UTC time zone
    @test DateCoords(12,31,999999999;gy=99) == asGregorian(asJulian(DateCoords(12,31,999999999;gy=99)))
    # Last UTC Gregorian date, any time zone
    @test DateCoords(1,1,0;gy=100) == asGregorian(asJulian(DateCoords(1,1,0;gy=100)))
    # BCE period, gigayear == 0, year > -1600, after January 10th
    @test DateCoords(4,15,-1520) == asGregorian(asJulian(DateCoords(4,15,-1520)))
    # BCE period, gigayear == 0, year > -1600, before January 10th
    @test DateCoords(1,5,-1520) == asGregorian(asJulian(DateCoords(1,5,-1520)))
    # BCE period, gigayear < 0, year < -1600, after January 10th
    @test DateCoords(4,15,-3000000; gy=-4) == asGregorian(asJulian(DateCoords(4,15,-3000000; gy=-4)))
    # BCE period, gigayear < 0, year < -1600, before January 10th
    @test DateCoords(1,1,-3000000; gy=-4) == asGregorian(asJulian(DateCoords(1,1,-3000000; gy=-4)))
    # CE Period, gigayear == 0, year < 1600, after January 10th
    @test DateCoords(4,15,1321) == asGregorian(asJulian(DateCoords(4,15,1321)))
    # CE Period, gigayear == 0, year < 1600, before January 10th
    @test DateCoords(1,5,1321) == asGregorian(asJulian(DateCoords(1,5,1321)))
    # CE Period, gigayear > 0, year > 1600, after January 10th
    @test DateCoords(4,15,3000000; gy=92) == asGregorian(asJulian(DateCoords(4,15,3000000; gy=92)))
    # CE Period, gigayear > 0, year > 1600, before January 10th
    @test DateCoords(1,1,3000000; gy=92) == asGregorian(asJulian(DateCoords(1,1,3000000; gy=92)))
    # From Swedish to Julian and back during the Swedish period
    @test DateCoords(9,10,1710; cal=2) == asCalendar(asCalendar(DateCoords(9,10,1710; cal=2), 1), 2)
    # From Gregorian to Julian and back during the transition period
    @test DateCoords(1,1,1912) == asCalendar(asCalendar(DateCoords(1,1,1912), 1), 0)
    # From a calendar where a date is a Julian date to one where it is a Gregorian date and back
    @test DateCoords(5,10,3013;cal=30200908) == asCalendar(asCalendar(DateCoords(5,10,3013;cal=30200908),
     19240308), 30200908)
    # From a calendar where a date is a Gregorian date to one where it is a Julian date and back
    @test DateCoords(1,1,1927;cal=19240228) == asCalendar(asCalendar(DateCoords(1,1,1927;cal=19240228),
      20140301), 19240228)
end
uoffus1 = UTCOffset()
uoffsw2 = UTCOffset(d=1,typ="s-w")
uoffuw3 = UTCOffset(d=1,h=10,typ="u-w")
uoffnp14 = UTCOffset(d=1,h=8,m=47,typ="sp1")
uoffsu5 = UTCOffset(d=1,h=8,m=42,s=35,typ="s-u")
uoffws6 = UTCOffset(d=1,h=8,m=14,s=22,hnd=15,typ="w-s")
uoffwu7 = UTCOffset(isneg=1,typ="w-u")
uoffus8 = UTCOffset(isneg=1,d=1,typ="u-s")
uoffsw9 = UTCOffset(isneg=1,h=4,m=2,typ="s-w")
uoffuw10 = UTCOffset(isneg=1,s=3,hnd=55,typ="u-w")
uoffus11 = UTCOffset(h=1,m=30,s=40,hnd=60,typ="u-s")
uoffsw12 = UTCOffset(h=23,m=35,s=30,hnd=50,typ="s-w")
uoffuw13 = UTCOffset(d=1,h=1,m=6,s=11,hnd=10,typ="u-w")
uoffnm114 = UTCOffset(h=3,hnd=4,typ="sm1")
uoffnp115 = UTCOffset(isneg=1,h=3,hnd=4,typ="sp1")
uoffsu16 = UTCOffset(isneg=1,h=2,typ="s-u")
uoffnp117 = UTCOffset(isneg=1,m=29,s=19,hnd=40,typ="sp1")
uoffwu18 = UTCOffset(isneg=1,h=1,m=2,typ="w-u")
uoffnp119 = UTCOffset(isneg=1,h=1,m=2,s=3,hnd=55,typ="wp1")
uoffnp120 = UTCOffset(isneg=1,m=24,s=29,hnd=50,typ="sp1")
@testset "UTCOffset formatting" begin
    @test string(uoffus1) == "00:00 u-s"
    @test string(uoffsw2) == "1d 00:00 s-w"
    @test string(uoffuw3) == "1d 10:00 u-w"
    @test string(uoffnp14) == "1d 08:47 sp1"
    @test string(uoffsu5) == "1d 08:42:35 s-u"
    @test string(uoffws6) == "1d 08:14:22.15 w-s"
    @test string(uoffwu7) == "00:00 w-u"
    @test string(uoffus8) == "-1d 00:00 u-s"
    @test string(uoffsw9) == "-04:02 s-w"
    @test string(uoffuw10) == "-00:00:03.55 u-w"
    @test string(uoffnm114) == "03:00:00.04 sm1"
end
@testset "UTCOffset comparisons and operations" begin
    @test uoffuw13 == uoffus11 + uoffsw12
    @test uoffuw13 == uoffsw12 + uoffus11
    @test uoffuw13 - uoffus11 == uoffsw12
    @test uoffuw13 - uoffsw12 == uoffus11
    @test uoffuw3 > uoffsw2
    @test uoffsw2 < uoffuw3
    @test uoffuw3 >= uoffsw2
    @test uoffsw2 <= uoffuw3
    @test string(uoffsw2 + uoffsw2) == "Nullable{UTCOffset}()"
    @test uoffnm114 == -uoffnp115
    @test uoffnp115 == -uoffnm114
    @test uoffus11 + uoffsu16 == uoffnp117
    @test uoffsu16 + uoffus11 == uoffnp117
    @test uoffuw10 + uoffwu18 == uoffnp119
    @test uoffwu18 + uoffuw10 == uoffnp119
    @test uoffsw12 - uoffsw2 == uoffnp120
    @test uoffsw2 - uoffsw12 == -uoffnp120
end
@testset "UTCOffset absolute value and offsetting CalCoords" begin
    @test abs(uoffsw9) == UTCOffset(h=4,m=2,typ="s-w")
    @test abs(uoffsu5) == uoffsu5
    @test abs(-3) == 3
    @test string(CalCoords(12,31,2018,h=23,min=30) + UTCOffset(h=1,typ="u-s")) ==
    "01-Jan-2019 00:30:00.000000000 000000000 UTC"
    @test string(CalCoords(1,1,2019,h=0,min=30) + UTCOffset(isneg=1,h=5,typ="u-w")) ==
    "31-Dec-2018 19:30:00.000000000 000000000 UTC"
    @test string(CalCoords(1,1,2019) + UTCOffset(h=1,typ="sp1")) == "Nullable{CalCoords}()"
end
@testset "CalCoords formatting" begin
    @test string(CalCoords(3,15,2018)) == "15-Mar-2018 00:00:00.000000000 000000000 UTC"
    @test string(CalCoords(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321)) ==
    "15-Mar-2018 05:04:03.123456789 987654321 UTC"
    @test string(CalCoords(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321)) ==
    "15-Mar-2018 05:04:03.123456789 987654321 UTC"
    @test string(CalCoords(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321)) ==
    "15-Mar-2018 05:04:03.123456789 987654321 UTC"
    @test string(CalCoords(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321,cal=18540302)) ==
    "15-Mar-2018 05:04:03.123456789 987654321 UTC"
    @test string(CalCoords(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321,cal=20540302)) ==
    "15-Mar-2018 05:04:03.123456789 987654321 Universal Julian"
    @test string(CalCoords(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321,cal=20540302)) ==
    "15-Mar-2018 05:04:03.123456789 987654321 Universal Julian"
    @test string(CalCoords(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321,cal=20540302)) ==
    "15-Mar-2018 05:04:03.123456789 987654321 Universal Julian"
    @test string(CalCoords(3,15,1708,h=5,min=4,s=3,ns=123456789,as=987654321,cal=2)) ==
    "15-Mar-1708 05:04:03.123456789 987654321 Universal Swedish"
    @test string(CalCoords(3,15,1708,h=5,min=4,s=3,ns=123456789,as=987654321,cal=2)) ==
    "15-Mar-1708 05:04:03.123456789 987654321 Universal Swedish"
end
@testset "showDatetime formatting" begin
    @test showDatetime(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321,f=1,
    cal=20540302,tz="America/New York",bora = 0) ==
    "15-Mar-2018 05:04:03.123456789 987654321 America/New York Standard Julian"
    @test showDatetime(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321,f=1,
    cal=20540302,tz="America/New York",bora = 1) ==
    "15-Mar-2018 05:04:03.123456789 987654321 America/New York Standard (-) Julian"
    @test showDatetime(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321,f=1,
    cal=20540302,tz="America/New York",bora = 2) ==
    "15-Mar-2018 05:04:03.123456789 987654321 America/New York Standard (+) Julian"
    @test showDatetime(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321,f=0,
    cal=20540302,tz="America/New York",bora = 2) ==
    "15-Mar-2018 05:04:03.123456789 987654321 Universal Julian"
    @test showDatetime(3,15,2018,h=5,min=4,s=3,ns=123456789,as=987654321,f=0,
    cal=20540302,tz="America/New York",bora = 1) ==
    "15-Mar-2018 05:04:03.123456789 987654321 Universal Julian"
end
#LocalCalCoordsDT contruction, formatting and translation
# Wall time during daylight savings time during the last period of a time zone,
#   extra digit provided for ns, unnecessary ba specification
lccdt1 = LocalCalCoordsDT(5,29,2018,"America/New_York",2,h=5,min=10,s=20,ns=253000000,ba=2)
# Universal time within the first leap second
lccdt2 = LocalCalCoordsDT(6,30,1972,"America/New_York",0,h=23,min=59,s=60,ns=500000000)
# Wall time within the first leap second
lccdt3 = LocalCalCoordsDT(6,30,1972,"America/New_York",2,h=19,min=59,s=60,ns=500000000)
# Standard time within the first leap second
lccdt4 = LocalCalCoordsDT(6,30,1972,"America/New_York",1,h=18,min=59,s=60,ns=500000000)
# Wall time that is ambiguous in wall frame of reference, but not standard frame of reference
lccdt5 = LocalCalCoordsDT(11,4,2018,"America/Boise",2,h=1,min=15,ba='b')
# Standard tiem that is ambiguous in standard frame of reference, but not wall frame of reference
lccdt6 = LocalCalCoordsDT(3,31,1991,"Europe/Moscow",2,h=2,min=15)
lccdt6a = LocalCalCoordsDT(3,31,1991,"Europe/Moscow",1,h=1,min=15,ba='b')
# Wall time that is ambiguous in wall and standard frames of reference
lccdt7 = LocalCalCoordsDT(9,19,1941,"Europe/Kyiv",2,h=23,min=30,ba='a')
@testset "LocalCalCoordsDT translation" begin
    @test string(lccdt1) == "29-May-2018 05:10:20.25 America/New_York"
    # Translate wall time to universal time
    @test string(translate(lccdt1;f=0)) ==
        "29-May-2018 09:10:20.25 UTC"
    # Translate wall time to standard time
    @test string(translate(lccdt1;f=1)) ==
        "29-May-2018 04:10:20.25 America/New_York Standard"
    @test string(lccdt5) == "04-Nov-2018 01:15:00.00 America/Boise (-)"
    # Translate ambiguous wall time to unambiguous standard time
    @test string(translate(lccdt5;f=1)) ==
        "04-Nov-2018 00:15:00.00 America/Boise Standard"
    # Translate unambiguous wall time to ambiguous standard time
    @test string(translate(lccdt6;f=1)) ==
        "31-Mar-1991 01:15:00.00 Europe/Moscow Standard (+)"
    # Translate ambiguous standard time to unambiguous wall time
    @test string(translate(lccdt6a,f=2)) ==
        "31-Mar-1991 01:15:00.00 Europe/Moscow"
    # Translate ambiguous wall time to ambiguous standard time
    @test string(translate(lccdt7;f=1)) ==
        "19-Sep-1941 22:30:00.00 Europe/Kyiv Standard (+)"
end
# LocalDatetime
ldt1 = LocalDatetime(7,4,2018,"America/New_York",h=12,min=30,s=15,ns=250000000,p=-2,u=5)
ldt2 = translate(ldt1,tz="Asia/Tokyo")
ldt3 = LocalDatetime(7,4,2018,"America/New_York",p=3,u=1)
ldt4 = LocalDatetime(5,1,2018,"Europe/Paris",p=4,u=1)
ldt5 = LocalDatetime(11,4,2018,"America/New_York",h=1,min=30,ba='b')
ldt6 = LocalDatetime(11,4,2018,"America/New_York",h=1,min=30,ba='a')
@testset "LocalDatetime construction, conversion and formatting" begin
    @test sizeof(LocalDatetime) == 48
    @test string(ldt1) == "04-Jul-2018 12:30:15.25 ± 50 milliseconds America/New_York"
    @test string(ldt2) == "05-Jul-2018 01:30:15.25 ± 50 milliseconds Asia/Tokyo"
    @test string(translate(ldt1,f=1)) == "04-Jul-2018 11:30:15.25 ± 50 milliseconds America/New_York Standard"
    @test string(translate(ldt2,tz="US/Eastern")) == string(ldt1)
    @test string(UTCDatetime(ldt1)) == "04-Jul-2018 16:30:15.25 ± 50 milliseconds UTC"
    @test string(LocalDatetime(UTCDatetime(ldt1),"America/New_York")) == string(ldt1)
    @test string(LocalCalCoordsDT(ldt1)) == "04-Jul-2018 12:30:15.25 America/New_York"
    @test string(LocalDatetime(LocalCalCoordsDT(ldt1),p=-2,u=5)) == string(ldt1)
    @test timeZoneName(ldt2) == "Asia/Tokyo"
    @test string(ldt3) == "04-Jul-2018 ± 1 day America/New_York"
    @test string(ldt6) == "04-Nov-2018 01:30:00.000000000 000000000 America/New_York (+)"
    @test string(LocalDatetime(7,4,2018,"Not/A_Zone")) == "Nullable{LocalDatetime}()"
    @test string(LocalDatetime(3,11,2018,"America/New_York",h=2,min=30)) == "Nullable{LocalDatetime}()"
end
@testset "LocalDatetime comparisons" begin
    @test LocalDatetime(7,4,2018,"America/New_York",h=12) == LocalDatetime(7,5,2018,"Asia/Tokyo",h=1)
    @test ldt5 < ldt6
    @test ldt5 != ldt6
    @test !(ldt1 == ldt2) # The same instant, but uncertain
    @test ldt1 ==′ ldt2
    @test ldt1 ==″ ldt2
    @test ldt1 ==‴ ldt2
    @test ldt3 ==″ ldt1 # The day includes the time
    @test !(ldt3 < ldt1)
    @test ldt3 <″ ldt1
    @test ldt4 ==″ LocalDatetime(5,20,2018,"Europe/Paris",p=3,u=1)
    @test ldt4 < ldt3
    @test UTCDatetime(y=2018,m=5,d=1,p=4,u=1) ==″ UTCDatetime(y=2018,m=5,d=20,p=3,u=1)
end
@testset "LocalDatetime arithmetic" begin
    @test ldt6 - ldt5 == TAIRelDatetime(h=1)
    @test string(LocalDatetime(3,10,2018,"America/New_York",h=12,p=1,u=1) + TAIRelDatetime(d=1)) ==
        "11-Mar-2018 13:00 ± 1 minute America/New_York"
    @test LocalDatetime(3,11,2018,"America/New_York",h=12) - TAIRelDatetime(h=23) == LocalDatetime(3,10,2018,"America/New_York",h=12)
    @test TAIRelDatetime(h=1) + ldt5 == ldt6
    @test LocalDatetime(1,1,2017,"Europe/London") - LocalDatetime(12,31,2016,"Europe/London") == TAIRelDatetime(d=1,s=1) # Leap second
end
@testset "RelCalCoords arithmetic" begin
    month = RelCalCoords(m=1)
    @test sizeof(RelCalCoords) == 32
    @test string(RelCalCoords(y=1,m=14,d=3,h=25,s=1,ns=500000000,isneg=true,p=1,u=5)) == "-2 years 2 months 4 days 1h 1.5s ± 5 minutes"
    @test string(RelCalCoords(m=1,p=4,u=40)) == "Nullable{RelCalCoords}()"
    @test CalCoords(12,15,2019,h=10) + month == CalCoords(1,15,2020,h=10)
    @test month + CalCoords(12,15,2019,h=10) == CalCoords(1,15,2020,h=10)
    @test CalCoords(1,31,2019) + month == CalCoords(2,28,2019)
    @test CalCoords(1,31,2020) + month == CalCoords(2,29,2020)
    @test CalCoords(1,31,2019) + RelCalCoords(m=1,eom=NDONM) == CalCoords(3,3,2019)
    @test CalCoords(5,31,2019) - RelCalCoords(m=1,eom=NDONM) == CalCoords(5,1,2019)
    @test string(CalCoords(1,31,2019) + RelCalCoords(m=1,eom=EOMError)) == "Nullable{CalCoords}()"
    @test string(RelCalCoords(m=1,eom=3)) == "Nullable{RelCalCoords}()"
    @test string(RelCalCoords(m=1,eom=NDONM)) == "1 month NDONM"
    @test string(LocalDatetime(1,31,2019,"America/New_York",h=12,p=1,u=5) + month) == "28-Feb-2019 12:00 ± 5 minutes America/New_York"
    @test CalCoords(2,29,1964) + RelCalCoords(y=1,m=1) == CalCoords(3,29,1965)
    @test CalCoords(3,31,2019) - RelCalCoords(m=1,d=3) == CalCoords(2,28,2019)
    @test CalCoords(7,23,2019,h=9) - CalCoords(7,4,1776,h=12) === RelCalCoords(y=243,d=18,h=21)
    @test CalCoords(7,4,1776,h=12) - CalCoords(7,23,2019,h=9) === -RelCalCoords(y=243,d=18,h=21)
    @test UTCDatetime(y=2016,m=12,d=31,h=12) + RelCalCoords(d=1) == UTCDatetime(y=2017,m=1,d=1,h=12) # Leap second
    @test string(LocalDatetime(10,4,2018,"America/New_York",h=12,p=1,u=5) + month) == "04-Nov-2018 12:00 ± 5 minutes America/New_York"
    @test string(LocalDatetime(2,11,2018,"America/New_York",h=2,min=30) + month) == "Nullable{LocalDatetime}()"
    @test LocalCalCoordsDT(10,4,2018,"America/New_York",2,h=12) + month == LocalCalCoordsDT(11,4,2018,"America/New_York",2,h=12)
    @test LocalDatetime(11,4,2018,"America/New_York",h=12) - month == LocalDatetime(10,4,2018,"America/New_York",h=12)
end
@testset "UTC from 1961 through 1971" begin
    # A jump of 0.1 second
    @test string(UTCDatetime(y=1964,m=4,d=1,p=-9) - UTCDatetime(y=1964,m=3,d=31,h=23,min=59,s=59,p=-9)) == "1.100000015s +/- 1 nanosecond TAI"
    # The backward jump on 1 Aug 1961
    before = UTCDatetime(y=1961,m=7,d=31,h=23,min=59,s=59,ns=970000000)
    after = UTCDatetime(y=1961,m=8,d=1,ns=20000000)
    @test before.tai < after.tai + TAIRelTicks(ns=1)
    @test after.tai < before.tai + TAIRelTicks(ns=1) # The same TAI time, to within a nanosecond
    @test before < after
    @test before != after
    @test UltimateDatetime.getNano(before) == 970000000
    @test UltimateDatetime.getNano(after) == 20000000
    @test before + (after - before) == after
end
# Simulate a LocalDatetime that was saved before the time zones changed, by changing the ticks but not the local time
withTicksOf(x, y) = LocalDatetime((f == :tai ? y.tai : getfield(x, f) for f in fieldnames(LocalDatetime))...)
@testset "Adjustment of saved LocalDatetimes" begin
    keepLocal = LocalDatetime(7,4,2030,"America/New_York",h=12,p=1,u=5)
    keepInstant = LocalDatetime(7,4,2030,"America/New_York",h=12,p=1,u=5,fa=2)
    @test adjust(keepLocal) === keepLocal
    @test adjust(withTicksOf(keepLocal, keepLocal + TAIRelDatetime(h=1))) === keepLocal
    @test string(adjust(withTicksOf(keepInstant, keepInstant + TAIRelDatetime(h=1)))) ==
        "04-Jul-2030 13:00 ± 5 minutes America/New_York"
    # UTCDatetimes, simulating an additional leap second
    utcSaved(x, y, f) = UTCDatetime((n == :tai ? y.tai : n == :futureAdjust ? f : getfield(x, n) for n in fieldnames(UTCDatetime))...)
    utc = UTCDatetime(y=2030,m=7,d=4,p=0,u=1)
    @test adjust(utc) === utc
    @test adjust(utcSaved(utc, utc - TAIRelDatetime(s=1), 0x01)) === utc
    @test string(adjust(utcSaved(utc, utc - TAIRelDatetime(s=1), 0x02))) == string(UTCDatetime(y=2030,m=7,d=3,h=23,min=59,s=59,p=0,u=1))
    # A LocalDatetime can be saved in a file
    io = IOBuffer()
    write(io, Ref(keepLocal))
    @test position(io) == 48
    seekstart(io)
    @test adjust(read!(io, Ref{LocalDatetime}())[]) === keepLocal
end
@testset "Edge cases" begin
    hour = TAIRelDatetime(h=1)
    @test -3 * hour == -(3 * hour)
    @test hour * -3 == TAIRelDatetime(h=3,isneg=true)
    @test string(2 * TAIRelDatetime(gd=41000)) == "Nullable{TAIRelDatetime}()"
    # Weekday rules
    @test DateCoords(2019,11,4,4) == DateCoords(11,28,2019) # The fourth Thursday in November
    @test string(DateCoords(2019,11,5,1)) == "Nullable{DateCoords}()" # There is no fifth Monday
    @test string(CalCoords(2019,11,5,1)) == "Nullable{CalCoords}()"
    # Without an uncertainty, a value with a precision is the whole unit
    day = LocalDatetime(7,4,2019,"Asia/Tokyo",p=3)
    @test string(day) == "04-Jul-2019 Asia/Tokyo"
    july23 = UTCDatetime(y=2019,m=7,d=23,p=3)
    @test july23 ==″ UTCDatetime(y=2019,m=7,d=23,h=15)
    @test !(july23 ==″ UTCDatetime(y=2019,m=7,d=22,h=15))
    @test string(july23 + TAIRelDatetime(h=1)) == "23-Jul-2019 13h ± 12 hours UTC"
    @test string(july23 + TAIRelDatetime(d=1)) == "24-Jul-2019 UTC"
    @test utcOffset(LocalDatetime(7,23,2019,"America/New_York",h=22)) == TAIRelDatetime(h=4,isneg=true)
    @test string(calendarDifference(UTCDatetime(y=2020,m=3,d=15,p=3,u=2), UTCDatetime(y=2019,m=1,d=10,p=3,u=1))) == "1 year 2 months 5 days ± 3 days"
    @test !(day == day)
    @test day ==‴ day
    @test string(UTCDatetime(UTCDatetime(y=2019).tai,p=1)) == "01-Jan-2019 00:00 UTC"
    # Results outside the range of dates
    @test string(UTCDatetime(gy=99,y=999999999,m=12,d=31) + TAIRelDatetime(d=1)) == "Nullable{UTCDatetime}()"
    @test string(creation - hour) == "Nullable{UTCDatetime}()"
    @test string(LocalDatetime(creation,"UTC") - hour) == "Nullable{LocalDatetime}()"
    # A fraction specifies the entire length
    @test string(TAIRelDatetime(d=1,splusfrac=2.5)) == "Nullable{TAIRelDatetime}()"
    @test string(TAIRelDatetime(h=1,splusfrac=2.5)) == "Nullable{TAIRelDatetime}()"
    @test TAIRelDatetime(splusfrac=2.5,isneg=true) == TAIRelDatetime(splusfrac=-2.5)
    @test UncertainFloat64(1.5).value == 1.5
end
