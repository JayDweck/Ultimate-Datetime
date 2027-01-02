using System;
using System.Collections.Generic;
using System.Numerics;

namespace UltimateDatetime
{
    /// <summary>The unit a value is given in.  -n is 10^-n second, and 6 to 15 are 10 to 10^10 years, such as (Precision)12.</summary>
    public enum Precision
    {
        Exact = 99, Gigayear = 14, Megayear = 11, Millennium = 8, Century = 7, Decade = 6, Year = 5, Month = 4, Day = 3,
        Hour = 2, Minute = 1, Second = 0, Millisecond = -3, Microsecond = -6, Nanosecond = -9, Picosecond = -12,
        Femtosecond = -15, Attosecond = -18
    }

    /// <summary>Calendars.  Any other country is its last Julian date, such as (Calendar)17520902.</summary>
    public enum Calendar { Gregorian = 0, Julian = 1, Swedish = 2, Britain = 17520902, Russia = 19180131, Greece = 19230215 }

    /// <summary>What a local time is measured in: universal time, standard time, or wall clock time</summary>
    public enum Frame { Universal = 0, Standard = 1, Wall = 2 }

    /// <summary>Which of two times, when the clocks go back and repeat them</summary>
    public enum Occurrence { None = 0, First = 1, Second = 2 }

    /// <summary>What Adjust keeps after a new leap second or time zone change.  None is only for a time that cannot change.</summary>
    public enum FutureAdjust { None = 0, KeepTime = 1, KeepInstant = 2 }

    /// <summary>What to do when a month does not have the day.  LDOM is the last day of the month, and NDONM continues the
    /// missing days in the next month.</summary>
    public enum EndOfMonth { LDOM = 0, NDONM = 1, Error = 2 }

    /// <summary>The reasons that a date or time is not valid</summary>
    [Flags]
    public enum ErrorCode
    {
        /// <summary>Text that is not a date.  A date cannot have both BeforeBigBang and AfterLastDate.</summary>
        Unreadable = 0x0003,
        None = 0, BeforeBigBang = 0x0001, AfterLastDate = 0x0002, Year = 0x0004, Month = 0x0008, Day = 0x0010,
        Calendar = 0x0020, Time = 0x0040, Nanosecond = 0x0080, Attosecond = 0x0100, NotALeapSecond = 0x0200,
        Precision = 0x0400, FutureAdjust = 0x0800, Zone = 0x1000, Frame = 0x2000, Skipped = 0x4000, Repeated = 0x8000
    }

    /// <summary>A date, time or length of time is not valid</summary>
    public class DatetimeException : ArgumentException
    {
        internal DatetimeException(string message, int code) : base(message) { Code = (ErrorCode)code; }
        /// <summary>What is wrong with a date or time</summary>
        public ErrorCode Code { get; }
    }
    /// <summary>The clocks went forward and skipped this local time</summary>
    public sealed class SkippedTimeException : DatetimeException { internal SkippedTimeException(string message, int code) : base(message, code) { } }
    /// <summary>The clocks went back and repeated this local time, and the occurrence was not given</summary>
    public sealed class RepeatedTimeException : DatetimeException { internal RepeatedTimeException(string message, int code) : base(message, code) { } }
    /// <summary>Before the Big Bang or after the year 99,999,999,999</summary>
    public sealed class DateRangeException : DatetimeException { internal DateRangeException(string message, int code) : base(message, code) { } }

    /// <summary>A number with an uncertainty.  The precision is the unit, such as 0.1, and the uncertainty is a number of units.
    /// If neither is given, a whole number is exact, and any other has the uncertainty of a double, about 16 digits.</summary>
    public sealed partial class UncertainDouble : IEquatable<UncertainDouble>, IComparable<UncertainDouble>, IComparable
    {
        internal readonly CUncertain C;
        internal UncertainDouble(CUncertain c) { C = c; }
        public UncertainDouble(double value, double precision = 0, double uncertainty = 0)
        {
            C = Native.createUncertainDouble(Native.Finite(value), Native.Finite(precision), Native.Finite(uncertainty));
        }
        public static implicit operator UncertainDouble(double value) => new UncertainDouble(value);
        public double Value => C.Value;
        public double Precision => C.Precision;
        public double Uncertainty => C.Uncertainty;
        /// <summary>The uncertainty as a number: Precision * Uncertainty</summary>
        public double Error => C.Precision * C.Uncertainty;
        public override string ToString() => Native.Clean(Native.Text(Native.asStringUncertainDouble(C)));
        public static UncertainDouble operator -(UncertainDouble a) => new UncertainDouble(Native.negateUncertainDouble(a.C));
        public static UncertainDouble operator +(UncertainDouble a, UncertainDouble b) => new UncertainDouble(Native.addUncertainDoubles(a.C, b.C));
        public static UncertainDouble operator -(UncertainDouble a, UncertainDouble b) => new UncertainDouble(Native.subtractUncertainDoubles(a.C, b.C));
        public static UncertainDouble operator *(UncertainDouble a, UncertainDouble b) => new UncertainDouble(Native.multiplyUncertainDoubles(a.C, b.C));
        public static UncertainDouble operator /(UncertainDouble a, UncertainDouble b) =>
            b.Value == 0 ? throw new DivideByZeroException() : new UncertainDouble(Native.divideUncertainDoubles(a.C, b.C));
        public bool Equals(UncertainDouble? other) => this == other;
        public override bool Equals(object? other) => Equals(other as UncertainDouble);
        public override int GetHashCode() => Value.GetHashCode();
        /// <summary>Compare by midpoint, to sort</summary>
        public int CompareTo(UncertainDouble? other) => other is null ? 1 : Value.CompareTo(other.Value);
        int IComparable.CompareTo(object? other) => CompareTo((UncertainDouble?)other);
    }

    /// <summary>An exact length of time.  A day is always 86,400 seconds.</summary>
    public sealed class TAIRelDatetime : IEquatable<TAIRelDatetime>, IComparable<TAIRelDatetime>, IComparable
    {
        internal readonly CRel C;
        internal TAIRelDatetime(CRel c) { C = Native.Valid(c); }

        /// <summary>The parts can be negative and any size, and are added together</summary>
        public TAIRelDatetime(long days = 0, long hours = 0, long minutes = 0, long seconds = 0, long nanoseconds = 0,
            long attoseconds = 0, Precision precision = Precision.Exact, int uncertainty = 0)
            : this(FromTotal((((((BigInteger)days * 24 + hours) * 60 + minutes) * 60 + seconds) * Native.E9 + nanoseconds) * Native.E9 + attoseconds, precision, uncertainty)) { }
        private static CRel FromTotal(BigInteger total, Precision precision, int uncertainty)
        {
            BigInteger rest = BigInteger.Abs(total);
            rest = BigInteger.DivRem(rest, Native.E9, out BigInteger attosecond);
            rest = BigInteger.DivRem(rest, Native.E9, out BigInteger nanosecond);
            rest = BigInteger.DivRem(rest, 86400, out BigInteger second);
            if (rest >= (BigInteger)65536 * Native.E9) Native.RaiseRelative(1);
            BigInteger gigadays = BigInteger.DivRem(rest, Native.E9, out BigInteger days);
            int s = (int)second;
            return Native.createTAIRelDatetime((ushort)gigadays, (uint)days, (byte)(s / 3600), (byte)(s / 60 % 60), (byte)(s % 60),
                (uint)nanosecond, (uint)attosecond, total.Sign < 0 ? 1 : 0, Native.Signed((int)precision), Native.Signed(uncertainty));
        }
        /// <summary>Create from a total number of attoseconds, as given by TotalAttoseconds</summary>
        public static TAIRelDatetime FromAttoseconds(BigInteger total, Precision precision = Precision.Exact, int uncertainty = 0) =>
            new TAIRelDatetime(FromTotal(total, precision, uncertainty));
        /// <summary>Create from seconds with a fraction.  If the precision is not given, the uncertainty is that of a double, about
        /// 16 digits.</summary>
        public static TAIRelDatetime FromSeconds(double seconds, Precision precision = Precision.Exact, int uncertainty = 0) =>
            new TAIRelDatetime(Native.createTAIRelDatetimeFromSecondFrac(Native.Finite(seconds), Native.Signed((int)precision), Native.Signed(uncertainty)));
        /// <summary>Create from days with a fraction.  See FromSeconds about the uncertainty.</summary>
        public static TAIRelDatetime FromDays(double days, Precision precision = Precision.Exact, int uncertainty = 0) =>
            new TAIRelDatetime(Native.createTAIRelDatetimeFromDayFrac(Native.Finite(days), Native.Signed((int)precision), Native.Signed(uncertainty)));
        /// <summary>Read a length of time, such as "3d 4h ± 5 minutes", "90 min", "10:30:00", or "P3DT4H" from ISO 8601, or what ToString writes.
        /// Without an uncertainty it is exact.  For months and years, use RelCalCoords.</summary>
        public static TAIRelDatetime Parse(string text)
        {
            CRel value = Native.readTAIRelDatetime(Native.DateText(text));
            Native.CheckLength(value.Init, text, "3d 4h ± 5 minutes, or 90 min.  Months and years need a RelCalCoords");
            return new TAIRelDatetime(value);
        }
        public static TAIRelDatetime FromTimeSpan(TimeSpan value, Precision precision = Precision.Exact, int uncertainty = 0) =>
            FromAttoseconds((BigInteger)value.Ticks * 100 * Native.E9, precision, uncertainty);
        /// <summary>Convert to a TimeSpan, which has no uncertainty, dropping anything under 100 nanoseconds</summary>
        public TimeSpan ToTimeSpan()
        {
            BigInteger ticks = TotalAttoseconds / 100 / Native.E9;
            if (ticks > long.MaxValue || ticks < long.MinValue) throw new DateRangeException("The length is too long for a TimeSpan", 0);
            return new TimeSpan((long)ticks);
        }

