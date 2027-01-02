-- Tests for the types with uncertainty and time zones.  The results must be the same as expected/uncertain.out.
\set VERBOSITY terse
SET timezone = 'UTC';
SET datestyle = 'ISO';
SET client_encoding = 'UTF8';
CREATE EXTENSION ultimate_datetime;

-- Text of times in UTC
SELECT x::utc_datetime FROM unnest(ARRAY['2020-01-01', '2019-07-23 10:00 +/- 5 minutes', '2019-07-23 10:00:00.123 +/- 0.002 seconds', '2019-07-23 10:00 ± 2ms',
	'2019-07-23 +/- 12 hours to the day', '2019-07-23 10:00:30 +/- 1 minute', '2019 +/- 2 years', '4540000000 BC +/- 50000000 years', '2019-07 +/- 1 month',
	'2030-01-01 12:00 +/- 0.8 seconds to the second (keep instant)', '2016-12-31 23:59:60.5 +/- 30 s', '2019-07-23 10:00 +/- 5e-18 seconds',
	'2019-07-23 10:00 +/- 5e-19 seconds to the 1e-18 seconds', '2019-07-23 10:00 +/- 5 years to the 10 years', '1961-07-31 23:59:59.97', '2019-07-23 10:00-04 +/- 30 minutes to the hour']) AS x;
SELECT x FROM unnest(ARRAY['2019', '2019-07', '2019-07-23 10:00 +/- 1.5 seconds', '2019-07-23 10:00 +/- 60 minutes', '2019-07-23 10:00 +/- 12 years', '2019-07-23 10:00 +/-',
	'2019-07-23 10:00 +/- 5', '2019-07-23 +/- 3 hours to the minute', '2019-07-23 (standard)', '2019-07-23 +/- 0 minutes', '2019-07-23 (keep', '2019-07-23 10:00 America/New_York',
	'2019-07-23 +/- 29 minutes to the hour', '2019-07-23 +/- 1e-19 seconds', '2019-07-23 +/- 1e11 years']) AS x WHERE pg_input_is_valid(x, 'utc_datetime');
SELECT '2019-07-23 10:00 +/- 5 parsecs'::utc_datetime;

-- Text of local times
SELECT x::local_datetime FROM unnest(ARRAY['2019-07-23 10:00 America/New_York', '2019-07-23 10:00-04 America/New_York +/- 5 minutes', '2019-11-03 01:30-04 America/New_York',
	'2019-11-03 01:30-05:00 America/New_York', '1752-09-02 12:00 Europe/London (Julian to 1752-09-02)', '1700-02-29 12:00 Europe/London (Julian)', '1712-02-30 Europe/Stockholm (Swedish)',
	'2019-07-23 10:00 America/New_York (standard, keep instant)', '2019-07-23 10:00 America/New_York (universal)', '1930-01-01 Europe/Amsterdam', '0044-03-15 12:00 BC Europe/Rome',
	'2016-12-31 18:59:60.5 America/New_York', '4540000000 BC Asia/Tokyo +/- 50000000 years', '2019-07-23 10:00 US/Eastern']) AS x;
SELECT '2019-11-03 01:30 America/New_York'::local_datetime; -- Twice
\set VERBOSITY default
SELECT '2019-11-03 01:30 America/New_York'::local_datetime;
\set VERBOSITY terse
SELECT '2019-03-10 02:30 America/New_York'::local_datetime; -- Skipped
SELECT '2019-07-23 10:00Z America/New_York'::local_datetime; -- Another offset
SELECT '2019-07-23 10:00 Mars/Base'::local_datetime;
SELECT '2019-07-23 10:00'::local_datetime;
SELECT '1752-09-03 Europe/London (Julian to 1752-09-02)'::local_datetime;

-- Text in the forms of the other languages
SELECT x, x::utc_datetime FROM unnest(ARRAY['23-Jul-2019 10:00 +/- 5 minutes UTC', '23-Jul-2019 10:00 UTC', '20190304', '20190304 10:00 +/- 5 minutes', '20190304T100000Z', '03/04/2019', '03.04.2019',
	'4,540,000,000 BCE +/- 50 megayears UTC', '20190304-01-01 +/- 1 year', '13800000 BC +/- 100000 years', 'Jul-2019 +/- 1 month', '23-Jun-1776 Julian', '23 July 2019 10:00-04:00 to the minute']) AS x;
