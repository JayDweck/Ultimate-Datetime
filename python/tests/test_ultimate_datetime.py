import copy
import datetime as dt
import pickle
import random
import sys
import threading
import unittest
from pathlib import Path

if not any("site-packages" in path and (Path(path) / "ultimate_datetime").is_dir() for path in sys.path):
    sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from ultimate_datetime import (  # noqa: E402
    LAST, LDOM, NDONM, CalCoords, Calendar, DateCoords, DateRangeError, DatetimeError, EndOfMonth, ErrorCode, Frame,
    FutureAdjust, LocalCalCoordsDT, LocalDatetime, Occurrence, Precision, RelCalCoords, RepeatedTimeError,
    SkippedTimeError, TAIRelDatetime, UncertainFloat, UTCDatetime, UTCOffset, Weekday, common_range, last_leap_second, library_version,
    time_zone_version, time_zones)

NEW_YORK = "America/New_York"
try:
    import zoneinfo
    zoneinfo.ZoneInfo(NEW_YORK)
except Exception:
    zoneinfo = None


class TestUTCDatetime(unittest.TestCase):
    def test_fields(self):
        t = UTCDatetime(2019, 7, 23, 10, 30, 15, 123456789, 987654321)
        self.assertEqual((t.year, t.month, t.day, t.hour, t.minute, t.second, t.nanosecond, t.attosecond),
                         (2019, 7, 23, 10, 30, 15, 123456789, 987654321))
        self.assertEqual(str(t), "23-Jul-2019 10:30:15.123456789 987654321 UTC")
        self.assertIs(t.precision, Precision.EXACT)
        self.assertEqual(UTCDatetime.from_tai(t.tai), t)

    def test_large_years(self):
        for year in (-13_826_151_187, -4_540_000_000, -10**9, -43, 0, 1, 10**9, 99_999_999_999):
            self.assertEqual(UTCDatetime(year).year, year)
        self.assertEqual(str(UTCDatetime(-4_539_999_999, precision=12, uncertainty=5)),
                         "4,540,000,000 BCE ± 50 megayears UTC")

    def test_whole_units_and_gaps(self):
        # In Scoresbysund the clocks skip from 23:00 to midnight, so the month that begins at 23:32:25 ends at midnight
        month = LocalDatetime(4100, 3, 1, zone="America/Scoresbysund", precision=Precision.MONTH)
        change = RelCalCoords(years=-1, minutes=-27, seconds=-35, precision=Precision.SECOND, uncertainty=1)
        self.assertEqual((month + change).year, 4099)
        # Samoa skipped all of 30 December 2011
        day = LocalDatetime(2011, 12, 28, zone="Pacific/Apia", precision=Precision.DAY)
        self.assertEqual(str(day + RelCalCoords(days=1, hours=12)), "29-Dec-2011 18h ± 6 hours Pacific/Apia")
        # UTC jumped over 0.1 second before 1965, so the uncertainty covers the sum and the end of the jump
        last = UTCDatetime(1964, 12, 31, 23, 59, 59, 999999999, 999999999, precision=Precision.ATTOSECOND)
        self.assertEqual(str(last + RelCalCoords(precision=Precision.FEMTOSECOND, uncertainty=5)), "01-Jan-1965 00:00:00.0 ± 100 milliseconds UTC")
        # UTC was set back 0.05 second on 1 August 1961
        first, b = UTCDatetime(-13826151188, 12, 25, 12), UTCDatetime(1961, 8, 1)
        self.assertEqual(b + (first - b), first)

    def test_whole_units(self):
        day = UTCDatetime(2019, 7, 23, precision=Precision.DAY)
        self.assertEqual([day.can_equal(UTCDatetime(2019, 7, d, h)) for d, h in ((22, 15), (23, 9), (23, 15), (24, 0))],
                         [False, True, True, False])
        self.assertLess(day, UTCDatetime(2019, 7, 24, precision=Precision.DAY))
        self.assertEqual(day, day)
        self.assertFalse(day.must_equal(day))
        for change, expected in ((TAIRelDatetime(hours=24), "24-Jul-2019 UTC"), (TAIRelDatetime(hours=1), "23-Jul-2019 13h ± 12 hours UTC"),
                                 (TAIRelDatetime(hours=1, precision=Precision.MINUTE, uncertainty=30), "23-Jul-2019 13h ± 13 hours UTC"),
                                 (RelCalCoords(months=1), "23-Aug-2019 UTC")):
            self.assertEqual(str(day + change), expected)
        self.assertEqual(str(UTCDatetime(2019, 7, 25, precision=Precision.DAY) - day), "2d ± 1 day TAI")
        self.assertEqual(str(UTCDatetime(2019, 7, 25, precision=Precision.DAY) - UTCDatetime(2019, 7, 23)), "2d 12h ± 12 hours TAI")
        explicit = UTCDatetime(2019, 7, 23, precision=Precision.DAY, uncertainty=-12)
        self.assertTrue(explicit.can_equal(UTCDatetime(2019, 7, 22, 15)))
        self.assertNotEqual(explicit, day)
        # A day when the clocks change
        spring = LocalDatetime(2024, 3, 10, zone="America/New_York", precision=Precision.DAY)
        self.assertEqual(str(spring + TAIRelDatetime(hours=23)), "11-Mar-2024 11h ± 12 hours America/New_York")
        self.assertEqual(str(spring + RelCalCoords(days=1)), "11-Mar-2024 America/New_York")
        self.assertTrue(spring.can_equal(LocalDatetime(2024, 3, 10, 23, 30, zone="America/New_York")))
        self.assertFalse(spring.can_equal(LocalDatetime(2024, 3, 11, zone="America/New_York")))
        midnight = UTCDatetime(2024, 3, 11, 4)
        self.assertEqual((spring.can_equal(midnight), midnight.can_equal(spring), spring < midnight, midnight > spring), (False, False, True, True))

    def test_calendar_difference(self):
        a = UTCDatetime(2020, 3, 15, precision=Precision.DAY, uncertainty=2)
        b = UTCDatetime(2019, 1, 10, precision=Precision.DAY, uncertainty=1)
        self.assertEqual(str(a.calendar_difference(b)), "1 year 2 months 5 days ± 3 days")
        self.assertEqual(str(b.calendar_difference(a)), "-1 year 2 months 5 days ± 3 days")
        day = UTCDatetime(2019, 7, 23, precision=Precision.DAY)
        self.assertEqual(str(UTCDatetime(2019, 7, 25, precision=Precision.DAY).calendar_difference(day)), "2 days ± 1 day")
        self.assertEqual(str(UTCDatetime(2019, 7, 25).calendar_difference(day)), "1 day 12h ± 12 hours")
        r = random.Random(4)
        for _ in range(2000):
            zone, other = r.choice([NEW_YORK, "Europe/London", "Asia/Tokyo"]), r.choice([NEW_YORK, "Asia/Kolkata"])
            x, y = (UTCDatetime(r.randint(1800, 2100), r.randint(1, 12), r.randint(1, 28), r.randint(0, 23), r.randint(0, 59)) for _ in range(2))
            self.assertEqual(y + x.calendar_difference(y), x)
            self.assertEqual(x.calendar_difference(y), x.cal_coords - y.cal_coords)
            x, y = x.to_zone(other), y.to_zone(zone)
            difference = x.calendar_difference(y)
            self.assertEqual(difference, x.to_zone(zone).cal_coords - y.cal_coords)
        with self.assertRaises(TypeError):
            day.calendar_difference(1)

    def test_precision(self):
        self.assertEqual(str(UTCDatetime(2019, 7, 23, precision=Precision.DAY)), "23-Jul-2019 UTC")
        self.assertEqual(str(UTCDatetime(2019, precision=-15)),
                         "01-Jan-2019 00:00:00.000000000 000000 UTC")
        self.assertEqual(UTCDatetime(2019, precision=0, uncertainty=-8).uncertainty_seconds(), 0.8)

    def test_errors(self):
        for arguments, code in (((2019, 13), ErrorCode.MONTH), ((2019, 257), ErrorCode.MONTH),
                                ((2019, -1), ErrorCode.MONTH), ((2019, 2, 29), ErrorCode.DAY),
                                ((2019, 1, 1, 24), ErrorCode.TIME), ((2019, 1, 1, 0, 0, 0, 10**20), ErrorCode.NANOSECOND),
                                ((2015, 12, 31, 23, 59, 60), ErrorCode.NOT_A_LEAP_SECOND)):
            with self.assertRaises(DatetimeError) as caught:
                UTCDatetime(*arguments)
            self.assertEqual(caught.exception.code, code, arguments)
        for options, code in ((dict(precision=300), ErrorCode.PRECISION), (dict(precision=3, uncertainty=30), ErrorCode.PRECISION),
                              (dict(calendar=3), ErrorCode.CALENDAR), (dict(calendar=2**40), ErrorCode.CALENDAR),
                              (dict(future_adjust=3), ErrorCode.FUTURE_ADJUST)):
            with self.assertRaises(DatetimeError) as caught:
                UTCDatetime(2019, **options)
            self.assertEqual(caught.exception.code, code, options)
        for year in (10**11 + 1, 10**15, -10**15, -13_826_151_189):
            self.assertRaises(DatetimeError, UTCDatetime, year)
        self.assertRaises(TypeError, UTCDatetime, 2019, 1.5)
        self.assertRaises(ValueError, UTCDatetime, 2019, 13)  # A DatetimeError is a ValueError
        self.assertRaises(DateRangeError, lambda: UTCDatetime(99_999_999_999, 12, 31) + TAIRelDatetime(days=2))
        self.assertRaises(DateRangeError, lambda: UTCDatetime(-13_826_151_188, 12, 26) - TAIRelDatetime(days=2))
        self.assertRaises(DatetimeError, UTCDatetime.from_second_fraction, 2019, 1, 1, 0, 0, float("nan"))

    def test_unchangeable(self):
        t = UTCDatetime(2019)
        with self.assertRaises(AttributeError):
            t.year = 2020
        with self.assertRaises(AttributeError):
            t.anything = 1

    def test_arithmetic(self):
        self.assertEqual(UTCDatetime(2017) - UTCDatetime(2016, 12, 31), TAIRelDatetime(days=1, seconds=1))
        self.assertEqual(UTCDatetime(2016, 12, 31, 23, 59, 59) + TAIRelDatetime(seconds=1), UTCDatetime(2016, 12, 31, 23, 59, 60))
        self.assertEqual(TAIRelDatetime(hours=1) + UTCDatetime(2019), UTCDatetime(2019, 1, 1, 1))
        self.assertEqual(UTCDatetime(2019, 1, 31) + RelCalCoords(months=1), UTCDatetime(2019, 2, 28))
        self.assertEqual(UTCDatetime(2019, 3, 31) - RelCalCoords(months=1), UTCDatetime(2019, 2, 28))
        self.assertRaises(TypeError, lambda: UTCDatetime(2019) + 1)
        self.assertRaises(TypeError, lambda: UTCDatetime(2019) + UTCDatetime(2019))

    def test_future_adjust(self):
        t = UTCDatetime(2030, future_adjust=FutureAdjust.KEEP_INSTANT)
        self.assertEqual((t + TAIRelDatetime(days=1)).future_adjust, FutureAdjust.KEEP_INSTANT)
        self.assertEqual((UTCDatetime(2010) + RelCalCoords(years=20)).future_adjust, FutureAdjust.KEEP_TIME)
        self.assertIsNone(UTCDatetime(2010).future_adjust)
        self.assertEqual(t.adjust(), t)

    def test_calendar(self):
        t = UTCDatetime(1752, 9, 2, calendar=Calendar.BRITAIN)
        self.assertEqual((t.year, t.month, t.day), (1752, 9, 13))
        self.assertTrue(t.format(Calendar.BRITAIN).startswith("02-Sep-1752"))
        self.assertRaises(DatetimeError, t.format, 5)