        /// <summary>The length as an exact integer</summary>
        public BigInteger TotalAttoseconds
        {
            get
            {
                BigInteger total = (BigInteger)C.Ticks.Seconds * Native.E18 + C.Ticks.Attoseconds % Native.E18;
                return C.Ticks.Attoseconds >= Native.E18 ? -total : total;
            }
        }
        public double TotalSeconds => Native.doubleSecondsRelDatetime(C);
        public Precision Precision => (Precision)C.Precision;
        /// <summary>The uncertainty, in units of the precision.  A negative number is in the next smaller unit.</summary>
        public int Uncertainty => C.Uncertainty;
        public double UncertaintySeconds => Native.secondsUncertainty(C.Uncertainty, C.Precision, 1);
        public override unsafe string ToString() { byte* s = stackalloc byte[130]; return Native.Clean(Native.Text(Native.asStringTAIRelDatetime(C, s))); }

        public TAIRelDatetime Abs() => TotalAttoseconds.Sign < 0 ? -this : this;
        public static TAIRelDatetime operator -(TAIRelDatetime a) => new TAIRelDatetime(Native.negateRelDatetime(a.C));
        public static TAIRelDatetime operator +(TAIRelDatetime a, TAIRelDatetime b) => new TAIRelDatetime(Native.addRelDatetimes(a.C, b.C));
        public static TAIRelDatetime operator -(TAIRelDatetime a, TAIRelDatetime b) => new TAIRelDatetime(Native.subtractRelDatetimes(a.C, b.C));
        public static TAIRelDatetime operator *(int n, TAIRelDatetime a) => new TAIRelDatetime(Native.intMultRelDatetime(n, a.C));
        public static TAIRelDatetime operator *(TAIRelDatetime a, int n) => n * a;
        public static TAIRelDatetime operator *(UncertainDouble n, TAIRelDatetime a) => new TAIRelDatetime(Native.doubleMultRelDatetime(n.C, a.C));
        public static TAIRelDatetime operator *(TAIRelDatetime a, UncertainDouble n) => n * a;
        public static TAIRelDatetime operator /(TAIRelDatetime a, UncertainDouble n) => a * (new UncertainDouble(1) / n);
        public static UncertainDouble operator /(TAIRelDatetime a, TAIRelDatetime b) =>
            b.TotalAttoseconds.IsZero ? throw new DivideByZeroException() : new UncertainDouble(Native.ratioRelDatetimes(a.C, b.C));

        /// <summary>The same length and uncertainty.  The other comparisons ignore uncertainty.</summary>
        public static bool operator ==(TAIRelDatetime? a, TAIRelDatetime? b) => a is null ? b is null : !(b is null) &&
            Native.isEqualRelDatetimes(a.C, b.C) != 0 && a.UncertaintySeconds == b.UncertaintySeconds;
        public static bool operator !=(TAIRelDatetime? a, TAIRelDatetime? b) => !(a == b);
        public static bool operator <(TAIRelDatetime a, TAIRelDatetime b) => a.CompareTo(b) < 0;
        public static bool operator >(TAIRelDatetime a, TAIRelDatetime b) => a.CompareTo(b) > 0;
        public static bool operator <=(TAIRelDatetime a, TAIRelDatetime b) => a.CompareTo(b) <= 0;
        public static bool operator >=(TAIRelDatetime a, TAIRelDatetime b) => a.CompareTo(b) >= 0;
        public bool Equals(TAIRelDatetime? other) => this == other;
        public override bool Equals(object? other) => Equals(other as TAIRelDatetime);
        public override int GetHashCode() => TotalAttoseconds.GetHashCode();
        /// <summary>Compare the lengths, ignoring uncertainty</summary>
        public int CompareTo(TAIRelDatetime? other) => other is null ? 1 : Native.isLessRelDatetimes(C, other.C) != 0 ? -1 : Native.isLessRelDatetimes(other.C, C);
        int IComparable.CompareTo(object? other) => CompareTo((TAIRelDatetime?)other);

        /// <summary>The value as bytes, to save.  Load it with FromBytes on the same kind of computer.</summary>
        public byte[] ToBytes() => Native.ToBytes(C);
        public static TAIRelDatetime FromBytes(byte[] bytes) => new TAIRelDatetime(Native.FromBytes<CRel>(bytes));
    }

    /// <summary>A period on a calendar, such as 1 year and 2 months.  Its length depends on where it starts.</summary>
    public sealed class RelCalCoords : IEquatable<RelCalCoords>
    {
        internal readonly CRelCal C;
        internal RelCalCoords(CRelCal c) { C = Native.Valid(c); }

        /// <summary>The parts can be any size, but cannot have different signs.  Days do not become months.</summary>
        public RelCalCoords(long years = 0, long months = 0, long days = 0, long hours = 0, long minutes = 0, long seconds = 0,
            long nanoseconds = 0, long attoseconds = 0, EndOfMonth endOfMonth = EndOfMonth.LDOM,
            Precision precision = Precision.Exact, int uncertainty = 0)
        {
            bool negative = years < 0 || months < 0 || days < 0 || hours < 0 || minutes < 0 || seconds < 0 || nanoseconds < 0 || attoseconds < 0;
            if (negative && (years > 0 || months > 0 || days > 0 || hours > 0 || minutes > 0 || seconds > 0 || nanoseconds > 0 || attoseconds > 0))
                throw new DatetimeException("The parts of a RelCalCoords cannot have different signs", 0);
            BigInteger totalMonths = BigInteger.Abs((BigInteger)years * 12 + months);
            BigInteger total = BigInteger.Abs(((((BigInteger)hours * 60 + minutes) * 60 + seconds) * Native.E9 + nanoseconds) * Native.E9 + attoseconds);
            BigInteger totalDays = BigInteger.Abs(days) + BigInteger.DivRem(total, (BigInteger)86400 * Native.E18, out BigInteger rest);
            BigInteger totalYears = BigInteger.DivRem(totalMonths, 12, out BigInteger month);
            if (totalYears >= (BigInteger)256 * Native.E9 || totalDays >= uint.MaxValue) Native.RaiseRelative(1);
            BigInteger second = BigInteger.DivRem(rest, Native.E18, out BigInteger fraction);
            C = Native.Valid(Native.createRelCalCoords((byte)(totalYears / Native.E9), (uint)(totalYears % Native.E9), (uint)month,
                (uint)totalDays, 0, 0, (uint)second, (uint)(fraction / Native.E9), (uint)(fraction % Native.E9), negative ? (byte)1 : (byte)0,
                Native.Signed((int)precision), Native.Signed(uncertainty), Native.Byte((int)endOfMonth)));
        }
        private long Part(long value) => C.IsNegative != 0 ? -value : value;
        public long Years => Part(C.Gigayears * Native.E9 + C.Years);
        public int Months => (int)Part(C.Months);
        public long Days => Part(C.Days);
        public int Hours => (int)Part(C.Hours);
        public int Minutes => (int)Part(C.Minutes);
        public int Seconds => (int)Part(C.Seconds);
        public int Nanoseconds => (int)Part(C.Nanoseconds);
        public int Attoseconds => (int)Part(C.Attoseconds);
        public Precision Precision => (Precision)C.Precision;
        public int Uncertainty => C.Uncertainty;
        public EndOfMonth EndOfMonth => (EndOfMonth)C.EndOfMonth;
        public override unsafe string ToString() { byte* s = stackalloc byte[160]; return Native.Clean(Native.Text(Native.asStringRelCalCoords(C, s))); }
        /// <summary>Read a period on the calendar, such as "1 year 2 months", or "P1Y2M" from ISO 8601, or what ToString writes</summary>
        public static RelCalCoords Parse(string text)
        {
            CRelCal value = Native.readRelCalCoords(Native.DateText(text));
            Native.CheckLength(value.Init, text, "1 year 2 months, or 3 days 4h");
            return new RelCalCoords(value);
        }
        public static RelCalCoords operator -(RelCalCoords a) => new RelCalCoords(Native.negateRelCalCoords(a.C));
        private (long, int, long, int, int, int, int, int, (Precision, int, EndOfMonth)) Key =>
            (Years, Months, Days, Hours, Minutes, Seconds, Nanoseconds, Attoseconds, (Precision, Uncertainty, EndOfMonth));
        public static bool operator ==(RelCalCoords? a, RelCalCoords? b) => a is null ? b is null : !(b is null) && a.Key.Equals(b.Key);
        public static bool operator !=(RelCalCoords? a, RelCalCoords? b) => !(a == b);
        public bool Equals(RelCalCoords? other) => this == other;
        public override bool Equals(object? other) => Equals(other as RelCalCoords);
        public override int GetHashCode() => Key.GetHashCode();
        public byte[] ToBytes() => Native.ToBytes(C);
        public static RelCalCoords FromBytes(byte[] bytes) => new RelCalCoords(Native.FromBytes<CRelCal>(bytes));
    }

