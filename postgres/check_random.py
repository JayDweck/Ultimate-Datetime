"""Compare the PostgreSQL extension with the ultimate_datetime Python package, for random times.

    python check_random.py [number] [seed] [arguments for psql, such as -p 5433 -U postgres]

It uses a temporary schema.  The extension must be installed, but does not need to be created in the database.
"""
import os
import random
import subprocess
import sys
from fractions import Fraction

# On Linux, this folder can have ultimate_datetime.so, which is the PostgreSQL extension and not the Python package
sys.path.pop(0)

from ultimate_datetime import DatetimeError, TAIRelDatetime, UTCDatetime

E18 = 10 ** 18
number = int(sys.argv[1]) if len(sys.argv) > 1 else 20000
random.seed(int(sys.argv[2]) if len(sys.argv) > 2 else 1)
UNITS = "year month day hour minute second".split()


def text(t):
    fraction = "%09d%09d" % (t.nanosecond, t.attosecond)
    year = t.year if t.year > 0 else 1 - t.year
    return "%04d-%02d-%02d %02d:%02d:%02d%s Z%s" % (year, t.month, t.day, t.hour, t.minute, t.second,
        ("." + fraction).rstrip("0").rstrip("."), " BC" if t.year <= 0 else "")


def random_time():
    while True:
        kind = random.random()
        year = (random.randint(1958, 1973) if kind < 0.25 else random.randint(1972, 2040) if kind < 0.6
                else random.randint(-5000, 10000) if kind < 0.8 else random.randint(-13826151188, 99999999999))
        month, day = random.randint(1, 12), random.randint(1, 31)
        hour, minute, second = random.randint(0, 23), random.randint(0, 59), random.randint(0, 59)
        if random.random() < 0.3:
            # The end of a month, which can have a leap second
            month, day = random.choice([(6, 30), (12, 31)])
            hour, minute, second = 23, 59, random.choice([58, 59, 60])
        fraction = random.choice([0, 0, random.randrange(10 ** 6) * 10 ** 12, random.randrange(E18), 1, E18 - 1])
        try:
            return UTCDatetime(year, month, day, hour, minute, second, fraction // 10 ** 9, fraction % 10 ** 9)
        except DatetimeError:
            continue  # Such as 30 February


def seconds_text(attos):
    whole, fraction = divmod(abs(attos), E18)
    return "%s%d.%018d" % ("-" if attos < 0 else "", whole, fraction)


def add(t, attos):
    """The TAI count of a time plus a number of attoseconds"""
    whole, fraction = divmod(abs(attos), E18)
    try:
        change = TAIRelDatetime(seconds=whole, nanoseconds=fraction // 10 ** 9, attoseconds=fraction % 10 ** 9)
        return str((t + change if attos >= 0 else t - change).tai)
    except DatetimeError:
        return "error"


rows, expected = [], []
for _ in range(number):
    a, b = random_time(), random_time()
    length = random.choice([random.randint(-10 ** 6, 10 ** 6) * E18, random.randint(-E18 * 10 ** 5, E18 * 10 ** 5), random.randint(-9, 9)])
    width = random.choice([1, 60, 900, 3600, 86400, 7]) * E18 if random.random() < 0.5 else random.randint(1, 10 ** random.randint(1, 23))
    moved = add(a, length)
    rows.append("\t".join([text(a), text(b), seconds_text(length), seconds_text(width)]))
    parts = [a.year if a.year > 0 else a.year - 1, a.month, a.day, a.hour, a.minute, a.second]
    expected.append([str(a.tai), str(a.tai - b.tai), str((a > b) - (a < b)), moved, add(a, -((a.tai - b.tai) % width))]
                    + [str(x) for x in parts] + [str(Fraction(a.nanosecond * 10 ** 9 + a.attosecond, E18))])

# The count, as a number of attoseconds, comes from the difference with the Big Bang
script = """
\\set ON_ERROR_STOP 1
CREATE EXTENSION IF NOT EXISTS ultimate_datetime;
CREATE TEMPORARY TABLE random_times (n serial, a tai_datetime, b tai_datetime, length tai_duration, width tai_duration);
COPY random_times (a, b, length, width) FROM stdin;
%s
\\.
CREATE FUNCTION pg_temp.attos(d tai_duration) RETURNS numeric LANGUAGE SQL AS 'SELECT trunc(d::numeric * 1000000000000000000)';
SELECT pg_temp.attos(a - o), pg_temp.attos(a - b), tai_datetime_cmp(a, b),
	CASE WHEN length < o - a OR length > '99999999999-12-31 23:59:59.999999999999999999' - a THEN 'error' ELSE pg_temp.attos(a + length - o)::text END,
	CASE WHEN a - b < '0' AND a - o < width THEN 'skip' ELSE pg_temp.attos(tai_bucket(width, a, b) - o)::text END, %s,
	a::text::tai_datetime = a,
	CASE WHEN length < o - a OR length > '99999999999-12-31 23:59:59.999999999999999999' - a THEN true ELSE (a + length)::text::tai_datetime = a + length END
	FROM random_times, (SELECT '13826151189-12-25 12:00 BC'::tai_datetime) AS big_bang(o) ORDER BY n;
""" % ("\n".join(rows), ", ".join("tai_part('%s', a)" % unit for unit in UNITS))
result = subprocess.run([os.environ.get("PSQL", "psql"), "-X", "-q", "-A", "-t", "-F", "\t"] + sys.argv[3:], input=script,
                        capture_output=True, text=True, encoding="utf-8")
if result.returncode != 0 or "ERROR" in result.stderr:
    raise SystemExit(result.stderr)
answers = [line.split("\t") for line in result.stdout.splitlines()]
wrong = 0
if len(answers) != number:
    raise SystemExit("There are %d answers, not %d" % (len(answers), number))
for row, answer, right in zip(rows, answers, expected):
    second = Fraction(answer[10])
    got = answer[:10] + [str(int(second)), str(second - int(second))]
    if answer[4] == "skip":
        right[4] = "skip"
    if got != right or answer[11:] != ["t", "t"]:
        wrong += 1
        if wrong <= 5:
            print(row, "\n  PostgreSQL", got, answer[11:], "\n  Python    ", right)
print("%d random times compared, %d wrong" % (number, wrong))
sys.exit(wrong != 0)