class TestComparisons(unittest.TestCase):
    def test_same_value(self):
        a, b = UTCDatetime(2019, precision=3), UTCDatetime(2019, precision=3)
        self.assertEqual(a, b)
        self.assertEqual(hash(a), hash(b))
        self.assertFalse(a.must_equal(b))
        self.assertIn(b, [a])
        self.assertEqual(len({a, b, UTCDatetime(2019)}), 2)
        self.assertNotEqual(a, UTCDatetime(2019))
        self.assertNotEqual(a, "2019")

    def test_zones(self):
        here = LocalDatetime(2019, 7, 23, 10, zone=NEW_YORK, precision=1, uncertainty=1)
        there = here.to_zone("Asia/Tokyo")
        self.assertEqual(here, there)
        self.assertEqual(here, here.to_utc())
        self.assertEqual(here.to_utc(), here)
        self.assertEqual(len({here, there, here.to_utc()}), 1)
        self.assertEqual(here - there.to_utc(), TAIRelDatetime(precision=1, uncertainty=2))

    def test_uncertain(self):
        a = UTCDatetime(2019, 7, 23, 10, 0, precision=1, uncertainty=5)
        b = UTCDatetime(2019, 7, 23, 10, 8, precision=1, uncertainty=5)
        self.assertFalse(a < b)
        self.assertTrue(a.can_be_less(b) and a.is_less_midpoint(b) and a.can_equal(b) and a.can_be_greater(b))
        self.assertTrue(a < UTCDatetime(2019, 7, 23, 11))
        self.assertTrue(a <= UTCDatetime(2019, 7, 23, 10, 5))
        self.assertRaises(TypeError, a.can_equal, 5)
        self.assertRaises(TypeError, lambda: a < 5)

    def test_every_comparison(self):
        """Compare the 20 methods with their definitions, for exact ranges in seconds"""
        random.seed(1)
        for _ in range(2000):
            (m1, u1), (m2, u2) = ((random.randrange(8), random.randrange(3)) for _ in range(2))
            a, b = (UTCDatetime(2019, 1, 1, 0, 0, m, precision=0 if u else 99, uncertainty=u) for m, u in ((m1, u1), (m2, u2)))
            low1, high1, low2, high2 = m1 - u1, m1 + u1, m2 - u2, m2 + u2
            expected = {
                "must_equal": m1 == m2 and u1 == u2 == 0, "is_equal_midpoint": m1 == m2,
                "can_equal": low1 <= high2 and low2 <= high1, "is_equal_range": (m1, u1) == (m2, u2),
                "must_be_greater": low1 > high2, "is_greater_midpoint": m1 > m2, "can_be_greater": high1 > low2,
                "must_be_less": high1 < low2, "is_less_midpoint": m1 < m2, "can_be_less": low1 < high2}
            opposite = {
                "must_equal": "may_not_equal", "is_equal_midpoint": "is_not_equal_midpoint", "can_equal": "cannot_equal",
                "is_equal_range": "is_not_equal_range", "must_be_greater": "may_be_less_or_equal",
                "is_greater_midpoint": "is_less_or_equal_midpoint", "can_be_greater": "must_be_less_or_equal",
                "must_be_less": "may_be_greater_or_equal", "is_less_midpoint": "is_greater_or_equal_midpoint",
                "can_be_less": "must_be_greater_or_equal"}
            for name, value in expected.items():
                self.assertEqual(getattr(a, name)(b), value, (name, a, b))
                self.assertEqual(getattr(a, opposite[name])(b), not value, (opposite[name], a, b))
            self.assertEqual((a == b, a != b, a < b, a <= b, a > b, a >= b),
                             (expected["is_equal_range"], not expected["is_equal_range"], expected["must_be_less"],
                              not expected["can_be_greater"], expected["must_be_greater"], not expected["can_be_less"]))

    def test_sort(self):
        times = [UTCDatetime(1900 + (i * 37) % 100, precision=5) for i in range(100)]
        self.assertEqual([t.year for t in sorted(times, key=lambda t: t.sort_key)], list(range(1900, 2000)))