    /// <summary>The difference between two frames of reference.  The kind is "u-s" for universal to standard time, "s-w" for
    /// standard to wall time, "u-w" for universal to wall time, or one of these in the opposite direction, such as "s-u".</summary>
    public sealed class UTCOffset : IEquatable<UTCOffset>
    {
        internal readonly COffset C;
        internal UTCOffset(COffset c) { C = Native.Valid(c); }
        public UTCOffset(int hours, int minutes = 0, int seconds = 0, int hundredths = 0, string kind = "u-s")
        {
            bool negative = hours < 0 || minutes < 0 || seconds < 0 || hundredths < 0;
            if (negative && (hours > 0 || minutes > 0 || seconds > 0 || hundredths > 0))
                throw new DatetimeException("The parts of a UTCOffset cannot have different signs", 0);
            long h = Math.Abs((long)hours);
            C = Native.Valid(Native.createUTCOffset(negative ? (byte)1 : (byte)0, Native.Byte(h / 24), (byte)(h % 24), Native.Byte(Math.Abs((long)minutes)),
                Native.Byte(Math.Abs((long)seconds)), Native.Byte(Math.Abs((long)hundredths)), Native.Text(kind)));
        }
        public string Kind { get { string s = ToString(); return s.Substring(s.Length - 3); } }
        public double TotalSeconds => (((C.Days * 24 + C.Hours) * 60 + C.Minutes) * 60 + C.Seconds + C.Hundredths / 100.0) * (C.IsNegative != 0 ? -1 : 1);
        public override string ToString() => Native.Text(Native.asStringUTCOffset(C));
        public static UTCOffset operator -(UTCOffset a) => new UTCOffset(Native.negateUTCOffset(a.C));
        public static UTCOffset operator +(UTCOffset a, UTCOffset b) => new UTCOffset(Native.addUTCOffsets(a.C, b.C));
        public static UTCOffset operator -(UTCOffset a, UTCOffset b) => new UTCOffset(Native.subtractUTCOffsets(a.C, b.C));
        public static bool operator ==(UTCOffset? a, UTCOffset? b) => a?.ToString() == b?.ToString();
        public static bool operator !=(UTCOffset? a, UTCOffset? b) => !(a == b);
        public bool Equals(UTCOffset? other) => this == other;
        public override bool Equals(object? other) => Equals(other as UTCOffset);
        public override int GetHashCode() => ToString().GetHashCode();
    }

    /// <summary>A date on a calendar</summary>
    public sealed class DateCoords : IEquatable<DateCoords>, IComparable<DateCoords>, IComparable
    {
        /// <summary>The last week, in a weekday rule</summary>
        public const int LastWeek = 6;
        internal readonly CDate C;
        internal DateCoords(CDate c) { C = Native.Valid(c); }
        /// <summary>The year includes billions.  0 is 1 BCE, and -1 is 2 BCE.</summary>
        public DateCoords(long year, int month, int day, Calendar calendar = Calendar.Gregorian)
            : this(Native.createDateCoords(Native.Gigayear(year), Native.YearOfGigayear(year), Native.Byte(month), Native.Byte(day), Native.Calendar(calendar))) { }
        public static DateCoords FromDayOfYear(long year, int dayOfYear, Calendar calendar = Calendar.Gregorian) =>
            new DateCoords(Native.createDateCoordsFromDayOfYear(Native.Gigayear(year), Native.YearOfGigayear(year), (uint)Math.Max(0, dayOfYear), Native.Calendar(calendar)));
        /// <summary>Find a date such as the 4th Thursday in November.  The week is 1 to 5, or LastWeek.  after is the earliest day of
        /// the month to consider.</summary>
        public static DateCoords FromWeekdayRule(long year, int month, int week, DayOfWeek weekday, int after = 1, Calendar calendar = Calendar.Gregorian) =>
            new DateCoords(Native.createDateCoordsFromWeekdayRule(Native.Gigayear(year), Native.YearOfGigayear(year), Native.Byte(month),
                Native.Byte(after), Native.Byte(week), Native.Byte((int)weekday), Native.Calendar(calendar)));
        public long Year => C.Gigayear * Native.E9 + C.Year;
        public int Month => C.Month;
        public int Day => C.Day;
        public Calendar Calendar => (Calendar)(C.Calendar % Native.E9);
        public DayOfWeek DayOfWeek => (DayOfWeek)Native.dayOfTheWeek(C);
        public int DayOfYear => (int)Native.dayOfYearFromDate(C);
        /// <summary>The same day on another calendar</summary>
        public DateCoords ToCalendar(Calendar calendar) => new DateCoords(Native.convertToCalendar(C, Native.CheckedCalendar(calendar)));
        public DateCoords ToGregorian() => ToCalendar(Calendar.Gregorian);
        public DateCoords ToJulian() => ToCalendar(Calendar.Julian);
        public override unsafe string ToString()
        {
            byte* s = stackalloc byte[130];
            return Native.WithoutZone(Native.Text(Native.asStringDateCoords(C, s))).Replace(" 00:00:00.000000000 000000000", "");
        }
        /// <summary>The same day, even if the calendars are different</summary>
        public static bool operator ==(DateCoords? a, DateCoords? b) => a is null ? b is null : !(b is null) && Native.isEqualDateCoords(a.C, b.C) != 0;
        public static bool operator !=(DateCoords? a, DateCoords? b) => !(a == b);
        public static bool operator <(DateCoords a, DateCoords b) => a.CompareTo(b) < 0;
        public static bool operator >(DateCoords a, DateCoords b) => a.CompareTo(b) > 0;
        public static bool operator <=(DateCoords a, DateCoords b) => a.CompareTo(b) <= 0;
        public static bool operator >=(DateCoords a, DateCoords b) => a.CompareTo(b) >= 0;
        public bool Equals(DateCoords? other) => this == other;
        public override bool Equals(object? other) => Equals(other as DateCoords);
        public override int GetHashCode() { DateCoords d = ToJulian(); return (d.Year, d.Month, d.Day).GetHashCode(); }
        public int CompareTo(DateCoords? other) => other is null ? 1 : Native.isLessDateCoords(C, other.C) != 0 ? -1 : Native.isLessDateCoords(other.C, C);
        int IComparable.CompareTo(object? other) => CompareTo((DateCoords?)other);
        public byte[] ToBytes() => Native.ToBytes(C);
        public static DateCoords FromBytes(byte[] bytes) => new DateCoords(Native.FromBytes<CDate>(bytes));
    }

