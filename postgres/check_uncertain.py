"""Compare the PostgreSQL types with uncertainty and time zones with the ultimate_datetime Python package, for random values.

    python check_uncertain.py [number] [seed] [arguments for psql, such as -p 5433 -U postgres]

It uses a temporary schema.  The extension must be installed, but does not need to be created in the database."""
import math
import os
import random
import shutil
import struct
import subprocess
import sys
import tempfile

# On Linux, this folder can have ultimate_datetime.so, which is the PostgreSQL extension and not the Python package
sys.path.pop(0)

import ultimate_datetime
from ultimate_datetime import DatetimeError, LocalDatetime, TAIRelDatetime, UncertainFloat, UTCDatetime

E18 = 10 ** 18
number = int(sys.argv[1]) if len(sys.argv) > 1 else 5000
random.seed(int(sys.argv[2]) if len(sys.argv) > 2 else 1)
COMPARISONS = """must_equal may_not_equal is_equal_midpoint is_not_equal_midpoint can_equal cannot_equal is_equal_range is_not_equal_range
must_be_greater may_be_less_or_equal is_greater_midpoint is_less_or_equal_midpoint can_be_greater must_be_less_or_equal must_be_less
may_be_greater_or_equal is_less_midpoint is_greater_or_equal_midpoint can_be_less must_be_greater_or_equal""".split()
UNITS = "year month day hour minute second".split()
NAMES = ["second", "minute", "hour", "day", "month", "year"]
LARGEST = {0: 59, 1: 59, 2: 23, 3: 29, 4: 11}
ZONES = ultimate_datetime.time_zones()


def number_of(digits, power):
    return str(digits) + "0" * power if power >= 0 else ("%." + str(-power) + "f") % (digits * 10.0 ** power) if power > -16 else "%de%d" % (digits, power)


def uncertainty_text(precision, uncertainty):
    """The text of a precision and an uncertainty, as someone would write it"""
    def units(count, precision):
        power = precision - 5 if precision > 5 else min(precision, 0)
        return "%s %ss" % (number_of(count, power), NAMES[max(0, min(precision, 5))])
    if precision == 99:
        return "exact"
    return units(uncertainty, precision) if uncertainty > 0 else units(-uncertainty, precision - 1) + " to the " + units(1, precision)


