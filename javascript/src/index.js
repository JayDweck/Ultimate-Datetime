// Ultimate Datetime for JavaScript.  The types are in index.d.ts, and the manual is at https://github.com/JayDweck/Ultimate-Datetime
import { callList, call, UTC, LOCAL, REL, DATE, CAL, RELCAL, LOCALCAL, OFFSET, UNCERTAIN, TEXT, NUMBER, BUFFER } from './native.js';

const DATA = Symbol('data');
const E9 = 1e9, N9 = 10n ** 9n, N18 = 10n ** 18n;

// ---- Errors

export class DatetimeError extends RangeError {
  constructor(message, code = 0) { super(message); this.name = new.target.name; this.code = code; }
}
export class SkippedTimeError extends DatetimeError {}
export class RepeatedTimeError extends DatetimeError {}
export class DateRangeError extends DatetimeError {}

function fail(code) {
  if (code === 0x4000) throw new SkippedTimeError('The clocks went forward and skipped this local time', code);
  if (code === 0x8000) throw new RepeatedTimeError("The clocks went back, so this local time happened twice.  Use occurrence: 'first' or 'second'.", code);
  let message = call('reportUTCConstructionError', TEXT, code, BUFFER, 1600, 0).replace('FAILED ', '');
  if (code === 1 || code === 2) throw new DateRangeError(message, code);
  if (code & 0x400) message += '.  The largest uncertainty is 59 seconds, 59 minutes, 23 hours, 29 days or 11 months, and 9 of any other unit.  ' +
    'E.g., for 50 megayears, use a precision of 12, which is 10 megayears, and 5.';
  throw new DatetimeError(message, code);
}
/** For text that could not be read */
function failReading(code, text) {
  if (code === 3) throw new DatetimeError(`"${text}" is not a date and time that can be read.  Use a form such as 20190304, 2019-03-04 10:00 or 4-Mar-2019 10:00 ± 5 minutes.`, code);
  if (code === 0x8000) throw new RepeatedTimeError(`The clocks went back, so the local time in "${text}" happened twice.  Add (-) for the first or (+) for the second, or the offset from UTC, such as -04:00.`, code);
  fail(code);
}
function failLength(code) {
  const message = call('reportTAIRelConstructionError', TEXT, code, BUFFER, 1600, 0).replace('FAILED ', '');
  throw code === 1 ? new DateRangeError(message) : new DatetimeError(message);
}
/** For text that is not a length of time */
function failReadingLength(text, form) {
  throw new DatetimeError(`"${text}" is not a length of time that can be read.  Use a form such as ${form}.`, 3);
}
const view = (data) => new DataView(data.buffer, data.byteOffset, data.byteLength);
// Where each structure has its error code
const check16 = (at) => (data) => { const code = view(data).getUint16(at, true); if (code) fail(code); return data; };
const validUtc = check16(32), validLocal = check16(42), validDate = check16(16), validCal = check16(36), validLocalCal = check16(86);
const validRel = (data) => { if (data[32]) failLength(data[32]); return data; };
const validRelCal = (data) => {
  if (data[30] === 0x40) throw new DatetimeError('Invalid end of month convention');
  if (data[30]) failLength(data[30]);
  return data;
};
const validOffset = (data) => {
  if (data[7]) throw new DatetimeError(call('reportUTCOffsetConstructionError', TEXT, data[7], BUFFER, 1600, 0).replace('FAILED ', ''));
  return data;
};

// ---- Names.  A value outside of the range of a C type becomes its limit, which is never valid, so the C library reports an error.

const PRECISIONS = {
  exact: 99, gigayear: 14, megayear: 11, millennium: 8, century: 7, decade: 6, year: 5, month: 4, day: 3, hour: 2, minute: 1, second: 0,
  millisecond: -3, microsecond: -6, nanosecond: -9, picosecond: -12, femtosecond: -15, attosecond: -18,
};
const CALENDARS = { gregorian: 0, julian: 1, swedish: 2, britain: 17520902, russia: 19180131, greece: 19230215 };
const FRAMES = { universal: 0, standard: 1, wall: 2 };
const OCCURRENCES = { none: 0, first: 1, second: 2 };
const ADJUSTMENTS = { none: 0, keepTime: 1, keepInstant: 2 };
const ENDS_OF_MONTH = { LDOM: 0, NDONM: 1, error: 2 };

function integer(value, name) {
  if (!Number.isSafeInteger(value)) throw new TypeError(`${name} must be a whole number, and not ${String(value)}`);
  return value;
}
function finite(value, name) {
  if (typeof value !== 'number' || !Number.isFinite(value)) throw new TypeError(`${name} must be a finite number, and not ${String(value)}`);
  return value;
}
function named(names, value, name) {
  if (typeof value === 'string' && Object.hasOwn(names, value)) return names[value];
  if (typeof value === 'number') return integer(value, name);
  throw new TypeError(`${name} must be a number or one of ${Object.keys(names).join(', ')}, and not ${String(value)}`);
}
const nameOf = (names, number) => Object.keys(names).find((name) => names[name] === number) ?? number;
const byte = (value, name) => (integer(value, name) < 0 || value > 255 ? 255 : value);
const signed = (value, name) => Math.max(-128, Math.min(127, integer(value, name)));
const fraction = (value, name) => (integer(value, name) < 0 || value > E9 ? E9 : value);
const calendarNumber = (value) => { const number = named(CALENDARS, value, 'calendar'); return number >= 0 && number < E9 ? number : 3; }; // 3 is not a calendar
function checkedCalendar(value) {
  const number = calendarNumber(value);
  if (!call('isValidCalendar', NUMBER, number)) fail(0x20);
  return number;
}
const yearParts = (year) => [signed(Math.trunc(integer(year, 'year') / E9), 'year'), year % E9 | 0];
const range = (p) => [signed(named(PRECISIONS, p.precision, 'precision'), 'precision'), signed(p.uncertainty, 'uncertainty')];
const frameNumber = (value) => byte(named(FRAMES, value, 'frame'), 'frame');
const adjustment = (value) => byte(named(ADJUSTMENTS, value, 'futureAdjust'), 'futureAdjust');
function zoneName(value) {
  if (typeof value !== 'string') throw new TypeError("zone must be the name of a time zone, such as 'America/New_York'");
  return value;
}
/** The parts that were given, and the others from the defaults.  A name that is not one of these is an error, so that a mistake is not ignored. */
function parts(given, defaults, type) {
  if (given === null || typeof given !== 'object') throw new TypeError(`Use an object, such as new ${type}({ ${Object.keys(defaults)[0]}: ... })`);
  const result = { ...defaults };
  for (const [name, value] of Object.entries(given)) {
    if (!Object.hasOwn(defaults, name)) throw new TypeError(`${type} has no ${name}.  It has ${Object.keys(defaults).join(', ')}.`);
    if (value !== undefined) result[name] = value;
  }
  for (const name of Object.keys(result)) if (result[name] === REQUIRED) throw new TypeError(`${type} needs a ${name}`);
  return result;
}
const REQUIRED = Symbol('required');
const RANGE = { precision: 'exact', uncertainty: 0 };