class TestLocalDatetime(unittest.TestCase):
    def test_translate(self):
        t = LocalDatetime(2019, 7, 23, 10, zone=NEW_YORK, precision=1, uncertainty=1)
        self.assertEqual(str(t.to_zone("Asia/Kathmandu")), "23-Jul-2019 19:45 ± 1 minute Asia/Kathmandu")
        self.assertEqual(t.to_frame(Frame.STANDARD).hour, 9)
        self.assertEqual(t.utc_offset, TAIRelDatetime(hours=-4))
        self.assertEqual(t.daylight_saving_minutes, 60)
        self.assertEqual((t.zone, t.frame, t.occurrence, t.calendar), (NEW_YORK, Frame.WALL, None, Calendar.GREGORIAN))
        self.assertEqual(LocalDatetime(2019, zone="US/Eastern").zone, NEW_YORK)

    def test_clock_changes(self):
        self.assertRaises(SkippedTimeError, LocalDatetime, 2019, 3, 10, 2, 30, zone=NEW_YORK)
        self.assertRaises(RepeatedTimeError, LocalDatetime, 2019, 11, 3, 1, 30, zone=NEW_YORK)
        first, second = (LocalDatetime(2019, 11, 3, 1, 30, zone=NEW_YORK, occurrence=i) for i in (1, 2))
        self.assertEqual(second - first, TAIRelDatetime(hours=1))
        self.assertEqual((first.occurrence, second.occurrence), (Occurrence.FIRST, Occurrence.SECOND))
        self.assertEqual(first + TAIRelDatetime(hours=1), second)
        self.assertEqual(second.to_frame(Frame.STANDARD).occurrence, None)
        noon = LocalDatetime(2019, 11, 2, 12, zone=NEW_YORK)
        self.assertEqual((noon + TAIRelDatetime(days=1)).hour, 11)
        self.assertEqual((noon + RelCalCoords(days=1)).hour, 12)

    def test_errors(self):
        for options, code in ((dict(zone="Nowhere"), ErrorCode.ZONE), (dict(zone=""), ErrorCode.ZONE),
                              (dict(zone="São Paulo"), ErrorCode.ZONE), (dict(zone="X" * 500), ErrorCode.ZONE),
                              (dict(zone="UTC", frame=3), ErrorCode.FRAME)):
            with self.assertRaises(DatetimeError) as caught:
                LocalDatetime(2019, **options)
            self.assertEqual(caught.exception.code, code, options)
        self.assertRaises(TypeError, LocalDatetime, 2019)
        self.assertRaises(TypeError, LocalDatetime, 2019, zone=5)

    def test_zones(self):
        zones = time_zones()
        self.assertGreaterEqual(len(zones), 440)
        self.assertEqual(zones, sorted(set(zones)))
        for zone in time_zones(older_names=True):
            LocalDatetime(2019, 7, 1, 12, zone=zone)

    @unittest.skipIf(zoneinfo is None, "No time zone data for Python")
    def test_python_zones(self):
        """Compare with Python's own time zones.  Recent years only, since the IANA versions can be different."""
        random.seed(2)
        for zone in ("America/New_York", "Europe/London", "Asia/Tokyo", "Australia/Sydney", "Asia/Kathmandu", "America/St_Johns"):
            for _ in range(300):
                moment = dt.datetime(2000, 1, 1, tzinfo=dt.timezone.utc) + dt.timedelta(seconds=random.randrange(20 * 31556952))
                local = UTCDatetime.from_datetime(moment).to_zone(zone)
                expected = moment.astimezone(zoneinfo.ZoneInfo(zone))
                self.assertEqual(local.to_datetime(), expected)
                self.assertEqual((local.hour, local.minute, local.day), (expected.hour, expected.minute, expected.day))
                self.assertEqual(local.utc_offset.to_timedelta(), expected.utcoffset())
                self.assertEqual(LocalDatetime.from_datetime(expected), local)

    def test_datetime(self):
        value = dt.datetime(2019, 11, 3, 1, 30, 0, 123456)
        self.assertEqual(LocalDatetime.from_datetime(value, zone=NEW_YORK).occurrence, Occurrence.FIRST)
        self.assertEqual(LocalDatetime.from_datetime(value.replace(fold=1), zone=NEW_YORK).occurrence, Occurrence.SECOND)
        utc = value.replace(tzinfo=dt.timezone(dt.timedelta(hours=-5)))
        self.assertEqual(LocalDatetime.from_datetime(utc, zone="Asia/Tokyo").hour, 15)
        self.assertEqual(UTCDatetime.from_datetime(utc).to_datetime(), utc)
        self.assertRaises(DatetimeError, LocalDatetime.from_datetime, value)
        self.assertRaises(DatetimeError, UTCDatetime.from_datetime, value)
        self.assertRaises(DatetimeError, UTCDatetime(2016, 12, 31, 23, 59, 60).to_datetime)
        self.assertRaises(DatetimeError, UTCDatetime(1500).to_datetime)
        seconds = (UTCDatetime.now().to_datetime() - dt.datetime.now(dt.timezone.utc)).total_seconds()
        self.assertLess(abs(seconds), 5)
        self.assertEqual(LocalDatetime.now("Asia/Tokyo").zone, "Asia/Tokyo")

    def test_local_cal_coords(self):
        t = LocalDatetime(2019, 7, 23, 10, 0, 0, 5, 6, zone=NEW_YORK)
        c = t.to_local_cal_coords()
        self.assertEqual((c.hour, c.nanosecond, c.attosecond, c.zone), (10, 5, 6, NEW_YORK))
        self.assertEqual(c.to_local_datetime(), t)
        self.assertEqual(c.to_utc(), t)
        self.assertEqual(c, c.to_zone("Asia/Tokyo"))
        self.assertEqual(hash(c), hash(c.to_zone("Asia/Tokyo")))
        self.assertEqual(LocalCalCoordsDT(2019, 7, 23, 11, zone=NEW_YORK) - LocalCalCoordsDT(2019, 7, 23, 10, zone=NEW_YORK),
                         TAIRelDatetime(hours=1))
        self.assertLess(c, c + TAIRelDatetime(hours=1))
        self.assertEqual((c + RelCalCoords(months=1)).month, 8)


