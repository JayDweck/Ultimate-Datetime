-- Changes from version 1.0 to 1.1, for version 2.3.0 of the library.  Install with: ALTER EXTENSION ultimate_datetime UPDATE;
-- CREATE EXTENSION also runs this, after the script for 1.0.
\echo Use "ALTER EXTENSION ultimate_datetime UPDATE TO '1.1'" to load this file. \quit

-- Other counts of time, which ignore the uncertainty.  The number of seconds in Unix time has no leap seconds.
CREATE FUNCTION to_unix(tai_datetime) RETURNS numeric AS 'MODULE_PATHNAME', 'time_to_unix' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION to_julian_date(tai_datetime) RETURNS double precision AS 'MODULE_PATHNAME', 'time_to_julian_date' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION gps_week(tai_datetime) RETURNS bigint AS 'MODULE_PATHNAME', 'time_gps_week' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION gps_seconds(tai_datetime) RETURNS numeric AS 'MODULE_PATHNAME', 'time_gps_seconds' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION to_unix(utc_datetime) RETURNS numeric AS 'MODULE_PATHNAME', 'time_to_unix' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION to_julian_date(utc_datetime) RETURNS double precision AS 'MODULE_PATHNAME', 'time_to_julian_date' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION gps_week(utc_datetime) RETURNS bigint AS 'MODULE_PATHNAME', 'time_gps_week' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION gps_seconds(utc_datetime) RETURNS numeric AS 'MODULE_PATHNAME', 'time_gps_seconds' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION to_unix(local_datetime) RETURNS numeric AS 'MODULE_PATHNAME', 'time_to_unix' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION to_julian_date(local_datetime) RETURNS double precision AS 'MODULE_PATHNAME', 'time_to_julian_date' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION gps_week(local_datetime) RETURNS bigint AS 'MODULE_PATHNAME', 'time_gps_week' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION gps_seconds(local_datetime) RETURNS numeric AS 'MODULE_PATHNAME', 'time_gps_seconds' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION from_unix(seconds numeric) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'time_from_unix' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION from_julian_date(julian_date numeric) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'time_from_julian_date' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION from_gps(week bigint, seconds numeric DEFAULT 0) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'time_from_gps' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;

-- Round to the start of a unit, or of several, such as 15 minutes.  A local time is rounded in its time zone.
CREATE FUNCTION round_to(unit text, t tai_datetime, count integer DEFAULT 1) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'tai_round_to' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION round_to(unit text, t utc_datetime, count integer DEFAULT 1) RETURNS utc_datetime AS 'MODULE_PATHNAME', 'utc_round_to' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION round_to(unit text, t local_datetime, count integer DEFAULT 1) RETURNS local_datetime AS 'MODULE_PATHNAME', 'local_round_to' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION round_down(unit text, t tai_datetime, count integer DEFAULT 1) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'tai_round_down' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION round_down(unit text, t utc_datetime, count integer DEFAULT 1) RETURNS utc_datetime AS 'MODULE_PATHNAME', 'utc_round_down' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION round_down(unit text, t local_datetime, count integer DEFAULT 1) RETURNS local_datetime AS 'MODULE_PATHNAME', 'local_round_down' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION round_up(unit text, t tai_datetime, count integer DEFAULT 1) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'tai_round_up' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION round_up(unit text, t utc_datetime, count integer DEFAULT 1) RETURNS utc_datetime AS 'MODULE_PATHNAME', 'utc_round_up' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION round_up(unit text, t local_datetime, count integer DEFAULT 1) RETURNS local_datetime AS 'MODULE_PATHNAME', 'local_round_up' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;

-- What the clocks of the time zone are called, such as EST or EDT
CREATE FUNCTION zone_abbreviation(local_datetime) RETURNS text AS 'MODULE_PATHNAME', 'local_datetime_abbreviation' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;

-- The probability that the first is before the second.  Every time in a range is equally likely, and the errors are separate.
CREATE FUNCTION probability_before(utc_datetime, utc_datetime) RETURNS double precision AS 'MODULE_PATHNAME', 'uncertain_time_probability_before' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION probability_before(local_datetime, local_datetime) RETURNS double precision AS 'MODULE_PATHNAME', 'uncertain_time_probability_before' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
