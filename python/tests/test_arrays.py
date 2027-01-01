"""Every operation on an array must give the same as the operation on each value, including the errors."""
import datetime as dt
import io
import os
import pickle
import random
import subprocess
import sys
import unittest
from pathlib import Path

if not any("site-packages" in path and (Path(path) / "ultimate_datetime").is_dir() for path in sys.path):
    sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

import ultimate_datetime as u  # noqa: E402
from ultimate_datetime import (DateRangeError, DatetimeError, LocalDatetime, RelCalCoords, RepeatedTimeError, SkippedTimeError,  # noqa: E402
                               TAIRelDatetime, UncertainFloat, UTCDatetime)

try:
    import numpy as np
except ImportError:
    if os.environ.get("ULTIMATE_DATETIME_NUMPY") == "required":
        raise
    raise unittest.SkipTest("NumPy is not installed")

from ultimate_datetime import _core, arrays  # noqa: E402
from ultimate_datetime.arrays import LocalDatetimeArray, RelCalCoordsArray, TAIRelDatetimeArray, UTCDatetimeArray  # noqa: E402

ZONES = ["America/New_York", "Europe/London", "Australia/Lord_Howe", "Asia/Kolkata", "UTC", "America/Argentina/ComodRivadavia"]
COMPARISONS = [name for name, _, _ in _core._COMPARISONS] + ["__eq__", "__ne__", "__lt__", "__le__", "__gt__", "__ge__"]
SCALARS = {UTCDatetimeArray: UTCDatetime, LocalDatetimeArray: LocalDatetime, TAIRelDatetimeArray: TAIRelDatetime,
           RelCalCoordsArray: RelCalCoords}
SEED = int(os.environ.get("SAME_ANSWERS_SEED", 1))


def fields(structure):
    return [fields(value) if hasattr(value, "_fields_") else value for value in (getattr(structure, f[0]) for f in structure._fields_)]


def plain(value):
    return (type(value), fields(value._c)) if hasattr(value, "_c") else value


def attempt(function, *args, **names):
    try:
        return function(*args, **names), None
    except (ArithmeticError, TypeError, ValueError) as error:
        return None, error


class ArrayTest(unittest.TestCase):
    def setUp(self):
        self.r = random.Random(SEED)

    def same(self, function, rows, scalar, columns=None):
        """Check function(*columns) against scalar(*row) for each row.  Returns the array of those that succeed."""
        columns = columns or (lambda rows: [list(column) for column in zip(*rows)])
        answers = [attempt(scalar, *row) for row in rows]
        bad = [i for i, (_, error) in enumerate(answers) if error]
        if bad:
            result, error = attempt(function, *columns(rows))
            self.assertIsNone(result)
            first = answers[bad[0]][1]
            self.assertIs(type(error), type(first), (error, first))
            if isinstance(first, DatetimeError):
                self.assertIn(rows[error.positions[0]], [rows[i] for i in bad])
                if set(error.positions) == set(bad):
                    self.assertTrue(str(error).endswith(str(first)), (error, first))
                    self.assertEqual(error.code, first.code)
            rows = [row for i, row in enumerate(rows) if i not in set(bad)]
        result = function(*columns(rows))
        self.assertEqual(len(result), len(rows))
        self.assertEqual([plain(value) for value in result], [plain(answer) for answer, error in answers if not error])
        return result

    def date_rows(self, count, spoil=0.0):
        r, rows = self.r, []
        for _ in range(count):
            year = r.choice([r.randint(1900, 2100), r.randint(1960, 1973), r.randint(-5000, 10000), r.randint(-13 * 10**9, 10**11 - 1), 0, 1582, 2016])
            row = [year, r.randint(1, 12), r.randint(1, 28), r.randint(0, 23), r.randint(0, 59), r.randint(0, 59), r.randint(0, 10**9 - 1),
                   r.randint(0, 10**9 - 1), r.choice([99, 99, -18, -9, 0, 1, 2, 3, 4, 5, 9]), r.choice([0, 0, 1, 5, 9]), r.randint(1, 2)]
            if r.random() < spoil:
                row[r.randrange(11)] = r.choice([-1, 99, 256, 2**31, 2**40, -2**62, 2**63 - 1, 31])
            rows.append(row)
        return rows

    @staticmethod
    def utc(cls):
        return lambda *a: cls(*a[:8], precision=a[8], uncertainty=a[9], future_adjust=a[10])

    @staticmethod
    def local(cls):
        return lambda *a: cls(*a[:8], precision=a[8], uncertainty=a[9], future_adjust=a[10], zone=a[11], occurrence=a[12], frame=a[13])

    def times(self, count):
        # Some of the years are before the Big Bang, so create more than are needed
        return self.same(self.utc(UTCDatetimeArray), self.date_rows(count * 2), self.utc(UTCDatetime))[:count]

    def local_times(self, count):
        utc, zones = self.times(count), [self.r.choice(ZONES) for _ in range(count)]
        return self.same(lambda a, zone: utc.from_values(a).to_zone(zone), list(zip(utc, zones)), lambda a, zone: a.to_zone(zone))

    def lengths(self, count):
        r = self.r
        rows = [[r.choice([0, 1, -1]) * r.randint(0, r.choice([2, 1000, 10**6])), *(r.randint(-10**5, 10**5) for _ in range(3)),
                 *(r.choice([0, r.randint(-10**18, 10**18)]) for _ in range(2)), r.choice([99, 99, 0, 3, -9]), r.randint(0, 9)]
                for _ in range(count)]
        rows += [[0] * 5 + [n, 99, 0] for n in (0, 1, -1, 10**18, -10**18, 10**9, -10**9)]
        return self.same(lambda *a: TAIRelDatetimeArray(*a[:6], precision=a[6], uncertainty=a[7]), rows,
                         lambda *a: TAIRelDatetime(*a[:6], precision=a[6], uncertainty=a[7]))