class TestCalendars(unittest.TestCase):
    def test_dates(self):
        d = DateCoords(1776, 7, 4)
        self.assertEqual(str(d.to_julian()), "23-Jun-1776 Julian")
        self.assertEqual(d, d.to_julian())
        self.assertEqual(hash(d), hash(d.to_julian()))
        self.assertEqual(d.day_of_week, Weekday.THURSDAY)
        self.assertEqual(DateCoords(2019, 7, 4).day_of_year, 185)
        self.assertEqual(DateCoords.from_day_of_year(2019, 185), DateCoords(2019, 7, 4))
        self.assertRaises(DatetimeError, DateCoords.from_day_of_year, 2019, 366)
        self.assertRaises(DatetimeError, DateCoords, 1752, 9, 5, calendar=Calendar.BRITAIN)
        self.assertRaises(DatetimeError, d.to_calendar, 7)
        self.assertEqual(DateCoords(1712, 2, 30, calendar=Calendar.SWEDISH).to_gregorian(), DateCoords(1712, 3, 11))
        self.assertEqual(str(DateCoords(-43, 3, 15)), "15-Mar-44 BCE")

    def test_small_uncertain_numbers(self):
        total = UncertainFloat(891, precision=1, uncertainty=1) + UncertainFloat(-800, precision=100, uncertainty=2)
        self.assertEqual((total.value, total.precision), (100, 100))
        self.assertAlmostEqual(total.error, 201)

    def test_weekday_rules(self):
        self.assertEqual(DateCoords.from_weekday_rule(2019, 11, 4, Weekday.THURSDAY), DateCoords(2019, 11, 28))
        self.assertEqual(DateCoords.from_weekday_rule(2019, 5, LAST, Weekday.MONDAY), DateCoords(2019, 5, 27))
        self.assertEqual(DateCoords.from_weekday_rule(2020, 11, 1, Weekday.TUESDAY, after=2), DateCoords(2020, 11, 3))
        self.assertRaises(DatetimeError, DateCoords.from_weekday_rule, 2019, 11, 5, Weekday.MONDAY)
        # The last Tuesday is the 26th
        self.assertEqual(DateCoords.from_weekday_rule(2019, 3, LAST, Weekday.TUESDAY, after=26), DateCoords(2019, 3, 26))
        self.assertRaises(DatetimeError, DateCoords.from_weekday_rule, 2019, 3, LAST, Weekday.TUESDAY, after=27)

    def test_python_dates(self):
        random.seed(3)
        for _ in range(2000):
            date = dt.date.fromordinal(random.randrange(dt.date(1582, 10, 15).toordinal(), dt.date.max.toordinal() + 1))
            d = DateCoords.from_date(date)
            self.assertEqual(d.to_date(), date)
            self.assertEqual(d.to_julian().to_date(), date)
            self.assertEqual((d.day_of_week, d.day_of_year), (date.isoweekday() % 7, date.timetuple().tm_yday))
        self.assertRaises(DatetimeError, DateCoords.from_date, dt.date(1582, 10, 14))

    def test_periods(self):
        jan31 = CalCoords(2019, 1, 31)
        self.assertEqual(jan31 + RelCalCoords(months=1), CalCoords(2019, 2, 28))
        self.assertEqual(jan31 + RelCalCoords(months=1, end_of_month=NDONM), CalCoords(2019, 3, 3))
        self.assertRaises(DatetimeError, lambda: jan31 + RelCalCoords(months=1, end_of_month=EndOfMonth.ERROR))
        self.assertEqual(CalCoords(2019, 7, 23) - CalCoords(1776, 7, 4), RelCalCoords(years=243, days=19))
        self.assertEqual(CalCoords(1776, 7, 4) - CalCoords(2019, 7, 23), -RelCalCoords(years=243, days=19))
        self.assertEqual(RelCalCoords(1, 14, hours=30), RelCalCoords(2, 2, 1, 6))
        self.assertEqual(RelCalCoords(years=-1, months=-2).months, -2)
        self.assertEqual(RelCalCoords(seconds=10**6, nanoseconds=10**12), RelCalCoords(days=11, hours=14, minutes=3, seconds=20))
        self.assertRaises(DatetimeError, RelCalCoords, 1, -1)
        self.assertRaises(DatetimeError, RelCalCoords, end_of_month=5)
        self.assertEqual(RelCalCoords(1).end_of_month, LDOM)

    def test_cal_coords(self):
        c = CalCoords(1752, 9, 2, 9, calendar=Calendar.BRITAIN)
        self.assertEqual(str(c + RelCalCoords(days=1)), "14-Sep-1752 09:00:00.000000000 000000000")
        self.assertEqual((c.date, c.hour, c.calendar), (DateCoords(1752, 9, 13), 9, Calendar.BRITAIN))
        self.assertEqual(hash(c), hash(c.to_gregorian()))
        self.assertEqual(CalCoords.from_date(c.date, 9), c)
        self.assertEqual(UTCDatetime.from_cal_coords(c).cal_coords, c)

    def test_offsets(self):
        est = UTCOffset(-5)
        self.assertEqual(str(est + UTCOffset(1, kind="s-w")), "-04:00 u-w")
        self.assertEqual((est.total_seconds(), est.kind, (-est).total_seconds()), (-18000, "u-s", 18000))
        self.assertEqual(CalCoords(2019, 7, 23, 2) + est, CalCoords(2019, 7, 22, 21))
        self.assertRaises(DatetimeError, lambda: est + est)
        self.assertRaises(DatetimeError, UTCOffset, 5, kind="xyz")


