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
function LocalCalCoordsDT(m::Number, d::Number, y::Number, tz::AbstractString, f::Number; cal=0, calendar=cal, gy=0,
    h=0, hour=h, min=0, minute=min, s=0, second=s, ns=0, nanosecond=ns, as=0, attosecond=as,
    ba=0, occurrence=ba, fa=2, futureAdjust=fa)
    y = (ccall((:createLocalCalCoordsDT,LocPath), LocalCalCoordsDT,
            (Int8, Int32, UInt8, UInt8, UInt8, UInt8, UInt8,
            UInt32, UInt32, UInt32, Ptr{UInt8}, UInt8, UInt8, UInt8), gigayear(gy, y), yearPart(gy, y), byte(m), byte(d), byte(hour), byte(minute), byte(second),
            nanosecond, attosecond, named(calendar, CALENDARS), tz, f, occurrence, futureAdjust))
    return checked(y)
end
# Pretty print LocalCalCoordsDT
function show(io::IO, z::LocalCalCoordsDT)
    sbuf = Vector{UInt8}(undef,130)
    GC.@preserve sbuf begin
        buf = ccall((:asStringLocalCalCoordsDT,LocPath), Cstring,
            (LocalCalCoordsDT, Ptr{UInt8}), z, sbuf)
        print(io, beautify(unsafe_string(buf)))
    end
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
    return checked(ccall((:diffLocalCalCoordsDTs,LocPath), TAIRelDatetime,
                    (LocalCalCoordsDT, LocalCalCoordsDT),x,y))
end
# Add TAIRelDatetime to LocalCalCoordsDT
#    Set futureAdjust to 1
function +(x::LocalCalCoordsDT, y::TAIRelDatetime)
    z = ccall((:addRelToLocalCalCoordsDT,LocPath), LocalCalCoordsDT,
                    (LocalCalCoordsDT, TAIRelDatetime, UInt8),x,y,1)
    return checked(z)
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
    return checked(z)
end
# Add RelCalCoords to LocalCalCoordsDT, or subtract it
#    Set futureAdjust to 1
function +(x::LocalCalCoordsDT, y::RelCalCoords)
    z = ccall((:addRelCalToLocalCalCoordsDT,LocPath), LocalCalCoordsDT, (LocalCalCoordsDT, RelCalCoords, UInt8), x, y, 1)
    return checked(z)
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
    return checked(y)
end
# Translate a LocalCalCoordsDT from universal frame of reference
function translateFromUniversal(z::LocalCalCoordsDT, tz::AbstractString, f::Number)
#    tzIndex = Ref{Cuint}(0)
#    perIndex = Ref{Cuchar}(0)
    ctz = Cstring
    ctz = tz
    y = ccall((:translateFromUniversal,LocPath), LocalCalCoordsDT,
#    (LocalCalCoordsDT, Cstring, UInt8, Ref{Cuint}, Ref{Cuchar}), z, tz, f, tzIndex, perIndex)
    (LocalCalCoordsDT, Cstring, UInt8), z, tz, f)
#    print(tzIndex[], " ", perIndex[])
    return checked(y)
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
    return checked(y)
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