    /// <summary>A date and time on a calendar, with no time zone</summary>
    public sealed class CalCoords : IEquatable<CalCoords>, IComparable<CalCoords>, IComparable
    {
        internal readonly CCal C;
        internal CalCoords(CCal c) { C = Native.Valid(c); }
        public CalCoords(long year, int month, int day, int hour = 0, int minute = 0, int second = 0, long nanosecond = 0,
            long attosecond = 0, Calendar calendar = Calendar.Gregorian)
            : this(Native.createCalCoords(Native.Gigayear(year), Native.YearOfGigayear(year), Native.Byte(month), Native.Byte(day), Native.Byte(hour),
                Native.Byte(minute), Native.Byte(second), Native.Fraction(nanosecond), Native.Fraction(attosecond), Native.Calendar(calendar))) { }
        public DateCoords Date => new DateCoords(C.Date);
        public long Year => Date.Year;
        public int Month => C.Date.Month;
        public int Day => C.Date.Day;
        public int Hour => C.Time.Hour;
        public int Minute => C.Time.Minute;
        public int Second => C.Time.Second;
        public int Nanosecond => (int)C.Time.Nanosecond;
        public int Attosecond => (int)C.Time.Attosecond;
        public Calendar Calendar => Date.Calendar;
        /// <summary>The same date and time on another calendar</summary>
        public CalCoords ToCalendar(Calendar calendar) => new CalCoords(Native.convertCalToCalendar(C, Native.CheckedCalendar(calendar)));
        public CalCoords ToGregorian() => ToCalendar(Calendar.Gregorian);
        public CalCoords ToJulian() => ToCalendar(Calendar.Julian);
        public override unsafe string ToString() { byte* s = stackalloc byte[130]; return Native.WithoutZone(Native.Text(Native.asStringCalCoords(C, s))); }
        public static CalCoords operator +(CalCoords a, RelCalCoords b) => new CalCoords(Native.addRelCalToCalCoords(a.C, b.C));
        public static CalCoords operator +(RelCalCoords a, CalCoords b) => b + a;
        public static CalCoords operator -(CalCoords a, RelCalCoords b) => new CalCoords(Native.subtractRelCalFromCalCoords(a.C, b.C));
        public static RelCalCoords operator -(CalCoords a, CalCoords b) => new RelCalCoords(Native.diffCalCoords(a.C, b.C));
        public static CalCoords operator +(CalCoords a, UTCOffset b) => new CalCoords(Native.offsetCalCoords(a.C, b.C));
        public static bool operator ==(CalCoords? a, CalCoords? b) => a is null ? b is null : !(b is null) && Native.isEqualCalCoords(a.C, b.C) != 0;
        public static bool operator !=(CalCoords? a, CalCoords? b) => !(a == b);
        public static bool operator <(CalCoords a, CalCoords b) => a.CompareTo(b) < 0;
        public static bool operator >(CalCoords a, CalCoords b) => a.CompareTo(b) > 0;
        public static bool operator <=(CalCoords a, CalCoords b) => a.CompareTo(b) <= 0;
        public static bool operator >=(CalCoords a, CalCoords b) => a.CompareTo(b) >= 0;
        public bool Equals(CalCoords? other) => this == other;
        public override bool Equals(object? other) => Equals(other as CalCoords);
        public override int GetHashCode() => (Date, Hour, Minute, Second, Nanosecond, Attosecond).GetHashCode();
        public int CompareTo(CalCoords? other) => other is null ? 1 : Native.isLessCalCoords(C, other.C) != 0 ? -1 : Native.isLessCalCoords(other.C, C);
        int IComparable.CompareTo(object? other) => CompareTo((CalCoords?)other);
        public byte[] ToBytes() => Native.ToBytes(C);
        public static CalCoords FromBytes(byte[] bytes) => new CalCoords(Native.FromBytes<CCal>(bytes));
    }