class TestLengths(unittest.TestCase):
    def test_parts(self):
        self.assertEqual(TAIRelDatetime(hours=36), TAIRelDatetime(days=1, hours=12))
        self.assertEqual(TAIRelDatetime(days=1, hours=-1), TAIRelDatetime(hours=23))
        self.assertEqual(TAIRelDatetime(seconds=1, attoseconds=-1).total_attoseconds, 10**18 - 1)
        for total in (0, 1, -1, 10**18, -10**18, 123456789 * 10**27 + 5, -(3 * 10**35 + 7)):
            self.assertEqual(TAIRelDatetime(attoseconds=total).total_attoseconds, total)
        self.assertRaises(DateRangeError, TAIRelDatetime, days=10**14)
        self.assertRaises(DateRangeError, TAIRelDatetime, days=10**30)
        self.assertRaises(TypeError, TAIRelDatetime, 1.5)

    def test_arithmetic(self):
        hour = TAIRelDatetime(hours=1)
        self.assertEqual(-3 * hour, TAIRelDatetime(hours=-3))
        self.assertEqual(abs(-hour), hour)
        self.assertEqual(hour + hour - hour, hour)
        self.assertEqual(hour * 2, TAIRelDatetime(hours=2))
        self.assertEqual((hour * 2.5).total_seconds(), 9000)
        self.assertEqual((hour / 2).total_seconds(), 1800)
        self.assertEqual((TAIRelDatetime(hours=3) / TAIRelDatetime(hours=2)).value, 1.5)
        self.assertLess(-hour, hour)
        self.assertFalse(TAIRelDatetime())
        self.assertNotEqual(hour, TAIRelDatetime(hours=1, precision=0, uncertainty=1))
        self.assertRaises(ZeroDivisionError, lambda: hour / TAIRelDatetime())
        self.assertRaises(OverflowError, lambda: hour * 2**31)
        self.assertRaises(DateRangeError, lambda: TAIRelDatetime(days=4 * 10**13) * 2)
        self.assertEqual(str(3 * TAIRelDatetime(hours=10, minutes=30, precision=1, uncertainty=2)), "1d 7h 30m ± 6 minutes TAI")

    def test_timedelta(self):
        for delta in (dt.timedelta(days=-1, microseconds=5), dt.timedelta(hours=36), dt.timedelta(microseconds=-1)):
            self.assertEqual(TAIRelDatetime.from_timedelta(delta).to_timedelta(), delta)
        self.assertEqual(TAIRelDatetime.from_seconds(-2.5).to_timedelta(), dt.timedelta(seconds=-2.5))
        self.assertEqual(TAIRelDatetime.from_days(1.5, precision=1), TAIRelDatetime(days=1, hours=12, precision=1))

    def test_uncertain_float(self):
        a, b = UncertainFloat(10, precision=1, uncertainty=2), UncertainFloat(5, precision=0.1, uncertainty=3)
        self.assertEqual([str(x) for x in (a + b, a - b, a * b, a / b, -a)], ["15 ± 2", "5 ± 2", "50 ± 10", "2.0 ± 0.5", "-10 ± 2"])
        self.assertEqual((str(3 * a), str(a + 1), str(1 - a)), ("30 ± 6", "11 ± 2", "-9 ± 2"))
        self.assertEqual((UncertainFloat(3), UncertainFloat(1.5), hash(UncertainFloat(3))), (3, 1.5, hash(3)))
        self.assertTrue(a > 7 and a.can_equal(12) and not a.must_equal(10) and a != 10)
        self.assertRaises(ZeroDivisionError, lambda: a / 0)
        self.assertRaises(ZeroDivisionError, lambda: 1 / UncertainFloat(0))
        self.assertAlmostEqual(b.error, 0.3)


class TestLibraryFixes(unittest.TestCase):
    def test_zero_times_a_fraction(self):
        self.assertEqual(str(TAIRelDatetime(0) * 2.5), str(TAIRelDatetime(0) * 2.0))
        self.assertEqual(str(TAIRelDatetime(0, precision=3, uncertainty=5) * 2.5), "0d \u00b1 10 days TAI")  # Was 1 second
        self.assertEqual(str(TAIRelDatetime(0, precision=3, uncertainty=5) * -2.5), "0d \u00b1 10 days TAI")

    def test_precision_much_larger_than_the_value(self):
        """These wrote before the start of the text"""
        for _ in range(100):
            self.assertEqual(str(TAIRelDatetime(3, precision=15)), "0d \u00b1 500 gigadays TAI")
            self.assertEqual(str(UTCDatetime(5, precision=15, uncertainty=3)), "0 \u00b1 30 gigayears UTC")


