"""Compare whole units, such as "2019-07-23 to the day", in PostgreSQL with the ultimate_datetime Python package, for random values.

    python check_whole_units.py [number] [seed] [arguments for psql, such as -p 5433 -U postgres]

It uses a temporary schema.  The extension must be installed, but does not need to be created in the database."""
import ctypes
import os
import random
import subprocess
import sys

# On Linux, this folder can have ultimate_datetime.so, which is the PostgreSQL extension and not the Python package
sys.path.pop(0)

from ultimate_datetime import DatetimeError, LocalDatetime, TAIRelDatetime, UTCDatetime, _native

E18 = 10 ** 18
number = int(sys.argv[1]) if len(sys.argv) > 1 else 5000
random.seed(int(sys.argv[2]) if len(sys.argv) > 2 else 1)
COMPARISONS = """must_equal may_not_equal is_equal_midpoint is_not_equal_midpoint can_equal cannot_equal is_equal_range is_not_equal_range
must_be_greater may_be_less_or_equal is_greater_midpoint is_less_or_equal_midpoint can_be_greater must_be_less_or_equal must_be_less
may_be_greater_or_equal is_less_midpoint is_greater_or_equal_midpoint can_be_less must_be_greater_or_equal""".split()
ZONES = ["America/New_York", "Europe/London", "Australia/Lord_Howe", "America/Havana", "Asia/Beirut", "Asia/Tokyo", "Etc/UTC"]
UNITS = {-3: "0.001 second", -1: "0.1 second", 0: "second", 1: "minute", 2: "hour", 3: "day", 4: "month", 5: "year"}


class Range(ctypes.Structure):
    _fields_ = [("minimum", _native.Ticks), ("maximum", _native.Ticks)]


_native.udt.rangeOfUTCDatetime.restype = _native.loc.rangeOfLocalDatetime.restype = Range
_native.udt.rangeOfUTCDatetime.argtypes, _native.loc.rangeOfLocalDatetime.argtypes = [_native.UTC], [_native.Local]


def limits(t):
    """The earliest and latest TAI that a time can be"""
    found = (_native.udt.rangeOfUTCDatetime if isinstance(t, UTCDatetime) else _native.loc.rangeOfLocalDatetime)(t._c)
    return [ticks.seconds * E18 + ticks.attoseconds for ticks in (found.minimum, found.maximum)]


def random_time(year, month, day):
    """A time and its text, with a whole unit, hours of uncertainty, or exact"""
    while True:
        fields = [year, month, day, random.randint(0, 23), random.randint(0, 59), random.randint(0, 59), random.randint(0, 999) * 10 ** 6]
        text = "%04d-%02d-%02d %02d:%02d:%02d.%09d" % tuple(fields)
        zone, kind = random.choice(ZONES), random.random()
        if kind < 0.7:
            precision, uncertainty = random.choice(list(UNITS)), 0
            suffix = " to the " + UNITS[precision]
        elif kind < 0.85:
            fields[4:] = [0, 0, 0]  # The library cuts a new value to its precision
            text = text[:13] + ":00"
            precision, uncertainty = 2, random.randint(1, 23)
            suffix = " +/- %d hours" % uncertainty
        else:
            precision, uncertainty, suffix = 99, 0, ""
        try:
            t = LocalDatetime(*fields, zone=zone, precision=precision, uncertainty=uncertainty)
            if t.occurrence is not None:
                continue  # Its text would need an offset
            if kind < 0.7:
                # PostgreSQL does not cut a time to its precision, so write the start of the unit
                text = "%04d-%02d-%02d %02d:%02d:%02d.%09d" % (t.year, t.month, t.day, t.hour, t.minute, t.second, t.nanosecond)
            return t, text + " " + zone + suffix
        except DatetimeError:
            day = random.randint(1, 28)  # The clocks skipped or repeated it


