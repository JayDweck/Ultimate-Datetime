// The types of Ultimate Datetime.  The manual is at https://github.com/JayDweck/Ultimate-Datetime/blob/master/MANUAL.md

export type PrecisionName = 'exact' | 'gigayear' | 'megayear' | 'millennium' | 'century' | 'decade' | 'year' | 'month' | 'day' | 'hour' | 'minute' |
  'second' | 'millisecond' | 'microsecond' | 'nanosecond' | 'picosecond' | 'femtosecond' | 'attosecond';
/** A name, or a number: 5 to 14 for a power of 10 of years, where 5 is 1 year, and 0 to -18 for a power of 10 of seconds */
export type Precision = PrecisionName | number;
/** A name, or the date of the last day of the Julian calendar, such as 17520902 */
export type Calendar = 'gregorian' | 'julian' | 'swedish' | 'britain' | 'russia' | 'greece' | number;
/** Local time as clocks show it, without daylight saving time, or universal time */
export type Frame = 'wall' | 'standard' | 'universal';
/** Which one, when the clocks go back and a local time happens twice */
export type Occurrence = 'none' | 'first' | 'second';
/** What a future time keeps if leap seconds or time zones change */
export type FutureAdjust = 'none' | 'keepTime' | 'keepInstant';
/** 31 January and 1 month is the last day of February (LDOM), the next day or days of March (NDONM), or an error */
export type EndOfMonth = 'LDOM' | 'NDONM' | 'error';

export interface Uncertain {
  precision?: Precision;
  /** In units of the precision */
  uncertainty?: number;
}
export interface DateParts {
  /** 0 is 1 BCE, and -43 is 44 BCE */
  year: number;
  /** From 1 to 12 */
  month?: number;
  day?: number;
}
export interface TimeParts { hour?: number; minute?: number; second?: number; nanosecond?: number; attosecond?: number }

/** An invalid date or time */
export class DatetimeError extends RangeError { readonly code: number }
/** The clocks went forward and skipped this local time */
export class SkippedTimeError extends DatetimeError {}
/** The clocks went back, so this local time happened twice.  Give an occurrence. */
export class RepeatedTimeError extends DatetimeError {}
/** Before the Big Bang, or after the year 99,999,999,999 */
export class DateRangeError extends DatetimeError {}

/** Comparisons that consider uncertainty.  "must" and "cannot" are certain, and "can" and "may" are possible. */
export interface Comparisons<T> {
  mustEqual(other: T): boolean;
  mayNotEqual(other: T): boolean;
  isEqualMidpoint(other: T): boolean;
  isNotEqualMidpoint(other: T): boolean;
  canEqual(other: T): boolean;
  cannotEqual(other: T): boolean;
  isEqualRange(other: T): boolean;
  isNotEqualRange(other: T): boolean;
  mustBeGreater(other: T): boolean;
  mayBeLessOrEqual(other: T): boolean;
  isGreaterMidpoint(other: T): boolean;
  isLessOrEqualMidpoint(other: T): boolean;
  canBeGreater(other: T): boolean;
  mustBeLessOrEqual(other: T): boolean;
  mustBeLess(other: T): boolean;
  mayBeGreaterOrEqual(other: T): boolean;
  isLessMidpoint(other: T): boolean;
  isGreaterOrEqualMidpoint(other: T): boolean;
  canBeLess(other: T): boolean;
  mustBeGreaterOrEqual(other: T): boolean;
}

declare abstract class Value {
  /** The bytes to save.  fromBytes makes the value again. */
  toBytes(): Uint8Array;
  toJSON(): string;
  toString(): string;
  /** Always an error, so that a < b is not wrong without a warning.  Use a method, such as mustBeLess or compareTo. */
  valueOf(): never;
}

/** A number with an uncertainty.  E.g., new UncertainDouble(9.81, 0.01, 2) is 9.81 ± 0.02. */
export class UncertainDouble extends Value {
  constructor(value: number, precision?: number, uncertainty?: number);
  readonly value: number;
  readonly precision: number;
  readonly uncertainty: number;
  /** precision × uncertainty */
  readonly error: number;
  negate(): UncertainDouble;
  add(other: UncertainDouble | number): UncertainDouble;
  subtract(other: UncertainDouble | number): UncertainDouble;
  multiply(other: UncertainDouble | number): UncertainDouble;
  divide(other: UncertainDouble | number): UncertainDouble;
  /** The same range */
  equals(other: unknown): boolean;
  compareTo(other: UncertainDouble | number): number;
}
export interface UncertainDouble extends Comparisons<UncertainDouble | number> {}