// ---- Text

const clean = (text) => text.replaceAll('+/-', '±').replace(/\^(-?)0*(\d+)/g, (_, minus, digits) => // Show 10^-05 as 10⁻⁵
  (minus ? '⁻' : '') + [...digits].map((d) => '⁰¹²³⁴⁵⁶⁷⁸⁹'[d]).join(''));
/** Text to read.  call() shortens long text, which could hide a mistake at its end, and no date is that long. */
function dateText(value) {
  if (typeof value !== 'string') throw new TypeError('The date and time must be a string');
  const text = value.replaceAll('±', '+/-');
  return text.length > 200 ? '?' : text;
}
const lengthText = (value) => { if (typeof value !== 'string') throw new TypeError('The length of time must be a string'); return dateText(value); };
const withoutZone = (text) => clean(text.replaceAll(' UTC', '').replaceAll(' Universal', ''));

// ---- Values

class Value {
  constructor(data) { Object.defineProperty(this, DATA, { value: data }); }
  /** The bytes of the C structure, to save.  fromBytes makes the value again. */
  toBytes() { return this[DATA].slice(); }
  toJSON() { return this.toString(); }
  /** So that a < b is an error.  Use a method, such as mustBeLess or compareTo. */
  valueOf() { throw new TypeError(`Use the methods of ${this.constructor.name}, such as add and compareTo, and not operators`); }
}
const MADE = Symbol('made');
/** A value from a result of the C library.  Each constructor accepts this in place of its parts. */
const make = (Type, data) => new Type({ [MADE]: data });
function fromBytes(Type, size, data) {
  if (!(data instanceof Uint8Array) || data.length !== size) throw new TypeError(`A saved ${Type.name} is a Uint8Array with ${size} bytes`);
  return make(Type, data.slice());
}
function expect(value, ...types) {
  const type = types.find((t) => value instanceof t);
  if (!type) throw new TypeError(`Expected a ${types.map((t) => t.name).join(' or ')}, and not ${value === null ? 'null' : value?.constructor?.name ?? typeof value}`);
  return type;
}
const order = (isLess, a, b) => (call(isLess, NUMBER, a[DATA], b[DATA]) ? -1 : call(isLess, NUMBER, b[DATA], a[DATA]) ? 1 : 0);
const ticks = (data) => view(data).getBigUint64(16, true) * N18 + view(data).getBigUint64(24, true);
const fullYear = (data) => view(data).getInt8(8) * E9 + view(data).getInt32(4, true);

