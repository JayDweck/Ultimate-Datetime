# Ultimate Datetime for PostgreSQL

An extension for PostgreSQL 16 or later that stores, indexes and searches the dates and times of Ultimate Datetime.

| Type | For | Bytes |
|---|---|---|
| `tai_datetime` | An exact instant, for time series | 16 |
| `utc_datetime` | A time in UTC with an uncertainty | 24 |
| `local_datetime` | A time in a time zone, exact or with an uncertainty | 32 |
| `uncertain_double` | A number with an uncertainty | 16 |
| `tai_duration` | An exact length of time | 16 |
| `tai_range` | A period between two instants | |

```sql
CREATE EXTENSION ultimate_datetime;

CREATE TABLE readings (t tai_datetime PRIMARY KEY, value uncertain_double);
INSERT INTO readings VALUES ('2016-12-31 23:59:60.5', '20.3 +/- 0.2'); -- A leap second

SELECT '2019-07-23 10:00 America/New_York +/- 5 minutes'::local_datetime;
```

**How to install and use it** is in [chapter 17 of the manual](../MANUAL.md#17-postgresql), and [Appendix H](../MANUAL.md#appendix-h-postgresql-reference) lists everything.

## Test it

- **Windows:** `build.bat "C:\Program Files\PostgreSQL\18" test`
- **Linux and macOS:** `make installcheck`
- **Random values, against the Python package:** `python check_random.py 60000 1` for the exact types, and `python check_whole_units.py 10000 1` for whole units, and `python check_uncertain.py 15000 1` for the others. Add any arguments for `psql`.

## The files

| File | What it has |
|---|---|
| `ultimate_datetime_pg.c` | The exact types, and reading dates from text |
| `ultimate_datetime_uncertain.c` | The types with uncertainty and time zones |
| `ultimate_datetime--1.0.sql` | The types, functions, operators and indexes for `CREATE EXTENSION` |
| `ultimate_datetime--1.0--1.1.sql` | The functions that version 1.1 added |
| `sql/`, `expected/` | The tests and their results |
| `install.bat` | For the Windows download, not the project |
