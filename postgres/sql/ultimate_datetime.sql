-- Tests for the PostgreSQL extension.  The results must be the same as expected/ultimate_datetime.out.
\set VERBOSITY terse
SET timezone = 'UTC';
SET datestyle = 'ISO';
CREATE EXTENSION ultimate_datetime;

-- Text
SELECT t::tai_datetime FROM (VALUES ('2020-01-01'), ('2016-12-31 23:59:60.123456789012345678Z'), ('2016-12-31T23:59:60'),
	(' 2020-02-29  12:34 UTC '), ('2016-12-31 18:59:60.5-05'), ('2017-01-01 05:29:60+05:30'), ('2024-03-01 00:30+0100'), ('0044-03-15 BC'),
	('-0043-03-15'), ('0001-01-01 AD'), ('1582-10-04'), ('1582-10-15'), ('100000-06-01'), ('13826151189-12-25 12:00 BCE'),
	('99999999999-12-31 23:59:59.999999999999999999'), ('1970-01-01 00:00:00.000000000000000001')) AS v(t);
SELECT '2015-12-31 23:59:60'::tai_datetime; -- Not a leap second
SELECT '2023-02-29'::tai_datetime;
SELECT '1582-10-10'::tai_datetime; -- Skipped by the calendar
SELECT '2020-01-01 24:00'::tai_datetime;
SELECT '2020-01-01 00:00:00.1234567890123456789'::tai_datetime; -- Finer than an attosecond
SELECT '2020-01-01 00:00:00.1234567890123456780'::tai_datetime;
SELECT '13826151189-12-25 11:59 BC'::tai_datetime;
SELECT 'yesterday'::tai_datetime;
SELECT t FROM unnest(ARRAY['', '2020', '2020-01', '2020-1-1', '2020-01-01x', '2020-01-01 1', '2020-01-01 00:00 America/New_York', '0000-01-01 BC',
	'-0001-01-01 BC', '2020-01-01 00:00:00.', '2020-01-01 00:00+5', '2020-01-01 00:00+05:', '2020-01-01 00:00+05:3', '20200101', '2020-01-0112:00', '300000000000-01-01', '1234567890123-01-01']) AS t WHERE pg_input_is_valid(t, 'tai_datetime');
SELECT t::tai_duration FROM (VALUES ('0'), ('90061.5'), ('-0.25'), ('1d 2h 3m 4.5s'), ('-1d'), ('1D2H'), ('90m'), ('0.000000000000000001s'),
	('-9223372036854775807.999999999999999999')) AS v(t);
SELECT t FROM unnest(ARRAY['', '-', '1s 1d', '1 2', '1.5h', '1 day', '1d 5', 'NaN', '0.0000000000000000001', '9223372036854775808', '1x']) AS t WHERE pg_input_is_valid(t, 'tai_duration');

-- Arithmetic counts leap seconds
SELECT '2017-01-01'::tai_datetime - '2016-12-31'::tai_datetime AS with_leap_second, '2018-01-01'::tai_datetime - '2017-12-31'::tai_datetime AS without;
SELECT '2016-12-31 12:00'::tai_datetime + '1d'::tai_duration, '2017-01-01'::tai_datetime - '0.5'::tai_duration, '1'::tai_duration + '1971-12-31 23:59:59'::tai_datetime;
SELECT '2020-01-01'::tai_datetime - '2020-01-02 00:00:00.5'::tai_datetime AS negative;
SELECT '99999999999-12-31'::tai_datetime + '2d'::tai_duration;
SELECT '13826151189-12-25 12:00 BC'::tai_datetime - '0.1'::tai_duration;
SELECT '2020-01-01'::tai_datetime + '-9223372036854775808'::tai_duration;
SELECT '2020-01-01'::tai_datetime - '9223372036854775807'::tai_duration;
SELECT -'1.5'::tai_duration AS minus, '1.5'::tai_duration - '2.25'::tai_duration AS difference, '1.75'::tai_duration * 3 AS triple, '1.75'::tai_duration * -3 AS negative,
	'-0.25'::tai_duration * -9000000000000000000 AS large, '1d'::tai_duration / '1h' AS ratio;
SELECT '9223372036854775807'::tai_duration * 2;
SELECT '9223372036854775807'::tai_duration + '1';
SELECT '1'::tai_duration / '0';
SELECT sum(d), min(d), max(d) FROM unnest('{1.5, -3, 2.75}'::tai_duration[]) AS d;

-- From 1958 to 1971, a sum is rounded to a time that UTC can express, so that its text is the same value.  UTC skipped 0.1 seconds here.
SELECT t, t::text::tai_datetime = t AS same FROM (SELECT '1964-12-31 23:59:59.999999999999999999'::tai_datetime + d AS t
	FROM unnest('{0, 0.000000000000000009, 0.05, 0.1, 0.10000001}'::tai_duration[]) AS d) AS s;

-- Comparisons and indexes
SELECT a < b AS lt, a <= b AS le, a = b AS eq, a >= b AS ge, a > b AS gt, a <> b AS ne
	FROM (VALUES ('2020-01-01'::tai_datetime, '2020-01-01 00:00:00.000000000000000001'::tai_datetime), ('2020-01-01', '2020-01-01'), ('2020-01-01', '2019-01-01')) AS v(a, b);