/** Numbers with an uncertainty */
export class UncertainDouble extends Value {
  constructor(value, precision = 0, uncertainty = 0) {
    super(value?.[MADE] ?? call('createUncertainDouble', UNCERTAIN, finite(value, 'value'), finite(precision, 'precision'), finite(uncertainty, 'uncertainty')));
  }
  get value() { return view(this[DATA]).getFloat64(0, true); }
  get precision() { return view(this[DATA]).getFloat64(8, true); }
  get uncertainty() { return view(this[DATA]).getFloat64(16, true); }
  get error() { return this.precision * this.uncertainty; }
  toString() { return clean(call('asStringUncertainDouble', TEXT, this[DATA])); }
  #with(name, other) { return make(UncertainDouble, call(name, UNCERTAIN, this[DATA], uncertain(other)[DATA])); }
  negate() { return make(UncertainDouble, call('negateUncertainDouble', UNCERTAIN, this[DATA])); }
  add(other) { return this.#with('addUncertainDoubles', other); }
  subtract(other) { return this.#with('subtractUncertainDoubles', other); }
  multiply(other) { return this.#with('multiplyUncertainDoubles', other); }
  divide(other) {
    if (uncertain(other).value === 0) throw new DatetimeError('Division by zero');
    return this.#with('divideUncertainDoubles', other);
  }
  equals(other) { return other instanceof UncertainDouble && this.isEqualRange(other); }
  compareTo(other) { return Math.sign(this.value - uncertain(other).value); }
}
const uncertain = (value) => (typeof value === 'number' ? new UncertainDouble(value) : (expect(value, UncertainDouble), value));

/** A length of time in seconds of TAI, in which every day has 86,400 */
export class TAIRelDatetime extends Value {
  constructor(given = {}) {
    super(validRel(given?.[MADE] ?? TAIRelDatetime.#create(given)));
  }
  static #create(given) {
    const p = parts(given, { days: 0, hours: 0, minutes: 0, seconds: 0, nanoseconds: 0, attoseconds: 0, ...RANGE }, 'TAIRelDatetime');
    return TAIRelDatetime.#total(total(p.days, p.hours, p.minutes, p.seconds, p.nanoseconds, p.attoseconds), p);
  }
  static #total(attoseconds, p) {
    const size = attoseconds < 0n ? -attoseconds : attoseconds;
    const seconds = size / N18, days = seconds / 86400n, second = Number(seconds % 86400n);
    if (days >= 65536n * N9) failLength(1);
    return call('createTAIRelDatetime', REL, Number(days / N9), Number(days % N9), Math.floor(second / 3600), Math.floor(second / 60) % 60, second % 60,
      Number(size / N9 % N9), Number(size % N9), attoseconds < 0n ? 1 : 0, ...range(p));
  }
  static fromAttoseconds(attoseconds, options = {}) { return make(TAIRelDatetime, TAIRelDatetime.#total(BigInt(attoseconds), parts(options, RANGE, 'TAIRelDatetime'))); }
  static fromSeconds(seconds, options = {}) {
    return make(TAIRelDatetime, call('createTAIRelDatetimeFromSecondFrac', REL, finite(seconds, 'seconds'), ...range(parts(options, RANGE, 'TAIRelDatetime'))));
  }
  static fromDays(days, options = {}) {
    return make(TAIRelDatetime, call('createTAIRelDatetimeFromDayFrac', REL, finite(days, 'days'), ...range(parts(options, RANGE, 'TAIRelDatetime'))));
  }
  static fromText(text) {
    const data = call('readTAIRelDatetime', REL, lengthText(text));
    if (data[32] === 3) failReadingLength(text, '3d 4h ± 5 minutes, or 90 min.  Months and years need a RelCalCoords');
    return make(TAIRelDatetime, data);
  }
  static fromBytes(data) { return fromBytes(TAIRelDatetime, REL, data); }
  get totalAttoseconds() {
    const seconds = view(this[DATA]).getBigUint64(16, true), rest = view(this[DATA]).getBigUint64(24, true);
    return rest >= N18 ? -(seconds * N18 + rest % N18) : seconds * N18 + rest;
  }
  get totalSeconds() { return call('doubleSecondsRelDatetime', NUMBER, this[DATA]); }
  get precision() { return nameOf(PRECISIONS, view(this[DATA]).getInt8(11)); }
  get uncertainty() { return view(this[DATA]).getInt8(12); }
  get uncertaintySeconds() { return call('secondsUncertainty', NUMBER, this.uncertainty, view(this[DATA]).getInt8(11), 1); }
  toString() { return clean(call('asStringTAIRelDatetime', TEXT, this[DATA], BUFFER)); }
  abs() { return this.totalAttoseconds < 0n ? this.negate() : this; }
  negate() { return make(TAIRelDatetime, call('negateRelDatetime', REL, this[DATA])); }
  add(other) {
    if (expect(other, TAIRelDatetime, UTCDatetime, LocalDatetime) !== TAIRelDatetime) return other.add(this);
    return make(TAIRelDatetime, call('addRelDatetimes', REL, this[DATA], other[DATA]));
  }
  subtract(other) { expect(other, TAIRelDatetime); return make(TAIRelDatetime, call('subtractRelDatetimes', REL, this[DATA], other[DATA])); }
  multiply(n) {
    return make(TAIRelDatetime, Number.isInteger(n) && Math.abs(n) < 2 ** 31 ? call('intMultRelDatetime', REL, n, this[DATA]) :
      call('doubleMultRelDatetime', REL, uncertain(n)[DATA], this[DATA]));
  }
  /** Divide by a number, or by another length, which gives an UncertainDouble */
  divide(other) {
    if (!(other instanceof TAIRelDatetime)) return this.multiply(new UncertainDouble(1).divide(other));
    if (other.totalAttoseconds === 0n) throw new DatetimeError('Division by zero');
    return make(UncertainDouble, call('ratioRelDatetimes', UNCERTAIN, this[DATA], other[DATA]));
  }
  equals(other) {
    return other instanceof TAIRelDatetime && call('isEqualRelDatetimes', NUMBER, this[DATA], other[DATA]) !== 0 && this.uncertaintySeconds === other.uncertaintySeconds;
  }
  compareTo(other) { expect(other, TAIRelDatetime); return order('isLessRelDatetimes', this, other); }
}
function total(days, hours, minutes, seconds, nanoseconds, attoseconds) {
  const n = (value, name) => (typeof value === 'bigint' ? value : BigInt(integer(value, name)));
  return ((((n(days, 'days') * 24n + n(hours, 'hours')) * 60n + n(minutes, 'minutes')) * 60n + n(seconds, 'seconds')) * N9 + n(nanoseconds, 'nanoseconds')) * N9 +
    n(attoseconds, 'attoseconds');
}

/** A length of time on the calendar, such as 1 month */
export class RelCalCoords extends Value {
  constructor(given = {}) { super(validRelCal(given?.[MADE] ?? RelCalCoords.#create(given))); }
  static #create(given) {
    const zero = { years: 0, months: 0, days: 0, hours: 0, minutes: 0, seconds: 0, nanoseconds: 0, attoseconds: 0 };
    const p = parts(given, { ...zero, endOfMonth: 'LDOM', ...RANGE }, 'RelCalCoords');
    const sizes = Object.keys(zero).map((name) => integer(p[name], name));
    const negative = sizes.some((n) => n < 0);
    if (negative && sizes.some((n) => n > 0)) throw new DatetimeError('The parts of a RelCalCoords cannot have different signs');
    const [years, months, days, hours, minutes, seconds, nanoseconds, attoseconds] = sizes.map(Math.abs);
    const allMonths = BigInt(years) * 12n + BigInt(months), time = total(0, hours, minutes, seconds, nanoseconds, attoseconds), day = 86400n * N18;
    const allYears = allMonths / 12n, allDays = BigInt(days) + time / day, rest = time % day;
    if (allYears >= 256n * N9 || allDays >= 0xffffffffn) failLength(1);
    return call('createRelCalCoords', RELCAL, Number(allYears / N9), Number(allYears % N9), Number(allMonths % 12n), Number(allDays), 0, 0,
      Number(rest / N18), Number(rest / N9 % N9), Number(rest % N9), negative ? 1 : 0, ...range(p), byte(named(ENDS_OF_MONTH, p.endOfMonth, 'endOfMonth'), 'endOfMonth'));
  }
  static fromText(text) {
    const data = call('readRelCalCoords', RELCAL, lengthText(text));
    if (data[30] === 3) failReadingLength(text, '1 year 2 months, or 3 days 4h');
    return make(RelCalCoords, data);
  }
  static fromBytes(data) { return fromBytes(RelCalCoords, RELCAL, data); }
  #part(value) { return this[DATA][0] && value ? -value : value; }
  get years() { return this.#part(this[DATA][1] * E9 + view(this[DATA]).getUint32(4, true)); }
  get months() { return this.#part(this[DATA][8]); }
  get days() { return this.#part(view(this[DATA]).getUint32(12, true)); }
  get hours() { return this.#part(this[DATA][16]); }
  get minutes() { return this.#part(this[DATA][17]); }
  get seconds() { return this.#part(this[DATA][18]); }
  get nanoseconds() { return this.#part(view(this[DATA]).getUint32(20, true)); }
  get attoseconds() { return this.#part(view(this[DATA]).getUint32(24, true)); }
  get precision() { return nameOf(PRECISIONS, view(this[DATA]).getInt8(28)); }
  get uncertainty() { return view(this[DATA]).getInt8(29); }
  get endOfMonth() { return nameOf(ENDS_OF_MONTH, this[DATA][31]); }
  toString() { return clean(call('asStringRelCalCoords', TEXT, this[DATA], BUFFER)); }
  negate() { return make(RelCalCoords, call('negateRelCalCoords', RELCAL, this[DATA])); }
  add(other) { expect(other, UTCDatetime, LocalDatetime, CalCoords); return other.add(this); }
  equals(other) {
    return other instanceof RelCalCoords && ['years', 'months', 'days', 'hours', 'minutes', 'seconds', 'nanoseconds', 'attoseconds', 'precision',
      'uncertainty', 'endOfMonth'].every((name) => this[name] === other[name]);
  }
}

/** The difference between two frames of reference, such as 'u-s', which is standard time less universal time */
export class UTCOffset extends Value {
  constructor(given = {}) { super(validOffset(given?.[MADE] ?? UTCOffset.#create(given))); }
  static #create(given) {
    const p = parts(given, { hours: 0, minutes: 0, seconds: 0, hundredths: 0, kind: 'u-s' }, 'UTCOffset');
    const sizes = ['hours', 'minutes', 'seconds', 'hundredths'].map((name) => integer(p[name], name));
    const negative = sizes.some((n) => n < 0);
    if (negative && sizes.some((n) => n > 0)) throw new DatetimeError('The parts of a UTCOffset cannot have different signs');
    const [hours, minutes, seconds, hundredths] = sizes.map(Math.abs);
    return call('createUTCOffset', OFFSET, negative ? 1 : 0, byte(Math.floor(hours / 24), 'hours'), hours % 24, byte(minutes, 'minutes'), byte(seconds, 'seconds'),
      byte(hundredths, 'hundredths'), String(p.kind));
  }
  get kind() { return this.toString().slice(-3); }
  get totalSeconds() {
    const d = this[DATA], size = ((d[1] * 24 + d[2]) * 60 + d[3]) * 60 + d[4] + d[5] / 100;
    return d[0] && size ? -size : size;
  }
  toString() { return call('asStringUTCOffset', TEXT, this[DATA]); }
  negate() { return make(UTCOffset, call('negateUTCOffset', OFFSET, this[DATA])); }
  add(other) { expect(other, UTCOffset); return make(UTCOffset, call('addUTCOffsets', OFFSET, this[DATA], other[DATA])); }
  subtract(other) { expect(other, UTCOffset); return make(UTCOffset, call('subtractUTCOffsets', OFFSET, this[DATA], other[DATA])); }
  equals(other) { return other instanceof UTCOffset && this.toString() === other.toString(); }
}

const DATE_PARTS = { year: REQUIRED, month: 1, day: 1 };
const TIME_PARTS = { hour: 0, minute: 0, second: 0, nanosecond: 0, attosecond: 0 };
const dateArguments = (p) => [...yearParts(p.year), byte(p.month, 'month'), byte(p.day, 'day')];
const timeArguments = (p) => [byte(p.hour, 'hour'), byte(p.minute, 'minute'), byte(p.second, 'second'), fraction(p.nanosecond, 'nanosecond'), fraction(p.attosecond, 'attosecond')];

/** A date in a calendar */
export class DateCoords extends Value {
  constructor(given) { super(validDate(given?.[MADE] ?? DateCoords.#create(given))); }
  static #create(given) {
    const p = parts(given, { ...DATE_PARTS, calendar: 'gregorian' }, 'DateCoords');
    return call('createDateCoords', DATE, ...dateArguments(p), calendarNumber(p.calendar));
  }
  static fromDayOfYear(given) {
    const p = parts(given, { year: REQUIRED, dayOfYear: REQUIRED, calendar: 'gregorian' }, 'DateCoords.fromDayOfYear');
    return make(DateCoords, call('createDateCoordsFromDayOfYear', DATE, ...yearParts(p.year), Math.min(1000, Math.max(0, integer(p.dayOfYear, 'dayOfYear'))), calendarNumber(p.calendar)));
  }
  /** E.g., the 4th Thursday of November.  The weekday is from 0 for Sunday, and the week is from 1 to 5, or 'last'. */
  static fromWeekdayRule(given) {
    const p = parts(given, { year: REQUIRED, month: REQUIRED, week: REQUIRED, weekday: REQUIRED, after: 1, calendar: 'gregorian' }, 'DateCoords.fromWeekdayRule');
    return make(DateCoords, call('createDateCoordsFromWeekdayRule', DATE, ...yearParts(p.year), byte(p.month, 'month'), byte(p.after, 'after'),
      p.week === 'last' ? 6 : byte(p.week, 'week'), byte(p.weekday, 'weekday'), calendarNumber(p.calendar)));
  }
  static fromBytes(data) { return fromBytes(DateCoords, DATE, data); }
  get year() { return view(this[DATA]).getInt8(0) * E9 + view(this[DATA]).getInt32(4, true); }
  get month() { return this[DATA][8]; }
  get day() { return this[DATA][9]; }
  get calendar() { return nameOf(CALENDARS, view(this[DATA]).getUint32(12, true) % E9); }
  get dayOfWeek() { return call('dayOfTheWeek', NUMBER, this[DATA]); }
  get dayOfYear() { return call('dayOfYearFromDate', NUMBER, this[DATA]); }
  toCalendar(calendar) { return make(DateCoords, call('convertToCalendar', DATE, this[DATA], checkedCalendar(calendar))); }
  toString() { return withoutZone(call('asStringDateCoords', TEXT, this[DATA], BUFFER)).replace(' 00:00:00.000000000 000000000', ''); }
  equals(other) { return other instanceof DateCoords && call('isEqualDateCoords', NUMBER, this[DATA], other[DATA]) !== 0; }
  compareTo(other) { expect(other, DateCoords); return order('isLessDateCoords', this, other); }
}

/** A date and a time in a calendar, in no time zone */
export class CalCoords extends Value {
  constructor(given) { super(validCal(given?.[MADE] ?? CalCoords.#create(given))); }
  static #create(given) {
    const p = parts(given, { ...DATE_PARTS, ...TIME_PARTS, calendar: 'gregorian' }, 'CalCoords');
    return call('createCalCoords', CAL, ...dateArguments(p), ...timeArguments(p), calendarNumber(p.calendar));
  }
  static fromBytes(data) { return fromBytes(CalCoords, CAL, data); }
  get date() { return make(DateCoords, this[DATA].slice(0, DATE)); }
  get year() { return this.date.year; }
  get month() { return this[DATA][8]; }
  get day() { return this[DATA][9]; }
  get hour() { return this[DATA][20]; }
  get minute() { return this[DATA][21]; }
  get second() { return this[DATA][22]; }
  get nanosecond() { return view(this[DATA]).getUint32(24, true); }
  get attosecond() { return view(this[DATA]).getUint32(28, true); }
  get calendar() { return this.date.calendar; }
  toCalendar(calendar) { return make(CalCoords, call('convertCalToCalendar', CAL, this[DATA], checkedCalendar(calendar))); }
  toString() { return withoutZone(call('asStringCalCoords', TEXT, this[DATA], BUFFER)); }
  add(other) {
    return make(CalCoords, expect(other, RelCalCoords, UTCOffset) === UTCOffset ? call('offsetCalCoords', CAL, this[DATA], other[DATA]) :
      call('addRelCalToCalCoords', CAL, this[DATA], other[DATA]));
  }
  /** Subtract a RelCalCoords, or another CalCoords, which gives a RelCalCoords */
  subtract(other) {
    if (expect(other, RelCalCoords, CalCoords) === CalCoords) return make(RelCalCoords, call('diffCalCoords', RELCAL, this[DATA], other[DATA]));
    return make(CalCoords, call('subtractRelCalFromCalCoords', CAL, this[DATA], other[DATA]));
  }
  equals(other) { return other instanceof CalCoords && call('isEqualCalCoords', NUMBER, this[DATA], other[DATA]) !== 0; }
  compareTo(other) { expect(other, CalCoords); return order('isLessCalCoords', this, other); }
}

// What UTCDatetime and LocalDatetime both have.  The first 14 bytes, and the ticks, are in the same places.
const UNIX_UNITS = { second: 1n, millisecond: 1000n, microsecond: 1000000n, nanosecond: N9 };
function unixUnits(unit) {
  if (!Object.hasOwn(UNIX_UNITS, unit)) throw new TypeError(`The unit of a Unix time must be one of ${Object.keys(UNIX_UNITS).join(', ')}, and not ${String(unit)}`);
  return UNIX_UNITS[unit];
}
/** Divide BigInts, rounding down.  The result is the quotient and the rest. */
function divide(a, b) {
  const rest = ((a % b) + b) % b;
  return [(a - rest) / b, rest];
}
const int64 = (value) => (value > 2n ** 62n ? 2n ** 62n : value < -(2n ** 62n) ? -(2n ** 62n) : value); // The library says which end it is beyond

class Instant extends Value {
  get year() { return fullYear(this[DATA]); }
  get month() { return this[DATA][1]; }
  get day() { return this[DATA][0]; }
  get hour() { return this[DATA][9]; }
  get minute() { return this[DATA][10]; }
  get second() { return this[DATA][11]; }
  get precision() { return nameOf(PRECISIONS, view(this[DATA]).getInt8(12)); }
  get uncertainty() { return view(this[DATA]).getInt8(13); }
  get uncertaintySeconds() { return call('secondsUncertainty', NUMBER, this.uncertainty, view(this[DATA]).getInt8(12), 0); }
  /** Attoseconds of TAI since the Big Bang, as a BigInt */
  get tai() { return ticks(this[DATA]); }
  equals(other) { return other instanceof Instant && this.isEqualRange(other); }
  toUnix(unit = 'second') {
    const units = unixUnits(unit), data = view(call('unixTimeOfUTCDatetime', 24, this.toUtc()[DATA]));
    const total = data.getBigInt64(0, true) * units + BigInt(data.getUint32(8, true)) / (N9 / units);
    return units > 1000n ? total : Number(total);
  }
  toJulianDate() {
    const data = view(call('julianDateOfUTCDatetime', 24, this.toUtc()[DATA]));
    return Number(data.getBigInt64(0, true)) + data.getFloat64(8, true);
  }
  toGps() {
    const data = view(call('gpsTimeOfUTCDatetime', 24, this.toUtc()[DATA]));
    return { week: Number(data.getBigInt64(0, true)), seconds: data.getUint32(8, true) + (data.getUint32(12, true) + data.getUint32(16, true) / 1e9) / 1e9 };
  }
  roundTo(unit, count = 1) { return this.#round(unit, count, 0); }
  roundDown(unit, count = 1) { return this.#round(unit, count, 1); }
  roundUp(unit, count = 1) { return this.#round(unit, count, 2); }
  #round(unit, count, mode) {
    const [name, Type, size] = this instanceof UTCDatetime ? ['roundUTCDatetime', UTCDatetime, UTC] : ['roundLocalDatetime', LocalDatetime, LOCAL];
    return make(Type, call(name, size, this[DATA], signed(named(PRECISIONS, unit, 'unit'), 'unit'), byte(count, 'count'), mode));
  }
  probabilityBefore(other) {
    expect(other, UTCDatetime, LocalDatetime);
    if (this instanceof UTCDatetime && other instanceof UTCDatetime) return call('probabilityLessUTCDatetimes', NUMBER, this[DATA], other[DATA]);
    return call('probabilityLessLocalDatetimes', NUMBER, inUtcZone(this)[DATA], inUtcZone(other)[DATA]);
  }
  /** -1, 0 or 1, from the middle of each range, to sort */
  compareTo(other) { return this.isLessMidpoint(other) ? -1 : this.isGreaterMidpoint(other) ? 1 : 0; }
}

export class UTCDatetime extends Instant {
  constructor(given) { super(validUtc(given?.[MADE] ?? UTCDatetime.#create(given))); }
  static #create(given) {
    const p = parts(given, { ...DATE_PARTS, ...TIME_PARTS, ...RANGE, calendar: 'gregorian', futureAdjust: 'keepTime' }, 'UTCDatetime');
    return call('createUTCDatetime', UTC, ...dateArguments(p), ...timeArguments(p), ...range(p), calendarNumber(p.calendar), adjustment(p.futureAdjust));
  }
  static fromCalCoords(value, options = {}) {
    expect(value, CalCoords);
    const p = parts(options, { ...RANGE, futureAdjust: 'keepTime' }, 'UTCDatetime');
    return make(UTCDatetime, call('createUTCDatetimeFromCalCoords', UTC, value[DATA], ...range(p), adjustment(p.futureAdjust)));
  }
  /** From attoseconds of TAI since the Big Bang */
  static fromTai(attoseconds, options = {}) {
    const p = parts(options, { ...RANGE, futureAdjust: 'keepTime' }, 'UTCDatetime'), total = BigInt(attoseconds);
    if (total < 0n) fail(1);
    if (total / N18 > 0xffffffffffffffffn) fail(2);
    const data = new Uint8Array(16);
    view(data).setBigUint64(0, total / N18, true);
    view(data).setBigUint64(8, total % N18, true);
    return make(UTCDatetime, call('deriveUTCDatetime', UTC, data, ...range(p), adjustment(p.futureAdjust)));
  }
  static fromUnix(value, unit = 'second', options = {}) {
    const units = unixUnits(unit), p = parts(options, { ...RANGE, futureAdjust: 'keepTime' }, 'UTCDatetime');
    // A number such as 0.1 is not exact, so round it to the nearest microsecond
    const nanoseconds = typeof value === 'bigint' ? value * (N9 / units)
      : Number.isSafeInteger(value) ? BigInt(value) * (N9 / units) : BigInt(Math.round(finite(value, 'value') * 1e6 / Number(units))) * 1000n;
    const [seconds, rest] = divide(nanoseconds, N9);
    return make(UTCDatetime, call('createUTCDatetimeFromUnixTime', UTC, int64(seconds), Number(rest), 0, ...range(p), adjustment(p.futureAdjust)));
  }
  static fromJulianDate(date, options = {}) {
    const { fraction: more, ...others } = options, p = parts(others, { ...RANGE, futureAdjust: 'keepTime' }, 'UTCDatetime');
    const day = Math.floor(finite(date, 'date'));
    const rest = more === undefined ? Math.round((date - day) * 86400000) / 86400000 : finite(more, 'fraction') + (date - day);
    return make(UTCDatetime, call('createUTCDatetimeFromJulianDate', UTC, int64(BigInt(day)), rest, ...range(p), adjustment(p.futureAdjust)));
  }
  static fromGps(week, seconds = 0, options = {}) {
    const p = parts(options, { ...RANGE, futureAdjust: 'keepTime' }, 'UTCDatetime');
    const weeks = Math.floor(finite(seconds, 'seconds') / 604800), nanoseconds = BigInt(Math.round((seconds - weeks * 604800) * 1e9));
    const second = nanoseconds / N9;
    return make(UTCDatetime, call('createUTCDatetimeFromGPSTime', UTC, int64(BigInt(integer(week, 'week')) + BigInt(weeks) + second / 604800n), Number(second % 604800n),
      Number(nanoseconds % N9), 0, ...range(p), adjustment(p.futureAdjust)));
  }
  static fromDate(date, options = {}) {
    if (!(date instanceof Date) || Number.isNaN(date.getTime())) throw new TypeError('Expected a valid Date');
    if (date.getTime() < GREGORIAN) throw new DateRangeError(DATE_RANGE);
    return new UTCDatetime({
      year: date.getUTCFullYear(), month: date.getUTCMonth() + 1, day: date.getUTCDate(), hour: date.getUTCHours(), minute: date.getUTCMinutes(),
      second: date.getUTCSeconds(), nanosecond: date.getUTCMilliseconds() * 1e6, ...options,
    });
  }
  static now(options = {}) { return UTCDatetime.fromDate(new Date(), { precision: 'millisecond', ...options }); }
  static fromBytes(data) { return fromBytes(UTCDatetime, UTC, data); }
  static fromText(text, options = {}) {
    const p = parts(options, { futureAdjust: 'keepTime' }, 'UTCDatetime'), data = call('readUTCDatetime', UTC, dateText(text), adjustment(p.futureAdjust));
    const code = view(data).getUint16(32, true);
    if (code) failReading(code, text);
    return make(UTCDatetime, data);
  }
  toIso() { return call('asISOUTCDatetime', TEXT, this[DATA], BUFFER); }
  /** To the millisecond, without the uncertainty */
  toDate() {
    if (this.second === 60) throw new DatetimeError('A Date cannot represent a leap second');
    const date = new Date(0);
    date.setUTCFullYear(this.year, this.month - 1, this.day);
    date.setUTCHours(this.hour, this.minute, this.second, Math.floor(this.nanosecond / 1e6));
    if (Number.isNaN(date.getTime()) || date.getTime() < GREGORIAN) throw new DateRangeError(DATE_RANGE);
    return date;
  }
  get nanosecond() { return call('getUTCNanosecond', NUMBER, this[DATA]) >>> 0; }
  get attosecond() { return call('getUTCAttosecond', NUMBER, this[DATA]) >>> 0; }
  get futureAdjust() { return nameOf(ADJUSTMENTS, this[DATA][14]); }
  get calCoords() {
    const { year, month, day, hour, minute, second, nanosecond, attosecond } = this;
    return new CalCoords({ year, month, day, hour, minute, second, nanosecond, attosecond });
  }
  toZone(zone, { frame = 'wall', calendar = 'gregorian' } = {}) {
    return make(LocalDatetime, call('createLocalDatetimeFromUTCDatetime', LOCAL, this[DATA], zoneName(zone), frameNumber(frame), calendarNumber(calendar), this.#next));
  }
  toUtc() { return this; }
  adjust() { return make(UTCDatetime, call('adjustUTCDatetime', UTC, this[DATA])); }
  toString(calendar = 'gregorian') { return clean(call('asStringUTCDatetime', TEXT, this[DATA], BUFFER, checkedCalendar(calendar))); }
  get #next() { return this[DATA][14] === 2 ? 2 : 1; }
  add(other) {
    const name = expect(other, TAIRelDatetime, RelCalCoords) === RelCalCoords ? 'addRelCalToUTCDatetime' : 'addRelToUTCDatetime';
    return make(UTCDatetime, call(name, UTC, this[DATA], other[DATA], this.#next));
  }
  /** Subtract a length, or another time, which gives a TAIRelDatetime */
  subtract(other) {
    const type = expect(other, TAIRelDatetime, RelCalCoords, UTCDatetime, LocalDatetime);
    if (type === UTCDatetime) return make(TAIRelDatetime, call('diffUTCDatetimes', REL, this[DATA], other[DATA]));
    if (type === LocalDatetime) return inUtcZone(this).subtract(other);
    return make(UTCDatetime, call(type === RelCalCoords ? 'subtractRelCalFromUTCDatetime' : 'subtractRelFromUTCDatetime', UTC, this[DATA], other[DATA], this.#next));
  }
  /** The years, months, days and so on since another time */
  calendarDifference(other) {
    if (expect(other, UTCDatetime, LocalDatetime) === LocalDatetime) return inUtcZone(this).calendarDifference(other);
    return make(RelCalCoords, call('calendarDifferenceUTCDatetimes', RELCAL, this[DATA], other[DATA]));
  }
}
const GREGORIAN = Date.UTC(1582, 9, 15);
const DATE_RANGE = 'A Date can only be converted from 15 October 1582 to the year 275760, since it uses the Gregorian calendar for all dates';
const inUtcZone = (value) => (value instanceof UTCDatetime ? value.toZone('Etc/UTC') : value);

export class LocalDatetime extends Instant {
  constructor(given) { super(validLocal(given?.[MADE] ?? LocalDatetime.#create(given))); }
  static #create(given) {
    const p = parts(given, {
      zone: REQUIRED, ...DATE_PARTS, ...TIME_PARTS, occurrence: 'none', ...RANGE, calendar: 'gregorian', frame: 'wall', futureAdjust: 'keepTime',
    }, 'LocalDatetime');
    return call('createLocalDatetime', LOCAL, ...dateArguments(p), ...timeArguments(p), ...range(p), calendarNumber(p.calendar), zoneName(p.zone),
      frameNumber(p.frame), byte(named(OCCURRENCES, p.occurrence, 'occurrence'), 'occurrence'), adjustment(p.futureAdjust));
  }
  static now(zone = Intl.DateTimeFormat().resolvedOptions().timeZone, options = {}) { return UTCDatetime.now(options).toZone(zone); }
  static fromBytes(data) { return fromBytes(LocalDatetime, LOCAL, data); }
  static fromText(text, zone = '', options = {}) {
    const p = parts(options, { futureAdjust: 'keepTime' }, 'LocalDatetime');
    const data = call('readLocalDatetime', LOCAL, dateText(text), zoneName(zone), adjustment(p.futureAdjust)), code = view(data).getUint16(42, true);
    if (code) failReading(code, text);
    return make(LocalDatetime, data);
  }
  toIso() { return call('asISOLocalDatetime', TEXT, this[DATA], BUFFER); }
  get zoneAbbreviation() { return call('getTimeZoneAbbreviation', TEXT, this[DATA], BUFFER); }
  nextClockChange() { return this.#change('nextClockChange', 2); }
  previousClockChange() { return this.#change('previousClockChange', 1); }
  #change(name, none) {
    const data = call(name, LOCAL, this[DATA]);
    return view(data).getUint16(42, true) === none ? null : make(LocalDatetime, data);
  }
  toDate() { return this.toUtc().toDate(); }
  get #fields() { return view(this[DATA]).getUint32(36, true); }
  get #coords() { return validLocalCal(call('createLocalCalCoordsDTFromLocalDatetime', LOCALCAL, this[DATA])); }
  get nanosecond() { return call('getLDTNanoSecond', NUMBER, this[DATA]) >>> 0; }
  get attosecond() { return call('getLDTAttosecond', NUMBER, this[DATA]) >>> 0; }
  get calendar() { return nameOf(CALENDARS, view(this[DATA]).getUint32(32, true) % E9); }
  get zone() { return call('getLDTTimeZoneName', TEXT, this[DATA]); }
  get frame() { return nameOf(FRAMES, this.#fields >>> 16 & 3); }
  /** 'first' or 'second' if the clocks went back, so that this local time happened twice */
  get occurrence() {
    const fields = this.#fields, frame = fields >>> 16 & 3;
    const repeated = (frame === 1 && fields >>> 18 & 1) || (frame === 2 && fields >>> 19 & 1);
    return !repeated ? 'none' : fields >>> 20 & 1 ? 'first' : 'second';
  }
  get futureAdjust() { return nameOf(ADJUSTMENTS, this.#fields >>> 21 & 3); }
  get daylightSavingMinutes() { return this[DATA][40]; }
  get utcOffset() { return make(TAIRelDatetime, call('utcOffsetOfLocalDatetime', REL, this[DATA])); }
  get calCoords() { return make(CalCoords, this.#coords.slice(0, CAL)); }
  get date() { return this.calCoords.date; }
  toUtc() { return make(UTCDatetime, call('createUTCDatetimeFromLocalDatetime', UTC, this[DATA])); }
  toZone(zone, { frame = this.frame } = {}) { return make(LocalDatetime, call('translateLocalDatetime', LOCAL, this[DATA], zoneName(zone), frameNumber(frame))); }
  toFrame(frame) { return this.toZone(this.zone, { frame }); }
  adjust() { return make(LocalDatetime, call('adjustLocalDatetime', LOCAL, this[DATA])); }
  toString() { return clean(call('asStringLocalDatetime', TEXT, this[DATA], BUFFER)); }
  get #next() { return (this.#fields >>> 21 & 3) === 2 ? 2 : 1; }
  add(other) {
    const name = expect(other, TAIRelDatetime, RelCalCoords) === RelCalCoords ? 'addRelCalToLocalDatetime' : 'addRelToLocalDatetime';
    return make(LocalDatetime, call(name, LOCAL, this[DATA], other[DATA], this.#next));
  }
  subtract(other) {
    const type = expect(other, TAIRelDatetime, RelCalCoords, UTCDatetime, LocalDatetime);
    if (type === UTCDatetime || type === LocalDatetime) return make(TAIRelDatetime, call('diffLocalDatetimes', REL, this[DATA], inUtcZone(other)[DATA]));
    return make(LocalDatetime, call(type === RelCalCoords ? 'subtractRelCalFromLocalDatetime' : 'subtractRelFromLocalDatetime', LOCAL, this[DATA], other[DATA], this.#next));
  }
  calendarDifference(other) {
    expect(other, UTCDatetime, LocalDatetime);
    return make(RelCalCoords, call('calendarDifferenceLocalDatetimes', RELCAL, this[DATA], inUtcZone(other)[DATA]));
  }
}

/** The earliest and latest times that are possible for all of several uncertain times, or null if they do not agree */
export function commonRange(...times) {
  if (times.length === 0) throw new TypeError('commonRange needs one or more times');
  times.forEach((time) => expect(time, UTCDatetime, LocalDatetime));
  const isUtc = times.every((time) => time instanceof UTCDatetime);
  const both = isUtc ? callList('commonRangeUTCDatetimes', UTC, times.map((time) => time[DATA]))
    : callList('commonRangeLocalDatetimes', LOCAL, times.map((time) => inUtcZone(time)[DATA]));
  if (!both) return null;
  const [earliest, latest] = both.map((data) => make(isUtc ? UTCDatetime : LocalDatetime, data));
  return times[0] instanceof UTCDatetime ? { earliest: earliest.toUtc(), latest: latest.toUtc() } : { earliest, latest };
}

// The 20 comparisons that consider uncertainty
const COMPARISONS = ['mustEqual', 'mayNotEqual', 'isEqualMidpoint', 'isNotEqualMidpoint', 'canEqual', 'cannotEqual', 'isEqualRange', 'isNotEqualRange',
  'mustBeGreater', 'mayBeLessOrEqual', 'isGreaterMidpoint', 'isLessOrEqualMidpoint', 'canBeGreater', 'mustBeLessOrEqual', 'mustBeLess',
  'mayBeGreaterOrEqual', 'isLessMidpoint', 'isGreaterOrEqualMidpoint', 'canBeLess', 'mustBeGreaterOrEqual'];
for (const name of COMPARISONS) {
  const define = (Type, compare) => Object.defineProperty(Type.prototype, name, { value: compare, writable: true, configurable: true });
  define(UncertainDouble, function (other) { return call(`${name}UncertainDoubles`, NUMBER, this[DATA], uncertain(other)[DATA]) !== 0; });
  define(Instant, function (other) {
    expect(other, UTCDatetime, LocalDatetime);
    if (this instanceof UTCDatetime && other instanceof UTCDatetime) return call(`${name}UTCDatetimes`, NUMBER, this[DATA], other[DATA]) !== 0;
    return call(`${name}LocalDatetimes`, NUMBER, inUtcZone(this)[DATA], inUtcZone(other)[DATA]) !== 0;
  });
}

/** The names of the time zones */
export function timeZones({ olderNames = false } = {}) {
  const name = (zone, i) => call('getTimeZoneName', TEXT, zone, i), names = [];
  for (let zone = 0; name(zone, 0); zone++) for (let i = 0; (i === 0 || olderNames) && name(zone, i); i++) names.push(name(zone, i));
  return names.sort();
}

// What the C library has.  Saved times may need adjust() after any of these changes.
export const libraryVersion = call('getLibraryVersion', TEXT);
export const timeZoneVersion = call('getTimeZoneDataVersion', TEXT);
export const lastLeapSecond = make(DateCoords, call('getLastLeapSecond', DATE));