SELECT x, x::local_datetime FROM unnest(ARRAY['23-Jul-2019 10:00 +/- 5 minutes America/New_York', '03-Nov-2019 01:30 America/New_York (-)', '03-Nov-2019 01:30 America/New_York (+)',
	'20190723 10:00 America/New_York', '03-Nov-2019 00:30 America/New_York Standard', '25-Oct-1917 21:40 +/- 5 minutes Europe/Moscow Julian', '23-Jul-2019 10:00 UTC']) AS x;
SELECT x, x::tai_datetime FROM unnest(ARRAY['20190304', '23-Jul-2019 10:00:15.25 UTC', '03/04/2019 10:00-04:00']) AS x;
SELECT x FROM unnest(ARRAY['23-Jul-2019 10:00 America/New_York', 'Jul-2019', '03/04/19', '20191345', '23-Jul-2019 +/- 5 parsecs', '30-Feb-2019', '23-Jul-2019 (-)']) AS x WHERE pg_input_is_valid(x, 'utc_datetime');
SELECT x FROM unnest(ARRAY['23-Jul-2019', '23-Jul-2019 Mars/Base', '03-Nov-2019 01:30 America/New_York', '10-Mar-2019 02:30 America/New_York', 'Jul-2019 Asia/Tokyo']) AS x WHERE pg_input_is_valid(x, 'local_datetime');
SELECT x FROM unnest(ARRAY['23-Jul-2019 +/- 5 minutes', '23-Jul-2019 Asia/Tokyo', '23-Jul-2019 Julian', '2019']) AS x WHERE pg_input_is_valid(x, 'tai_datetime');

-- Create, convert and read
SELECT utc_datetime('2019-07-23 14:00', '5 minutes'), utc_datetime('2019-07-23 14:00', 'exact', true), local_datetime('2019-07-23 14:00', 'America/New_York'),
	local_datetime('2019-07-23 14:00', 'America/New_York', '0.001 seconds', 'standard, Julian');
SELECT utc_datetime('2019-07-23 14:00', '5 parsecs');
SELECT local_datetime('2019-07-23 14:00', 'Mars/Base');
SELECT local_datetime('2019-07-23 14:00', 'Asia/Tokyo', 'exact', 'sideways');
SELECT to_zone('2019-07-23 10:00 +/- 5 minutes'::utc_datetime, 'Asia/Tokyo'), to_zone('2019-07-23 10:00 America/New_York +/- 5 minutes'::local_datetime, 'Europe/London'),
	'2019-07-23 10:00 America/New_York +/- 5 minutes'::local_datetime::utc_datetime, '2019-07-23 10:00 America/New_York +/- 5 minutes'::local_datetime::tai_datetime;
SELECT time_zone(t), uncertainty(t), uncertainty_seconds(t), earliest(t), latest(t), tai_range(t), tai_part('hour', t), tai_part('hour', t::utc_datetime), tai_seconds(t)
	FROM (SELECT '2019-07-23 10:00 America/New_York +/- 5 minutes'::local_datetime AS t) AS s;
SELECT uncertainty('2020-01-01'::utc_datetime), tai_range('2020-01-01'::utc_datetime), earliest('13826151189-12-26 BC +/- 5 years'::utc_datetime), latest('99999999999-12-31 +/- 5 years'::utc_datetime);
SELECT p, tai_trunc(p, '2019-11-06 15:45:30.5 America/New_York'::local_datetime), tai_trunc(p, '2018-11-04 01:45 America/Sao_Paulo'::local_datetime) -- Which skipped midnight
	FROM unnest('{year, month, week, day, hour, minute, second}'::text[]) AS p;