class TestSaving(unittest.TestCase):
    def test_bytes_and_pickle(self):
        values = [UTCDatetime(2030, precision=3), LocalDatetime(2030, 7, 4, zone="Europe/London"), DateCoords(1776, 7, 4),
                  CalCoords(1752, 9, 2, 9, calendar=Calendar.BRITAIN), TAIRelDatetime(hours=-1), RelCalCoords(1, 2),
                  UTCOffset(-5), UncertainFloat(1.5), LocalCalCoordsDT(2019, zone="Asia/Tokyo")]
        for value in values:
            for other in (pickle.loads(pickle.dumps(value)), type(value).from_bytes(value.to_bytes()), copy.deepcopy(value)):
                self.assertEqual((other, str(other), type(other)), (value, str(value), type(value)))
            self.assertRaises(ValueError, type(value).from_bytes, b"123")
        self.assertEqual((len(values[0].to_bytes()), len(values[1].to_bytes())), (40, 48))
        self.assertEqual(values[1].adjust(), values[1])


class TestFarFutureAndLimits(unittest.TestCase):
    def test_uncertainty_of_a_calendar_length(self):
        for start in (UTCDatetime(2019, 7, 23, 10), LocalDatetime(2019, 7, 23, 10, zone=NEW_YORK)):
            for precision, uncertainty in ((3, 1), (4, 1), (4, 7), (5, 1), (6, 2), (9, 3)):
                total = start + RelCalCoords(years=1, precision=precision, uncertainty=uncertainty)
                self.assertEqual((total.precision, total.uncertainty), (precision, uncertainty))
            self.assertRaises(DatetimeError, lambda: UTCDatetime(2019, precision=15, uncertainty=9) + RelCalCoords(precision=15, uncertainty=9))
            self.assertRaises(DatetimeError, lambda: LocalDatetime(2019, zone=NEW_YORK, precision=15, uncertainty=9) + RelCalCoords(precision=15, uncertainty=9))

    def test_after_the_first_billion_years(self):
        self.assertRaises(DatetimeError, DateCoords, 1000000100, 2, 29)
        self.assertEqual(DateCoords(1000000100, 2, 28).day_of_week, Weekday.SUNDAY)
        self.assertEqual(DateCoords(1000000100, 3, 1).day_of_week, Weekday.MONDAY)
        for year in (1000000100, 2000001935, 7000001500, 98000000000):
            for month, day in ((1, 1), (3, 1), (12, 31)):
                date = DateCoords(year, month, day)
                julian = date.to_julian()
                self.assertEqual(date, julian)
                self.assertEqual(julian.to_gregorian(), date)
                self.assertEqual(julian.day_of_week, date.day_of_week)
                self.assertTrue(str(julian).endswith("Julian"))

    def test_invalid_values(self):
        for precision in (51, 17, 98):
            self.assertRaises(DatetimeError, TAIRelDatetime.from_seconds, 1.5, precision=precision)
            self.assertRaises(DatetimeError, TAIRelDatetime.from_days, 1.5, precision=precision)
        for calendar in (3, 19588218, 19230229, 17520900, 41000301):
            self.assertRaises(DatetimeError, DateCoords, 1958, 12, 26, calendar=calendar)
            self.assertRaises(DatetimeError, DateCoords(1958, 12, 26).to_calendar, calendar)
        self.assertRaises(DatetimeError, UTCDatetime, -13826151188, 12, 24, 20)
        self.assertRaises(DatetimeError, UTCDatetime, 100000000000)

    def test_numbers_beyond_a_double(self):
        for seconds in (1e-120, 1e-137, 1e-200, 1e-300):
            self.assertEqual(TAIRelDatetime.from_seconds(seconds).uncertainty_seconds(), 5e-19)
        self.assertRaises(DatetimeError, TAIRelDatetime.from_seconds, float("nan"))
        self.assertRaises(DatetimeError, TAIRelDatetime.from_seconds, float("inf"))
        large, small = UncertainFloat(1e200), UncertainFloat(1e-200)
        self.assertEqual(str(large * large), "Infinity")
        self.assertEqual((small * small).value, 0)
        self.assertGreater((small * small).uncertainty, 0)

    def test_adding_an_exact_number(self):
        self.assertEqual(str(UncertainFloat(0.1, precision=0.01, uncertainty=1) + 1), str(1 + UncertainFloat(0.1, precision=0.01, uncertainty=1)))
        self.assertTrue(str(UncertainFloat(0.1, precision=0.01, uncertainty=1) + 1).startswith("1.10 "))
        self.assertEqual((1 - UncertainFloat(0.25)).value, 0.75)
        self.assertEqual((UncertainFloat(2) + UncertainFloat(0.5)).value, 2.5)
        self.assertEqual((UncertainFloat(2) + 3).uncertainty, 0)


