-- Types for exact times and lengths of time.  Install with: CREATE EXTENSION ultimate_datetime;
\echo Use "CREATE EXTENSION ultimate_datetime" to load this file. \quit


CREATE TYPE tai_datetime;
CREATE FUNCTION tai_datetime_in(cstring) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'tai_datetime_in' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_datetime_out(tai_datetime) RETURNS cstring AS 'MODULE_PATHNAME', 'tai_datetime_out' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_datetime_recv(internal) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'tai_datetime_recv' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_datetime_send(tai_datetime) RETURNS bytea AS 'MODULE_PATHNAME', 'tai_send' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE TYPE tai_datetime (
	INPUT = tai_datetime_in, OUTPUT = tai_datetime_out, RECEIVE = tai_datetime_recv, SEND = tai_datetime_send,
	INTERNALLENGTH = 16, ALIGNMENT = double, STORAGE = plain,
	CATEGORY = 't', PREFERRED = true -- So that tai_part('hour', '2020-01-01') is not ambiguous
);

CREATE TYPE tai_duration;
CREATE FUNCTION tai_duration_in(cstring) RETURNS tai_duration AS 'MODULE_PATHNAME', 'tai_duration_in' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_duration_out(tai_duration) RETURNS cstring AS 'MODULE_PATHNAME', 'tai_duration_out' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_duration_recv(internal) RETURNS tai_duration AS 'MODULE_PATHNAME', 'tai_duration_recv' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_duration_send(tai_duration) RETURNS bytea AS 'MODULE_PATHNAME', 'tai_send' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE TYPE tai_duration (
	INPUT = tai_duration_in, OUTPUT = tai_duration_out, RECEIVE = tai_duration_recv, SEND = tai_duration_send,
	INTERNALLENGTH = 16, ALIGNMENT = double, STORAGE = plain
);

COMMENT ON TYPE tai_datetime IS 'An exact instant, stored as a TAI count and written as UTC';
COMMENT ON TYPE tai_duration IS 'An exact length of time, to an attosecond';