/** A length of time in seconds of TAI.  Every day has 86,400. */
export class TAIRelDatetime extends Value {
  constructor(parts?: {
    days?: number | bigint; hours?: number | bigint; minutes?: number | bigint; seconds?: number | bigint; nanoseconds?: number | bigint; attoseconds?: number | bigint;
  } & Uncertain);
  static fromAttoseconds(attoseconds: bigint | number, options?: Uncertain): TAIRelDatetime;
  static fromSeconds(seconds: number, options?: Uncertain): TAIRelDatetime;
  static fromDays(days: number, options?: Uncertain): TAIRelDatetime;
  static fromBytes(bytes: Uint8Array): TAIRelDatetime;
  readonly totalAttoseconds: bigint;
  readonly totalSeconds: number;
  readonly precision: Precision;
  readonly uncertainty: number;
  readonly uncertaintySeconds: number;
  abs(): TAIRelDatetime;
  negate(): TAIRelDatetime;
  add(other: TAIRelDatetime): TAIRelDatetime;
  add(other: UTCDatetime): UTCDatetime;
  add(other: LocalDatetime): LocalDatetime;
  subtract(other: TAIRelDatetime): TAIRelDatetime;
  multiply(n: number | UncertainDouble): TAIRelDatetime;
  divide(length: TAIRelDatetime): UncertainDouble;
  divide(n: number | UncertainDouble): TAIRelDatetime;
  equals(other: unknown): boolean;
  compareTo(other: TAIRelDatetime): number;
}

/** A length of time on the calendar, such as 1 month.  All of the parts must have the same sign. */
export class RelCalCoords extends Value {
  constructor(parts?: {
    years?: number; months?: number; days?: number; hours?: number; minutes?: number; seconds?: number; nanoseconds?: number; attoseconds?: number;
    endOfMonth?: EndOfMonth | number;
  } & Uncertain);
  static fromBytes(bytes: Uint8Array): RelCalCoords;
  readonly years: number;
  readonly months: number;
  readonly days: number;
  readonly hours: number;
  readonly minutes: number;
  readonly seconds: number;
  readonly nanoseconds: number;
  readonly attoseconds: number;
  readonly precision: Precision;
  readonly uncertainty: number;
  readonly endOfMonth: EndOfMonth;
  negate(): RelCalCoords;
  add(other: UTCDatetime): UTCDatetime;
  add(other: LocalDatetime): LocalDatetime;
  add(other: CalCoords): CalCoords;
  equals(other: unknown): boolean;
}

/** The difference between two frames of reference: u is universal, s is standard, and w is wall time */
export class UTCOffset extends Value {
  constructor(parts?: { hours?: number; minutes?: number; seconds?: number; hundredths?: number; kind?: string });
  readonly kind: string;
  readonly totalSeconds: number;
  negate(): UTCOffset;
  add(other: UTCOffset): UTCOffset;
  subtract(other: UTCOffset): UTCOffset;
  equals(other: unknown): boolean;
}

/** A date in a calendar */
export class DateCoords extends Value {
  constructor(parts: DateParts & { calendar?: Calendar });
  static fromDayOfYear(parts: { year: number; dayOfYear: number; calendar?: Calendar }): DateCoords;
  /** E.g., the 4th Thursday of November is { month: 11, week: 4, weekday: 4 }.  The weekday is from 0 for Sunday. */
  static fromWeekdayRule(parts: { year: number; month: number; week: number | 'last'; weekday: number; after?: number; calendar?: Calendar }): DateCoords;
  static fromBytes(bytes: Uint8Array): DateCoords;
  readonly year: number;
  readonly month: number;
  readonly day: number;
  readonly calendar: Calendar;
  /** From 0 for Sunday */
  readonly dayOfWeek: number;
  readonly dayOfYear: number;
  toCalendar(calendar: Calendar): DateCoords;
  /** The same day, in any calendar */
  equals(other: unknown): boolean;
  compareTo(other: DateCoords): number;
}

/** A date and a time in a calendar, in no time zone */
export class CalCoords extends Value {
  constructor(parts: DateParts & TimeParts & { calendar?: Calendar });
  static fromBytes(bytes: Uint8Array): CalCoords;
  readonly date: DateCoords;
  readonly year: number;
  readonly month: number;
  readonly day: number;
  readonly hour: number;
  readonly minute: number;
  readonly second: number;
  readonly nanosecond: number;
  readonly attosecond: number;
  readonly calendar: Calendar;
  toCalendar(calendar: Calendar): CalCoords;
  add(other: RelCalCoords | UTCOffset): CalCoords;
  subtract(other: CalCoords): RelCalCoords;
  subtract(other: RelCalCoords): CalCoords;
  equals(other: unknown): boolean;
  compareTo(other: CalCoords): number;
}