-- Order and comparisons
SELECT t FROM unnest('{2019-07-23 10:00 +/- 5 minutes, 2019-07-23 10:00, 2019-07-23 09:00 +/- 2 hours, 2019-07-23 10:00 +/- 0.5 seconds, 2019-07-23 11:00}'::utc_datetime[]) AS t ORDER BY t;
SELECT '2019-07-23 10:00 +/- 5e-1 seconds'::utc_datetime = '2019-07-23 10:00 +/- 0.5 seconds to the second' AS same_range, '2019-07-23 10:00 +/- 5 minutes'::utc_datetime = '2019-07-23 10:00 +/- 6 minutes' AS other_range,
	'2019-07-23 10:00 America/New_York'::local_datetime = '2019-07-23 15:00 Europe/London' AS same_instant, '1961-07-31 23:59:59.97'::utc_datetime < '1961-08-01 00:00:00.01' AS across_jump;
SELECT must_equal(a, b), may_not_equal(a, b), can_equal(a, b), cannot_equal(a, b), must_be_less(a, b), can_be_less(a, b), can_be_greater(a, b), must_be_greater(a, b), is_less_midpoint(a, b)
	FROM (VALUES ('2019-07-23 10:00 +/- 5 minutes'::utc_datetime, '2019-07-23 10:04'::utc_datetime), ('2019-07-23 10:00 +/- 5 minutes', '2019-07-23 10:06'), ('2019-07-23 10:00', '2019-07-23 10:00')) AS v(a, b);

-- Arithmetic
SELECT '2016-12-31 12:00 +/- 5 minutes'::utc_datetime + '1d'::tai_duration, '2019-11-02 12:00 America/New_York +/- 5 minutes'::local_datetime + '1d'::tai_duration, '2020-01-01 (keep instant)'::utc_datetime - '1s'::tai_duration;
SELECT '2019-07-23 10:00 +/- 5 minutes'::utc_datetime - '2019-07-23 09:00 +/- 1 minute', '2017-01-01'::utc_datetime - '2016-12-31', '2019-07-23 10:00 America/New_York'::local_datetime - '2019-07-23 10:00 Europe/London';
SELECT '99999999999-12-31'::utc_datetime + '2d'::tai_duration;

-- Local times from before a change of the rules are kept until they are adjusted
SELECT t, needs_adjust(t), adjust(t), t::text::local_datetime::text = t::text AS same_text FROM (VALUES ('2030-07-23 10:00-05 America/New_York +/- 5 minutes'::local_datetime),
	('2030-07-23 10:00-05 America/New_York (keep instant)'), ('2030-03-10 02:30-05 America/New_York'), ('2030-07-23 10:00 America/New_York'), ('1900-01-01 00:00-05 America/New_York (Julian)')) AS v(t);

-- Uncertain numbers
SELECT x, x::uncertain_double, uncertainty(x::uncertain_double) FROM unnest(ARRAY['1.10 +/- 0.01', '5', '0.25', '1.25 +/- 0.5', '0 +/- 0.5e2', '0 +/- 50', '6.02214076e23 +/- 1e15', '-1.5 +/- 0.3', 'NaN', 'Infinity', '1e300',
	'100 +/- 200', '1 +/- 0', '1.5 ± 0.25', '-0', '9007199254740992', '1.000000 +/- 0.0000025', '1 +/- 1e-12']) AS x;
SELECT x FROM unnest(ARRAY['', '1 +/-', '1 +/- -1', '1 +/- x', '1 +', '1 +/- 1 2', '1 +/- 1e400', '+/- 1', '1 +/- nan']) AS x WHERE pg_input_is_valid(x, 'uncertain_double');
SELECT '1.10 +/- 0.01'::uncertain_double + 1, 1 - '1.10 +/- 0.01'::uncertain_double, '10 +/- 1'::uncertain_double / '2 +/- 1', '9.81 +/- 0.05'::uncertain_double * 2.5, -'1 +/- 0.1'::uncertain_double, uncertain_double(9.81, 0.05), 3::uncertain_double, 2.5::uncertain_double, '2.5 +/- 0.1'::uncertain_double::float8;
SELECT '1'::uncertain_double / '0';
SELECT uncertain_double(1, -1);
SELECT count(x), sum(x), avg(x), min(x), max(x) FROM unnest('{1.0 +/- 0.1, 2.0 +/- 0.1, NULL, 3.5 +/- 0.2}'::uncertain_double[]) AS x;
SELECT sum(x), avg(x) FROM (SELECT uncertain_double(1, 0.1) AS x FROM generate_series(1, 100000)) AS s; -- Adding one at a time would stop at 10,000 or so
SELECT sum(x) FROM unnest('{}'::uncertain_double[]) AS x;
SELECT must_equal(a, b), can_equal(a, b), must_be_less(a, b), can_be_less(a, b), a < b AS lt, a = b AS eq FROM (VALUES ('1.0 +/- 0.1'::uncertain_double, '1.05'::uncertain_double), ('1.0 +/- 0.1', '1.2'), ('5', '5'), ('NaN', 'NaN')) AS v(a, b);

