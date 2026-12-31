-- Types for exact times and lengths of time.  Install with: CREATE EXTENSION ultimate_datetime;
\echo Use "CREATE EXTENSION ultimate_datetime" to load this file. \quit


CREATE TYPE tai_datetime;
CREATE FUNCTION tai_datetime_in(cstring) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'tai_datetime_in' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_datetime_out(tai_datetime) RETURNS cstring AS 'MODULE_PATHNAME', 'tai_datetime_out' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_datetime_recv(internal) RETURNS tai_datetime AS 'MODULE_PATHNAME', 'tai_datetime_recv' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE FUNCTION tai_datetime_send(tai_datetime) RETURNS bytea AS 'MODULE_PATHNAME', 'tai_send' LANGUAGE C IMMUTABLE STRICT PARALLEL SAFE;
CREATE TYPE tai_datetime (
	INPUT = tai_datetime_in, OUTPUT = tai_datetime_out, RECEIVE = tai_datetime_recv, SEND = tai_datetime_send,
	INTERNALLENGTH = 16, ALIGNMENT = double, STORAGE = plain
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
CREATE FUNCTION tai_range_subdiff(tai_datetime, tai_datetime) RETURNS double precision
	LANGUAGE SQL IMMUTABLE STRICT PARALLEL SAFE AS 'SELECT ($1 - $2)::double precision';
CREATE TYPE tai_range AS RANGE (SUBTYPE = tai_datetime, SUBTYPE_DIFF = tai_range_subdiff);
