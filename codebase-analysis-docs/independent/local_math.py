"""Compare arithmetic in time zones with Python's zoneinfo and dateutil.

    python local_math.py SEED FOLDER OF COMPILED ZONES
"""
import datetime as dt
import os
import random
import sys
import zoneinfo

import ultimate_datetime as ud
from dateutil.relativedelta import relativedelta

from common import counts, differs, finish

rnd = random.Random(int(sys.argv[1]))
zoneinfo.reset_tzpath([os.path.abspath(sys.argv[2])])
UTC = dt.timezone.utc
EPOCH = dt.datetime(1970, 1, 1, tzinfo=UTC)
ZONES = ud.time_zones()
fields = lambda x: (x.year, x.month, x.day, x.hour, x.minute, x.second)


def instants(wall, zone):
    """The instants with this local time: none if it is skipped, and two if it is repeated"""
    both = {wall.replace(tzinfo=zone, fold=fold).astimezone(UTC) for fold in (0, 1)}
    return sorted(t for t in both if t.astimezone(zone).replace(tzinfo=None) == wall)


for _ in range(30000):
    name = rnd.choice(ZONES)
    zone = zoneinfo.ZoneInfo(name)
    t = EPOCH + dt.timedelta(seconds=rnd.randrange(-10**9, 4 * 10**9))
    a = ud.UTCDatetime(*fields(t)).to_zone(name)
    here = t.astimezone(zone).replace(tzinfo=None)
    which = instants(here, zone).index(t)

    # Half of the sums are made to end near a change of the clocks, by choosing the number of days
    months, days = rnd.choice([(1, 0), (12, 0), (0, 1), (rnd.randrange(30), rnd.randrange(40)), (0, rnd.randrange(300))])
    if rnd.random() < 0.5:
        for k in range(1, 366):
            later = t + dt.timedelta(days=k)
            if later.astimezone(zone).utcoffset() != t.astimezone(zone).utcoffset():
                months, days = 0, k
                break
    want = instants(here + relativedelta(months=months) + dt.timedelta(days=days), zone)
    want = want[min(which, len(want) - 1)] if want else "error"
    try:
        got = dt.datetime(*fields((a + ud.RelCalCoords(months=months, days=days)).to_utc()), tzinfo=UTC)
    except ud.DatetimeError:
        got = "error"
    counts["months and days"] += 1
    if got != want:
        differs("months and days", name, t, months, days, got, want)

    # Python does not count leap seconds, so only compare spans without one
    length = rnd.randrange(-10**8, 10**8)
    end = t + dt.timedelta(seconds=length)
    if min(t, end).year >= 1972 and ud.UTCDatetime(*fields(end)).tai - ud.UTCDatetime(*fields(t)).tai == length * 10**18:
        counts["exact lengths"] += 1
        if fields(a + ud.TAIRelDatetime(seconds=length)) != fields(end.astimezone(zone)):
            differs("exact lengths", name, t, length)
        if (ud.UTCDatetime(*fields(end)).to_zone(rnd.choice(ZONES)) - a).total_attoseconds != length * 10**18:
            differs("differences", name, t, length)
finish("Arithmetic in time zones, seed " + sys.argv[1])