    /// <summary>An instant in UTC, with a precision and an uncertainty.  It is stored on the Gregorian calendar.</summary>
    public sealed partial class UTCDatetime : IEquatable<UTCDatetime>, IComparable<UTCDatetime>, IComparable
    {
        internal readonly CUtc Value;
        internal UTCDatetime(CUtc c) { Value = Native.Valid(c); }
        /// <summary>The year includes billions.  0 is 1 BCE, and -1 is 2 BCE.  The calendar is the one the date is given on.</summary>
        public UTCDatetime(long year, int month = 1, int day = 1, int hour = 0, int minute = 0, int second = 0, long nanosecond = 0,
            long attosecond = 0, Precision precision = Precision.Exact, int uncertainty = 0, Calendar calendar = Calendar.Gregorian,
            FutureAdjust futureAdjust = FutureAdjust.KeepTime)
            : this(Native.createUTCDatetime(Native.Gigayear(year), Native.YearOfGigayear(year), Native.Byte(month), Native.Byte(day), Native.Byte(hour),
                Native.Byte(minute), Native.Byte(second), Native.Fraction(nanosecond), Native.Fraction(attosecond), Native.Signed((int)precision),
                Native.Signed(uncertainty), Native.Calendar(calendar), Native.Byte((int)futureAdjust))) { }
        /// <summary>Treat a CalCoords as a time in UTC</summary>
        public UTCDatetime(CalCoords value, Precision precision = Precision.Exact, int uncertainty = 0, FutureAdjust futureAdjust = FutureAdjust.KeepTime)
            : this(Native.createUTCDatetimeFromCalCoords(value.C, Native.Signed((int)precision), Native.Signed(uncertainty), Native.Byte((int)futureAdjust))) { }
        /// <summary>Create from a date and a fraction of the day.  E.g., 0.75 is 18:00.</summary>
        public static UTCDatetime FromDayFraction(long year, int month, int day, double fraction, Precision precision = Precision.Exact,
            int uncertainty = 0, Calendar calendar = Calendar.Gregorian, FutureAdjust futureAdjust = FutureAdjust.KeepTime) =>
            new UTCDatetime(Native.createUTCDatetimeFromDayFrac(Native.Gigayear(year), Native.YearOfGigayear(year), Native.Byte(month), Native.Byte(day),
                Native.Finite(fraction), Native.Signed((int)precision), Native.Signed(uncertainty), Native.Calendar(calendar), Native.Byte((int)futureAdjust)));
        /// <summary>Create from a date and time, in which the seconds can have a fraction</summary>
        public static UTCDatetime FromSecondFraction(long year, int month, int day, int hour, int minute, double seconds,
            Precision precision = Precision.Exact, int uncertainty = 0, Calendar calendar = Calendar.Gregorian, FutureAdjust futureAdjust = FutureAdjust.KeepTime) =>
            new UTCDatetime(Native.createUTCDatetimeFromSecondFrac(Native.Gigayear(year), Native.YearOfGigayear(year), Native.Byte(month), Native.Byte(day),
                Native.Byte(hour), Native.Byte(minute), Native.Finite(seconds), Native.Signed((int)precision), Native.Signed(uncertainty),
                Native.Calendar(calendar), Native.Byte((int)futureAdjust)));
        /// <summary>Create from a count of attoseconds of International Atomic Time, as given by Tai</summary>
        public static UTCDatetime FromTai(BigInteger attoseconds, Precision precision = Precision.Exact, int uncertainty = 0, FutureAdjust futureAdjust = FutureAdjust.KeepTime)
        {
            if (attoseconds.Sign < 0) Native.Raise((int)ErrorCode.BeforeBigBang);
            BigInteger seconds = BigInteger.DivRem(attoseconds, Native.E18, out BigInteger rest);
            if (seconds > ulong.MaxValue) Native.Raise((int)ErrorCode.AfterLastDate);
            return new UTCDatetime(Native.deriveUTCDatetime(new CTicks { Seconds = (ulong)seconds, Attoseconds = (ulong)rest },
                Native.Signed((int)precision), Native.Signed(uncertainty), Native.Byte((int)futureAdjust)));
        }
        /// <summary>Read text, such as "2019-03-04 10:00 ± 5 minutes", or what ToString and ToIso write.  20190304, 2019-03-04 and
        /// 4-Mar-2019 are clear.  Avoid 03/04/2019, which is 4 March, as in the US, and 03.04.2019, which is 3 April, as in the UK.
        /// Without an uncertainty, the digits are the precision: 20190304 is the whole day.</summary>
        public static UTCDatetime Parse(string text, FutureAdjust futureAdjust = FutureAdjust.KeepTime)
        {
            CUtc value = Native.readUTCDatetime(Native.DateText(text), Native.Byte((int)futureAdjust));
            if (value.Init != 0) Native.RaiseReading(value.Init, text);
            return new UTCDatetime(value);
        }
        private static long UnixUnits(Precision unit) => unit switch
        {
            Precision.Second => 1, Precision.Millisecond => 1000, Precision.Microsecond => 1000000, Precision.Nanosecond => Native.E9,
            _ => throw new ArgumentException("The unit of a Unix time must be Precision.Second, Millisecond, Microsecond or Nanosecond", nameof(unit))
        };
        /// <summary>Create from a Unix time, which is the number of seconds since 1970 in UTC without leap seconds.  The unit can also be
        /// Precision.Millisecond, Microsecond or Nanosecond.</summary>
        public static UTCDatetime FromUnix(long value, Precision unit = Precision.Second, Precision precision = Precision.Exact, int uncertainty = 0, FutureAdjust futureAdjust = FutureAdjust.KeepTime)
        {
            long perSecond = UnixUnits(unit), seconds = value / perSecond, rest = value % perSecond;
            if (rest < 0) { rest += perSecond; seconds--; }
            return new UTCDatetime(Native.createUTCDatetimeFromUnixTime(seconds, (uint)(rest * (Native.E9 / perSecond)), 0, Native.Signed((int)precision), Native.Signed(uncertainty), Native.Byte((int)futureAdjust)));
        }
        /// <summary>The Unix time, rounded down.  See FromUnix.</summary>
        public long ToUnix(Precision unit = Precision.Second)
        {
            long perSecond = UnixUnits(unit);
            CUnix value = Native.unixTimeOfUTCDatetime(Value);
            try { return checked(value.Seconds * perSecond + value.Nanosecond / (Native.E9 / perSecond)); }
            catch (OverflowException) { throw new DateRangeException("This Unix time does not fit in 64 bits.  Use a larger unit.", 0); }
        }
        /// <summary>Create from a Julian date in UTC, as astronomers use, such as 2451545.0 for noon on 1 January 2000.  A double has room for
        /// about 0.00004 seconds, so it is rounded to the nearest millisecond.</summary>
        public static UTCDatetime FromJulianDate(double date, Precision precision = Precision.Exact, int uncertainty = 0, FutureAdjust futureAdjust = FutureAdjust.KeepTime)
        {
            double day = Math.Floor(Native.Finite(date));
            if (Math.Abs(day) > 1e14) Native.Raise((int)(day < 0 ? ErrorCode.BeforeBigBang : ErrorCode.AfterLastDate));
            return FromJulianDate((long)day, Math.Floor((date - day) * 86400000 + 0.5) / 86400000, precision, uncertainty, futureAdjust);
        }
        /// <summary>Create from a Julian date in two parts, such as (2451545, 0.25), to the nearest nanosecond</summary>
        public static UTCDatetime FromJulianDate(long day, double fraction, Precision precision = Precision.Exact, int uncertainty = 0, FutureAdjust futureAdjust = FutureAdjust.KeepTime) =>
            new UTCDatetime(Native.createUTCDatetimeFromJulianDate(day, Native.Finite(fraction), Native.Signed((int)precision), Native.Signed(uncertainty), Native.Byte((int)futureAdjust)));
        /// <summary>The Julian date in UTC.  Subtract 2400000.5 for a modified Julian date.</summary>
        public double ToJulianDate()
        {
            CJulian value = Native.julianDateOfUTCDatetime(Value);
            return value.Day + value.Fraction;
        }
        /// <summary>Create from a GPS time: the week since 6 January 1980, and the seconds of the week, to the nearest nanosecond.  A receiver can
        /// give a week that returned to 0, to which you must add 1,024 or 2,048.</summary>
        public static UTCDatetime FromGps(long week, double seconds = 0, Precision precision = Precision.Exact, int uncertainty = 0, FutureAdjust futureAdjust = FutureAdjust.KeepTime)
        {
            double weeks = Math.Floor(Native.Finite(seconds) / 604800);
            if (Math.Abs(weeks) > 1e12 || week > 1000000000000000 || week < -1000000000000000) Native.Raise((int)ErrorCode.AfterLastDate);
            long nano = (long)Math.Floor((seconds - weeks * 604800) * 1e9 + 0.5), second = nano / Native.E9;
            return new UTCDatetime(Native.createUTCDatetimeFromGPSTime(week + (long)weeks + second / 604800, (uint)(second % 604800), (uint)(nano % Native.E9), 0,
                Native.Signed((int)precision), Native.Signed(uncertainty), Native.Byte((int)futureAdjust)));
        }
        /// <summary>The GPS time.  The week does not return to 0 after 1,024.</summary>
        public (long Week, double Seconds) ToGps()
        {
            CGps value = Native.gpsTimeOfUTCDatetime(Value);
            return (value.Week, value.Second + (value.Nanosecond + value.Attosecond / 1e9) / 1e9);
        }
        /// <summary>The nearest start of a unit, such as Precision.Hour, or the later one if it is halfway.  The result is exact.
        /// count is how many units: RoundTo(Precision.Minute, 15) is to a quarter of an hour.  It must divide 60 seconds or minutes, 24 hours or
        /// 12 months, and is 1 for other units.  A local time is rounded in its time zone.  The uncertainty is not used.</summary>
        public UTCDatetime RoundTo(Precision unit, int count = 1) => Round(unit, count, 0);
        /// <summary>The start of the unit that this is in.  See RoundTo.</summary>
        public UTCDatetime RoundDown(Precision unit, int count = 1) => Round(unit, count, 1);
        /// <summary>The start of the next unit, unless this is the start of one.  See RoundTo.</summary>
        public UTCDatetime RoundUp(Precision unit, int count = 1) => Round(unit, count, 2);
        private UTCDatetime Round(Precision unit, int count, byte mode) => new UTCDatetime(Native.roundUTCDatetime(Value, Native.Signed((int)unit), Native.Byte(count), mode));
        /// <summary>The earliest and latest times that are possible for all of several uncertain times, or null if they do not agree.  E.g.,
        /// 10:00 ± 10 minutes and 10:15 ± 10 minutes have 10:05 to 10:10 in common.  The results are exact.  With one time, they are the ends of
        /// its range.</summary>
        public static (UTCDatetime Earliest, UTCDatetime Latest)? CommonRange(params UTCDatetime[] times)
        {
            if (times == null || times.Length == 0) throw new ArgumentException("CommonRange needs one or more times", nameof(times));
            CUtc[] values = Array.ConvertAll(times, t => (t ?? throw new ArgumentNullException(nameof(times))).Value);
            return Native.commonRangeUTCDatetimes(values, values.Length, out CUtc earliest, out CUtc latest) == 0 ? null : (new UTCDatetime(earliest), new UTCDatetime(latest));
        }
        /// <summary>The probability that this is before another time, from 0 to 1.  Every time in a range is equally likely, and the two
        /// errors are separate, which they are not if both times came from the same clock.  It is 0 for two exact times that are equal.</summary>
        public double ProbabilityBefore(UTCDatetime other) => Native.probabilityLessUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value);
        /// <inheritdoc cref="ProbabilityBefore(UTCDatetime)"/>
        public double ProbabilityBefore(LocalDatetime other) => InUtcZone.ProbabilityBefore(other);
        /// <summary>Create from a DateTimeOffset, on or after 15 October 1582</summary>
        public static UTCDatetime FromDateTimeOffset(DateTimeOffset value, Precision precision = Precision.Exact, int uncertainty = 0, FutureAdjust futureAdjust = FutureAdjust.KeepTime)
        {
            DateTime t = value.UtcDateTime;
            CheckGregorian(t);
            return new UTCDatetime(t.Year, t.Month, t.Day, t.Hour, t.Minute, t.Second, t.Ticks % TimeSpan.TicksPerSecond * 100, 0, precision, uncertainty, Calendar.Gregorian, futureAdjust);
        }
        internal static void CheckGregorian(DateTime t)
        {
            if (t < new DateTime(1582, 10, 15)) throw new DateRangeException(DotNetRange, 0);
        }
        internal const string DotNetRange = "The dates of .NET can only be converted from 15 October 1582 to the end of 9999, since they use the Gregorian calendar for all dates";
        /// <summary>The time of the computer's clock</summary>
        public static UTCDatetime Now(Precision precision = Precision.Microsecond, int uncertainty = 0) => FromDateTimeOffset(DateTimeOffset.UtcNow, precision, uncertainty);
        /// <summary>Convert to a DateTimeOffset, dropping the uncertainty and anything under 100 nanoseconds</summary>
        public DateTimeOffset ToDateTimeOffset()
        {
            if (Year > 9999 || (Year, Month, Day).CompareTo((1582, 10, 15)) < 0) throw new DateRangeException(DotNetRange, 0);
            if (Second == 60) throw new DatetimeException("A DateTimeOffset cannot represent a leap second", 0);
            return new DateTimeOffset(new DateTime((int)Year, Month, Day, Hour, Minute, Second, DateTimeKind.Utc).AddTicks(Nanosecond / 100));
        }