class TestText(unittest.TestCase):
    def test_forms(self):
        day = UTCDatetime(2019, 3, 4, precision=Precision.DAY)
        for text in ("20190304", "2019-03-04", "4-Mar-2019", "4 March 2019", "03/04/2019", "04.03.2019", str(day), day.to_iso()):
            self.assertEqual(UTCDatetime.from_text(text), day, text)
            self.assertIs(UTCDatetime.from_text(text).precision, Precision.DAY)
        self.assertEqual(UTCDatetime.from_text("03.04.2019").month, 4)
        t = UTCDatetime.from_text("2019-07-23T10:00-04:00 ± 5 minutes")
        self.assertEqual((t.hour, t.precision, t.uncertainty), (14, Precision.MINUTE, 5))
        self.assertIs(UTCDatetime.from_text("20190304 +/- exact").precision, Precision.EXACT)

    def test_local(self):
        t = LocalDatetime(2018, 11, 4, 1, 30, zone=NEW_YORK, occurrence=2, precision=Precision.MINUTE, uncertainty=-30)
        self.assertEqual(str(LocalDatetime.from_text(str(t))), str(t))
        self.assertEqual(t.to_iso(), "2018-11-04T01:30-05:00")
        self.assertEqual(LocalDatetime.from_text(t.to_iso(), NEW_YORK).to_utc().hour, 6)
        self.assertEqual(LocalDatetime.from_text("2019-07-23T14:00Z", NEW_YORK), LocalDatetime.from_text("2019-07-23 10:00", NEW_YORK))

    def test_errors(self):
        for text in ("", "July", "03/04/19", "2019-07-23\0", "2019-07-23 10:00 10:00", "é", "\ud800"):
            with self.assertRaises(DatetimeError) as caught:
                UTCDatetime.from_text(text)
            self.assertEqual(caught.exception.code, ErrorCode.UNREADABLE)
        for text, kind in (("2018-11-04 01:30", RepeatedTimeError), ("2019-03-10 02:30", SkippedTimeError), ("2019-02-30", DatetimeError)):
            self.assertRaises(kind, LocalDatetime.from_text, text, NEW_YORK)
        self.assertRaises(DatetimeError, LocalDatetime.from_text, "2019-07-23 10:00")
        self.assertRaises(DatetimeError, UTCDatetime.from_text, "2019-07-23 10:00 America/New_York")
        self.assertRaises(TypeError, UTCDatetime.from_text, 20190304)

    def test_random(self):
        r = random.Random(5)
        zones = time_zones()
        for _ in range(3000):
            precision = r.choice([Precision.EXACT, *range(-18, 6)])
            uncertainty = r.randint(0, 9) if precision != Precision.EXACT else 0
            t = UTCDatetime(r.randint(-5000, 5000), r.randint(1, 12), r.randint(1, 28), r.randint(0, 23), r.randint(0, 59), r.randint(0, 59),
                            r.randrange(10**9), r.randrange(10**9), precision=precision, uncertainty=uncertainty) if r.random() < 0.9 else UTCDatetime(1582, 10, 4)
            self.assertEqual(UTCDatetime.from_text(str(t)), t)
            self.assertEqual(UTCDatetime.from_text(t.to_iso()).tai, t.tai)
            local = t.to_zone(r.choice(zones))
            if precision == Precision.EXACT:
                self.assertEqual(LocalDatetime.from_text(str(local)), local)
                self.assertEqual(LocalDatetime.from_text(local.to_iso(), local.zone).tai, local.tai)

    def test_clock_changes(self):
        t = LocalDatetime(2026, 7, 4, zone=NEW_YORK)
        self.assertEqual(t.next_clock_change().to_iso(), "2026-11-01T01:00:00-05:00")
        self.assertEqual(t.previous_clock_change().to_iso(), "2026-03-08T03:00:00-04:00")
        self.assertIsNone(LocalDatetime(2026, 1, 1, zone="Asia/Tokyo").next_clock_change())
        self.assertIsNone(LocalDatetime(1800, 1, 1, zone="Asia/Tokyo").previous_clock_change())

    def test_versions(self):
        self.assertRegex(library_version, r"^\d+\.\d+\.\d+$")
        self.assertRegex(time_zone_version, r"^\d{4}[a-z]$")
        self.assertGreaterEqual(last_leap_second, DateCoords(2016, 12, 31))


class TestLengthsInText(unittest.TestCase):
    def test_exact(self):
        for text, length in (("3d 4h", TAIRelDatetime(3, 4)), ("90 min", TAIRelDatetime(minutes=90)), ("1.5 hours", TAIRelDatetime(minutes=90)),
                             ("10:30", TAIRelDatetime(hours=10, minutes=30)), ("-P3DT4H", -TAIRelDatetime(3, 4)), ("2 weeks", TAIRelDatetime(14)),
                             ("250 ms", TAIRelDatetime(nanoseconds=250000000))):
            self.assertEqual(TAIRelDatetime.from_text(text), length, text)
            self.assertIs(TAIRelDatetime.from_text(text).precision, Precision.EXACT)
        t = TAIRelDatetime.from_text("3d 4h ± 5 minutes")
        self.assertEqual((t.total_seconds(), t.precision, t.uncertainty), (273600, Precision.MINUTE, 5))

    def test_calendar(self):
        self.assertEqual(RelCalCoords.from_text("1 year 2 months"), RelCalCoords(1, 2))
        self.assertEqual(RelCalCoords.from_text("-P1Y2M3DT4H"), RelCalCoords(-1, -2, -3, -4))
        self.assertEqual(RelCalCoords.from_text("1 month NDONM").end_of_month, NDONM)

    def test_errors(self):
        for text in ("", "5", "5 apples", "1 month", "4h 3d", "3d\0", "2019-07-23"):
            with self.assertRaises(DatetimeError) as caught:
                TAIRelDatetime.from_text(text)
            self.assertEqual(caught.exception.code, ErrorCode.UNREADABLE)
        self.assertRaises(DatetimeError, RelCalCoords.from_text, "1 month 1 year")
        self.assertRaises(DateRangeError, TAIRelDatetime.from_text, "99999999999999 days")
        self.assertRaises(TypeError, TAIRelDatetime.from_text, 5)

    def test_random(self):
        r = random.Random(6)
        for _ in range(2000):
            t = TAIRelDatetime(r.randint(-400, 400) * r.choice([0, 1, 1000]), 0, 0, 0, 0, r.randint(-9 * 10**22, 9 * 10**22))
            self.assertEqual(TAIRelDatetime.from_text(str(t)), t)
            sign = r.choice([-1, 1])
            c = RelCalCoords(*(sign * r.randint(0, 50) for _ in range(6)), nanoseconds=sign * r.randrange(10**9), end_of_month=r.randint(0, 2))
            self.assertEqual(RelCalCoords.from_text(str(c)), c)