class TestCreate(ArrayTest):
    def test_utc(self):
        for spoil in (0, .02, .5):
            self.same(self.utc(UTCDatetimeArray), self.date_rows(400, spoil), self.utc(UTCDatetime))
        for wrong in ([2019, 13], [2019, 2, 30], [2**70], [-2**70], [10**11], [-14 * 10**9], [2019, 1, 1, 24], [2019, 1, 1, 0, 0, 60]):
            row = (wrong + [1, 1, 0, 0, 0, 0, 0][len(wrong) - 1:])[:8] + [99, 0, 1]
            self.same(self.utc(UTCDatetimeArray), [[2019, 1, 1, 0, 0, 0, 0, 0, 99, 0, 1], row], self.utc(UTCDatetime))

    def test_local(self):
        rows = [row + [self.r.choice(ZONES), self.r.choice([0, 1, 2]), self.r.choice([0, 1, 2, 2, 2])] for row in self.date_rows(1000)]
        for row in rows[::3]:
            row[:3] = self.r.choice([(2019, 11, 3), (2019, 3, 10), (2019, 10, 27)])
            row[3] = self.r.randint(0, 3)
        scalar = lambda *a: self.local(LocalDatetime)(*a[:12], a[12] or None, a[13])  # noqa: E731
        rows += [[2019, 11, 3, 1, 30, 0, 0, 0, 99, 0, 1, ZONES[0], occurrence, 2] for occurrence in (0, 1, 2)]
        times = self.same(self.local(LocalDatetimeArray), rows, scalar)
        self.assertEqual(times.occurrence.tolist(), [int(value.occurrence or 0) for value in times])
        self.assertIn(2, times.occurrence)
        for name in ("zone", "frame", "calendar", "daylight_saving_minutes"):
            self.assertEqual(getattr(times, name).tolist(), [getattr(value, name) for value in times])

    def test_errors(self):
        with self.assertRaises(SkippedTimeError) as caught:
            LocalDatetimeArray(2019, 3, [9, 10, 11, 10], 2, 30, zone="America/New_York")
        self.assertEqual(caught.exception.positions.tolist(), [1, 3])
        self.assertIn("Element 1 (and 1 more): The clocks went forward", str(caught.exception))
        with self.assertRaises(RepeatedTimeError):
            LocalDatetimeArray(2019, 11, 3, 1, 30, zone=["Europe/London", "America/New_York"])
        for zone in ("Nowhere", "\u00e9", "Z" * 50):
            with self.assertRaises(DatetimeError) as caught:
                LocalDatetimeArray(2019, zone=["UTC", zone])
            self.assertEqual(caught.exception.code, u.ErrorCode.ZONE)
            self.assertEqual(caught.exception.positions.tolist(), [1])
        for wrong in ([2019.0], ["2019"], [None], np.array(["2019-01-01"], "M8[D]")):
            self.assertRaises(TypeError, UTCDatetimeArray, wrong)
        for wrong in (5, [5], [None], b"UTC"):
            self.assertRaises(TypeError, lambda: LocalDatetimeArray(2019, zone=wrong))
        self.assertRaises(ValueError, UTCDatetimeArray, [2019, 2020], [1, 2, 3])

    def test_fractions(self):
        rows = [row[:3] + [self.r.random(), row[8], row[9]] for row in self.date_rows(300)]
        self.same(lambda *a: UTCDatetimeArray.from_day_fraction(*a[:4], precision=a[4], uncertainty=a[5]), rows,
                  lambda *a: UTCDatetime.from_day_fraction(*a[:4], precision=a[4], uncertainty=a[5]))
        rows = [row[:5] + [self.r.random() * 60] for row in self.date_rows(300)]
        self.same(UTCDatetimeArray.from_second_fraction, rows, UTCDatetime.from_second_fraction)
        rows = [[self.r.uniform(-1, 1) * 10**self.r.randint(-15, 15)] for _ in range(300)] + [[0.0], [-0.0]]
        self.same(TAIRelDatetimeArray.from_seconds, rows, TAIRelDatetime.from_seconds)
        self.same(TAIRelDatetimeArray.from_days, rows, TAIRelDatetime.from_days)
        with self.assertRaises(DatetimeError) as caught:
            TAIRelDatetimeArray.from_seconds([1, np.nan, np.inf])
        self.assertEqual(caught.exception.positions.tolist(), [1, 2])

    def test_shapes_and_types(self):
        a = UTCDatetimeArray(np.arange(2000, 2003, dtype=np.uint16)[:, None], np.array([1, 7], np.int8))
        self.assertEqual((a.shape, a.size, len(a)), ((3, 2), 6, 3))
        self.assertEqual(a[2, 1], UTCDatetime(2002, 7))
        self.assertEqual(a.month.tolist(), [[1, 7]] * 3)
        self.assertTrue((a.reshape(-1)[::2] == UTCDatetimeArray([2000, 2001, 2002])).all())
        self.assertEqual((a - a[:, :1]).shape, (3, 2))
        self.assertEqual(a.to_zone(np.array(ZONES[:2])).zone.tolist(), [ZONES[:2]] * 3)
        self.assertEqual(len(UTCDatetimeArray(2019)), 1)
        backwards = np.arange(2000, 2010, dtype=">i8")[::-2]
        self.assertEqual(UTCDatetimeArray(backwards).year.tolist(), backwards.tolist())
        self.assertEqual(UTCDatetimeArray(np.array([2019], np.uint64)).year.tolist(), [2019])
        self.assertRaises(DateRangeError, UTCDatetimeArray, np.array([2**64 - 1], np.uint64))
        self.assertGreater((a.month * 1000).max(), 255)

    def test_empty(self):
        a = UTCDatetimeArray([])
        self.assertEqual((len(a), a.year.tolist(), list(a)), (0, [], []))
        for b in (a + TAIRelDatetime(days=1), a.to_zone("UTC"), a.to_zone("UTC").to_utc(), a - a, a == a, a.argsort(), a.to_zone("UTC").zone,
                  a.to_datetime64(), a.to_strings(), UTCDatetimeArray.from_datetime64(a.to_datetime64()), (a - a) * 2.0, (a - a) == (a - a),
                  UTCDatetimeArray.from_values([]), a + RelCalCoordsArray(months=[])):
            self.assertEqual(len(b), 0)
        self.assertIn("of 0", repr(a))

    def test_threads(self):
        """Large arrays are divided between threads"""
        count = 50001
        old, days = arrays._THREADS, np.arange(count)
        try:
            arrays._THREADS = 5
            many = LocalDatetimeArray(1950, zone="Europe/London") + TAIRelDatetimeArray(days, hours=5)
            hours, order = many.hour, many[::-1].argsort()
            with self.assertRaises(DatetimeError) as caught:
                UTCDatetimeArray(2019, 1, np.where(days % 20000 == 19999, 32, 1))
            arrays._THREADS = 1
            one = LocalDatetimeArray(1950, zone="Europe/London") + TAIRelDatetimeArray(days, hours=5)
        finally:
            arrays._THREADS = old
        self.assertEqual(caught.exception.positions.tolist(), [19999, 39999])
        self.assertTrue((many == one).all() and (hours == one.hour).all())
        self.assertEqual(many.data["tai"].tobytes(), one.data["tai"].tobytes())
        self.assertEqual(order.tolist(), days[::-1].tolist())
        for i in range(0, count, 5003):
            self.assertEqual(many[i], LocalDatetime(1950, zone="Europe/London") + TAIRelDatetime(days=i, hours=5))


