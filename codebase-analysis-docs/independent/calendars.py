"""Compare calendars, sums and weekday rules with Java and with Python's calendar module.

    python calendars.py calendars|far|sums|rules FOLDER WITH THE FILES FROM Calendars.java
"""
import calendar
import sys

import ultimate_datetime as ud
from ultimate_datetime import CalCoords, DateCoords, DatetimeError, RelCalCoords, UTCDatetime

from common import counts, differs, finish

which = sys.argv[1]
ymd = lambda d: (d.year, d.month, d.day)


def lines(name):
    with open(sys.argv[2] + "/" + name) as file:
        for line in file:
            yield line, [int(v) for v in line.split()]


if which == "calendars":
    for line, (number, *values) in lines("calendars.txt"):
        g, c = values[:5], values[5:]
        counts["Julian" if number == 1 else "countries"] += 1
        try:
            a, b = DateCoords(*g[:3]), DateCoords(*c[:3], calendar=number)
            if ymd(a.to_calendar(number)) != tuple(c[:3]) or ymd(b.to_gregorian()) != tuple(g[:3]) or a != b:
                differs("conversion", line, a.to_calendar(number), b.to_gregorian())
            if a.day_of_week != g[4] or b.day_of_week != c[4]:
                differs("weekday", line)
            if a.day_of_year != g[3] or b.day_of_year != c[3]:
                differs("day of the year", line)
            if ymd(DateCoords.from_day_of_year(c[0], c[3], calendar=number)) != tuple(c[:3]):
                differs("from the day of the year", line)
        except DatetimeError as error:
            differs("error", line, error)

if which == "far":
    known, known_day = UTCDatetime(1800, 1, 1).tai, -62091
    for line, (days, *date, day_of_year, weekday) in lines("far.txt"):
        if date[0] < 1583:
            # The library's calendar was Julian then.  Count from 1 March of the year 0: 4 years are 1461 days.
            since = days + 2440588 - 1721118
            year = (4 * since + 3) // 1461
            rest = since - 1461 * year // 4
            month = (5 * rest + 2) // 153
            date = [year + (month > 9), month + 3 - 12 * (month > 9), rest - (153 * month + 2) // 5 + 1]
            day_of_year = rest - 305 if month > 9 else rest + (60 if year % 4 else 61)
        counts["dates"] += 1
        d = DateCoords(*date)
        if d.day_of_week != weekday or d.day_of_year != day_of_year or DateCoords.from_day_of_year(date[0], day_of_year) != d:
            differs("weekday or day of the year", line)
        if date[0] < 1950:  # TAI is a count of exact days until 1958
            tai = known + (days - known_day) * 86400 * 10**18
            if UTCDatetime(*date).tai != tai or ymd(UTCDatetime.from_tai(tai)) != tuple(date):
                differs("count of seconds", line)

if which == "sums":
    for line, v in lines("sums.txt"):
        start, months, days, last, continued, short, end, missing = v[:3], v[3], v[4], v[5:8], v[8:11], v[11], v[12:15], v[15]
        counts["sums"] += 1
        a = CalCoords(*start, 7, 8, 9)
        for value in (a, UTCDatetime(*start, 7, 8, 9)):
            for rule, want in ((ud.LDOM, last), (ud.NDONM, continued)):
                if ymd(value + RelCalCoords(months=months, days=days, end_of_month=rule)) != tuple(want):
                    differs(rule.name, type(value).__name__, line)
        if short:
            try:
                a + RelCalCoords(months=months, days=days, end_of_month=2)
                differs("no error for a short month", line)
            except DatetimeError:
                pass
        if not missing:  # Otherwise the library counts more days, by design: 30 March - 31 January is 58 days
            counts["differences"] += 1
            r = CalCoords(*end, 7, 8, 9) - a
            if (r.years * 12 + r.months, r.days) != tuple(v[16:18]):
                differs("difference", line, r)

if which == "rules":
    for year in [*range(1583, 2400, 9), 4000, 9996]:
        for month in range(1, 13):
            for weekday in range(7):  # 0 is Sunday, but Monday in Python
                all_days = [week[(weekday - 1) % 7] for week in calendar.monthcalendar(year, month)]
                for after in (1, 8, 20, 28):
                    days = [d for d in all_days if d and d >= after]
                    for week in range(1, 7):
                        want = days[-1] if week == ud.LAST and days else days[week - 1] if week <= len(days) else None
                        counts["weekday rules"] += 1
                        try:
                            got = DateCoords.from_weekday_rule(year, month, week, weekday, after=after).day
                        except DatetimeError:
                            got = None
                        if got != want:
                            differs("weekday rule", year, month, week, weekday, after, got, want)
finish("Calendars: " + which)
