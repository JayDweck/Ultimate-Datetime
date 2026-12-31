"""Compare every time zone with IANA's own compiler, zic, as read by Python's zoneinfo.

    python zones.py PART PARTS [FOLDER OF COMPILED ZONES]

Without a folder, it uses Python's tzdata package, from 1970 on.  That merges some zones before 1970.
"""
import datetime as dt
import importlib.resources
import os
import random
import struct
import sys
import zoneinfo

import numpy as np
import ultimate_datetime as ud
from ultimate_datetime.arrays import UTCDatetimeArray

from common import counts, differs, finish

part, parts = int(sys.argv[1]), int(sys.argv[2])
folder = os.path.abspath(sys.argv[3]) if len(sys.argv) > 3 else None
zoneinfo.reset_tzpath([folder] if folder else [])
rnd = random.Random(part)
UTC = dt.timezone.utc
EPOCH = dt.datetime(1970, 1, 1)
seconds = lambda *date: int((dt.datetime(*date) - EPOCH).total_seconds())
FIRST, LAST = seconds(1583, 1, 1) if folder else 0, seconds(2500, 1, 1)
# zic rounds offsets to a second, but the library keeps the fractions that a few zones had before 1940
FRACTION, ROUNDED = "fraction of a second", "at the rounded second of a change"


def read(name):
    """The times of the changes, the type after each, and whether each type is daylight saving time"""
    if folder:
        data = open(folder + "/" + name, "rb").read()
    else:
        data = importlib.resources.files("tzdata").joinpath("zoneinfo", *name.split("/")).read_bytes()

    def header(at):
        return struct.unpack(">6l", data[at + 20:at + 44])
    isut, isstd, leaps, times, types, chars = header(0)
    at = 44 + times * 5 + types * 6 + chars + leaps * 8 + isstd + isut
    times, types = header(at)[3:5]
    at += 44
    changes = struct.unpack(">%dq" % times, data[at:at + 8 * times])
    kinds = data[at + 8 * times:at + 9 * times]
    at += 9 * times
    return changes, kinds, [bool(data[at + 6 * i + 4]) for i in range(types)]


for name in ud.time_zones(older_names=True)[part::parts]:
    zone = zoneinfo.ZoneInfo(name)

    def local(t):
        return (EPOCH.replace(tzinfo=UTC) + dt.timedelta(seconds=t)).astimezone(zone)

    def offset(t):
        return int(local(t).utcoffset().total_seconds())

    changes, kinds, is_daylight = read(name)
    times = {t for t in changes if FIRST < t < LAST}
    for year in (2026, 2037, 2038, 2039, 2050, 2099, 2100, 2101, 2399, 2400, 2401, 2499):
        # The file only has a rule for these years, so search for the changes
        start = seconds(year, 1, 1)
        for t in range(start, start + 365 * 86400, 5 * 86400):
            low, high = t, t + 5 * 86400
            if offset(low) != offset(high):
                before = offset(low)
                while high - low > 1:
                    middle = (low + high) // 2
                    low, high = (middle, high) if offset(middle) == before else (low, middle)
                times.add(high)
    times = sorted(t for t in times if t < LAST - 86400)

    # Universal to local time
    points = {t + k for t in times for k in (-86400, -3600, -1800, -1, 0, 1, 1800, 3600, 86400)}
    points.update(rnd.randrange(FIRST, LAST) for _ in range(300))
    points.update(rnd.randrange(max(FIRST, seconds(1870, 1, 1)), seconds(2070, 1, 1)) for _ in range(700))
    points = np.array(sorted(p for p in points if FIRST < p < LAST), dtype="i8")
    utc = UTCDatetimeArray.from_datetime64(points.astype("M8[s]"))
    here = utc.to_zone(name)
    found = here.to_datetime64("ms").astype("i8") - points * 1000
    counts["to local time"] += len(points)
    for p, milliseconds in zip(points.tolist(), found.tolist()):
        wrong = milliseconds - offset(p) * 1000
        if wrong:
            early = p < seconds(1940, 1, 1)
            differs(FRACTION if early and abs(wrong) <= 500 else
                    ROUNDED if early and any(abs(p - t) <= 1 for t in times) else "to local time", name, local(p), wrong)
    if not np.asarray(here.to_utc() == utc).all():
        differs("round trip", name)

    # Local to universal time, where the clocks skip or repeat times
    for t in times:
        before, after = offset(t - 1), offset(t)
        if before == after:
            continue
        low, high = sorted((t + before, t + after))
        for wall in {low - 1, low, (low + high) // 2, high - 1, high}:
            real = sorted({wall - o for o in {before, after, offset(t - 90000), offset(t + 90000)} if offset(wall - o) == o})
            w = EPOCH + dt.timedelta(seconds=wall)

            def answer(occurrence):
                try:
                    u = ud.LocalDatetime(w.year, w.month, w.day, w.hour, w.minute, w.second, zone=name,
                                         occurrence=occurrence).to_utc()
                except ud.DatetimeError as error:
                    return type(error).__name__
                return seconds(u.year, u.month, u.day, u.hour, u.minute, u.second) + u.nanosecond / 1e9

            counts["to universal time"] += 1
            if len(real) == 1:
                cases = [(answer(None), real[0])]
            elif real:
                cases = [(answer(None), "RepeatedTimeError"), (answer(1), real[0]), (answer(2), real[1])]
            else:
                cases = [(answer(None), "SkippedTimeError")]
            for got, want in cases:
                if got != want:
                    early = wall < seconds(1940, 1, 1)
                    numbers = not isinstance(got, str) and not isinstance(want, str)
                    differs(FRACTION if early and numbers and abs(got - want) <= 0.5 else
                            ROUNDED if early and min(abs(wall - low), abs(wall - high)) <= 1 else "to universal time",
                            name, w, got, want)

    # Whether it is daylight saving time.  Python's package has Ireland's winter as the exception, so only check zic's.
    if folder:
        moments = [(t + 2, is_daylight[kind]) for t, kind in zip(changes, kinds) if FIRST < t < LAST]
        if moments:
            at = UTCDatetimeArray.from_datetime64(np.array([t for t, _ in moments], dtype="M8[s]")).to_zone(name)
            for (t, want), minutes in zip(moments, at.daylight_saving_minutes):
                counts["daylight saving or not"] += 1
                if bool(minutes) != want:
                    differs("daylight saving or not", name, local(t), minutes)

finish("Time zones, part %d of %d, %s" % (part + 1, parts, "zic" if folder else "Python"), (FRACTION, ROUNDED))
