"""Compare uncertain numbers, and the 20 comparisons, with exact ranges"""
import operator
import random
from fractions import Fraction

import ultimate_datetime as ud

from common import counts, differs, finish

rnd = random.Random(3)
OPERATIONS = {"+": operator.add, "-": operator.sub, "*": operator.mul, "/": operator.truediv}


def number():
    if rnd.random() < 0.15:
        return ud.UncertainFloat(rnd.randrange(-1000, 1000))
    precision, size = 10.0 ** rnd.randrange(-6, 4), 10 ** rnd.randrange(1, 8)
    return ud.UncertainFloat(rnd.randrange(-size, size) * precision, precision=precision, uncertainty=rnd.randrange(1, 60))


def limits(x):
    error = Fraction(x.precision) * Fraction(x.uncertainty)
    return Fraction(x.value) - error, Fraction(x.value) + error


for _ in range(120000):
    a, b, sign = number(), number(), rnd.choice("+-*/")
    low, high = limits(b)
    if sign == "/" and low <= 0 <= high:
        continue
    counts[sign] += 1
    f = OPERATIONS[sign]
    result, exact = f(a, b), f(Fraction(a.value), Fraction(b.value))
    corners = [f(x, y) for x in limits(a) for y in (low, high)]
    # A value is rounded to its precision, and a float has 16 digits
    slack = Fraction(result.precision) / 2 + max(abs(Fraction(x)) for x in (a.value, b.value, exact)) * Fraction(3, 10**15)
    if abs(Fraction(result.value) - exact) > slack:
        differs("value", a, sign, b, result)
    size = (max(corners) - min(corners)) / 2
    error = Fraction(result.precision) * Fraction(result.uncertainty)
    if sign in "+-":
        if limits(result)[0] > min(corners) + slack or limits(result)[1] < max(corners) - slack:
            differs("range too small", a, sign, b, result)
    elif all(x.value and abs(x.error / x.value) < 0.01 for x in (a, b)) and size and not 0.99 < error / size < 1.01:
        # The uncertainty of a product or quotient is only an estimate if the uncertainties are large
        differs("uncertainty", a, sign, b, result)


def answers(a, b):
    """What the names of the comparisons mean, for two ranges"""
    (a0, a1), (b0, b1) = a, b
    middle_a, middle_b = a0 + a1, b0 + b1
    yes = {"must_equal": a0 == a1 == b0 == b1, "can_equal": a0 <= b1 and b0 <= a1, "is_equal_midpoint": middle_a == middle_b,
           "is_equal_range": a == b, "must_be_greater": a0 > b1, "can_be_greater": a1 > b0,
           "is_greater_midpoint": middle_a > middle_b, "must_be_less": a1 < b0, "can_be_less": a0 < b1,
           "is_less_midpoint": middle_a < middle_b}
    opposites = {"must_equal": "may_not_equal", "can_equal": "cannot_equal", "is_equal_midpoint": "is_not_equal_midpoint",
                 "is_equal_range": "is_not_equal_range", "must_be_greater": "may_be_less_or_equal",
                 "can_be_greater": "must_be_less_or_equal", "is_greater_midpoint": "is_less_or_equal_midpoint",
                 "must_be_less": "may_be_greater_or_equal", "can_be_less": "must_be_greater_or_equal",
                 "is_less_midpoint": "is_greater_or_equal_midpoint"}
    return {**yes, **{opposites[name]: not value for name, value in yes.items()}}


def time():
    precision = rnd.choice([99, 0, 1, 2, 3])
    t = ud.UTCDatetime(2020, 1, rnd.randrange(1, 4), rnd.randrange(3) * 6, rnd.randrange(2), rnd.randrange(3),
                       precision=precision, uncertainty=0 if precision == 99 else rnd.randrange(4))
    error = round(t.uncertainty_seconds() * 10) * 10**17
    return t, (t.tai - error, t.tai + error)


def small():
    x = ud.UncertainFloat(float(rnd.randrange(-3, 4)), precision=1.0, uncertainty=rnd.randrange(3))
    return x, limits(x)


for _ in range(20000):
    for kind in (time, small):
        (a, range_a), (b, range_b) = kind(), kind()
        for name, want in answers(range_a, range_b).items():
            counts["comparisons"] += 1
            if bool(getattr(a, name)(b)) != want:
                differs(name, a, b, want)
finish("Uncertain numbers and comparisons")