def random_uncertainty():
    precision = random.choice([99, 0, 0, 1, 1, 2, 3, 4, 5, random.randint(6, 9), random.randint(-15, -1), random.randint(-6, -1)])
    if precision == 99:
        return 99, 0
    largest, smaller = LARGEST.get(precision, 9), LARGEST.get(precision - 1, 9)
    return precision, random.randint(1, largest) if random.random() < 0.7 else -random.randint((smaller + 1) // 2, smaller)


def clock(t):
    fraction = "%09d%09d" % (t.nanosecond, t.attosecond)
    return "%04d-%02d-%02d %02d:%02d:%02d%s" % (t.year if t.year > 0 else 1 - t.year, t.month, t.day, t.hour, t.minute, t.second,
        ("." + fraction).rstrip("0").rstrip("."))


def offset_text(t):
    offset = round(t.utc_offset.total_seconds() * 100)
    size = abs(offset)
    text = "%s%02d:%02d" % ("-" if offset < 0 else "+", size // 360000, size // 6000 % 60)
    if size % 6000:
        text += ":%02d" % (size // 100 % 60)
    return text + (".%02d" % (size % 100) if size % 100 else "")


def random_local():
    """A time in a zone with its text, which has an uncertainty that does not round the time"""
    while True:
        zone = random.choice(ZONES)
        year = random.choice([random.randint(1880, 2040), random.randint(1958, 1972), random.randint(-3000, 20000)])
        fraction = random.choice([0, 0, 5 * 10 ** 17, random.randrange(10 ** 6) * 10 ** 12, random.randrange(E18)])
        fields = [year, random.randint(1, 12), random.randint(1, 31), random.randint(0, 23), random.randint(0, 59), random.randint(0, 59),
                  fraction // 10 ** 9, fraction % 10 ** 9]
        if random.random() < 0.3:
            # Around a change of the clocks
            fields[1:4] = random.choice([3, 4, 9, 10, 11]), random.randint(1, 31), random.randint(0, 3)
        frame = random.choice(["wall"] * 6 + ["standard", "universal"])
        options = {"calendar": random.choice([0] * 6 + [1, 2, 17520902]), "frame": {"universal": 0, "standard": 1, "wall": 2}[frame]}
        repeated = False
        try:
            t = LocalDatetime(*fields, zone=zone, **options)
        except DatetimeError:
            try:
                t = LocalDatetime(*fields, zone=zone, occurrence=random.randint(1, 2), **options)
                repeated = True
            except DatetimeError:
                continue  # Skipped by the clocks or the calendar
        words = [] if frame == "wall" else [frame]
        words += {0: [], 1: ["Julian"], 2: ["Swedish"], 17520902: ["Julian to 1752-09-02"]}[options["calendar"]]
        text = clock(t) + (offset_text(t) if repeated or random.random() < 0.3 else "") + (" BC " if year <= 0 else " ") + zone
        return t, text, " (%s)" % ", ".join(words) if words else ""


def library_text(t, precision, uncertainty, otherwise):
    """The time as the library writes it, which PostgreSQL must read as the same value.  The library has no text for the country of a
    calendar, for the zone of a universal time, for a number such as 1e-16, or for the first of two times when UTC was set back."""
    if precision < -14 or isinstance(t, LocalDatetime) and (t.calendar > 2 or t.frame == 0) or t.year == 1961:
        return otherwise
    if isinstance(t, LocalDatetime) and t.calendar != 0 and {1: "Julian", 2: "Swedish"}[t.calendar] not in str(t):
        return otherwise  # The text only has a calendar if the date is different on it, and Swedish dates were mostly Julian
    return str(t) + ("" if precision == 99 else " \u00b1 " + uncertainty_text(precision, uncertainty))


def with_uncertainty(t, precision, uncertainty):
    """The same instant with an uncertainty.  The library cuts a new value to its precision, and also a UTC sum, but not a local sum."""
    base = LocalDatetime(2000, 1, 1, zone="Etc/UTC", precision=precision, uncertainty=uncertainty)
    return shift(base, t.tai - base.tai)


def shift(t, attos):
    whole, fraction = divmod(abs(attos), E18)
    change = TAIRelDatetime(seconds=whole, nanoseconds=fraction // 10 ** 9, attoseconds=fraction % 10 ** 9)
    return t + change if attos >= 0 else t - change


def random_number():
    size = 10.0 ** random.randint(-8, 12)
    value = random.choice([float(random.randint(-1000, 1000)), random.uniform(-size, size)])
    if random.random() < 0.2:
        return UncertainFloat(value), repr(value)
    power = max(-300, math.floor(math.log10(abs(value) or 1)) - random.randint(-2, 12))
    units = random.choice([random.randint(1, 9), round(random.uniform(1, 9.99), random.randint(1, 5))])
    return UncertainFloat(value, precision=10.0 ** power, uncertainty=units), "%r +/- %re%d" % (value, units, power)


def close(a, b, relative, noise=0.):
    return a == b or (a != a and b != b) or abs(a - b) <= relative * max(abs(a), abs(b)) + noise


rows, checks = [], []
while len(rows) < number:
    t, text, options = random_local()
    p, u = random_uncertainty()
    uncertain = with_uncertainty(t, p, u)
    if random.random() < 0.7:
        # A second time that is near, so that the comparisons have different answers
        q, v = random_uncertainty() if random.random() < 0.8 else (p, u)
        near = random.choice([0, uncertain.uncertainty_seconds() if hasattr(uncertain, "uncertainty_seconds") else 0, random.randint(0, 100), random.randint(0, 10 ** 6)])
        other = with_uncertainty(UTCDatetime(2000, 1, 1), q, v)
        other = shift(other, t.tai - other.tai + random.choice([-1, 1]) * int(min(near, 1e9) * 1000) * 10 ** 15)
    else:
        q, v = random_uncertainty()
        other = with_uncertainty(random_local()[0], q, v)
    zone = random.choice(ZONES)
    length = random.randint(-10 ** 8, 10 ** 8)
    x, x_text = random_number()
    y, y_text = random_number()
    plus = "" if p == 99 else " +/- " + uncertainty_text(p, u)
    moved = t + TAIRelDatetime(seconds=length) if length >= 0 else t - TAIRelDatetime(seconds=-length)
    try:
        other_zone = t.to_zone(zone)
    except DatetimeError:
        continue
    rows.append("\t".join([text + plus + options, clock(other) + " Z" + (" BC" if other.year <= 0 else "") + ("" if q == 99 else " +/- " + uncertainty_text(q, v)),
                           zone, str(length), x_text, y_text, library_text(t, p, u, text + plus + options), library_text(t.to_utc(), p, u, None) or "\\N"]))
    exact = [str(t.tai), offset_text(t), str(other.tai), "t", "t", "t", "t", "t", clock(other_zone) + offset_text(other_zone), str(moved.tai), clock(moved) + offset_text(moved)]
    exact += ["t" if getattr(uncertain, name)(other) else "f" for name in COMPARISONS]
    exact += [str(int(f)) for f in [t.year if t.year > 0 else t.year - 1, t.month, t.day, t.hour, t.minute, t.second]]
    exact += ["t" if getattr(x, name)(y) else "f" for name in COMPARISONS]
    numbers = []
    for name, function in (("+", lambda: x + y), ("-", lambda: x - y), ("*", lambda: x * y), ("/", lambda: x / y if y.value else x)):
        z = function()
        numbers += [z.value, z.precision * z.uncertainty if math.isfinite(z.precision) else math.inf]
    checks.append((exact, [uncertain.uncertainty_seconds() if hasattr(uncertain, "uncertainty_seconds") else None], [x.value, x.precision * x.uncertainty] + numbers))

def stored_before(t, offset=None, keep_instant=False):
    """The binary form of a time that was stored by a library that did not know the leap second at the end of 2016.  Use times from 2017 to
    2026, which do not change if another is added."""
    count = t.tai - (E18 if t.tai >= UTCDatetime(2017, 1, 1).tai else 0)
    data = struct.pack(">qqbbBB", count // E18, count % E18, 99, 0, 2 if keep_instant else 0, 26)
    if offset is not None:
        data += struct.pack(">iIH", offset, 0, zone_numbers[t.zone])
    return data


def zone_number(name):
    result = subprocess.run([os.environ.get("PSQL", "psql"), "-X", "-q", "-A", "-t"] + sys.argv[3:] + ["-c", "CREATE EXTENSION IF NOT EXISTS ultimate_datetime",
        "-c", "SELECT encode(substring(local_datetime_send('2020-01-01 12:00 %s') FROM 29 FOR 2), 'hex')" % name], capture_output=True, text=True, check=True)
    return int(result.stdout, 16)


def check_adjust():
    """Load values as if they were stored before a leap second, and before New York's rules changed"""
    zone = "America/New_York"
    zone_numbers[zone] = zone_number(zone)
    summer, winter = LocalDatetime(2019, 7, 23, 10, zone=zone), LocalDatetime(2016, 12, 1, 10, zone=zone)
    # The table's columns, whether each needs to be adjusted, and the text before and after
    values = [
        (stored_before(UTCDatetime(2019, 7, 23, 10)), stored_before(summer, -14400 * 100), "t", "t",
         "2019-07-23 10:00:00Z", "2019-07-23 10:00:00Z", "2019-07-23 10:00:00-04:00 " + zone, "2019-07-23 10:00:00-04:00 " + zone, "1", "1"),
        (stored_before(UTCDatetime(2016, 7, 1)), stored_before(winter, -18000 * 100), "f", "f",
         "2016-07-01 00:00:00Z", "2016-07-01 00:00:00Z", "2016-12-01 10:00:00-05:00 " + zone, "2016-12-01 10:00:00-05:00 " + zone, "0", "0"),
        (stored_before(UTCDatetime(2017, 1, 1)), stored_before(summer, -14400 * 100, True), "t", "t",
         "2017-01-01 00:00:00Z", "2017-01-01 00:00:00Z", "2019-07-23 09:59:59-04:00 %s (keep instant)" % zone, "2019-07-23 09:59:59-04:00 %s (keep instant)" % zone, "1", "0"),
        (stored_before(UTCDatetime(2016, 12, 31, 23, 59, 59)), stored_before(LocalDatetime(2019, 7, 23, 9, zone=zone), -18000 * 100), "f", "t",
         "2016-12-31 23:59:59Z", "2016-12-31 23:59:59Z", "2019-07-23 08:00:00-05:00 " + zone, "2019-07-23 08:00:00-04:00 " + zone, "0", "-3599")]
    data = b"PGCOPY\n\xff\r\n\0" + struct.pack(">ii", 0, 0)
    for value in values:
        data += struct.pack(">h", 2) + b"".join(struct.pack(">i", len(part)) + part for part in value[:2])
    folder = tempfile.mkdtemp()
    try:
        path = os.path.join(folder, "values.bin")
        with open(path, "wb") as file:
            file.write(data + struct.pack(">h", -1))
        os.chmod(folder, 0o755)
        commands = ["CREATE TEMPORARY TABLE old (u utc_datetime, l local_datetime)", "COPY old FROM '%s' (FORMAT binary)" % path.replace("\\", "/"),
                    "SELECT needs_adjust(u), needs_adjust(l), u, adjust(u), l, adjust(l), (adjust(u) - u)::float8, (adjust(l) - l)::float8 FROM old",
                    "SELECT needs_adjust(adjust(u)) OR needs_adjust(adjust(l)) FROM old"]
        result = subprocess.run([os.environ.get("PSQL", "psql"), "-X", "-q", "-A", "-t", "-F", "\t"] + sys.argv[3:] + [x for c in commands for x in ("-c", c)],
                                capture_output=True, text=True, encoding="utf-8")
    finally:
        shutil.rmtree(folder)
    right = ["\t".join(value[2:]) for value in values] + ["f"] * len(values)
    if result.returncode != 0 or result.stdout.splitlines() != right:
        raise SystemExit("adjust is wrong:\n%s%s\nnot:\n%s" % (result.stderr, result.stdout, "\n".join(right)))
    print("Values from before a leap second and a change of the clocks were adjusted correctly")


zone_numbers = {}
check_adjust()
script = """
\\set ON_ERROR_STOP 1
\\timing off
CREATE EXTENSION IF NOT EXISTS ultimate_datetime;
CREATE TEMPORARY TABLE v (n serial, a local_datetime, b utc_datetime, zone text, seconds tai_duration, x uncertain_double, y uncertain_double, c local_datetime, d utc_datetime);
COPY v (a, b, zone, seconds, x, y, c, d) FROM stdin;
%s
\\.
CREATE FUNCTION pg_temp.count(t tai_datetime) RETURNS text LANGUAGE SQL IMMUTABLE AS
	$$SELECT trunc((t - '13826151189-12-25 12:00 BC'::tai_datetime)::numeric * 1000000000000000000)::text$$;
CREATE FUNCTION pg_temp.clock(t local_datetime) RETURNS text LANGUAGE SQL IMMUTABLE AS $$SELECT regexp_replace(t::text, ' (BC )?[A-Za-z].*', '')$$;
SELECT pg_temp.count(a::tai_datetime), substring(a::text from ':[0-9]{2}(?:[.][0-9]+)?([-+][0-9:.]+)'), pg_temp.count(b::tai_datetime),
	local_datetime_send(a::text::local_datetime) = local_datetime_send(a), utc_datetime_send(b::text::utc_datetime) = utc_datetime_send(b),
	uncertain_double_send(x::text::uncertain_double) = uncertain_double_send(x) AND uncertain_double_send((x / z)::text::uncertain_double) = uncertain_double_send(x / z),
	local_datetime_send(c) = local_datetime_send(a), d IS NULL OR utc_datetime_send(d) = utc_datetime_send(a::utc_datetime),
	pg_temp.clock(to_zone(a, zone)), pg_temp.count((a + seconds)::tai_datetime), pg_temp.clock(a + seconds),
	%s, %s, %s,
	uncertainty_seconds(a), x::float8, uncertainty(x), (x + y)::float8, uncertainty(x + y), (x - y)::float8, uncertainty(x - y), (x * y)::float8, uncertainty(x * y),
	CASE WHEN y::float8 = 0 THEN 'NaN' ELSE (x / y)::float8 END, CASE WHEN y::float8 = 0 THEN 'NaN' ELSE uncertainty(x / y) END,
	(can_equal(a::utc_datetime, b) OR tai_range(a) && tai_range(b)) = can_equal(a::utc_datetime, b), NOT needs_adjust(a) AND adjust(a) = a, (a::utc_datetime < b) = (utc_datetime_cmp(a::utc_datetime, b) < 0)
	FROM (SELECT *, CASE WHEN y::float8 = 0 THEN '1' ELSE y END AS z FROM v) AS v ORDER BY n;
""" % ("\n".join(rows), ", ".join("%s(a::utc_datetime, b)" % name for name in COMPARISONS), ", ".join("trunc(tai_part('%s', a))" % unit for unit in UNITS),
       ", ".join("%s(x, y)" % name for name in COMPARISONS))
result = subprocess.run([os.environ.get("PSQL", "psql"), "-X", "-q", "-A", "-t", "-F", "\t"] + sys.argv[3:], input=script,
                        capture_output=True, text=True, encoding="utf-8")
if result.returncode != 0 or "ERROR" in result.stderr:
    raise SystemExit(result.stderr[:3000])
answers = [line.split("\t") for line in result.stdout.splitlines()]
if len(answers) != number:
    raise SystemExit("There are %d answers, not %d" % (len(answers), number))
wrong, digits = {}, 0
labels = ["count", "offset", "count of b", "text of a", "text of b", "text of x and x / y", "the library's text of a", "the library's text of a in UTC", "to_zone", "a + seconds", "clock of a + seconds"] + \
    COMPARISONS + UNITS + [name + " (numbers)" for name in COMPARISONS]
for row, answer, (exact, seconds, numbers) in zip(rows, answers, checks):
    bad = [(label, a, b) for label, a, b in zip(labels, answer, exact) if a != b]
    rest = answer[len(exact):]
    if seconds[0] is not None and not close(float(rest[0]), seconds[0], 1e-12):
        bad.append(("uncertainty", rest[0], seconds[0]))
    for i, (label, right) in enumerate(zip("x,uncertainty of x,x+y,its uncertainty,x-y,its uncertainty,x*y,its uncertainty,x/y,its uncertainty".split(","), numbers)):
        # The library's own uncertainty of a floating point number can change a little when the number is created again
        size = max([abs(numbers[i - i % 2])] + ([abs(numbers[0]), abs(float(row.split("\t")[5].split(" ")[0]))] if i in (3, 5) else []))
        if rest[1 + i] != "NaN" and not close(float(rest[1 + i]), right, 3e-7 if i % 2 else 1e-15, 2e-15 * size):
            # That can also make the uncertainty more than 10 units, so that the value has one digit less
            if i in (2, 4, 6, 8) and abs(float(rest[1 + i]) - right) <= 0.51 * numbers[i + 1]:
                digits += 1
            else:
                bad.append((label, rest[1 + i], right))
    if rest[11:] != ["t", "t", "t"]:
        bad.append(("ranges, adjust and order", rest[11:], "t"))
    for label, a, b in bad:
        wrong.setdefault(label, []).append((row, a, b))
for label, examples in wrong.items():
    print("%s: %d wrong.  Such as:\n  %s\n  PostgreSQL %s\n  Python     %s" % ((label, len(examples)) + examples[0]))
print("%d random values compared, %d wrong.  %d numbers have one digit less." % (number, sum(map(len, wrong.values())), digits))
sys.exit(bool(wrong) or digits > 5 + number / 1000)
