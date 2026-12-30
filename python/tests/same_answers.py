"""Print the results of many random operations.  test_implementations.py checks that the compiled extension and ctypes
print the same.  The arguments include wrong ones, for which the errors must be the same too."""
import copy
import pickle
import random
import sys
from pathlib import Path

if not any("site-packages" in path and (Path(path) / "ultimate_datetime").is_dir() for path in sys.path):
    sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

import ultimate_datetime as u  # noqa: E402
from ultimate_datetime import (CalCoords, DateCoords, LocalDatetime, RelCalCoords, TAIRelDatetime, UTCDatetime)  # noqa: E402

COMPARISONS = """must_equal may_not_equal is_equal_midpoint is_not_equal_midpoint can_equal cannot_equal is_equal_range
is_not_equal_range must_be_greater may_be_less_or_equal is_greater_midpoint is_less_or_equal_midpoint can_be_greater
must_be_less_or_equal must_be_less may_be_greater_or_equal is_less_midpoint is_greater_or_equal_midpoint can_be_less
must_be_greater_or_equal __eq__ __ne__ __lt__ __le__ __gt__ __ge__""".split()
ZONES = ["America/New_York", "Europe/London", "Australia/Lord_Howe", "Asia/Kolkata", "UTC", "Etc/UTC", "Europe/Paris"]
WRONG = [None, True, False, 1.0, 2.5, "1", -1, 0, 99, 255, 256, 2**31, 2**32, 2**63, 2**64, -2**70, 10**11 + 1, float("nan"),
         float("inf"), b"x", "", "Nowhere", "Europe/Par\0is", "Z" * 40, "\u00e9", (), [], u.UTCDatetime, u.Weekday(1)]


class SubUTC(UTCDatetime):
    """Results of arithmetic on a subclass must have the same class in both versions"""


class SubRel(TAIRelDatetime):
    pass


def fields(structure):
    """The fields of a C structure.  The padding between them is not set, so differs."""
    return [fields(value) if hasattr(value, "_fields_") else value for value in (getattr(structure, f[0]) for f in structure._fields_)]


def show(value):
    if isinstance(value, tuple):
        return "(%s)" % ", ".join(map(show, value))
    data = fields(value._c) if hasattr(value, "_c") else ""
    return "%s %r %s" % (type(value).__name__, value, data)


def attempt(function, *args, **names):
    try:
        return function(*args, **names), None
    except Exception as error:  # The type and text of any error are part of the answer
        return None, "%s: %s" % (type(error).__name__, error)


