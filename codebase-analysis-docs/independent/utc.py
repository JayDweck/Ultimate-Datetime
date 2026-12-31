"""Compare UTC and TAI with the tables of the US Naval Observatory and the IERS, and with ERFA.

    python utc.py FOLDER WITH tai-utc.dat AND leap-seconds.list
"""
import datetime as dt
import random
import re
import sys
import warnings
from fractions import Fraction

import erfa
import numpy as np
import ultimate_datetime as ud

from common import counts, differs, finish

warnings.simplefilter("ignore")  # ERFA warns about years far from now
rnd = random.Random(1)
E9, E18 = 10**9, 10**18
MJD = dt.date(1858, 11, 17)
day_number = lambda date: (date - MJD).days

navy = []
for line in open(sys.argv[1] + "/tai-utc.dat"):
    found = re.search(r"=JD\s*([\d.]+)\s+TAI-UTC=\s*([\d.]+)\s*S \+ \(MJD - ([\d.]+?)\.?\) X ([\d.]+)\s*S", line)
    if found:
        navy.append((int(Fraction(found[1]) - Fraction("2400000.5")), *map(Fraction, found.groups()[1:])))
iers = [line.split()[:2] for line in open(sys.argv[1] + "/leap-seconds.list") if line.strip() and line[0] != "#"]
iers = [(dt.date(1900, 1, 1) + dt.timedelta(seconds=int(a)), int(b)) for a, b in iers]
if len(navy) < 41 or [(row[0], row[1]) for row in navy if row[0] >= 41317] != [(day_number(d), n) for d, n in iers]:
    sys.exit("The tables of the Naval Observatory and the IERS differ, or were not read")

last_date, last_offset = iers[-1]
start = ud.UTCDatetime(last_date.year, last_date.month, last_date.day).tai


def tai_minus_utc(day, second, attosecond=0):
    d = MJD + dt.timedelta(days=day)
    t = ud.UTCDatetime(d.year, d.month, d.day, second // 3600, second // 60 % 60, second % 60, attosecond // E9, attosecond % E9)
    return last_offset + Fraction(t.tai - start, E18) - (day - day_number(last_date)) * 86400 - second - Fraction(attosecond, E18)


# The table of the Naval Observatory
first, end = navy[0][0], day_number(last_date) + 3650
points = [(row[0] + k, s, a) for row in navy for k in (-1, 0, 1) for s, a in ((0, 0), (0, 1), (43200, 0), (86399, E18 - 1))]
points += [(rnd.randrange(first, end), rnd.randrange(86400), rnd.randrange(E18)) for _ in range(200000)]
for day, second, attosecond in points:
    if day < first:
        continue
    counts["Naval Observatory"] += 1
    _, constant, origin, rate = [row for row in navy if row[0] <= day][-1]
    want = constant + (day + (second + Fraction(attosecond, E18)) / 86400 - origin) * rate
    # The library counts whole attoseconds
    if abs(tai_minus_utc(day, second, attosecond) - want) >= Fraction(1, E18):
        differs("Naval Observatory", MJD + dt.timedelta(days=day), second, attosecond)

# ERFA, UTC to TAI
days = np.array([rnd.randrange(first, end) for _ in range(60000)])
times = np.array([rnd.randrange(86400) for _ in days])
year, month, date, _ = erfa.jd2cal(2400000.5, days.astype(float))
for day, second, want in zip(days.tolist(), times.tolist(), erfa.dat(year, month, date, times / 86400)):
    counts["ERFA, UTC to TAI"] += 1
    if abs(float(tai_minus_utc(day, second)) - want) > 1e-9:
        differs("ERFA, UTC to TAI", MJD + dt.timedelta(days=day), second, want)

# ERFA, TAI to UTC, from 1972
points = [ud.UTCDatetime(d.year, d.month, d.day).tai + k * E18 // 4 for d, _ in iers[1:] for k in range(-12, 9)]
points += [ud.UTCDatetime(1972, 1, 2).tai + rnd.randrange(55 * 365 * 86400) * E18 for _ in range(40000)]
for tai in points:
    counts["ERFA, TAI to UTC"] += 1
    whole, second = divmod(Fraction(tai - start, E18) + last_offset, 86400)
    *want, clock = erfa.d2dtf("UTC", 3, *erfa.taiutc(2400000.5 + day_number(last_date) + int(whole), float(second) / 86400))
    u = ud.UTCDatetime.from_tai(tai)
    if (*want, *(clock[k] for k in "hmsf")) != (u.year, u.month, u.day, u.hour, u.minute, u.second, u.nanosecond // 10**6):
        differs("ERFA, TAI to UTC", u, want, clock)

# A leap second is only valid on the dates of the IERS
leap_days = {d - dt.timedelta(days=1) for d, _ in iers[1:]}
for k in range((dt.date(2101, 1, 1) - dt.date(1955, 1, 1)).days):
    d = dt.date(1955, 1, 1) + dt.timedelta(days=k)
    counts["days with a leap second"] += 1
    try:
        ud.UTCDatetime(d.year, d.month, d.day, 23, 59, 60)
        valid = True
    except ud.DatetimeError:
        valid = False
    if valid != (d in leap_days):
        differs("days with a leap second", d)
finish("UTC and TAI")