-- Whole units
SELECT '2019-07-23 to the day'::utc_datetime AS day, '2019-07-23 10:59 to the minute'::utc_datetime AS minute, '2019 to the year'::utc_datetime AS year, '2019-07-23 America/New_York to the day'::local_datetime AS local;
SELECT t, can_equal('2019-07-23 to the day', t) AS whole_day, can_equal('2019-07-23 +/- 12 hours to the day', t) AS noon_to_noon FROM unnest(ARRAY['2019-07-22 15:00', '2019-07-23 09:00', '2019-07-23 15:00', '2019-07-24']::utc_datetime[]) AS t;
SELECT d + '24h' AS a, d + '1h' AS b, '2019-07-25 to the day'::utc_datetime - d AS c, uncertainty(d), earliest(d), latest(d), d < '2019-07-23 +/- 12 hours to the day' AS lt, must_be_less(d, '2019-07-24 to the day') FROM (SELECT '2019-07-23 to the day'::utc_datetime AS d) AS s;
SELECT d + '23h' AS a, latest(d) - earliest(d) AS length, to_zone(d, 'Europe/London') AS london, d::utc_datetime AS utc, can_equal(d, '2024-03-11 America/New_York') FROM (SELECT '2024-03-10 America/New_York to the day'::local_datetime AS d) AS s;
SELECT utc_datetime('2019-07-23 10:32:45', 'to the hour'), tai_trunc('day', '2019-07-23 15:00 America/New_York'::local_datetime), '2024-03-10 05:00:00Z to the day'::utc_datetime::text::utc_datetime;
SELECT '2015 to the 10 years'::utc_datetime;
SELECT '2019-07-23 to the'::utc_datetime;

-- Version 1.1: other counts of time, rounding, abbreviations and probabilities
SELECT to_unix(t), to_julian_date(t), gps_week(t), gps_seconds(t), from_unix(to_unix(t)) = t AS unix, from_gps(gps_week(t), gps_seconds(t)) = t AS gps, from_julian_date(to_julian_date(t)::numeric) - t < '0.0001' AS julian
	FROM unnest(ARRAY['1970-01-01', '2019-07-23 14:30:15.25', '1969-12-31 23:59:59.25', '1980-01-06', '1582-10-04', '2000-01-01 12:00']::tai_datetime[]) AS t;
SELECT to_unix('2016-12-31 23:59:60.5'::tai_datetime) = to_unix('2017-01-01 00:00:00.5'::tai_datetime) AS leap, to_unix('2019-07-23 10:00 America/New_York +/- 5 minutes'::local_datetime), from_julian_date(2451545.25), from_gps(0, 604800);
SELECT from_unix(1e30);
SELECT from_gps(9223372036854775807, 604800);
SELECT round_to('minute', t, 15), round_down('day', t), round_up('month', t, 3), round_down('year', t) FROM (SELECT '2019-08-16 10:07:30 America/New_York'::local_datetime AS t) AS s;
SELECT round_to('hour', '2019-07-23 10:30 +/- 5 minutes'::utc_datetime), round_down('hour', '2019-07-23 10:30'::tai_datetime), round_up('hour', '2019-11-03 01:40-04 America/New_York'::local_datetime);
SELECT round_to('minute', '2019-07-23'::utc_datetime, 7);
SELECT round_to('week', '2019-07-23'::utc_datetime);
SELECT zone_abbreviation('2019-07-23 America/New_York'), zone_abbreviation('2019-01-23 America/New_York'), zone_abbreviation('2019-07-23 Africa/Casablanca');
SELECT probability_before(a, b), probability_before(b, a), tai_range(a) * tai_range(b) AS common, isempty(tai_range(a) * tai_range('2020-01-01'::utc_datetime)) AS none
	FROM (SELECT '2019-07-23 10:00 +/- 10 minutes'::utc_datetime AS a, '2019-07-23 10:15 +/- 10 minutes'::utc_datetime AS b) AS s;