        public long Year => Value.Gigayear * Native.E9 + Value.Year;
        public int Month => Value.Month;
        public int Day => Value.Day;
        public int Hour => Value.Hour;
        public int Minute => Value.Minute;
        /// <summary>The second, which is 60 for a leap second</summary>
        public int Second => Value.Second;
        public int Nanosecond => (int)Native.getUTCNanosecond(Value);
        public int Attosecond => (int)Native.getUTCAttosecond(Value);
        public Precision Precision => (Precision)Value.Precision;
        /// <summary>The uncertainty, in units of the precision.  A negative number is in the next smaller unit.</summary>
        public int Uncertainty => Value.Uncertainty;
        public double UncertaintySeconds => Native.secondsUncertainty(Value.Uncertainty, Value.Precision, 0);
        public FutureAdjust FutureAdjust => (FutureAdjust)Value.FutureAdjust;
        /// <summary>International Atomic Time: attoseconds since the Big Bang, as the library defines it</summary>
        public BigInteger Tai => (BigInteger)Value.Tai.Seconds * Native.E18 + Value.Tai.Attoseconds;
        /// <summary>The date and time, without the time zone</summary>
        public CalCoords CalCoords => new CalCoords(Year, Month, Day, Hour, Minute, Second, Nanosecond, Attosecond);
        /// <summary>The same instant in a time zone</summary>
        public LocalDatetime ToZone(string zone, Frame frame = Frame.Wall, Calendar calendar = Calendar.Gregorian) =>
            new LocalDatetime(Native.createLocalDatetimeFromUTCDatetime(Value, Native.Text(zone), Native.Byte((int)frame), Native.Calendar(calendar), NextAdjust));
        /// <summary>Update a value that was saved before leap seconds were added to the library</summary>
        public UTCDatetime Adjust() => new UTCDatetime(Native.adjustUTCDatetime(Value));
        /// <summary>ISO 8601, such as 2019-03-04T10:00:00Z, without the uncertainty</summary>
        public unsafe string ToIso()
        {
            byte* s = stackalloc byte[130];
            return Native.Text(Native.asISOUTCDatetime(Value, s));
        }
        public override string ToString() => ToString(Calendar.Gregorian);
        public unsafe string ToString(Calendar calendar)
        {
            byte* s = stackalloc byte[130];
            return Native.Clean(Native.Text(Native.asStringUTCDatetime(Value, s, Native.CheckedCalendar(calendar))));
        }