def main(count, seed):
    r = random.Random(seed)
    values = []

    def show_call(label, function, *args, **names):
        result, error = attempt(function, *args, **names)
        print(label, error if error else ascii(show(result)))
        return result

    def year():
        return r.choice([r.randint(1900, 2100), r.randint(1960, 2030), r.randint(-5000, 10000), r.randint(-13 * 10**9, 10**11), 0, 1582,
                         1972, 2016])

    def date_arguments(names):
        args = [year(), r.randint(1, 12), r.choice([r.randint(1, 28), r.randint(28, 31)]), r.randint(0, 23), r.randint(0, 59),
                r.choice([r.randint(0, 59), 60]), r.randint(0, 10**9 - 1), r.randint(0, 10**9 - 1)][:r.randint(1, 8)]
        all_names = ["year", "month", "day", "hour", "minute", "second", "nanosecond", "attosecond"]
        keep = r.randint(0, len(args)) if r.random() < .3 else len(args)
        names.update(zip(all_names[keep:len(args)], args[keep:]))
        return args[:keep]

    def precision(names):
        if r.random() < .5:
            names["precision"] = r.choice([-18, -9, -3, 0, 1, 2, 3, 4, 5, 6, 9, 15, 98, 99, r.randint(-20, 100)])
        if r.random() < .4:
            names["uncertainty"] = r.choice([0, 1, 5, 50, 99, -1, -99, r.randint(-101, 101)])

    def spoil(args, names):
        if r.random() < .12:
            wrong = r.choice(WRONG)
            if args and r.random() < .5:
                args[r.randrange(len(args))] = wrong
            else:
                names[r.choice(["year", "zone", "precision", "calendar", "occurrence", "frame", "future_adjust", "hours", "end_of_month",
                                "days", "nonsense", "uncertainty"])] = wrong
        if r.random() < .02:
            args.extend([1] * 9)

    for i in range(count):
        names = {}
        kind = r.randrange(7)
        if kind < 4:
            args = date_arguments(names)
            if r.random() < .15:
                names["calendar"] = r.choice([0, 1, 2, 3, 10, 2299161, 41000228, 41000229])
        else:
            limit = r.choice([3, 100, 10**6, 10**10])
            args = [r.choice([1, 1, 1, -1]) * r.randint(0, limit) if r.random() < .6 else 0 for _ in range(r.randint(0, 6 if kind < 6 else 8))]
            if r.random() < .4:
                sign = r.choice([1, -1])
                args = [abs(a) * sign for a in args]
        if kind in (0, 1, 4, 5, 6):
            precision(names)
        if kind < 2 and r.random() < .3:
            names["future_adjust"] = r.randint(0, 3)
        if kind == 1:
            names["zone"] = r.choice(ZONES)
            if r.random() < .3:
                names["occurrence"] = r.choice([None, 0, 1, 2, 3])
            if r.random() < .2:
                names["frame"] = r.randint(0, 3)
        if kind == 6 and r.random() < .5:
            names["end_of_month"] = r.randint(0, 3)
        spoil(args, names)
        cls = [r.choice([UTCDatetime, UTCDatetime, SubUTC]), LocalDatetime, DateCoords, CalCoords, TAIRelDatetime,
               r.choice([TAIRelDatetime, SubRel]), RelCalCoords][kind]
        value = show_call("%d new" % i, cls, *args, **names)
        if value is not None:
            values.append(value)
            values = values[-60:]
            print(ascii(str(value)), fields(value._c))
            for name in ("year", "month", "day", "hour", "minute", "second", "nanosecond", "attosecond", "precision", "uncertainty", "zone"):
                if hasattr(type(value), name):
                    show_call(name, getattr, value, name)
            same = pickle.loads(pickle.dumps(value))
            print(type(same) is type(value), same.to_bytes() == value.to_bytes(), copy.copy(value).to_bytes() == value.to_bytes(),
                  same == value, attempt(lambda: hash(same) == hash(value)))
        if not values:
            continue
        for _ in range(3):
            a = r.choice(values)
            b = r.choice(values) if r.random() < .95 else r.choice(WRONG)
            if r.random() < .3:
                b = r.choice([v for v in values if type(v) is type(a)])
            show_call("+", lambda: a + b)
            show_call("-", lambda: a - b)
            show_call("reversed", lambda: b + a)
            for symbol, f in (("==", lambda: a == b), ("!=", lambda: a != b), ("<", lambda: a < b), ("<=", lambda: a <= b), (">", lambda: a > b),
                              (">=", lambda: a >= b)):
                show_call(symbol, f)
            name = r.choice(COMPARISONS)
            if hasattr(a, name):
                show_call(name, getattr(a, name), b)
            if attempt(lambda: a == b)[0] is True:
                print("hash", attempt(lambda: hash(a) == hash(b)))
            factor = r.choice([r.randint(-5, 5), r.uniform(-3, 3), 2**31, 0.0] + WRONG)
            show_call("*", lambda: a * factor)
            show_call("reversed *", lambda: factor * a)
            show_call("negative", lambda: -a)
            show_call("to_zone", lambda: a.to_zone(r.choice(ZONES + WRONG)) if hasattr(a, "to_zone") else None)
            show_call("to_utc", lambda: a.to_utc() if hasattr(a, "to_utc") else None)
            show_call("seconds", lambda: a.total_seconds() if hasattr(a, "total_seconds") else None)
            show_call("set", setattr, a, "hour", 1)


if __name__ == "__main__":
    main(int(sys.argv[1]), int(sys.argv[2]))
    print("implementation:", u.implementation, file=sys.stderr)