SELECT range_intersect_agg(tai_range(t)) FROM unnest(ARRAY['2019-07-23 10:00 +/- 10 minutes', '2019-07-23 10:15 +/- 10 minutes', '2019-07-23 10:08 +/- 1 minute']::utc_datetime[]) AS t;
SELECT x::tai_duration FROM unnest(ARRAY['90 min', '1.5 hours', '10:30:00', 'P3DT4H30M', '2 weeks', '-1 day 2 hours', '250 ms']) AS x;
SELECT '3d +/- 1 hour'::tai_duration;
SELECT '1 month'::tai_duration;

-- Indexes
CREATE TABLE readings AS SELECT n, utc_datetime('2020-01-01'::tai_datetime + '1s'::tai_duration * n, '0.5 seconds to the second') AS t,
	local_datetime('2020-01-01'::tai_datetime + '1s'::tai_duration * n, 'Asia/Tokyo', '2 seconds') AS local, uncertain_double(n % 100, 0.5) AS x FROM generate_series(0, 49999) AS n;
CREATE UNIQUE INDEX ON readings (t);
CREATE INDEX ON readings (local);
CREATE INDEX ON readings USING hash (x);
CREATE INDEX limits ON readings USING brin (earliest(t), latest(t));
CREATE INDEX ranges ON readings USING gist (tai_range(local));
ANALYZE readings;
SET enable_seqscan = off;
SELECT count(*) FROM readings WHERE t >= '2020-01-01 06:00' AND t < '2020-01-01 06:01';
SELECT count(*) FROM readings WHERE earliest(t) <= '2020-01-01 06:01' AND latest(t) >= '2020-01-01 06:00';
EXPLAIN (COSTS OFF) SELECT count(*) FROM readings WHERE tai_range(local) && '[2020-01-01 06:00, 2020-01-01 06:01]';
SELECT count(*) FROM readings WHERE tai_range(local) && '[2020-01-01 06:00, 2020-01-01 06:01]';
SELECT count(*) FROM readings WHERE local = '2020-01-01 15:00 Asia/Tokyo +/- 2 seconds';
SELECT count(*) FROM readings WHERE x = '7.0 +/- 0.5';
RESET enable_seqscan;
SELECT tai_trunc('hour', local) AS hour, count(*), avg(x) FROM readings GROUP BY 1 ORDER BY 1 LIMIT 2;
SELECT count(DISTINCT x), count(DISTINCT t), count(DISTINCT local) FROM readings;
SELECT encode(utc_datetime_send('2016-12-31 23:59:60.5 +/- 5 minutes'), 'hex'), encode(local_datetime_send('2016-12-31 18:59:60.5 America/New_York +/- 5 minutes'), 'hex'), encode(uncertain_double_send('1.10 +/- 0.01'), 'hex');
DROP TABLE readings;
DROP EXTENSION ultimate_datetime;
-- A database with version 1.0
CREATE EXTENSION ultimate_datetime VERSION '1.0';
CREATE TABLE saved AS SELECT '2019-07-23 10:00 America/New_York +/- 5 minutes'::local_datetime AS t;
ALTER EXTENSION ultimate_datetime UPDATE;
SELECT t, zone_abbreviation(t), to_unix(t), (SELECT extversion FROM pg_extension WHERE extname = 'ultimate_datetime') FROM saved;
DROP TABLE saved;
DROP EXTENSION ultimate_datetime;