CREATE TABLE series (t tai_datetime PRIMARY KEY, value double precision);
INSERT INTO series SELECT '2016-12-31'::tai_datetime + '0.5'::tai_duration * n, n FROM generate_series(0, 199999) AS n;
ANALYZE series;
EXPLAIN (COSTS OFF) SELECT * FROM series WHERE t >= '2017-01-01' AND t < '2017-01-01 00:00:02';
SELECT * FROM series WHERE t >= '2016-12-31 23:59:59.5' AND t < '2017-01-01 00:00:01' ORDER BY t;
SELECT min(t), max(t), count(DISTINCT t) FROM series;
INSERT INTO series VALUES ('2016-12-31 23:59:60', 0);
SET enable_seqscan = off; SET enable_indexscan = off; SET enable_indexonlyscan = off;
ALTER TABLE series DROP CONSTRAINT series_pkey;
CREATE INDEX series_brin ON series USING brin (t);
EXPLAIN (COSTS OFF) SELECT count(*) FROM series WHERE t < '2016-12-31 01:00';
SELECT count(*) FROM series WHERE t < '2016-12-31 01:00';
RESET enable_seqscan; RESET enable_indexscan; RESET enable_indexonlyscan;
SELECT count(*) FROM series AS a JOIN series AS b USING (t);
SELECT value, count(*) OVER (ORDER BY t RANGE BETWEEN '1s' PRECEDING AND '0.5s' FOLLOWING) FROM series ORDER BY t LIMIT 4;

-- Parts and grouping
SELECT p, tai_part(p, '2016-12-31 23:59:60.25'), tai_part(p, '0044-03-15 01:02:03 BC') FROM unnest('{year, month, day, hour, minute, second}'::text[]) AS p;
SELECT p, tai_trunc(p, '2016-12-31 23:59:60.25'), tai_trunc(p, '1961-08-02 01:02:03'), tai_trunc(p, '1582-10-16 05:06:07')
	FROM unnest('{year, month, week, day, hour, minute, second}'::text[]) AS p;
SELECT tai_part('century', '2020-01-01');
SELECT tai_trunc('year', '13826151189-12-25 13:00 BC');
SELECT tai_bucket(w, '2020-01-01 10:17:23.123456789'), tai_bucket(w, '1999-01-01 10:17:23.123456789', '2000-01-01') FROM unnest('{1d, 15m, 7, 0.25, 0.000001, 2.5, 100.000000000000000001}'::tai_duration[]) AS w;
SELECT tai_bucket('1h', t, '2016-12-31') AS hour, count(*), avg(value) FROM series GROUP BY 1 ORDER BY 1 LIMIT 3;
SELECT tai_bucket('0', '2020-01-01');
SELECT tai_seconds('2020-01-01') - tai_seconds('1970-01-01');

-- Conversions
SELECT '2016-12-31 23:59:60.9999999'::tai_datetime::timestamptz, '2020-01-01 12:34:56.789012345'::tai_datetime::timestamptz, '1582-10-04'::tai_datetime::timestamptz, '0001-01-01 BC'::tai_datetime::timestamptz;
SELECT '2020-01-01 12:34:56.789012+00'::timestamptz::tai_datetime, '1582-10-14'::timestamptz::tai_datetime, '4713-11-24 BC'::timestamptz::tai_datetime, '294276-12-31 23:59:59.999999'::timestamptz::tai_datetime;
SELECT 'infinity'::timestamptz::tai_datetime;
SELECT '300000-01-01'::tai_datetime::timestamptz;
SELECT count(*) FROM (SELECT '4713-11-24 BC'::timestamptz + interval '1 day 01:02:03.456789' * n AS t FROM generate_series(0, 2400000, 7) AS n) AS s WHERE t::tai_datetime::timestamptz <> t; -- 0, except in the 2 backward jumps
SELECT '1 day -00:00:00.5'::interval::tai_duration, 1.25::tai_duration, '-1.25'::tai_duration::numeric, '-0.000000000000000001'::tai_duration::numeric, '-1.25'::tai_duration::float8;
SELECT '1 month'::interval::tai_duration;
SELECT '[2020-01-01, 2020-02-01)'::tai_range @> '2020-01-31 23:59:59.999999999999999999'::tai_datetime AS inside, '[2020-01-01, 2020-02-01)'::tai_range && '[2020-02-01, 2020-03-01)'::tai_range AS overlaps;
CREATE TABLE periods AS SELECT tai_range('2020-01-01'::tai_datetime + '1h'::tai_duration * n, '2020-01-01'::tai_datetime + '1h'::tai_duration * (n + 2)) AS p FROM generate_series(0, 9999) AS n;
CREATE INDEX ON periods USING gist (p);
ANALYZE periods;
SELECT count(*) FROM periods WHERE p @> '2020-02-01 00:30'::tai_datetime;
DROP TABLE periods;

-- Binary
SELECT encode(tai_datetime_send('2016-12-31 23:59:60.5'), 'hex'), encode(tai_duration_send('-0.5'), 'hex');
DROP TABLE series;
DROP EXTENSION ultimate_datetime CASCADE;