declare abstract class Instant extends Value {
  readonly year: number;
  readonly month: number;
  readonly day: number;
  readonly hour: number;
  readonly minute: number;
  readonly second: number;
  readonly nanosecond: number;
  readonly attosecond: number;
  readonly precision: Precision;
  readonly uncertainty: number;
  readonly uncertaintySeconds: number;
  readonly futureAdjust: FutureAdjust;
  /** Attoseconds of TAI since the Big Bang */
  readonly tai: bigint;
  readonly calCoords: CalCoords;
  /** The same range, in any time zone */
  equals(other: unknown): boolean;
  /** -1, 0 or 1, from the middle of each range, to sort */
  compareTo(other: UTCDatetime | LocalDatetime): number;
  /** The years, months, days and so on since another time */
  calendarDifference(other: UTCDatetime | LocalDatetime): RelCalCoords;
  /** To the millisecond, without the uncertainty */
  toDate(): Date;
  toUtc(): UTCDatetime;
  /** ISO 8601, such as 2019-03-04T10:00:00-05:00, without the uncertainty or the name of the time zone */
  toIso(): string;
}
interface Instant extends Comparisons<UTCDatetime | LocalDatetime> {}

/** A time in UTC */
export class UTCDatetime extends Instant {
  constructor(parts: DateParts & TimeParts & Uncertain & { calendar?: Calendar; futureAdjust?: FutureAdjust | number });
  static fromCalCoords(value: CalCoords, options?: Uncertain & { futureAdjust?: FutureAdjust | number }): UTCDatetime;
  static fromTai(attoseconds: bigint | number, options?: Uncertain & { futureAdjust?: FutureAdjust | number }): UTCDatetime;
  static fromDate(date: Date, options?: Uncertain & { futureAdjust?: FutureAdjust | number }): UTCDatetime;
  static now(options?: Uncertain): UTCDatetime;
  static fromBytes(bytes: Uint8Array): UTCDatetime;
  /** Read text, such as '2019-03-04 10:00 ± 5 minutes', or what toString and toIso write.  20190304, 2019-03-04 and 4-Mar-2019 are clear.
   * Avoid 03/04/2019, which is 4 March, as in the US, and 03.04.2019, which is 3 April, as in the UK.  Without an uncertainty, the digits
   * are the precision: 20190304 is the whole day. */
  static fromText(text: string, options?: { futureAdjust?: FutureAdjust | number }): UTCDatetime;
  toZone(zone: string, options?: { frame?: Frame | number; calendar?: Calendar }): LocalDatetime;
  adjust(): UTCDatetime;
  add(other: TAIRelDatetime | RelCalCoords): UTCDatetime;
  subtract(other: UTCDatetime | LocalDatetime): TAIRelDatetime;
  subtract(other: TAIRelDatetime | RelCalCoords): UTCDatetime;
  toString(calendar?: Calendar): string;
}

/** A time in a time zone */
export class LocalDatetime extends Instant {
  constructor(parts: { zone: string } & DateParts & TimeParts & Uncertain & {
    occurrence?: Occurrence | number; calendar?: Calendar; frame?: Frame | number; futureAdjust?: FutureAdjust | number;
  });
  /** In this computer's time zone, unless you give another */
  static now(zone?: string, options?: Uncertain): LocalDatetime;
  static fromBytes(bytes: Uint8Array): LocalDatetime;
  /** Read text with a time zone, such as '2019-03-04 10:00 America/New_York'.  The zone is for text that has none.  If that text has an
   * offset from UTC, or is in UTC, it is converted to the zone.  See UTCDatetime.fromText for the forms of dates. */
  static fromText(text: string, zone?: string, options?: { futureAdjust?: FutureAdjust | number }): LocalDatetime;
  /** The first instant after the clocks next change in this time zone, or null if there is no later change */
  nextClockChange(): LocalDatetime | null;
  /** The first instant after the clocks last changed before this time, or null if there is no earlier change */
  previousClockChange(): LocalDatetime | null;
  readonly zone: string;
  readonly calendar: Calendar;
  readonly frame: Frame;
  readonly occurrence: Occurrence;
  readonly daylightSavingMinutes: number;
  readonly utcOffset: TAIRelDatetime;
  readonly date: DateCoords;
  toZone(zone: string, options?: { frame?: Frame | number }): LocalDatetime;
  toFrame(frame: Frame | number): LocalDatetime;
  adjust(): LocalDatetime;
  add(other: TAIRelDatetime | RelCalCoords): LocalDatetime;
  subtract(other: UTCDatetime | LocalDatetime): TAIRelDatetime;
  subtract(other: TAIRelDatetime | RelCalCoords): LocalDatetime;
}

/** The names of the time zones, in order */
export function timeZones(options?: { olderNames?: boolean }): string[];

/** The version of the C library, such as 2.2.0 */
export const libraryVersion: string;
/** The release of the IANA time zones, such as 2026f */
export const timeZoneVersion: string;
/** The date of the last leap second that the library knows */
export const lastLeapSecond: DateCoords;

export {}; // So that only the names above with "export" are public