class TestOperations(ArrayTest):
    def test_fields(self):
        for times in (self.times(500), self.local_times(500)):
            for name in "year month day hour minute second nanosecond attosecond precision uncertainty".split():
                self.assertEqual(getattr(times, name).tolist(), [getattr(value, name) for value in times], name)
                self.assertEqual(getattr(times, name).dtype, np.int64)
            self.assertEqual(times.uncertainty_seconds().tolist(), [value.uncertainty_seconds() for value in times])
            self.assertEqual(times.to_strings().tolist(), [str(value) for value in times])

    def test_convert(self):
        utc, local = self.times(300), self.local_times(300)
        self.same(lambda a: local.from_values(a).to_utc(), [[a] for a in local], lambda a: a.to_utc())
        for times in (utc, local):
            zones = [self.r.choice(ZONES) for _ in times]
            frames = [self.r.randint(0, 2) for _ in times]
            self.same(lambda a, z, f: type(times).from_values(a).to_zone(z, frame=f), list(zip(times, zones, frames)),
                      lambda a, z, f: a.to_zone(z, frame=f))
            self.same(lambda a: type(times).from_values(a).adjust(), [[a] for a in times], lambda a: a.adjust())
        standard = local.to_zone("Europe/London", frame=1)
        self.same(lambda a: local.from_values(a).to_zone("Europe/Paris"), [[a] for a in standard], lambda a: a.to_zone("Europe/Paris"))

    def test_arithmetic(self):
        r, rows = self.r, []
        for _ in range(300):
            sign = r.choice([1, -1])
            rows.append([sign * r.choice([0, r.randint(0, n)]) for n in (3000, 40, 100, 100, 100, 10**5, 10**12, 10**18)] + [r.randint(0, 2)])
        periods = self.same(lambda *a: RelCalCoordsArray(*a[:8], end_of_month=a[8]), rows, lambda *a: RelCalCoords(*a[:8], end_of_month=a[8]))
        self.same(lambda a: -RelCalCoordsArray.from_values(a), [[a] for a in periods], lambda a: -a)
        lengths = self.lengths(293)
        add, subtract = (lambda a, b: a + b), (lambda a, b: a - b)
        for times in (self.times(300), self.local_times(300)):
            for others in (lengths, periods):
                pairs = list(zip(times, others))
                cls, other = type(times), type(others)
                self.same(lambda a, b: cls.from_values(a) + other.from_values(b), pairs, add)
                self.same(lambda a, b: other.from_values(b) + cls.from_values(a), pairs, add)
                self.same(lambda a, b: cls.from_values(a) - other.from_values(b), pairs, subtract)
                # One value with an array, on either side
                one, period = times[0], others[0]
                self.same(lambda b: one + other.from_values(b), [[b] for b in others], lambda b: one + b)
                self.same(lambda b: one - other.from_values(b), [[b] for b in others], lambda b: one - b)
                self.same(lambda a: cls.from_values(a) + period, [[a] for a in times], lambda a: a + period)
                self.same(lambda a: period + cls.from_values(a), [[a] for a in times], lambda a: a + period)
            others = self.local_times(300)
            for x, y in ((times, others), (others, times)):
                self.same(lambda a, b: type(x).from_values(a) - type(y).from_values(b), list(zip(x, y)), subtract)
            self.same(lambda b: one - type(times).from_values(b), [[b] for b in times], lambda b: one - b)

    def test_lengths(self):
        a, r, cls = self.lengths(300), self.r, TAIRelDatetimeArray
        b = cls.from_values(r.sample(list(a), len(a)))
        pairs = list(zip(a, b)) + list(zip(a, a))
        self.same(lambda x, y: cls.from_values(x) + cls.from_values(y), pairs, lambda x, y: x + y)
        self.same(lambda x, y: cls.from_values(x) - cls.from_values(y), pairs, lambda x, y: x - y)
        for name in ("__eq__", "__ne__", "__lt__", "__le__", "__gt__", "__ge__"):
            self.same(lambda x, y: getattr(cls.from_values(x), name)(cls.from_values(y)), pairs, lambda x, y: getattr(x, name)(y))
        ones = [[x] for x in a]
        self.same(lambda x: -cls.from_values(x), ones, lambda x: -x)
        self.same(lambda x: abs(cls.from_values(x)), ones, abs)
        self.same(lambda x: a[3] - cls.from_values(x), ones, lambda x: a[3] - x)
        self.assertEqual(a.total_seconds().tolist(), [x.total_seconds() for x in a])
        self.assertEqual(a.uncertainty_seconds().tolist(), [x.uncertainty_seconds() for x in a])
        for numbers in ([r.randint(-1000, 1000) for _ in a], [r.choice([0.0, 2.0, r.uniform(-5, 5)]) for _ in a]):
            rows = list(zip(a, numbers))
            self.same(lambda x, y: cls.from_values(x) * np.array(y), rows, lambda x, y: x * y)
            self.same(lambda x, y: np.array(y) * cls.from_values(x), rows, lambda x, y: y * x)
            rows = [row for row in rows if row[1]]
            self.same(lambda x, y: cls.from_values(x) / np.array(y), rows, lambda x, y: x / y)
        for number in (3, 2.5, UncertainFloat(2.5, precision=.1, uncertainty=1), np.float64(1.5), np.int32(7)):
            single = number.item() if isinstance(number, np.generic) else number
            for f in (lambda x, y: x * y, lambda x, y: y * x, lambda x, y: x / y):
                self.same(lambda x: f(cls.from_values(x), number), ones, lambda x: f(x, single))
        self.assertRaises(ZeroDivisionError, lambda: a / np.arange(len(a)))
        self.assertRaises(OverflowError, lambda: a * 2**31)
        self.assertRaises(DateRangeError, TAIRelDatetimeArray, [2**60])
        self.assertRaises(DateRangeError, TAIRelDatetimeArray, 0, 0, 0, 0, 0, [2**64])
        self.assertRaises(TypeError, lambda: a / a)

    def test_comparisons(self):
        utc, local = self.times(400), self.local_times(400)
        near = [value + TAIRelDatetime(0, 0, 0, self.r.randint(-1, 1)) for value in local]
        pairs = list(zip(utc, local)) + list(zip(local, near)) + list(zip(utc, utc))
        for name in COMPARISONS:
            for x, y in ((0, 1), (1, 0)):
                part = [tuple(v.to_utc() if isinstance(v, LocalDatetime) else v for v in (p[x], p[y])) for p in pairs]
                a, b = (UTCDatetimeArray.from_values(side) for side in zip(*part))
                self.assertEqual(getattr(a, name)(b).tolist(), [getattr(p, name)(q) for p, q in part], name)
            self.assertEqual(getattr(local, name)(utc).tolist(), [getattr(p, name)(q) for p, q in zip(local, utc)], name)
            self.assertEqual(getattr(utc, name)(local[7]).tolist(), [getattr(p, name)(local[7]) for p in utc], name)
        self.assertEqual((utc[5] < utc).tolist(), [utc[5] < value for value in utc])
        self.assertEqual((utc[5] == utc).tolist(), [utc[5] == value for value in utc])

    def test_calendar_difference(self):
        utc, local = self.times(200), self.local_times(200)
        for a, b in ((utc, utc[::-1]), (local, local[::-1]), (utc, local), (local, utc)):
            self.assertEqual(list(a.calendar_difference(b)), [x.calendar_difference(y) for x, y in zip(a, b)])
        self.assertEqual(list(utc.calendar_difference(local[3])), [x.calendar_difference(local[3]) for x in utc])
        with self.assertRaises(TypeError):
            utc.calendar_difference(1)

    def test_sort(self):
        start = [UTCDatetime(1961, 7, 31, 23, 59, 59), UTCDatetime(1968, 1, 31, 23, 59, 59), UTCDatetime(2016, 12, 31, 23, 59, 59)]
        values = [self.r.choice(start) + TAIRelDatetime(nanoseconds=self.r.randint(0, 2 * 10**9)) for _ in range(800)]
        values += list(self.times(800))
        self.r.shuffle(values)
        expected = [value.tai for value in sorted(values, key=lambda value: value.sort_key)]
        times = UTCDatetimeArray.from_values(values)
        self.assertEqual([value.tai for value in times[times.argsort()]], expected)
        times = times.to_zone("Asia/Tokyo")
        self.assertEqual([value.tai for value in times[times.argsort()].to_utc()], expected)

    def test_wrong_types(self):
        a, length, period = UTCDatetimeArray([2019]), TAIRelDatetimeArray([1]), RelCalCoordsArray(months=[1])
        for wrong in (lambda: a + a, lambda: a + 1, lambda: length - a, lambda: a * 2, lambda: a < 1, lambda: length < 1, lambda: a < length,
                      lambda: a.can_equal(1), lambda: length + period, lambda: length * "2", lambda: length * length, lambda: a + np.arange(1),
                      lambda: np.arange(1) + a, lambda: length * True, lambda: hash(a), lambda: period - a, lambda: a - 1):
            self.assertRaises(TypeError, wrong)
        self.assertRaises(TypeError, UTCDatetimeArray.from_values, [UTCDatetime(2019), 1])
        self.assertRaises(TypeError, UTCDatetimeArray.from_data, length.data)