        private byte NextAdjust => Value.FutureAdjust == 2 ? (byte)2 : (byte)1;
        public static UTCDatetime operator +(UTCDatetime a, TAIRelDatetime b) => new UTCDatetime(Native.addRelToUTCDatetime(a.Value, b.C, a.NextAdjust));
        public static UTCDatetime operator +(TAIRelDatetime a, UTCDatetime b) => b + a;
        public static UTCDatetime operator -(UTCDatetime a, TAIRelDatetime b) => new UTCDatetime(Native.subtractRelFromUTCDatetime(a.Value, b.C, a.NextAdjust));
        public static UTCDatetime operator +(UTCDatetime a, RelCalCoords b) => new UTCDatetime(Native.addRelCalToUTCDatetime(a.Value, b.C, a.NextAdjust));
        public static UTCDatetime operator +(RelCalCoords a, UTCDatetime b) => b + a;
        public static UTCDatetime operator -(UTCDatetime a, RelCalCoords b) => new UTCDatetime(Native.subtractRelCalFromUTCDatetime(a.Value, b.C, a.NextAdjust));
        /// <summary>The time between two instants.  A LocalDatetime can be used too.</summary>
        public static TAIRelDatetime operator -(UTCDatetime a, UTCDatetime b) => new TAIRelDatetime(Native.diffUTCDatetimes(a.Value, b.Value));
        /// <summary>
        /// This time minus another, as a period on the calendar, such as 1 year, 2 months and 5 days.  The uncertainties are added.
        /// With local times, both are on the clock and the calendar of the other one.
        /// </summary>
        public RelCalCoords CalendarDifference(UTCDatetime other) =>
            new RelCalCoords(Native.calendarDifferenceUTCDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value));
        /// <inheritdoc cref="CalendarDifference(UTCDatetime)"/>
        public RelCalCoords CalendarDifference(LocalDatetime other) => InUtcZone.CalendarDifference(other);
        /// <summary>
        /// In a zone that is the same as UTC, to compare with a LocalDatetime.  A LocalDatetime must not be converted to UTC
        /// instead.  E.g., a whole day with 23 hours would become 24 hours.
        /// </summary>
        internal LocalDatetime InUtcZone => ToZone("Etc/UTC");
        /// <summary>The same instant in UTC</summary>
        public static implicit operator UTCDatetime(LocalDatetime value) => value?.ToUtc()!;

        public bool Equals(UTCDatetime? other) => this == other;
        public override bool Equals(object? other) => other is LocalDatetime local ? this == local : Equals(other as UTCDatetime);
        public override int GetHashCode() => (Value.Tai.Seconds, Value.Tai.Attoseconds).GetHashCode();
        /// <summary>Compare by midpoint, to sort</summary>
        public int CompareTo(UTCDatetime? other) => other is null ? 1 : IsLessMidpoint(other) ? -1 : IsGreaterMidpoint(other) ? 1 : 0;
        int IComparable.CompareTo(object? other) => CompareTo(other is LocalDatetime local ? local.ToUtc() : (UTCDatetime?)other);
        /// <summary>The value as 40 bytes, to save.  Load it with FromBytes on the same kind of computer.</summary>
        public byte[] ToBytes() => Native.ToBytes(Value);
        public static UTCDatetime FromBytes(byte[] bytes) => new UTCDatetime(Native.FromBytes<CUtc>(bytes));
    }

    /// <summary>An instant in a time zone, with a precision and an uncertainty</summary>
    public sealed partial class LocalDatetime : IEquatable<LocalDatetime>, IComparable<LocalDatetime>, IComparable
    {
        internal readonly CLocal Value;
        internal LocalDatetime(CLocal c) { Value = Native.Valid(c); }
        /// <summary>The zone is a name from the IANA database, such as "America/New_York".  If the clocks went back and the time
        /// happened twice, the occurrence says which one it is.</summary>
        public LocalDatetime(string zone, long year, int month = 1, int day = 1, int hour = 0, int minute = 0, int second = 0,
            long nanosecond = 0, long attosecond = 0, Occurrence occurrence = Occurrence.None, Precision precision = Precision.Exact,
            int uncertainty = 0, Calendar calendar = Calendar.Gregorian, Frame frame = Frame.Wall, FutureAdjust futureAdjust = FutureAdjust.KeepTime)
            : this(Native.createLocalDatetime(Native.Gigayear(year), Native.YearOfGigayear(year), Native.Byte(month), Native.Byte(day), Native.Byte(hour),
                Native.Byte(minute), Native.Byte(second), Native.Fraction(nanosecond), Native.Fraction(attosecond), Native.Signed((int)precision),
                Native.Signed(uncertainty), Native.Calendar(calendar), Native.Text(zone), Native.Byte((int)frame), Native.Byte((int)occurrence),
                Native.Byte((int)futureAdjust))) { }
        /// <summary>Read text with a time zone, such as "2019-03-04 10:00 America/New_York".  The zone is for text that has none.  If that
        /// text has an offset from UTC, or is in UTC, it is converted to the zone.  See UTCDatetime.Parse for the forms of dates.</summary>
        public static LocalDatetime Parse(string text, string? zone = null, FutureAdjust futureAdjust = FutureAdjust.KeepTime)
        {
            CLocal value = Native.readLocalDatetime(Native.DateText(text), Native.Text(zone ?? ""), Native.Byte((int)futureAdjust));
            if (value.Init != 0) Native.RaiseReading(value.Init, text);
            return new LocalDatetime(value);
        }
        /// <summary>ISO 8601, such as 2019-03-04T10:00:00-05:00, without the time zone or the uncertainty</summary>
        public unsafe string ToIso()
        {
            byte* s = stackalloc byte[130];
            return Native.Text(Native.asISOLocalDatetime(Value, s));
        }
        /// <summary>What the clocks of this time zone are called at this time, such as EST, or EDT in summer.  Different places can use the same one,
        /// and some have only numbers, such as +03, so use Zone to identify a place.</summary>
        public unsafe string ZoneAbbreviation
        {
            get
            {
                byte* s = stackalloc byte[20];
                return Native.Text(Native.getTimeZoneAbbreviation(Value, s));
            }
        }
        /// <inheritdoc cref="UTCDatetime.ToUnix"/>
        public long ToUnix(Precision unit = Precision.Second) => ToUtc().ToUnix(unit);
        /// <inheritdoc cref="UTCDatetime.ToJulianDate"/>
        public double ToJulianDate() => ToUtc().ToJulianDate();
        /// <inheritdoc cref="UTCDatetime.ToGps"/>
        public (long Week, double Seconds) ToGps() => ToUtc().ToGps();
        /// <summary>The nearest start of a unit, such as Precision.Hour, or the later one if it is halfway.  The result is exact.
        /// count is how many units: RoundTo(Precision.Minute, 15) is to a quarter of an hour.  It must divide 60 seconds or minutes, 24 hours or
        /// 12 months, and is 1 for other units.  A local time is rounded in its time zone.  The uncertainty is not used.</summary>
        public LocalDatetime RoundTo(Precision unit, int count = 1) => Round(unit, count, 0);
        /// <summary>The start of the unit that this is in.  See RoundTo.</summary>
        public LocalDatetime RoundDown(Precision unit, int count = 1) => Round(unit, count, 1);
        /// <summary>The start of the next unit, unless this is the start of one.  See RoundTo.</summary>
        public LocalDatetime RoundUp(Precision unit, int count = 1) => Round(unit, count, 2);
        private LocalDatetime Round(Precision unit, int count, byte mode) => new LocalDatetime(Native.roundLocalDatetime(Value, Native.Signed((int)unit), Native.Byte(count), mode));
        /// <summary>The earliest and latest times that are possible for all of several uncertain times, or null if they do not agree.  E.g.,
        /// 10:00 ± 10 minutes and 10:15 ± 10 minutes have 10:05 to 10:10 in common.  The results are exact.  With one time, they are the ends of
        /// its range.  They are in the time zone of the first one.</summary>
        public static (LocalDatetime Earliest, LocalDatetime Latest)? CommonRange(params LocalDatetime[] times)
        {
            if (times == null || times.Length == 0) throw new ArgumentException("CommonRange needs one or more times", nameof(times));
            CLocal[] values = Array.ConvertAll(times, t => (t ?? throw new ArgumentNullException(nameof(times))).Value);
            return Native.commonRangeLocalDatetimes(values, values.Length, out CLocal earliest, out CLocal latest) == 0 ? null : (new LocalDatetime(earliest), new LocalDatetime(latest));
        }
        /// <summary>The probability that this is before another time, from 0 to 1.  Every time in a range is equally likely, and the two
        /// errors are separate, which they are not if both times came from the same clock.  It is 0 for two exact times that are equal.</summary>
        public double ProbabilityBefore(LocalDatetime other) => Native.probabilityLessLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value);
        /// <inheritdoc cref="ProbabilityBefore(LocalDatetime)"/>
        public double ProbabilityBefore(UTCDatetime other) => ProbabilityBefore((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>The first instant after the clocks next change in this time zone, or null if there is no later change</summary>
        public LocalDatetime? NextClockChange() => Change(Native.nextClockChange(Value), ErrorCode.AfterLastDate);
        /// <summary>The first instant after the clocks last changed before this time, or null if there is no earlier change</summary>
        public LocalDatetime? PreviousClockChange() => Change(Native.previousClockChange(Value), ErrorCode.BeforeBigBang);
        private static LocalDatetime? Change(CLocal value, ErrorCode none) => value.Init == (int)none ? null : new LocalDatetime(value);
        /// <summary>The time of the computer's clock, in a time zone</summary>
        public static LocalDatetime Now(string zone, Precision precision = Precision.Microsecond, int uncertainty = 0) => UTCDatetime.Now(precision, uncertainty).ToZone(zone);
        /// <summary>Create from the date and time of a DateTime, as a local time in a zone.  Its Kind is ignored.</summary>
        public static LocalDatetime FromDateTime(string zone, DateTime t, Occurrence occurrence = Occurrence.None, Precision precision = Precision.Exact, int uncertainty = 0)
        {
            UTCDatetime.CheckGregorian(t);
            return new LocalDatetime(zone, t.Year, t.Month, t.Day, t.Hour, t.Minute, t.Second, t.Ticks % TimeSpan.TicksPerSecond * 100, 0, occurrence, precision, uncertainty);
        }
        /// <summary>Convert to a DateTimeOffset with the same local time, dropping the uncertainty and anything under 100 nanoseconds</summary>
        public DateTimeOffset ToDateTimeOffset()
        {
            TimeSpan offset = UtcOffset.ToTimeSpan();
            if (offset.Ticks % TimeSpan.TicksPerMinute != 0) throw new DatetimeException("The offset of a DateTimeOffset must be in whole minutes", 0);
            return ToUtc().ToDateTimeOffset().ToOffset(offset);
        }

        public long Year => Value.Gigayear * Native.E9 + Value.Year;
        public int Month => Value.Month;
        public int Day => Value.Day;
        public int Hour => Value.Hour;
        public int Minute => Value.Minute;
        /// <summary>The second, which is 60 for a leap second</summary>
        public int Second => Value.Second;
        public int Nanosecond => (int)Native.getLDTNanoSecond(Value);
        public int Attosecond => (int)Native.getLDTAttosecond(Value);
        public Precision Precision => (Precision)Value.Precision;
        /// <summary>The uncertainty, in units of the precision.  A negative number is in the next smaller unit.</summary>
        public int Uncertainty => Value.Uncertainty;
        public double UncertaintySeconds => Native.secondsUncertainty(Value.Uncertainty, Value.Precision, 0);
        public Calendar Calendar => (Calendar)(Value.Calendar % Native.E9);
        public string Zone => Native.Text(Native.getLDTTimeZoneName(Value));
        public Frame Frame => (Frame)(Value.TzFields >> 16 & 3);
        /// <summary>Which of two repeated times this is, or None if it was not repeated</summary>
        public Occurrence Occurrence
        {
            get
            {
                bool repeated = (Frame == Frame.Standard && (Value.TzFields >> 18 & 1) != 0) || (Frame == Frame.Wall && (Value.TzFields >> 19 & 1) != 0);
                return !repeated ? Occurrence.None : (Value.TzFields >> 20 & 1) != 0 ? Occurrence.First : Occurrence.Second;
            }
        }
        public FutureAdjust FutureAdjust => (FutureAdjust)(Value.TzFields >> 21 & 3);
        /// <summary>The minutes that daylight saving time adds to standard time at this instant</summary>
        public int DaylightSavingMinutes => Value.SToWMinutes;
        /// <summary>The length of time to subtract from this local time to get UTC</summary>
        public TAIRelDatetime UtcOffset => new TAIRelDatetime(Native.utcOffsetOfLocalDatetime(Value));
        /// <summary>The date and time, without the time zone</summary>
        public CalCoords CalCoords => new CalCoords(Native.Valid(Native.createLocalCalCoordsDTFromLocalDatetime(Value)).Cc);
        public DateCoords Date => CalCoords.Date;
        /// <summary>International Atomic Time: attoseconds since the Big Bang, as the library defines it</summary>
        public BigInteger Tai => (BigInteger)Value.Tai.Seconds * Native.E18 + Value.Tai.Attoseconds;
        /// <summary>The same instant in UTC</summary>
        public UTCDatetime ToUtc() => new UTCDatetime(Native.createUTCDatetimeFromLocalDatetime(Value));
        /// <summary>The same instant in another time zone</summary>
        public LocalDatetime ToZone(string zone) => ToZone(zone, Frame);
        public LocalDatetime ToZone(string zone, Frame frame) => new LocalDatetime(Native.translateLocalDatetime(Value, Native.Text(zone), Native.Byte((int)frame)));
        /// <summary>The same instant in another frame of reference, such as Frame.Standard</summary>
        public LocalDatetime ToFrame(Frame frame) => ToZone(Zone, frame);
        public LocalCalCoordsDT ToLocalCalCoords() => new LocalCalCoordsDT(Native.createLocalCalCoordsDTFromLocalDatetime(Value));
        /// <summary>Update a value that was saved before the leap seconds or time zones in the library were changed</summary>
        public LocalDatetime Adjust() => new LocalDatetime(Native.adjustLocalDatetime(Value));
        public override unsafe string ToString() { byte* s = stackalloc byte[130]; return Native.Clean(Native.Text(Native.asStringLocalDatetime(Value, s))); }

        private byte NextAdjust => FutureAdjust == FutureAdjust.KeepInstant ? (byte)2 : (byte)1;
        public static LocalDatetime operator +(LocalDatetime a, TAIRelDatetime b) => new LocalDatetime(Native.addRelToLocalDatetime(a.Value, b.C, a.NextAdjust));
        public static LocalDatetime operator +(TAIRelDatetime a, LocalDatetime b) => b + a;
        public static LocalDatetime operator -(LocalDatetime a, TAIRelDatetime b) => new LocalDatetime(Native.subtractRelFromLocalDatetime(a.Value, b.C, a.NextAdjust));
        public static LocalDatetime operator +(LocalDatetime a, RelCalCoords b) => new LocalDatetime(Native.addRelCalToLocalDatetime(a.Value, b.C, a.NextAdjust));
        public static LocalDatetime operator +(RelCalCoords a, LocalDatetime b) => b + a;
        public static LocalDatetime operator -(LocalDatetime a, RelCalCoords b) => new LocalDatetime(Native.subtractRelCalFromLocalDatetime(a.Value, b.C, a.NextAdjust));

        /// <summary>
        /// This time minus another, as a period on the calendar, such as 1 year, 2 months and 5 days.  The uncertainties are added.
        /// With local times, both are on the clock and the calendar of the other one.
        /// </summary>
        public RelCalCoords CalendarDifference(LocalDatetime other) =>
            new RelCalCoords(Native.calendarDifferenceLocalDatetimes(Value, (other ?? throw new ArgumentNullException(nameof(other))).Value));
        /// <inheritdoc cref="CalendarDifference(LocalDatetime)"/>
        public RelCalCoords CalendarDifference(UTCDatetime other) => CalendarDifference((other ?? throw new ArgumentNullException(nameof(other))).InUtcZone);
        /// <summary>The time between two instants, which can be in different time zones</summary>
        public static TAIRelDatetime operator -(LocalDatetime a, LocalDatetime b) => new TAIRelDatetime(Native.diffLocalDatetimes(a.Value, b.Value));
        public static TAIRelDatetime operator -(LocalDatetime a, UTCDatetime b) => a - b.InUtcZone;
        public static TAIRelDatetime operator -(UTCDatetime a, LocalDatetime b) => a.InUtcZone - b;

        public bool Equals(LocalDatetime? other) => this == other;
        public override bool Equals(object? other) => other is UTCDatetime utc ? this == utc : Equals(other as LocalDatetime);
        public override int GetHashCode() => (Value.Tai.Seconds, Value.Tai.Attoseconds).GetHashCode();
        /// <summary>Compare by midpoint, to sort</summary>
        public int CompareTo(LocalDatetime? other) => other is null ? 1 : IsLessMidpoint(other) ? -1 : IsGreaterMidpoint(other) ? 1 : 0;
        int IComparable.CompareTo(object? other) => other is UTCDatetime utc ? CompareTo(utc.InUtcZone) : CompareTo((LocalDatetime?)other);
        /// <summary>The value as 48 bytes, to save.  Load it with FromBytes on the same kind of computer.</summary>
        public byte[] ToBytes() => Native.ToBytes(Value);
        public static LocalDatetime FromBytes(byte[] bytes) => new LocalDatetime(Native.FromBytes<CLocal>(bytes));
    }

    /// <summary>A date and time in a time zone, without a precision.  LocalDatetime is better for most purposes.</summary>
    public sealed class LocalCalCoordsDT : IEquatable<LocalCalCoordsDT>, IComparable<LocalCalCoordsDT>, IComparable
    {
        internal readonly CLocalCal C;
        internal LocalCalCoordsDT(CLocalCal c) { C = Native.Valid(c); }
        public LocalCalCoordsDT(string zone, CalCoords value, Occurrence occurrence = Occurrence.None, Frame frame = Frame.Wall, FutureAdjust futureAdjust = FutureAdjust.KeepTime)
            : this(Native.createLocalCalCoordsDTFromCalCoords(value.C, Native.Text(zone), Native.Byte((int)frame), Native.Byte((int)occurrence), Native.Byte((int)futureAdjust))) { }
        public CalCoords CalCoords => new CalCoords(C.Cc);
        public unsafe string Zone { get { CLocalCal c = C; return Native.Text((IntPtr)c.Timezone); } }
        public Frame Frame => (Frame)C.Frame;
        public LocalDatetime ToLocalDatetime(Precision precision = Precision.Exact, int uncertainty = 0) =>
            new LocalDatetime(Native.createLocalDatetimeFromLocalCalCoordsDT(C, Native.Signed((int)precision), Native.Signed(uncertainty)));
        public UTCDatetime ToUtc() => new UTCDatetime(Native.createUTCDatetimeFromLocalCalCoordsDT(C, 99, 0));
        public LocalCalCoordsDT ToZone(string zone) => ToZone(zone, Frame);
        public LocalCalCoordsDT ToZone(string zone, Frame frame) => new LocalCalCoordsDT(Native.translateLocalCalCoordsDT(C, Native.Text(zone), Native.Byte((int)frame)));
        public override unsafe string ToString() { byte* s = stackalloc byte[130]; return Native.Clean(Native.Text(Native.asStringLocalCalCoordsDT(C, s))); }
        private byte NextAdjust => C.FutureAdjust == 2 ? (byte)2 : (byte)1;
        public static LocalCalCoordsDT operator +(LocalCalCoordsDT a, TAIRelDatetime b) => new LocalCalCoordsDT(Native.addRelToLocalCalCoordsDT(a.C, b.C, a.NextAdjust));
        public static LocalCalCoordsDT operator -(LocalCalCoordsDT a, TAIRelDatetime b) => new LocalCalCoordsDT(Native.subtractRelFromLocalCalCoordsDT(a.C, b.C, a.NextAdjust));
        public static LocalCalCoordsDT operator +(LocalCalCoordsDT a, RelCalCoords b) => new LocalCalCoordsDT(Native.addRelCalToLocalCalCoordsDT(a.C, b.C, a.NextAdjust));
        public static LocalCalCoordsDT operator -(LocalCalCoordsDT a, RelCalCoords b) => new LocalCalCoordsDT(Native.subtractRelCalFromLocalCalCoordsDT(a.C, b.C, a.NextAdjust));
        public static TAIRelDatetime operator -(LocalCalCoordsDT a, LocalCalCoordsDT b) => new TAIRelDatetime(Native.diffLocalCalCoordsDTs(a.C, b.C));
        /// <summary>The same instant, even if the zones are different</summary>
        public static bool operator ==(LocalCalCoordsDT? a, LocalCalCoordsDT? b) => a is null ? b is null : !(b is null) && Native.isEqualLocalCalCoordsDT(a.C, b.C) != 0;
        public static bool operator !=(LocalCalCoordsDT? a, LocalCalCoordsDT? b) => !(a == b);
        public static bool operator <(LocalCalCoordsDT a, LocalCalCoordsDT b) => a.CompareTo(b) < 0;
        public static bool operator >(LocalCalCoordsDT a, LocalCalCoordsDT b) => a.CompareTo(b) > 0;
        public static bool operator <=(LocalCalCoordsDT a, LocalCalCoordsDT b) => a.CompareTo(b) <= 0;
        public static bool operator >=(LocalCalCoordsDT a, LocalCalCoordsDT b) => a.CompareTo(b) >= 0;
        public bool Equals(LocalCalCoordsDT? other) => this == other;
        public override bool Equals(object? other) => Equals(other as LocalCalCoordsDT);
        public override int GetHashCode() => ToUtc().GetHashCode();
        public int CompareTo(LocalCalCoordsDT? other) => other is null ? 1 : Native.isLessLocalCalCoordsDT(C, other.C) != 0 ? -1 : Native.isLessLocalCalCoordsDT(other.C, C);
        int IComparable.CompareTo(object? other) => CompareTo((LocalCalCoordsDT?)other);
    }

    /// <summary>The time zones in the library</summary>
    public static class TimeZones
    {
        /// <summary>The names of the time zones.  The older names, such as US/Eastern, can also be used.</summary>
        public static IReadOnlyList<string> Names(bool olderNames = false)
        {
            var names = new List<string>();
            for (uint zone = 0; Name(zone, 0).Length > 0; zone++)
                for (uint i = 0; (i == 0 || olderNames) && Name(zone, i).Length > 0; i++) names.Add(Name(zone, i));
            names.Sort(StringComparer.Ordinal);
            return names;
        }
        private static string Name(uint zone, uint name) => Native.Text(Native.getTimeZoneName(zone, name));
    }

    /// <summary>What the C library has.  Saved times may need Adjust after any of these changes.</summary>
    public static class Library
    {
        /// <summary>The version, such as 2.2.0</summary>
        public static string Version => Native.Text(Native.getLibraryVersion());
        /// <summary>The release of the IANA time zones, such as 2026f</summary>
        public static string TimeZoneVersion => Native.Text(Native.getTimeZoneDataVersion());
        /// <summary>The date of the last leap second that it knows</summary>
        public static DateCoords LastLeapSecond => new DateCoords(Native.getLastLeapSecond());
    }
}