class TestCounts(unittest.TestCase):
    def test_unix(self):
        t = UTCDatetime(2019, 7, 23, 14, 30, 15, 123456789)
        self.assertEqual(t.to_unix(), 1563892215)
        self.assertEqual(t.to_unix(Precision.MILLISECOND), 1563892215123)
        self.assertEqual(t.to_unix(Precision.NANOSECOND), 1563892215123456789)
        for unit in (Precision.NANOSECOND, Precision.MICROSECOND, Precision.MILLISECOND, Precision.SECOND):
            self.assertEqual(UTCDatetime.from_unix(t.to_unix(unit), unit).to_unix(unit), t.to_unix(unit))
        self.assertEqual(UTCDatetime.from_unix(1563892215.1), UTCDatetime(2019, 7, 23, 14, 30, 15, 100000000))
        self.assertEqual(UTCDatetime.from_unix(-1), UTCDatetime(1969, 12, 31, 23, 59, 59))
        self.assertEqual(UTCDatetime(1969, 12, 31, 23, 59, 59, 250000000).to_unix(), -1)
        self.assertEqual(UTCDatetime(2016, 12, 31, 23, 59, 60).to_unix(), UTCDatetime(2017, 1, 1).to_unix())
        self.assertEqual(t.to_zone(NEW_YORK).to_unix(), t.to_unix())
        self.assertEqual(UTCDatetime.from_unix(0, precision=Precision.DAY).precision, Precision.DAY)
        self.assertRaises(ValueError, t.to_unix, Precision.DAY)
        self.assertRaises(DateRangeError, UTCDatetime.from_unix, 10**30)
        self.assertRaises(DateRangeError, UTCDatetime.from_unix, -10**30)

    def test_python(self):
        r = random.Random(7)
        for _ in range(1000):
            seconds = r.randint(-10**10, 10**11)
            value = dt.datetime(1970, 1, 1, tzinfo=dt.timezone.utc) + dt.timedelta(seconds=seconds)
            self.assertEqual(UTCDatetime.from_unix(seconds), UTCDatetime.from_datetime(value))
            self.assertEqual(UTCDatetime.from_datetime(value).to_unix(), seconds)

    def test_julian(self):
        self.assertEqual(UTCDatetime(2000, 1, 1, 12).to_julian_date(), 2451545.0)
        self.assertEqual(UTCDatetime.from_julian_date(2451545), UTCDatetime(2000, 1, 1, 12))
        self.assertEqual(UTCDatetime.from_julian_date(2458687.9166666665), UTCDatetime(2019, 7, 23, 10))
        self.assertEqual(UTCDatetime.from_julian_date(2400000.5, 58687.25), UTCDatetime(2019, 7, 23, 6))
        self.assertRaises(DateRangeError, UTCDatetime.from_julian_date, 1e30)
        self.assertRaises(ValueError, UTCDatetime.from_julian_date, float("nan"))

    def test_gps(self):
        t = UTCDatetime(2019, 7, 23, 14, 30, 15, 250000000)
        self.assertEqual(t.to_gps(), (2063, 225033.25))
        self.assertEqual(UTCDatetime.from_gps(2063, 225033.25), t)
        self.assertEqual(UTCDatetime.from_gps(0), UTCDatetime(1980, 1, 6))
        self.assertEqual(UTCDatetime.from_gps(0, 604800), UTCDatetime.from_gps(1))
        self.assertEqual(UTCDatetime(2016, 12, 31, 23, 59, 60).to_gps(), (1930, 17.0))


class TestRounding(unittest.TestCase):
    def test_units(self):
        t = LocalDatetime(2019, 8, 16, 10, 7, 30, zone=NEW_YORK, precision=Precision.SECOND, uncertainty=5)
        self.assertEqual(t.round_to(Precision.MINUTE, 15), LocalDatetime(2019, 8, 16, 10, 15, zone=NEW_YORK))
        self.assertEqual(t.round_down(Precision.MINUTE, 15), LocalDatetime(2019, 8, 16, 10, zone=NEW_YORK))
        self.assertEqual(t.round_down(Precision.DAY), LocalDatetime(2019, 8, 16, zone=NEW_YORK))
        self.assertEqual(t.round_up(Precision.MONTH, 3), LocalDatetime(2019, 10, 1, zone=NEW_YORK))
        self.assertEqual(t.to_utc().round_down(Precision.YEAR), UTCDatetime(2019))
        self.assertIs(t.round_to(Precision.DAY).precision, Precision.EXACT)
        for unit, count in ((Precision.MINUTE, 7), (Precision.DAY, 2), (Precision.DECADE, 1), (Precision.HOUR, 0), (Precision.EXACT, 1)):
            self.assertRaises(DatetimeError, t.round_to, unit, count)

    def test_clock_changes(self):
        t = LocalDatetime(2019, 11, 3, 1, 40, zone=NEW_YORK, occurrence=1)
        self.assertEqual(t.round_up(Precision.HOUR).to_iso(), "2019-11-03T01:00:00-05:00")
        self.assertEqual(LocalDatetime(2018, 11, 4, 12, zone="America/Sao_Paulo").round_down(Precision.DAY).hour, 1)


class TestAgreement(unittest.TestCase):
    def test_range(self):
        a, b = (UTCDatetime(2019, 7, 23, 10, minute, precision=Precision.MINUTE, uncertainty=10) for minute in (0, 15))
        self.assertEqual(common_range(a, b), (UTCDatetime(2019, 7, 23, 10, 5), UTCDatetime(2019, 7, 23, 10, 10)))
        self.assertIsNone(common_range(a, UTCDatetime(2019, 7, 24)))
        self.assertEqual(common_range(a)[0], UTCDatetime(2019, 7, 23, 9, 50))
        local = b.to_zone(NEW_YORK)
        self.assertEqual(common_range(local, a)[0], LocalDatetime(2019, 7, 23, 6, 5, zone=NEW_YORK))
        self.assertIsInstance(common_range(a, local)[0], UTCDatetime)
        self.assertIsNone(common_range(a, b, UTCDatetime(2019, 7, 23, 10, 11)))
        self.assertRaises(TypeError, common_range)
        self.assertRaises(TypeError, common_range, a, 5)

    def test_probability(self):
        a, b = (UTCDatetime(2019, 7, 23, 10, minute, precision=Precision.MINUTE, uncertainty=10) for minute in (0, 5))
        self.assertAlmostEqual(a.probability_before(b), 0.71875)
        self.assertAlmostEqual(b.to_zone(NEW_YORK).probability_before(a), 0.28125)
        self.assertEqual(UTCDatetime(2019).probability_before(UTCDatetime(2019)), 0)
        self.assertEqual(a.probability_before(UTCDatetime(2020)), 1)
        self.assertRaises(TypeError, a.probability_before, 5)

    def test_abbreviation(self):
        self.assertEqual([LocalDatetime(2019, month, 1, zone=NEW_YORK).zone_abbreviation for month in (1, 7)], ["EST", "EDT"])
        self.assertEqual(LocalDatetime(2019, 7, 1, zone="Africa/Casablanca").zone_abbreviation, "+01")


class TestThreads(unittest.TestCase):
    def test_threads(self):
        def result(i):
            t = LocalDatetime(2019, i + 1, 2 * i + 3, 12, zone="Asia/Tokyo", precision=1, uncertainty=5)
            return str((t + TAIRelDatetime(hours=1)).to_zone(NEW_YORK)) + str(DateCoords(2019, i + 1, 5).to_julian())

        def work(i):
            for _ in range(2000):
                if result(i) != expected[i]:
                    wrong.append(i)
        expected, wrong = [result(i) for i in range(8)], []
        threads = [threading.Thread(target=work, args=(i,)) for i in range(8)]
        for thread in threads:
            thread.start()
        for thread in threads:
            thread.join()
        self.assertEqual(wrong, [])


if __name__ == "__main__":
    unittest.main()