rows, expected = [], []
while len(rows) < number:
    date = random.choice([1960, 1968, random.randint(1900, 2040), random.randint(1975, 2040)]), random.randint(1, 12), random.randint(1, 28)
    near = date if random.random() < 0.6 else (date[0], date[1], random.randint(1, 28))
    (a, a_text), (b, b_text) = random_time(*date), random_time(*near)
    length = random.choice([0, 86400, 3600, 86400 * random.randint(-40, 40), random.randint(-10 ** 7, 10 ** 7)])
    total = a + TAIRelDatetime(seconds=length)
    difference = a - b
    rows.append("\t".join((a_text, b_text, str(length))))
    utc = a.to_utc()
    expected.append([str(x) for x in limits(a) + limits(utc) + limits(total)] + ["t" if getattr(a, name)(b) else "f" for name in COMPARISONS] +
                    ["t" if getattr(utc, name)(b.to_utc()) else "f" for name in COMPARISONS] + ["t"] * 3)
count = "trunc((%s - '13826151189-12-25 12:00 BC'::tai_datetime)::numeric * 1000000000000000000)::text"
script = """
\\set ON_ERROR_STOP 1
CREATE EXTENSION IF NOT EXISTS ultimate_datetime;
CREATE TEMPORARY TABLE v (n serial, a local_datetime, b local_datetime, seconds tai_duration);
COPY v (a, b, seconds) FROM stdin;
%s
\\.
SELECT %s, %s, %s,
	local_datetime_send(a::text::local_datetime) = local_datetime_send(a), utc_datetime_send(u::text::utc_datetime) = utc_datetime_send(u),
	(a < b) = (local_datetime_cmp(a, b) < 0) AND a = a AND NOT needs_adjust(a) AND adjust(a) = a
	FROM (SELECT *, a::utc_datetime AS u, b::utc_datetime AS w, a + seconds AS total FROM v) AS v ORDER BY n;
""" % ("\n".join(rows), ", ".join(count % limit for limit in ("earliest(a)", "latest(a)", "earliest(u)", "latest(u)", "earliest(total)", "latest(total)")),
       ", ".join("%s(a, b)" % name for name in COMPARISONS), ", ".join("%s(u, w)" % name for name in COMPARISONS))
result = subprocess.run([os.environ.get("PSQL", "psql"), "-X", "-q", "-A", "-t", "-F", "\t"] + sys.argv[3:], input=script, capture_output=True, text=True, encoding="utf-8")
if result.returncode != 0 or "ERROR" in result.stderr:
    raise SystemExit(result.stderr[:3000])
answers = [line.split("\t") for line in result.stdout.splitlines()]
if len(answers) != number:
    raise SystemExit("There are %d answers, not %d" % (len(answers), number))
labels = ["earliest", "latest", "earliest in UTC", "latest in UTC", "earliest of a + seconds", "latest of a + seconds"] + COMPARISONS + \
    [name + " in UTC" for name in COMPARISONS] + ["text of a", "text in UTC", "order and adjust"]
wrong = {}
for row, answer, right in zip(rows, answers, expected):
    for label, a, b in zip(labels, answer, right):
        if label.startswith(("earliest", "latest")) and abs(int(a) - int(b)) <= 11 * 10 ** 16 and 1956 <= int(row[:4]) <= 1972:
            continue  # Until 1972, a tai_datetime is the nearest that has a UTC time.  UTC skipped up to 0.1 second: see makeInstant
        # A sum with an uncertainty is not rounded here, as it is in the library for a time that is not a whole unit
        if a != b and not ("seconds" in label and " +/- " in row.split("\t")[0]):
            wrong.setdefault(label, []).append((row, a, b))
for label, examples in wrong.items():
    print("%s: %d wrong.  Such as:\n  %s\n  PostgreSQL %s\n  Python     %s" % ((label, len(examples)) + examples[0]))
print("%d random values compared, %d wrong." % (number, sum(map(len, wrong.values()))))
sys.exit(bool(wrong))