class TestNumPy(ArrayTest):
    def test_datetime64(self):
        for unit, low, high in (("Y", 1583, 9999), ("M", 1583, 9999), ("D", 1583, 9999), ("h", 1583, 9999), ("s", 1583, 9999), ("ms", 1583, 9999),
                                ("us", 1583, 9999), ("ns", 1678, 2261)):
            limits = [np.datetime64(str(y), unit).astype(np.int64) for y in (low, high)]
            values = np.array([self.r.randint(*map(int, limits)) for _ in range(300)]).astype("M8[%s]" % unit)
            times = UTCDatetimeArray.from_datetime64(values)
            exact = [v.item() for v in values.astype("M8[us]")]
            self.assertEqual([[t.year, t.month, t.day, t.hour, t.minute, t.second, t.nanosecond // 1000] for t in times],
                             [[t.year, t.month, t.day, t.hour, t.minute, t.second, t.microsecond] for t in exact])
            if unit not in ("Y", "M"):
                self.assertTrue((times.to_datetime64(unit) == values).all(), unit)
            local = LocalDatetimeArray.from_datetime64(values, zone="Asia/Kolkata")
            self.assertEqual(local.hour.tolist(), times.hour.tolist())
            self.assertTrue((local.to_datetime64("us") == values.astype("M8[us]")).all())
        for unit in ("ps", "fs", "as"):
            values = np.array([self.r.randint(-2**62, 2**62) for _ in range(300)]).astype("M8[%s]" % unit)
            times = UTCDatetimeArray.from_datetime64(values)
            self.assertTrue((times.to_datetime64(unit) == values).all(), unit)
        self.assertEqual(UTCDatetimeArray.from_datetime64(np.array([3], "M8[15m]"))[0], UTCDatetime(1970, 1, 1, 0, 45))
        self.assertEqual(UTCDatetimeArray.from_datetime64([np.datetime64(10**9, "Y")]).year.tolist(), [1000001970])

    def test_datetime64_errors(self):
        def positions(kind, function):
            with self.assertRaises(kind) as caught:
                function()
            return caught.exception.positions.tolist()
        create = UTCDatetimeArray.from_datetime64
        self.assertEqual(positions(DatetimeError, lambda: create(np.array(["2019-01-01", "NaT"], "M8[s]"))), [1])
        self.assertEqual(positions(DatetimeError, lambda: create(np.array(["1582-10-15", "1582-10-14"], "M8[D]"))), [1])
        self.assertEqual(positions(DateRangeError, lambda: create(np.array([0, 2**62], "M8[Y]"))), [1])
        self.assertEqual(positions(DateRangeError, lambda: create(np.array([0, 2**62], "M8[h]"))), [1])
        self.assertEqual(positions(DateRangeError, lambda: create(np.array([0, 10**11], "M8[Y]"))), [1])
        self.assertEqual(positions(DateRangeError, lambda: UTCDatetimeArray([2019, 2300, 1600]).to_datetime64("ns")), [1, 2])
        self.assertEqual(positions(DatetimeError, lambda: UTCDatetimeArray([2019, 1500]).to_datetime64()), [1])
        self.assertEqual(positions(DatetimeError, lambda: UTCDatetimeArray([2015, 2016], 12, 31, 23, 59, [59, 60]).to_datetime64()), [1])
        self.assertRaises(ValueError, UTCDatetimeArray(2019).to_datetime64, "Y")
        self.assertRaises(TypeError, create, ["2019-01-01"])
        self.assertRaises(DatetimeError, TAIRelDatetimeArray.from_timedelta64, np.array([1], "m8[M]"))
        with self.assertRaises(SkippedTimeError):
            LocalDatetimeArray.from_datetime64(np.array(["2019-03-10T02:30"], "M8[m]"), zone="America/New_York")

    def test_wall_clock(self):
        times = UTCDatetimeArray(2019, [1, 7], 1, 12).to_zone("America/New_York")
        wall = np.array(["2019-01-01T07", "2019-07-01T08"], "M8[us]")
        for same in (times, times.to_zone("America/New_York", frame=0), UTCDatetimeArray(2019, [1, 7], 1, 12).to_zone("America/New_York", calendar=1)):
            self.assertEqual(same.to_datetime64().tolist(), wall.tolist())

    def test_timedelta64(self):
        for unit in ("W", "D", "h", "m", "s", "ms", "us", "ns", "ps", "fs", "as"):
            limit = {"W": 10**5, "D": 10**6, "h": 10**7, "m": 10**9}.get(unit, 2**62 if len(unit) == 2 else 10**12)
            values = np.array([self.r.randint(-limit, limit) for _ in range(300)] + [0, 1, -1]).astype("m8[%s]" % unit)
            lengths = TAIRelDatetimeArray.from_timedelta64(values)
            self.assertTrue((lengths.to_timedelta64(unit) == values).all(), unit)
        some = TAIRelDatetimeArray.from_timedelta64(np.array([-1, 90061000001], "m8[us]"))
        self.assertEqual(list(some), [TAIRelDatetime.from_timedelta(dt.timedelta(microseconds=n)) for n in (-1, 90061000001)])
        self.assertEqual(TAIRelDatetimeArray(0, 0, 0, 0, [-1500, 1500]).to_timedelta64("us").astype(int).tolist(), [-1, 1])
        self.assertRaises(DateRangeError, TAIRelDatetimeArray(10**9).to_timedelta64, "ns")

    def test_save(self):
        for a in (self.times(50), self.local_times(50), self.lengths(50), RelCalCoordsArray(months=range(5))):
            file = io.BytesIO()
            np.save(file, a.data)
            file.seek(0)
            for b in (pickle.loads(pickle.dumps(a)), type(a).from_data(np.load(file)), type(a).from_values(a), a.reshape(1, -1)[0]):
                self.assertIs(type(b), type(a))
                self.assertEqual([plain(v) for v in b], [plain(v) for v in a])
        both = UTCDatetimeArray.from_data(np.concatenate([UTCDatetimeArray([1]).data, UTCDatetimeArray([2, 3]).data]))
        self.assertEqual(both.year.tolist(), [1, 2, 3])
        bad = both.data.copy()
        bad["taiInit"][1] = 8
        self.assertRaises(DatetimeError, UTCDatetimeArray.from_data, bad)

    def test_not_changed(self):
        a = UTCDatetimeArray([2019, 2020])
        for change in (lambda: setattr(a, "data", 1), lambda: delattr(a, "data"), lambda: a.data.__setitem__(0, a.data[1]),
                       lambda: a[:1].data.__setitem__(0, a.data[1]), lambda: a.__setitem__(0, a[1])):
            self.assertRaises((AttributeError, ValueError, TypeError), change)

    def test_select(self):
        a = UTCDatetimeArray(range(2000, 2010))
        self.assertEqual(a[a > UTCDatetime(2007)].year.tolist(), [2008, 2009])
        self.assertEqual(a[[3, 1]].year.tolist(), [2003, 2001])
        self.assertEqual((type(a[-1]), a[-1].year), (UTCDatetime, 2009))
        self.assertRaises(IndexError, lambda: a[10])
        self.assertIn("...", repr(a))

    def test_optional(self):
        """The rest of the package does not import NumPy"""
        code = "import sys; sys.path[:] = %r; import ultimate_datetime; print('numpy' in sys.modules)" % sys.path
        self.assertEqual(subprocess.check_output([sys.executable, "-c", code]).split(), [b"False"])


if __name__ == "__main__":
    unittest.main()
