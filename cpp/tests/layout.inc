// Every field of the structures that ultimate_datetime.hpp declares again.  test.cpp and test_c_headers.cpp each make a
// table from this list, one with the C++ structures and one with the C structures, which must be the same.  Two files
// are necessary, since a file cannot include both headers.
#define FIELD(type, field) offsetof(LAYOUT type, field), sizeof(((LAYOUT type *)0)->field)
#define TYPE(type) sizeof(LAYOUT type)
	TYPE(UnixTime), FIELD(UnixTime, seconds), FIELD(UnixTime, nanosecond), FIELD(UnixTime, attosecond), FIELD(UnixTime, init),
	TYPE(JulianDate), FIELD(JulianDate, day), FIELD(JulianDate, fraction), FIELD(JulianDate, init),
	TYPE(GPSTime), FIELD(GPSTime, week), FIELD(GPSTime, second), FIELD(GPSTime, nanosecond), FIELD(GPSTime, attosecond), FIELD(GPSTime, init),
	TYPE(UTCDatetime), FIELD(UTCDatetime, dayOfMonth), FIELD(UTCDatetime, month), FIELD(UTCDatetime, year), FIELD(UTCDatetime, gigayear),
	FIELD(UTCDatetime, hour), FIELD(UTCDatetime, minute), FIELD(UTCDatetime, second), FIELD(UTCDatetime, precision),
	FIELD(UTCDatetime, uncertainty), FIELD(UTCDatetime, futureAdjust), FIELD(UTCDatetime, tai), FIELD(UTCDatetime, taiInit),
	TYPE(LocalDatetime), FIELD(LocalDatetime, dayOfMonth), FIELD(LocalDatetime, month), FIELD(LocalDatetime, year),
	FIELD(LocalDatetime, gigayear), FIELD(LocalDatetime, hour), FIELD(LocalDatetime, minute), FIELD(LocalDatetime, second),
	FIELD(LocalDatetime, precision), FIELD(LocalDatetime, uncertainty), FIELD(LocalDatetime, tai), FIELD(LocalDatetime, calendar),
	FIELD(LocalDatetime, tzFields), FIELD(LocalDatetime, sToWMinutes), FIELD(LocalDatetime, ldtInit),
	TYPE(TAIRelDatetime), FIELD(TAIRelDatetime, gigadays), FIELD(TAIRelDatetime, days), FIELD(TAIRelDatetime, hours),
	FIELD(TAIRelDatetime, minutes), FIELD(TAIRelDatetime, seconds), FIELD(TAIRelDatetime, precision), FIELD(TAIRelDatetime, uncertainty),
	FIELD(TAIRelDatetime, relTicks), FIELD(TAIRelDatetime, relInit),
	TYPE(DateCoords), FIELD(DateCoords, gigayear), FIELD(DateCoords, year), FIELD(DateCoords, month), FIELD(DateCoords, dayOfMonth),
	FIELD(DateCoords, calendar), FIELD(DateCoords, dateInit),
	TYPE(TimeCoords), FIELD(TimeCoords, hour), FIELD(TimeCoords, minute), FIELD(TimeCoords, second), FIELD(TimeCoords, nanosecond),
	FIELD(TimeCoords, attosecond), FIELD(TimeCoords, timeInit),
	TYPE(CalCoords), FIELD(CalCoords, date), FIELD(CalCoords, time), FIELD(CalCoords, ccInit),
	TYPE(RelCalCoords), FIELD(RelCalCoords, isNegative), FIELD(RelCalCoords, gigayears), FIELD(RelCalCoords, years),
	FIELD(RelCalCoords, months), FIELD(RelCalCoords, days), FIELD(RelCalCoords, hours), FIELD(RelCalCoords, minutes),
	FIELD(RelCalCoords, seconds), FIELD(RelCalCoords, nanoseconds), FIELD(RelCalCoords, attoseconds), FIELD(RelCalCoords, precision),
	FIELD(RelCalCoords, uncertainty), FIELD(RelCalCoords, rccInit), FIELD(RelCalCoords, endOfMonth),
	TYPE(LocalCalCoordsDT), FIELD(LocalCalCoordsDT, cc), FIELD(LocalCalCoordsDT, timezone), FIELD(LocalCalCoordsDT, frame),
	FIELD(LocalCalCoordsDT, bOrA), FIELD(LocalCalCoordsDT, ambigS), FIELD(LocalCalCoordsDT, ambigW), FIELD(LocalCalCoordsDT, beforeFlag),
	FIELD(LocalCalCoordsDT, futureAdjust), FIELD(LocalCalCoordsDT, timezoneIndex), FIELD(LocalCalCoordsDT, periodIndex),
	FIELD(LocalCalCoordsDT, sToWMinutes), FIELD(LocalCalCoordsDT, lccInit),
	TYPE(UTCOffset), FIELD(UTCOffset, isNegative), FIELD(UTCOffset, days), FIELD(UTCOffset, hours), FIELD(UTCOffset, minutes),
	FIELD(UTCOffset, seconds), FIELD(UTCOffset, hundredths), FIELD(UTCOffset, offsetType), FIELD(UTCOffset, uOffInit),
	TYPE(UncertainDouble), FIELD(UncertainDouble, value), FIELD(UncertainDouble, precision), FIELD(UncertainDouble, uncertainty)
#undef FIELD
#undef TYPE