-- Comparisons and indexes of tai_datetime
CREATE FUNCTION tai_datetime_eq(tai_datetime, tai_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'tai_eq' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_datetime_ne(tai_datetime, tai_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'tai_ne' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_datetime_lt(tai_datetime, tai_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'tai_lt' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_datetime_le(tai_datetime, tai_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'tai_le' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_datetime_gt(tai_datetime, tai_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'tai_gt' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_datetime_ge(tai_datetime, tai_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'tai_ge' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_datetime_cmp(tai_datetime, tai_datetime) RETURNS integer AS 'MODULE_PATHNAME', 'tai_cmp' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_datetime_sortsupport(internal) RETURNS void AS 'MODULE_PATHNAME', 'tai_sortsupport' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_datetime_hash(tai_datetime) RETURNS integer AS 'MODULE_PATHNAME', 'tai_hash' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_datetime_hash_extended(tai_datetime, bigint) RETURNS bigint AS 'MODULE_PATHNAME', 'tai_hash_extended' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_datetime_smaller(tai_datetime, tai_datetime) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'tai_smaller' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_datetime_larger(tai_datetime, tai_datetime) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'tai_larger' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_datetime_in_range(tai_datetime, tai_datetime, tai_duration, boolean, boolean) RETURNS boolean AS 'MODULE_PATHNAME', 'tai_in_range' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR = (LEFTARG = tai_datetime, RIGHTARG = tai_datetime, FUNCTION = tai_datetime_eq, COMMUTATOR = =, NEGATOR = <>, RESTRICT = eqsel, JOIN = eqjoinsel, HASHES, MERGES);
CREATE OPERATOR <> (LEFTARG = tai_datetime, RIGHTARG = tai_datetime, FUNCTION = tai_datetime_ne, COMMUTATOR = <>, NEGATOR = =, RESTRICT = neqsel, JOIN = neqjoinsel);
CREATE OPERATOR < (LEFTARG = tai_datetime, RIGHTARG = tai_datetime, FUNCTION = tai_datetime_lt, COMMUTATOR = >, NEGATOR = >=, RESTRICT = scalarltsel, JOIN = scalarltjoinsel);
CREATE OPERATOR <= (LEFTARG = tai_datetime, RIGHTARG = tai_datetime, FUNCTION = tai_datetime_le, COMMUTATOR = >=, NEGATOR = >, RESTRICT = scalarlesel, JOIN = scalarlejoinsel);
CREATE OPERATOR > (LEFTARG = tai_datetime, RIGHTARG = tai_datetime, FUNCTION = tai_datetime_gt, COMMUTATOR = <, NEGATOR = <=, RESTRICT = scalargtsel, JOIN = scalargtjoinsel);
CREATE OPERATOR >= (LEFTARG = tai_datetime, RIGHTARG = tai_datetime, FUNCTION = tai_datetime_ge, COMMUTATOR = <=, NEGATOR = <, RESTRICT = scalargesel, JOIN = scalargejoinsel);
CREATE OPERATOR CLASS tai_datetime_ops DEFAULT FOR TYPE tai_datetime USING btree AS
	OPERATOR 1 <, OPERATOR 2 <=, OPERATOR 3 =, OPERATOR 4 >=, OPERATOR 5 >,
	FUNCTION 1 tai_datetime_cmp(tai_datetime, tai_datetime),
	FUNCTION 2 tai_datetime_sortsupport(internal),
	FUNCTION 3 (tai_datetime, tai_duration) tai_datetime_in_range(tai_datetime, tai_datetime, tai_duration, boolean, boolean);
CREATE OPERATOR CLASS tai_datetime_ops DEFAULT FOR TYPE tai_datetime USING hash AS
	OPERATOR 1 =, FUNCTION 1 tai_datetime_hash(tai_datetime), FUNCTION 2 tai_datetime_hash_extended(tai_datetime, bigint);
CREATE OPERATOR CLASS tai_datetime_minmax_ops DEFAULT FOR TYPE tai_datetime USING brin AS
	OPERATOR 1 <, OPERATOR 2 <=, OPERATOR 3 =, OPERATOR 4 >=, OPERATOR 5 >,
	FUNCTION 1 brin_minmax_opcinfo(internal),
	FUNCTION 2 brin_minmax_add_value(internal, internal, internal, internal),
	FUNCTION 3 brin_minmax_consistent(internal, internal, internal),
	FUNCTION 4 brin_minmax_union(internal, internal, internal);
CREATE AGGREGATE min(tai_datetime) (SFUNC = tai_datetime_smaller, STYPE = tai_datetime, SORTOP = <, COMBINEFUNC = tai_datetime_smaller, PARALLEL = SAFE);
CREATE AGGREGATE max(tai_datetime) (SFUNC = tai_datetime_larger, STYPE = tai_datetime, SORTOP = >, COMBINEFUNC = tai_datetime_larger, PARALLEL = SAFE);

-- Comparisons and indexes of tai_duration
CREATE FUNCTION tai_duration_eq(tai_duration, tai_duration) RETURNS boolean AS 'MODULE_PATHNAME', 'tai_eq' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_duration_ne(tai_duration, tai_duration) RETURNS boolean AS 'MODULE_PATHNAME', 'tai_ne' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_duration_lt(tai_duration, tai_duration) RETURNS boolean AS 'MODULE_PATHNAME', 'tai_lt' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_duration_le(tai_duration, tai_duration) RETURNS boolean AS 'MODULE_PATHNAME', 'tai_le' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_duration_gt(tai_duration, tai_duration) RETURNS boolean AS 'MODULE_PATHNAME', 'tai_gt' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_duration_ge(tai_duration, tai_duration) RETURNS boolean AS 'MODULE_PATHNAME', 'tai_ge' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_duration_cmp(tai_duration, tai_duration) RETURNS integer AS 'MODULE_PATHNAME', 'tai_cmp' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_duration_sortsupport(internal) RETURNS void AS 'MODULE_PATHNAME', 'tai_sortsupport' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_duration_hash(tai_duration) RETURNS integer AS 'MODULE_PATHNAME', 'tai_hash' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_duration_hash_extended(tai_duration, bigint) RETURNS bigint AS 'MODULE_PATHNAME', 'tai_hash_extended' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_duration_smaller(tai_duration, tai_duration) RETURNS tai_duration AS 'MODULE_PATHNAME', 'tai_smaller' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_duration_larger(tai_duration, tai_duration) RETURNS tai_duration AS 'MODULE_PATHNAME', 'tai_larger' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_duration_in_range(tai_duration, tai_duration, tai_duration, boolean, boolean) RETURNS boolean AS 'MODULE_PATHNAME', 'tai_in_range' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR = (LEFTARG = tai_duration, RIGHTARG = tai_duration, FUNCTION = tai_duration_eq, COMMUTATOR = =, NEGATOR = <>, RESTRICT = eqsel, JOIN = eqjoinsel, HASHES, MERGES);
CREATE OPERATOR <> (LEFTARG = tai_duration, RIGHTARG = tai_duration, FUNCTION = tai_duration_ne, COMMUTATOR = <>, NEGATOR = =, RESTRICT = neqsel, JOIN = neqjoinsel);
CREATE OPERATOR < (LEFTARG = tai_duration, RIGHTARG = tai_duration, FUNCTION = tai_duration_lt, COMMUTATOR = >, NEGATOR = >=, RESTRICT = scalarltsel, JOIN = scalarltjoinsel);
CREATE OPERATOR <= (LEFTARG = tai_duration, RIGHTARG = tai_duration, FUNCTION = tai_duration_le, COMMUTATOR = >=, NEGATOR = >, RESTRICT = scalarlesel, JOIN = scalarlejoinsel);
CREATE OPERATOR > (LEFTARG = tai_duration, RIGHTARG = tai_duration, FUNCTION = tai_duration_gt, COMMUTATOR = <, NEGATOR = <=, RESTRICT = scalargtsel, JOIN = scalargtjoinsel);
CREATE OPERATOR >= (LEFTARG = tai_duration, RIGHTARG = tai_duration, FUNCTION = tai_duration_ge, COMMUTATOR = <=, NEGATOR = <, RESTRICT = scalargesel, JOIN = scalargejoinsel);
CREATE OPERATOR CLASS tai_duration_ops DEFAULT FOR TYPE tai_duration USING btree AS
	OPERATOR 1 <, OPERATOR 2 <=, OPERATOR 3 =, OPERATOR 4 >=, OPERATOR 5 >,
	FUNCTION 1 tai_duration_cmp(tai_duration, tai_duration),
	FUNCTION 2 tai_duration_sortsupport(internal),
	FUNCTION 3 (tai_duration, tai_duration) tai_duration_in_range(tai_duration, tai_duration, tai_duration, boolean, boolean);
CREATE OPERATOR CLASS tai_duration_ops DEFAULT FOR TYPE tai_duration USING hash AS
	OPERATOR 1 =, FUNCTION 1 tai_duration_hash(tai_duration), FUNCTION 2 tai_duration_hash_extended(tai_duration, bigint);
CREATE OPERATOR CLASS tai_duration_minmax_ops DEFAULT FOR TYPE tai_duration USING brin AS
	OPERATOR 1 <, OPERATOR 2 <=, OPERATOR 3 =, OPERATOR 4 >=, OPERATOR 5 >,
	FUNCTION 1 brin_minmax_opcinfo(internal),
	FUNCTION 2 brin_minmax_add_value(internal, internal, internal, internal),
	FUNCTION 3 brin_minmax_consistent(internal, internal, internal),
	FUNCTION 4 brin_minmax_union(internal, internal, internal);
CREATE AGGREGATE min(tai_duration) (SFUNC = tai_duration_smaller, STYPE = tai_duration, SORTOP = <, COMBINEFUNC = tai_duration_smaller, PARALLEL = SAFE);
CREATE AGGREGATE max(tai_duration) (SFUNC = tai_duration_larger, STYPE = tai_duration, SORTOP = >, COMBINEFUNC = tai_duration_larger, PARALLEL = SAFE);

-- Arithmetic
CREATE FUNCTION tai_datetime_mi(tai_datetime, tai_datetime) RETURNS tai_duration AS 'MODULE_PATHNAME', 'tai_datetime_mi' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR - (LEFTARG = tai_datetime, RIGHTARG = tai_datetime, FUNCTION = tai_datetime_mi);
CREATE FUNCTION tai_datetime_pl_duration(tai_datetime, tai_duration) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'tai_datetime_pl_duration' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR + (LEFTARG = tai_datetime, RIGHTARG = tai_duration, FUNCTION = tai_datetime_pl_duration, COMMUTATOR = +);
CREATE FUNCTION tai_duration_pl_datetime(tai_duration, tai_datetime) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'tai_duration_pl_datetime' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR + (LEFTARG = tai_duration, RIGHTARG = tai_datetime, FUNCTION = tai_duration_pl_datetime, COMMUTATOR = +);
CREATE FUNCTION tai_datetime_mi_duration(tai_datetime, tai_duration) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'tai_datetime_mi_duration' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR - (LEFTARG = tai_datetime, RIGHTARG = tai_duration, FUNCTION = tai_datetime_mi_duration);
CREATE FUNCTION tai_duration_um(tai_duration) RETURNS tai_duration AS 'MODULE_PATHNAME', 'tai_duration_um' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR - (RIGHTARG = tai_duration, FUNCTION = tai_duration_um);
CREATE FUNCTION tai_duration_pl(tai_duration, tai_duration) RETURNS tai_duration AS 'MODULE_PATHNAME', 'tai_duration_pl' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR + (LEFTARG = tai_duration, RIGHTARG = tai_duration, FUNCTION = tai_duration_pl, COMMUTATOR = +);
CREATE FUNCTION tai_duration_mi(tai_duration, tai_duration) RETURNS tai_duration AS 'MODULE_PATHNAME', 'tai_duration_mi' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR - (LEFTARG = tai_duration, RIGHTARG = tai_duration, FUNCTION = tai_duration_mi);
CREATE FUNCTION tai_duration_mul(tai_duration, bigint) RETURNS tai_duration AS 'MODULE_PATHNAME', 'tai_duration_mul' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR * (LEFTARG = tai_duration, RIGHTARG = bigint, FUNCTION = tai_duration_mul);
CREATE FUNCTION tai_duration_div(tai_duration, tai_duration) RETURNS double precision AS 'MODULE_PATHNAME', 'tai_duration_div' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR / (LEFTARG = tai_duration, RIGHTARG = tai_duration, FUNCTION = tai_duration_div);
CREATE AGGREGATE sum(tai_duration) (SFUNC = tai_duration_pl, STYPE = tai_duration, COMBINEFUNC = tai_duration_pl, PARALLEL = SAFE);

-- Parts of a date, and grouping by time
CREATE FUNCTION tai_part(text, tai_datetime) RETURNS numeric AS 'MODULE_PATHNAME', 'tai_part' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_trunc(text, tai_datetime) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'tai_trunc' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_bucket(width tai_duration, t tai_datetime, origin tai_datetime DEFAULT '2000-01-01') RETURNS tai_datetime AS 'MODULE_PATHNAME', 'tai_bucket' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_seconds(tai_datetime) RETURNS bigint AS 'MODULE_PATHNAME', 'tai_seconds' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;

-- Conversions
CREATE FUNCTION tai_datetime(timestamptz) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'timestamptz_to_tai_datetime' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_datetime_to_timestamptz(tai_datetime) RETURNS timestamptz AS 'MODULE_PATHNAME', 'tai_datetime_to_timestamptz' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_duration(interval) RETURNS tai_duration AS 'MODULE_PATHNAME', 'interval_to_tai_duration' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_duration(numeric) RETURNS tai_duration AS 'MODULE_PATHNAME', 'numeric_to_tai_duration' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_duration_to_numeric(tai_duration) RETURNS numeric AS 'MODULE_PATHNAME', 'tai_duration_to_numeric' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_duration_to_float8(tai_duration) RETURNS double precision AS 'MODULE_PATHNAME', 'tai_duration_to_float8' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE CAST (timestamptz AS tai_datetime) WITH FUNCTION tai_datetime(timestamptz) AS ASSIGNMENT;
CREATE CAST (tai_datetime AS timestamptz) WITH FUNCTION tai_datetime_to_timestamptz(tai_datetime);
CREATE CAST (interval AS tai_duration) WITH FUNCTION tai_duration(interval) AS ASSIGNMENT;
CREATE CAST (numeric AS tai_duration) WITH FUNCTION tai_duration(numeric);
CREATE CAST (tai_duration AS numeric) WITH FUNCTION tai_duration_to_numeric(tai_duration);
CREATE CAST (tai_duration AS double precision) WITH FUNCTION tai_duration_to_float8(tai_duration);

-- Periods, such as '[2020-01-01, 2020-02-01)'::tai_range
CREATE FUNCTION tai_range_subdiff(tai_datetime, tai_datetime) RETURNS double precision AS 'MODULE_PATHNAME', 'tai_range_subdiff' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE TYPE tai_range AS RANGE (SUBTYPE = tai_datetime, SUBTYPE_DIFF = tai_range_subdiff);

-- Times and numbers with uncertainty, and time zones

CREATE TYPE utc_datetime;
CREATE FUNCTION utc_datetime_in(cstring) RETURNS utc_datetime AS 'MODULE_PATHNAME', 'utc_datetime_in' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION utc_datetime_out(utc_datetime) RETURNS cstring AS 'MODULE_PATHNAME', 'utc_datetime_out' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION utc_datetime_recv(internal) RETURNS utc_datetime AS 'MODULE_PATHNAME', 'utc_datetime_recv' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION utc_datetime_send(utc_datetime) RETURNS bytea AS 'MODULE_PATHNAME', 'utc_datetime_send' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE TYPE utc_datetime (
	INPUT = utc_datetime_in, OUTPUT = utc_datetime_out, RECEIVE = utc_datetime_recv, SEND = utc_datetime_send,
	INTERNALLENGTH = 24, ALIGNMENT = double, STORAGE = plain, CATEGORY = 't'
);
COMMENT ON TYPE utc_datetime IS 'A time in UTC, with a precision and an uncertainty';

CREATE TYPE local_datetime;
CREATE FUNCTION local_datetime_in(cstring) RETURNS local_datetime AS 'MODULE_PATHNAME', 'local_datetime_in' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION local_datetime_out(local_datetime) RETURNS cstring AS 'MODULE_PATHNAME', 'local_datetime_out' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION local_datetime_recv(internal) RETURNS local_datetime AS 'MODULE_PATHNAME', 'local_datetime_recv' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION local_datetime_send(local_datetime) RETURNS bytea AS 'MODULE_PATHNAME', 'local_datetime_send' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE TYPE local_datetime (
	INPUT = local_datetime_in, OUTPUT = local_datetime_out, RECEIVE = local_datetime_recv, SEND = local_datetime_send,
	INTERNALLENGTH = 32, ALIGNMENT = double, STORAGE = plain, CATEGORY = 't'
);
COMMENT ON TYPE local_datetime IS 'A time in a time zone, with a precision and an uncertainty';

CREATE TYPE uncertain_double;
CREATE FUNCTION uncertain_double_in(cstring) RETURNS uncertain_double AS 'MODULE_PATHNAME', 'uncertain_double_in' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertain_double_out(uncertain_double) RETURNS cstring AS 'MODULE_PATHNAME', 'uncertain_double_out' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertain_double_recv(internal) RETURNS uncertain_double AS 'MODULE_PATHNAME', 'uncertain_double_recv' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertain_double_send(uncertain_double) RETURNS bytea AS 'MODULE_PATHNAME', 'uncertain_double_send' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE TYPE uncertain_double (
	INPUT = uncertain_double_in, OUTPUT = uncertain_double_out, RECEIVE = uncertain_double_recv, SEND = uncertain_double_send,
	INTERNALLENGTH = 16, ALIGNMENT = double, STORAGE = plain
);
COMMENT ON TYPE uncertain_double IS 'A number with an uncertainty';

-- Order and indexes of utc_datetime, by the value and then the uncertainty.  Unlike in other languages, < does not mean must be less.
CREATE FUNCTION utc_datetime_eq(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_eq' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION utc_datetime_ne(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_ne' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION utc_datetime_lt(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_lt' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION utc_datetime_le(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_le' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION utc_datetime_gt(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_gt' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION utc_datetime_ge(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_ge' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION utc_datetime_cmp(utc_datetime, utc_datetime) RETURNS integer AS 'MODULE_PATHNAME', 'uncertain_time_cmp' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION utc_datetime_sortsupport(internal) RETURNS void AS 'MODULE_PATHNAME', 'uncertain_time_sortsupport' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION utc_datetime_hash(utc_datetime) RETURNS integer AS 'MODULE_PATHNAME', 'tai_hash' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION utc_datetime_hash_extended(utc_datetime, bigint) RETURNS bigint AS 'MODULE_PATHNAME', 'tai_hash_extended' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION utc_datetime_smaller(utc_datetime, utc_datetime) RETURNS utc_datetime AS 'MODULE_PATHNAME', 'uncertain_time_smaller' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION utc_datetime_larger(utc_datetime, utc_datetime) RETURNS utc_datetime AS 'MODULE_PATHNAME', 'uncertain_time_larger' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION utc_datetime_in_range(utc_datetime, utc_datetime, tai_duration, boolean, boolean) RETURNS boolean AS 'MODULE_PATHNAME', 'tai_in_range' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR = (LEFTARG = utc_datetime, RIGHTARG = utc_datetime, FUNCTION = utc_datetime_eq, COMMUTATOR = =, NEGATOR = <>, RESTRICT = eqsel, JOIN = eqjoinsel, HASHES, MERGES);
CREATE OPERATOR <> (LEFTARG = utc_datetime, RIGHTARG = utc_datetime, FUNCTION = utc_datetime_ne, COMMUTATOR = <>, NEGATOR = =, RESTRICT = neqsel, JOIN = neqjoinsel);
CREATE OPERATOR < (LEFTARG = utc_datetime, RIGHTARG = utc_datetime, FUNCTION = utc_datetime_lt, COMMUTATOR = >, NEGATOR = >=, RESTRICT = scalarltsel, JOIN = scalarltjoinsel);
CREATE OPERATOR <= (LEFTARG = utc_datetime, RIGHTARG = utc_datetime, FUNCTION = utc_datetime_le, COMMUTATOR = >=, NEGATOR = >, RESTRICT = scalarlesel, JOIN = scalarlejoinsel);
CREATE OPERATOR > (LEFTARG = utc_datetime, RIGHTARG = utc_datetime, FUNCTION = utc_datetime_gt, COMMUTATOR = <, NEGATOR = <=, RESTRICT = scalargtsel, JOIN = scalargtjoinsel);
CREATE OPERATOR >= (LEFTARG = utc_datetime, RIGHTARG = utc_datetime, FUNCTION = utc_datetime_ge, COMMUTATOR = <=, NEGATOR = <, RESTRICT = scalargesel, JOIN = scalargejoinsel);
CREATE OPERATOR CLASS utc_datetime_ops DEFAULT FOR TYPE utc_datetime USING btree AS
	OPERATOR 1 <, OPERATOR 2 <=, OPERATOR 3 =, OPERATOR 4 >=, OPERATOR 5 >,
	FUNCTION 1 utc_datetime_cmp(utc_datetime, utc_datetime),
	FUNCTION 2 utc_datetime_sortsupport(internal),
	FUNCTION 3 (utc_datetime, tai_duration) utc_datetime_in_range(utc_datetime, utc_datetime, tai_duration, boolean, boolean);
CREATE OPERATOR CLASS utc_datetime_ops DEFAULT FOR TYPE utc_datetime USING hash AS
	OPERATOR 1 =, FUNCTION 1 utc_datetime_hash(utc_datetime), FUNCTION 2 utc_datetime_hash_extended(utc_datetime, bigint);
CREATE OPERATOR CLASS utc_datetime_minmax_ops DEFAULT FOR TYPE utc_datetime USING brin AS
	OPERATOR 1 <, OPERATOR 2 <=, OPERATOR 3 =, OPERATOR 4 >=, OPERATOR 5 >,
	FUNCTION 1 brin_minmax_opcinfo(internal),
	FUNCTION 2 brin_minmax_add_value(internal, internal, internal, internal),
	FUNCTION 3 brin_minmax_consistent(internal, internal, internal),
	FUNCTION 4 brin_minmax_union(internal, internal, internal);
CREATE AGGREGATE min(utc_datetime) (SFUNC = utc_datetime_smaller, STYPE = utc_datetime, SORTOP = <, COMBINEFUNC = utc_datetime_smaller, PARALLEL = SAFE);
CREATE AGGREGATE max(utc_datetime) (SFUNC = utc_datetime_larger, STYPE = utc_datetime, SORTOP = >, COMBINEFUNC = utc_datetime_larger, PARALLEL = SAFE);

-- Order and indexes of local_datetime, by the value and then the uncertainty.  Unlike in other languages, < does not mean must be less.
CREATE FUNCTION local_datetime_eq(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_eq' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION local_datetime_ne(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_ne' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION local_datetime_lt(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_lt' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION local_datetime_le(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_le' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION local_datetime_gt(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_gt' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION local_datetime_ge(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_ge' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION local_datetime_cmp(local_datetime, local_datetime) RETURNS integer AS 'MODULE_PATHNAME', 'uncertain_time_cmp' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION local_datetime_sortsupport(internal) RETURNS void AS 'MODULE_PATHNAME', 'uncertain_time_sortsupport' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION local_datetime_hash(local_datetime) RETURNS integer AS 'MODULE_PATHNAME', 'tai_hash' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION local_datetime_hash_extended(local_datetime, bigint) RETURNS bigint AS 'MODULE_PATHNAME', 'tai_hash_extended' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION local_datetime_smaller(local_datetime, local_datetime) RETURNS local_datetime AS 'MODULE_PATHNAME', 'uncertain_time_smaller' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION local_datetime_larger(local_datetime, local_datetime) RETURNS local_datetime AS 'MODULE_PATHNAME', 'uncertain_time_larger' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION local_datetime_in_range(local_datetime, local_datetime, tai_duration, boolean, boolean) RETURNS boolean AS 'MODULE_PATHNAME', 'tai_in_range' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR = (LEFTARG = local_datetime, RIGHTARG = local_datetime, FUNCTION = local_datetime_eq, COMMUTATOR = =, NEGATOR = <>, RESTRICT = eqsel, JOIN = eqjoinsel, HASHES, MERGES);
CREATE OPERATOR <> (LEFTARG = local_datetime, RIGHTARG = local_datetime, FUNCTION = local_datetime_ne, COMMUTATOR = <>, NEGATOR = =, RESTRICT = neqsel, JOIN = neqjoinsel);
CREATE OPERATOR < (LEFTARG = local_datetime, RIGHTARG = local_datetime, FUNCTION = local_datetime_lt, COMMUTATOR = >, NEGATOR = >=, RESTRICT = scalarltsel, JOIN = scalarltjoinsel);
CREATE OPERATOR <= (LEFTARG = local_datetime, RIGHTARG = local_datetime, FUNCTION = local_datetime_le, COMMUTATOR = >=, NEGATOR = >, RESTRICT = scalarlesel, JOIN = scalarlejoinsel);
CREATE OPERATOR > (LEFTARG = local_datetime, RIGHTARG = local_datetime, FUNCTION = local_datetime_gt, COMMUTATOR = <, NEGATOR = <=, RESTRICT = scalargtsel, JOIN = scalargtjoinsel);
CREATE OPERATOR >= (LEFTARG = local_datetime, RIGHTARG = local_datetime, FUNCTION = local_datetime_ge, COMMUTATOR = <=, NEGATOR = <, RESTRICT = scalargesel, JOIN = scalargejoinsel);
CREATE OPERATOR CLASS local_datetime_ops DEFAULT FOR TYPE local_datetime USING btree AS
	OPERATOR 1 <, OPERATOR 2 <=, OPERATOR 3 =, OPERATOR 4 >=, OPERATOR 5 >,
	FUNCTION 1 local_datetime_cmp(local_datetime, local_datetime),
	FUNCTION 2 local_datetime_sortsupport(internal),
	FUNCTION 3 (local_datetime, tai_duration) local_datetime_in_range(local_datetime, local_datetime, tai_duration, boolean, boolean);
CREATE OPERATOR CLASS local_datetime_ops DEFAULT FOR TYPE local_datetime USING hash AS
	OPERATOR 1 =, FUNCTION 1 local_datetime_hash(local_datetime), FUNCTION 2 local_datetime_hash_extended(local_datetime, bigint);
CREATE OPERATOR CLASS local_datetime_minmax_ops DEFAULT FOR TYPE local_datetime USING brin AS
	OPERATOR 1 <, OPERATOR 2 <=, OPERATOR 3 =, OPERATOR 4 >=, OPERATOR 5 >,
	FUNCTION 1 brin_minmax_opcinfo(internal),
	FUNCTION 2 brin_minmax_add_value(internal, internal, internal, internal),
	FUNCTION 3 brin_minmax_consistent(internal, internal, internal),
	FUNCTION 4 brin_minmax_union(internal, internal, internal);
CREATE AGGREGATE min(local_datetime) (SFUNC = local_datetime_smaller, STYPE = local_datetime, SORTOP = <, COMBINEFUNC = local_datetime_smaller, PARALLEL = SAFE);
CREATE AGGREGATE max(local_datetime) (SFUNC = local_datetime_larger, STYPE = local_datetime, SORTOP = >, COMBINEFUNC = local_datetime_larger, PARALLEL = SAFE);

-- Order and indexes of uncertain_double, by the value and then the uncertainty.  Unlike in other languages, < does not mean must be less.
CREATE FUNCTION uncertain_double_eq(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_eq' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertain_double_ne(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_ne' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertain_double_lt(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_lt' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertain_double_le(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_le' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertain_double_gt(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_gt' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertain_double_ge(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_ge' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertain_double_cmp(uncertain_double, uncertain_double) RETURNS integer AS 'MODULE_PATHNAME', 'uncertain_double_cmp' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertain_double_sortsupport(internal) RETURNS void AS 'MODULE_PATHNAME', 'uncertain_double_sortsupport' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertain_double_hash(uncertain_double) RETURNS integer AS 'MODULE_PATHNAME', 'uncertain_double_hash' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertain_double_hash_extended(uncertain_double, bigint) RETURNS bigint AS 'MODULE_PATHNAME', 'uncertain_double_hash_extended' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertain_double_smaller(uncertain_double, uncertain_double) RETURNS uncertain_double AS 'MODULE_PATHNAME', 'uncertain_double_smaller' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertain_double_larger(uncertain_double, uncertain_double) RETURNS uncertain_double AS 'MODULE_PATHNAME', 'uncertain_double_larger' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR = (LEFTARG = uncertain_double, RIGHTARG = uncertain_double, FUNCTION = uncertain_double_eq, COMMUTATOR = =, NEGATOR = <>, RESTRICT = eqsel, JOIN = eqjoinsel, HASHES, MERGES);
CREATE OPERATOR <> (LEFTARG = uncertain_double, RIGHTARG = uncertain_double, FUNCTION = uncertain_double_ne, COMMUTATOR = <>, NEGATOR = =, RESTRICT = neqsel, JOIN = neqjoinsel);
CREATE OPERATOR < (LEFTARG = uncertain_double, RIGHTARG = uncertain_double, FUNCTION = uncertain_double_lt, COMMUTATOR = >, NEGATOR = >=, RESTRICT = scalarltsel, JOIN = scalarltjoinsel);
CREATE OPERATOR <= (LEFTARG = uncertain_double, RIGHTARG = uncertain_double, FUNCTION = uncertain_double_le, COMMUTATOR = >=, NEGATOR = >, RESTRICT = scalarlesel, JOIN = scalarlejoinsel);
CREATE OPERATOR > (LEFTARG = uncertain_double, RIGHTARG = uncertain_double, FUNCTION = uncertain_double_gt, COMMUTATOR = <, NEGATOR = <=, RESTRICT = scalargtsel, JOIN = scalargtjoinsel);
CREATE OPERATOR >= (LEFTARG = uncertain_double, RIGHTARG = uncertain_double, FUNCTION = uncertain_double_ge, COMMUTATOR = <=, NEGATOR = <, RESTRICT = scalargesel, JOIN = scalargejoinsel);
CREATE OPERATOR CLASS uncertain_double_ops DEFAULT FOR TYPE uncertain_double USING btree AS
	OPERATOR 1 <, OPERATOR 2 <=, OPERATOR 3 =, OPERATOR 4 >=, OPERATOR 5 >,
	FUNCTION 1 uncertain_double_cmp(uncertain_double, uncertain_double),
	FUNCTION 2 uncertain_double_sortsupport(internal);
CREATE OPERATOR CLASS uncertain_double_ops DEFAULT FOR TYPE uncertain_double USING hash AS
	OPERATOR 1 =, FUNCTION 1 uncertain_double_hash(uncertain_double), FUNCTION 2 uncertain_double_hash_extended(uncertain_double, bigint);
CREATE OPERATOR CLASS uncertain_double_minmax_ops DEFAULT FOR TYPE uncertain_double USING brin AS
	OPERATOR 1 <, OPERATOR 2 <=, OPERATOR 3 =, OPERATOR 4 >=, OPERATOR 5 >,
	FUNCTION 1 brin_minmax_opcinfo(internal),
	FUNCTION 2 brin_minmax_add_value(internal, internal, internal, internal),
	FUNCTION 3 brin_minmax_consistent(internal, internal, internal),
	FUNCTION 4 brin_minmax_union(internal, internal, internal);
CREATE AGGREGATE min(uncertain_double) (SFUNC = uncertain_double_smaller, STYPE = uncertain_double, SORTOP = <, COMBINEFUNC = uncertain_double_smaller, PARALLEL = SAFE);
CREATE AGGREGATE max(uncertain_double) (SFUNC = uncertain_double_larger, STYPE = uncertain_double, SORTOP = >, COMBINEFUNC = uncertain_double_larger, PARALLEL = SAFE);

-- Comparisons that consider uncertainty, with the meanings and names of the other languages
CREATE FUNCTION must_equal(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_must_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION must_equal(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_must_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION must_equal(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_must_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION may_not_equal(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_may_not_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION may_not_equal(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_may_not_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION may_not_equal(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_may_not_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_equal_midpoint(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_is_equal_midpoint' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_equal_midpoint(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_is_equal_midpoint' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_equal_midpoint(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_is_equal_midpoint' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_not_equal_midpoint(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_is_not_equal_midpoint' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_not_equal_midpoint(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_is_not_equal_midpoint' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_not_equal_midpoint(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_is_not_equal_midpoint' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION can_equal(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_can_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION can_equal(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_can_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION can_equal(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_can_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION cannot_equal(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_cannot_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION cannot_equal(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_cannot_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION cannot_equal(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_cannot_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_equal_range(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_is_equal_range' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_equal_range(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_is_equal_range' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_equal_range(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_is_equal_range' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_not_equal_range(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_is_not_equal_range' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_not_equal_range(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_is_not_equal_range' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_not_equal_range(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_is_not_equal_range' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION must_be_greater(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_must_be_greater' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION must_be_greater(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_must_be_greater' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION must_be_greater(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_must_be_greater' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION may_be_less_or_equal(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_may_be_less_or_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION may_be_less_or_equal(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_may_be_less_or_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION may_be_less_or_equal(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_may_be_less_or_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_greater_midpoint(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_is_greater_midpoint' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_greater_midpoint(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_is_greater_midpoint' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_greater_midpoint(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_is_greater_midpoint' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_less_or_equal_midpoint(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_is_less_or_equal_midpoint' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_less_or_equal_midpoint(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_is_less_or_equal_midpoint' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_less_or_equal_midpoint(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_is_less_or_equal_midpoint' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION can_be_greater(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_can_be_greater' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION can_be_greater(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_can_be_greater' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION can_be_greater(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_can_be_greater' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION must_be_less_or_equal(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_must_be_less_or_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION must_be_less_or_equal(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_must_be_less_or_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION must_be_less_or_equal(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_must_be_less_or_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION must_be_less(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_must_be_less' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION must_be_less(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_must_be_less' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION must_be_less(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_must_be_less' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION may_be_greater_or_equal(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_may_be_greater_or_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION may_be_greater_or_equal(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_may_be_greater_or_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION may_be_greater_or_equal(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_may_be_greater_or_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_less_midpoint(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_is_less_midpoint' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_less_midpoint(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_is_less_midpoint' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_less_midpoint(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_is_less_midpoint' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_greater_or_equal_midpoint(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_is_greater_or_equal_midpoint' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_greater_or_equal_midpoint(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_is_greater_or_equal_midpoint' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION is_greater_or_equal_midpoint(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_is_greater_or_equal_midpoint' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION can_be_less(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_can_be_less' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION can_be_less(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_can_be_less' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION can_be_less(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_can_be_less' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION must_be_greater_or_equal(utc_datetime, utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_must_be_greater_or_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION must_be_greater_or_equal(local_datetime, local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_time_must_be_greater_or_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION must_be_greater_or_equal(uncertain_double, uncertain_double) RETURNS boolean AS 'MODULE_PATHNAME', 'uncertain_double_must_be_greater_or_equal' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;

-- Create, read and convert times
CREATE FUNCTION utc_datetime(t tai_datetime, uncertainty text DEFAULT 'exact', keep_instant boolean DEFAULT false) RETURNS utc_datetime AS 'MODULE_PATHNAME', 'utc_datetime_create' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION local_datetime(t tai_datetime, zone text, uncertainty text DEFAULT 'exact', options text DEFAULT '') RETURNS local_datetime AS 'MODULE_PATHNAME', 'local_datetime_create' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION to_zone(utc_datetime, text) RETURNS local_datetime AS 'MODULE_PATHNAME', 'utc_datetime_to_zone' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION to_zone(local_datetime, text) RETURNS local_datetime AS 'MODULE_PATHNAME', 'local_datetime_to_zone' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION time_zone(local_datetime) RETURNS text AS 'MODULE_PATHNAME', 'local_datetime_zone' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION earliest(utc_datetime) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'uncertain_time_earliest' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION latest(utc_datetime) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'uncertain_time_latest' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_range(utc_datetime) RETURNS tai_range AS 'MODULE_PATHNAME', 'uncertain_time_range' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertainty(utc_datetime) RETURNS text AS 'MODULE_PATHNAME', 'uncertain_time_uncertainty' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertainty_seconds(utc_datetime) RETURNS double precision AS 'MODULE_PATHNAME', 'uncertain_time_uncertainty_seconds' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_part(text, utc_datetime) RETURNS numeric AS 'MODULE_PATHNAME', 'utc_datetime_part' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_seconds(utc_datetime) RETURNS bigint AS 'MODULE_PATHNAME', 'tai_seconds' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION needs_adjust(utc_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'utc_datetime_needs_adjust' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION adjust(utc_datetime) RETURNS utc_datetime AS 'MODULE_PATHNAME', 'utc_datetime_adjust' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION earliest(local_datetime) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'uncertain_time_earliest' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION latest(local_datetime) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'uncertain_time_latest' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_range(local_datetime) RETURNS tai_range AS 'MODULE_PATHNAME', 'uncertain_time_range' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertainty(local_datetime) RETURNS text AS 'MODULE_PATHNAME', 'uncertain_time_uncertainty' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertainty_seconds(local_datetime) RETURNS double precision AS 'MODULE_PATHNAME', 'uncertain_time_uncertainty_seconds' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_part(text, local_datetime) RETURNS numeric AS 'MODULE_PATHNAME', 'local_datetime_part' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_seconds(local_datetime) RETURNS bigint AS 'MODULE_PATHNAME', 'tai_seconds' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION needs_adjust(local_datetime) RETURNS boolean AS 'MODULE_PATHNAME', 'local_datetime_needs_adjust' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION adjust(local_datetime) RETURNS local_datetime AS 'MODULE_PATHNAME', 'local_datetime_adjust' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_trunc(text, local_datetime) RETURNS local_datetime AS 'MODULE_PATHNAME', 'local_datetime_trunc' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;

CREATE FUNCTION tai_datetime_to_utc(tai_datetime) RETURNS utc_datetime AS 'MODULE_PATHNAME', 'tai_datetime_to_utc' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION utc_datetime_to_tai(utc_datetime) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'uncertain_time_to_tai' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION local_datetime_to_utc(local_datetime) RETURNS utc_datetime AS 'MODULE_PATHNAME', 'local_datetime_to_utc' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION local_datetime_to_tai(local_datetime) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'uncertain_time_to_tai' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE CAST (tai_datetime AS utc_datetime) WITH FUNCTION tai_datetime_to_utc(tai_datetime) AS ASSIGNMENT;
CREATE CAST (utc_datetime AS tai_datetime) WITH FUNCTION utc_datetime_to_tai(utc_datetime);
CREATE CAST (local_datetime AS utc_datetime) WITH FUNCTION local_datetime_to_utc(local_datetime) AS ASSIGNMENT;
CREATE CAST (local_datetime AS tai_datetime) WITH FUNCTION local_datetime_to_tai(local_datetime);

CREATE FUNCTION utc_datetime_pl(utc_datetime, tai_duration) RETURNS utc_datetime AS 'MODULE_PATHNAME', 'utc_datetime_pl' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION utc_datetime_mi_duration(utc_datetime, tai_duration) RETURNS utc_datetime AS 'MODULE_PATHNAME', 'utc_datetime_mi_duration' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION utc_datetime_mi(utc_datetime, utc_datetime) RETURNS uncertain_double AS 'MODULE_PATHNAME', 'uncertain_time_mi' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR + (LEFTARG = utc_datetime, RIGHTARG = tai_duration, FUNCTION = utc_datetime_pl);
CREATE OPERATOR - (LEFTARG = utc_datetime, RIGHTARG = tai_duration, FUNCTION = utc_datetime_mi_duration);
CREATE OPERATOR - (LEFTARG = utc_datetime, RIGHTARG = utc_datetime, FUNCTION = utc_datetime_mi);
CREATE FUNCTION local_datetime_pl(local_datetime, tai_duration) RETURNS local_datetime AS 'MODULE_PATHNAME', 'local_datetime_pl' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION local_datetime_mi_duration(local_datetime, tai_duration) RETURNS local_datetime AS 'MODULE_PATHNAME', 'local_datetime_mi_duration' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION local_datetime_mi(local_datetime, local_datetime) RETURNS uncertain_double AS 'MODULE_PATHNAME', 'uncertain_time_mi' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR + (LEFTARG = local_datetime, RIGHTARG = tai_duration, FUNCTION = local_datetime_pl);
CREATE OPERATOR - (LEFTARG = local_datetime, RIGHTARG = tai_duration, FUNCTION = local_datetime_mi_duration);
CREATE OPERATOR - (LEFTARG = local_datetime, RIGHTARG = local_datetime, FUNCTION = local_datetime_mi);

-- Uncertain numbers
CREATE FUNCTION uncertain_double(value double precision, uncertainty double precision) RETURNS uncertain_double AS 'MODULE_PATHNAME', 'uncertain_double_create' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertainty(uncertain_double) RETURNS double precision AS 'MODULE_PATHNAME', 'uncertain_double_error' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertain_double_pl(uncertain_double, uncertain_double) RETURNS uncertain_double AS 'MODULE_PATHNAME', 'uncertain_double_pl' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR + (LEFTARG = uncertain_double, RIGHTARG = uncertain_double, FUNCTION = uncertain_double_pl, COMMUTATOR = +);
CREATE FUNCTION uncertain_double_mi(uncertain_double, uncertain_double) RETURNS uncertain_double AS 'MODULE_PATHNAME', 'uncertain_double_mi' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR - (LEFTARG = uncertain_double, RIGHTARG = uncertain_double, FUNCTION = uncertain_double_mi);
CREATE FUNCTION uncertain_double_mul(uncertain_double, uncertain_double) RETURNS uncertain_double AS 'MODULE_PATHNAME', 'uncertain_double_mul' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR * (LEFTARG = uncertain_double, RIGHTARG = uncertain_double, FUNCTION = uncertain_double_mul, COMMUTATOR = *);
CREATE FUNCTION uncertain_double_div(uncertain_double, uncertain_double) RETURNS uncertain_double AS 'MODULE_PATHNAME', 'uncertain_double_div' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR / (LEFTARG = uncertain_double, RIGHTARG = uncertain_double, FUNCTION = uncertain_double_div);
CREATE FUNCTION uncertain_double_um(uncertain_double) RETURNS uncertain_double AS 'MODULE_PATHNAME', 'uncertain_double_um' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE OPERATOR - (RIGHTARG = uncertain_double, FUNCTION = uncertain_double_um);
CREATE FUNCTION float8_to_uncertain_double(double precision) RETURNS uncertain_double AS 'MODULE_PATHNAME', 'float8_to_uncertain_double' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertain_double_to_float8(uncertain_double) RETURNS double precision AS 'MODULE_PATHNAME', 'uncertain_double_to_float8' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
-- Other numbers become a double precision
CREATE FUNCTION uncertain_double_pl_number(uncertain_double, double precision) RETURNS uncertain_double LANGUAGE SQL IMMUTABLE STRICT PARALLEL SAFE
	RETURN $1 + float8_to_uncertain_double($2);
CREATE FUNCTION number_pl_uncertain_double(double precision, uncertain_double) RETURNS uncertain_double LANGUAGE SQL IMMUTABLE STRICT PARALLEL SAFE
	RETURN float8_to_uncertain_double($1) + $2;
CREATE OPERATOR + (LEFTARG = uncertain_double, RIGHTARG = double precision, FUNCTION = uncertain_double_pl_number, COMMUTATOR = +);
CREATE OPERATOR + (LEFTARG = double precision, RIGHTARG = uncertain_double, FUNCTION = number_pl_uncertain_double, COMMUTATOR = +);
CREATE FUNCTION uncertain_double_mi_number(uncertain_double, double precision) RETURNS uncertain_double LANGUAGE SQL IMMUTABLE STRICT PARALLEL SAFE
	RETURN $1 - float8_to_uncertain_double($2);
CREATE FUNCTION number_mi_uncertain_double(double precision, uncertain_double) RETURNS uncertain_double LANGUAGE SQL IMMUTABLE STRICT PARALLEL SAFE
	RETURN float8_to_uncertain_double($1) - $2;
CREATE OPERATOR - (LEFTARG = uncertain_double, RIGHTARG = double precision, FUNCTION = uncertain_double_mi_number);
CREATE OPERATOR - (LEFTARG = double precision, RIGHTARG = uncertain_double, FUNCTION = number_mi_uncertain_double);
CREATE FUNCTION uncertain_double_mul_number(uncertain_double, double precision) RETURNS uncertain_double LANGUAGE SQL IMMUTABLE STRICT PARALLEL SAFE
	RETURN $1 * float8_to_uncertain_double($2);
CREATE FUNCTION number_mul_uncertain_double(double precision, uncertain_double) RETURNS uncertain_double LANGUAGE SQL IMMUTABLE STRICT PARALLEL SAFE
	RETURN float8_to_uncertain_double($1) * $2;
CREATE OPERATOR * (LEFTARG = uncertain_double, RIGHTARG = double precision, FUNCTION = uncertain_double_mul_number, COMMUTATOR = *);
CREATE OPERATOR * (LEFTARG = double precision, RIGHTARG = uncertain_double, FUNCTION = number_mul_uncertain_double, COMMUTATOR = *);
CREATE FUNCTION uncertain_double_div_number(uncertain_double, double precision) RETURNS uncertain_double LANGUAGE SQL IMMUTABLE STRICT PARALLEL SAFE
	RETURN $1 / float8_to_uncertain_double($2);
CREATE FUNCTION number_div_uncertain_double(double precision, uncertain_double) RETURNS uncertain_double LANGUAGE SQL IMMUTABLE STRICT PARALLEL SAFE
	RETURN float8_to_uncertain_double($1) / $2;
CREATE OPERATOR / (LEFTARG = uncertain_double, RIGHTARG = double precision, FUNCTION = uncertain_double_div_number);
CREATE OPERATOR / (LEFTARG = double precision, RIGHTARG = uncertain_double, FUNCTION = number_div_uncertain_double);
CREATE FUNCTION integer_to_uncertain_double(integer) RETURNS uncertain_double LANGUAGE SQL IMMUTABLE STRICT PARALLEL SAFE
	RETURN float8_to_uncertain_double($1::double precision);
CREATE FUNCTION numeric_to_uncertain_double(numeric) RETURNS uncertain_double LANGUAGE SQL IMMUTABLE STRICT PARALLEL SAFE
	RETURN float8_to_uncertain_double($1::double precision);
CREATE CAST (double precision AS uncertain_double) WITH FUNCTION float8_to_uncertain_double(double precision) AS ASSIGNMENT;
CREATE CAST (integer AS uncertain_double) WITH FUNCTION integer_to_uncertain_double(integer) AS ASSIGNMENT;
CREATE CAST (numeric AS uncertain_double) WITH FUNCTION numeric_to_uncertain_double(numeric) AS ASSIGNMENT;
CREATE CAST (uncertain_double AS double precision) WITH FUNCTION uncertain_double_to_float8(uncertain_double);

CREATE FUNCTION uncertain_double_accum(double precision[], uncertain_double) RETURNS double precision[] AS 'MODULE_PATHNAME', 'uncertain_double_accum' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertain_double_combine(double precision[], double precision[]) RETURNS double precision[] AS 'MODULE_PATHNAME', 'uncertain_double_combine' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION uncertain_double_sum(double precision[]) RETURNS uncertain_double AS 'MODULE_PATHNAME', 'uncertain_double_sum' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE AGGREGATE sum(uncertain_double) (SFUNC = uncertain_double_accum, STYPE = double precision[], FINALFUNC = uncertain_double_sum, INITCOND = '{0,0,0}',
	COMBINEFUNC = uncertain_double_combine, PARALLEL = SAFE);
CREATE FUNCTION uncertain_double_avg(double precision[]) RETURNS uncertain_double AS 'MODULE_PATHNAME', 'uncertain_double_avg' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE AGGREGATE avg(uncertain_double) (SFUNC = uncertain_double_accum, STYPE = double precision[], FINALFUNC = uncertain_double_avg, INITCOND = '{0,0,0}',
	COMBINEFUNC = uncertain_double_combine, PARALLEL = SAFE);
