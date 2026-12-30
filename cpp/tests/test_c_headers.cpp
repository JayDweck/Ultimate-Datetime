// Check that the C headers can be used from C++, and that the structures in ultimate_datetime.hpp match them
#include "../../LocalDatetimeDLL/LocalDatetime.h"
#include "../ultimate_datetime.hpp"
#include <cstddef>

namespace cpp = ultimate_datetime::c;
#define SAME(type, last) static_assert(sizeof(::type) == sizeof(cpp::type) && offsetof(::type, last) == offsetof(cpp::type, last), #type)
#define FIELD(type, field) static_assert(offsetof(::type, field) == offsetof(cpp::type, field) && \
	sizeof(((::type *)0)->field) == sizeof(((cpp::type *)0)->field), #type "." #field)
SAME(UTCDatetime, taiInit); FIELD(UTCDatetime, dayOfMonth); FIELD(UTCDatetime, month); FIELD(UTCDatetime, year);
FIELD(UTCDatetime, gigayear); FIELD(UTCDatetime, hour); FIELD(UTCDatetime, minute); FIELD(UTCDatetime, second);
FIELD(UTCDatetime, precision); FIELD(UTCDatetime, uncertainty); FIELD(UTCDatetime, futureAdjust); FIELD(UTCDatetime, tai);
SAME(LocalDatetime, ldtInit); FIELD(LocalDatetime, precision); FIELD(LocalDatetime, uncertainty); FIELD(LocalDatetime, tai);
FIELD(LocalDatetime, calendar); FIELD(LocalDatetime, tzFields); FIELD(LocalDatetime, sToWMinutes);
SAME(TAIRelDatetime, relInit); FIELD(TAIRelDatetime, days); FIELD(TAIRelDatetime, precision); FIELD(TAIRelDatetime, relTicks);
SAME(DateCoords, dateInit); FIELD(DateCoords, year); FIELD(DateCoords, month); FIELD(DateCoords, dayOfMonth); FIELD(DateCoords, calendar);
SAME(TimeCoords, timeInit); FIELD(TimeCoords, nanosecond); FIELD(TimeCoords, attosecond);
SAME(CalCoords, ccInit); FIELD(CalCoords, time);
SAME(RelCalCoords, endOfMonth); FIELD(RelCalCoords, years); FIELD(RelCalCoords, months); FIELD(RelCalCoords, days);
FIELD(RelCalCoords, nanoseconds); FIELD(RelCalCoords, attoseconds); FIELD(RelCalCoords, precision); FIELD(RelCalCoords, rccInit);
SAME(LocalCalCoordsDT, lccInit); FIELD(LocalCalCoordsDT, timezone); FIELD(LocalCalCoordsDT, frame); FIELD(LocalCalCoordsDT, futureAdjust);
FIELD(LocalCalCoordsDT, timezoneIndex); FIELD(LocalCalCoordsDT, periodIndex); FIELD(LocalCalCoordsDT, sToWMinutes);
SAME(UTCOffset, uOffInit); FIELD(UTCOffset, offsetType);

bool cHeadersWork()
{
	return ::createUTCDatetime(0, 2019, 7, 23, 0, 0, 0, 0, 0, 99, 0, 0, 1).taiInit == 0 && numTimeZones == ultimate_datetime::timeZones().size();
}
