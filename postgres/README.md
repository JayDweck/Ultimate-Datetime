# Ultimate Datetime for PostgreSQL

An extension with types for exact times, for time series and anything else that `timestamptz` cannot hold: leap seconds, attoseconds, and dates from the Big Bang to the year 100 billion.

It needs PostgreSQL 16 or later. It is new, and is not in a release yet.

```sql
CREATE EXTENSION ultimate_datetime;

CREATE TABLE readings (t tai_datetime PRIMARY KEY, value double precision);
INSERT INTO readings VALUES ('2016-12-31 23:59:59.5', 1), ('2016-12-31 23:59:60.5', 2), ('2017-01-01 00:00:00.5', 3);

SELECT t, t - lag(t) OVER (ORDER BY t) AS gap FROM readings;
--            t            | gap
-- ------------------------+-----
--  2016-12-31 23:59:59.5Z |
--  2016-12-31 23:59:60.5Z | 1s
--  2017-01-01 00:00:00.5Z | 1s
```

## Types

| Type | What it is | Bytes |
|---|---|---|
| `tai_datetime` | An exact instant | 16 |
| `tai_duration` | An exact length of time, positive or negative | 16 |
| `tai_range` | A period between two instants, such as `'[2020-01-01, 2020-02-01)'` | |

A `tai_datetime` holds only the library's count of TAI (International Atomic Time). The UTC date and time are calculated when they are needed. Comparing, sorting and subtracting use the count, so they are fast.

There is no precision or uncertainty. Every value is exact.

### Writing a time

`2016-12-31 23:59:60.123456789012345678`, with these choices:

- **Time:** hours and minutes, and seconds if you need them. Without a time, it is midnight.
- **Zone:** always UTC, whatever the session's `timezone` is. `Z` or `UTC` is optional. An offset such as `+05:30` is changed to UTC. Names such as `America/New_York` are errors: use `'...'::timestamptz::tai_datetime`.
- **Years BC:** end with `BC` or `BCE`.
- **Calendar:** Gregorian from 15 October 1582 and Julian before it, as in the rest of Ultimate Datetime. `timestamptz` is Gregorian for all dates, so the same day has a different date before then. The casts allow for this.
- **More than 18 decimal places** is an error, since nothing is rounded.

### Writing a length

A number of seconds, `90061.5`, or units in this order: `1d 1h 1m 1.5s`. A day is always 86,400 seconds. For a negative length, start with `-`, which applies to all of it.

## Operators and functions

| | |
|---|---|
| `<` `<=` `=` `>=` `>` `<>` | For both types, with B-tree, hash and BRIN indexes, `min`, `max`, and windows such as `RANGE BETWEEN '1h' PRECEDING AND CURRENT ROW` |
| time - time | The exact `tai_duration`, including leap seconds |
| time + length, time - length | A `tai_datetime` |
| length + length, length - length, -length, length * whole number, `sum` | A `tai_duration` |
| length / length | A `double precision` |
| `tai_part('hour', t)` | `year`, `month`, `day`, `hour`, `minute` or `second`, as `numeric`. The year is negative BC. |
| `tai_trunc('day', t)` | The start of the `year`, `month`, `week`, `day`, `hour`, `minute` or `second` |
| `tai_bucket(width, t, origin)` | The start of the interval of this width that has `t` in it, counting from `origin` |
| `tai_seconds(t)` | Whole seconds of TAI since the Big Bang, for TimescaleDB |

| Cast | |
|---|---|
| `timestamptz` → `tai_datetime` | Exact, and automatic in `INSERT`: `now()` works |
| `tai_datetime` → `timestamptz` | Rounds down to a microsecond. A leap second becomes the first second of the next day. |
| `interval` → `tai_duration` | Months and years are errors, as their length varies |
| `tai_duration` ↔ `numeric`, → `double precision` | A number of seconds |

### Grouping by time

Use `tai_trunc` for hours, days, weeks, months and years of UTC.

`tai_bucket` has intervals of exactly the same length, so they drift from the UTC clock by 1 second at each leap second. Counting from 2000, which is the default, an interval of 15 minutes in 2020 starts at 10:14:55. To follow the clock, count from midnight:

```sql
SELECT tai_bucket('15m', t, tai_trunc('day', t)) AS quarter, avg(value) FROM readings GROUP BY 1 ORDER BY 1;
```

A leap second is then an interval by itself, on the 27 days that had one.

## TimescaleDB

Use `tai_seconds` to divide the table, with a length in seconds. TimescaleDB indexes the result of that function, so add an index on the time too:

```sql
SELECT create_hypertable('readings', by_range('t', 86400, partition_func => 'tai_seconds'));
CREATE INDEX ON readings (t);
```

Tried with TimescaleDB 2.32.3: queries skip the chunks that they do not need, and compression works. TimescaleDB's own functions for time, such as `time_bucket`, do not accept the type.

## Good to know

- **Future times.** The instant is fixed. If a leap second is announced later, and the extension is updated, the UTC time of an instant after it will be 1 second earlier. This is right for predictions, but not for appointments.
- **1958 to 1971.** UTC seconds were slightly longer than SI seconds, and UTC jumped several times. The result of a sum is rounded to a time that UTC can express, which is within an attosecond or two, unless UTC skipped it. So the text of a value is always the same value, and a backup restores exactly.
- **August 1961 and February 1968.** UTC went back by 0.05 and 0.1 seconds. A time in the last 0.05 or 0.1 seconds before is the same instant as one just after, and is displayed as the later one.
- **Updating the leap seconds** never changes stored values.

## Install

### Windows

With Visual Studio 2022 and [PostgreSQL](https://www.postgresql.org/download/windows/), in a command prompt that can write to PostgreSQL's folder:

```bat
postgres\build.bat "C:\Program Files\PostgreSQL\18" install
```

### Linux and macOS

With a C compiler, and PostgreSQL's files for developers, such as `postgresql-server-dev-18` on Debian and Ubuntu:

```sh
cd postgres
make
sudo make install
```

If there are several versions of PostgreSQL, add `PG_CONFIG=/path/to/pg_config` to both.

Then run `CREATE EXTENSION ultimate_datetime;` in each database that needs it. This needs a superuser. Most hosted databases only allow the extensions on their own list.

## Test

- **Windows:** `build.bat "C:\Program Files\PostgreSQL\18" test`
- **Linux and macOS:** `make installcheck`
- **Random values, against the Python package:** `python check_random.py 60000 1`, then any arguments for `psql`
