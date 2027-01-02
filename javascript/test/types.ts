// tsc checks this file.  It is not run.
import { commonRange, LocalDatetime, UTCDatetime, TAIRelDatetime, RelCalCoords, UncertainDouble, CalCoords, timeZones, libraryVersion } from '../src/index.js';

const meet = new LocalDatetime({ zone: 'America/New_York', year: 2019, month: 7, day: 23, hour: 10, precision: 'minute', uncertainty: 1 });
const later: LocalDatetime = meet.add(new RelCalCoords({ months: 1, endOfMonth: 'NDONM' }));
const length: TAIRelDatetime = later.subtract(meet);
const ratio: UncertainDouble = length.divide(new TAIRelDatetime({ hours: 1 }));
const half: TAIRelDatetime = length.divide(2);
const tai: bigint = UTCDatetime.now().tai;
const period: RelCalCoords = new CalCoords({ year: 2019 }).subtract(new CalCoords({ year: 2018 }));
const sure: boolean = meet.mustBeLess(later.toUtc()) && ratio.canEqual(3);
const change: string | undefined = LocalDatetime.fromText('2019-03-04 10:00', 'America/New_York').nextClockChange()?.toIso();
const unix: number = later.toUnix(), nanoseconds: bigint = later.toUnix('nanosecond');
const both = commonRange(meet, later), early: LocalDatetime | undefined = both?.earliest.roundTo('minute', 15);
const more = [UTCDatetime.fromUnix(unix), UTCDatetime.fromUnix(nanoseconds, 'nanosecond'), UTCDatetime.fromJulianDate(2451545, { fraction: 0.5 }), UTCDatetime.fromGps(later.toGps().week),
  TAIRelDatetime.fromText('3 days'), RelCalCoords.fromText('2 months'), meet.zoneAbbreviation, meet.probabilityBefore(later), early];
export const all: unknown[] = [more, change, libraryVersion, UTCDatetime.fromText('20190304'), half, tai, period, sure, timeZones({ olderNames: true }).length];
// @ts-expect-error: there is no such part
new UTCDatetime({ year: 2019, minutes: 5 });
// @ts-expect-error: the year is missing
new UTCDatetime({ month: 5 });
// @ts-expect-error: not the name of a precision
new UTCDatetime({ year: 2019, precision: 'minutes' });
// @ts-expect-error: a time cannot be added to a time
meet.add(later);
