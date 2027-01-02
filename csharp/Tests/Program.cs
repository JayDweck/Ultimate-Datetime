using System;
using System.Collections.Generic;
using System.Linq;
using System.Numerics;
using System.Runtime.CompilerServices;
using System.Threading;
using UltimateDatetime;

internal static class Program
{
    private const string NewYork = "America/New_York";
    private static int failed, passed;

    private static void Check(bool ok, [CallerLineNumber] int line = 0, [CallerArgumentExpression("ok")] string text = "")
    {
        if (ok) passed++;
        else { failed++; Console.WriteLine($"FAILED line {line}: {text}"); }
    }
    private static void Text(object value, string expected, [CallerLineNumber] int line = 0)
    {
        if (value.ToString() == expected) passed++;
        else { failed++; Console.WriteLine($"FAILED line {line}: {value} is not {expected}"); }
    }
    private static void Throws<T>(Func<object> action, ErrorCode code = ErrorCode.None, [CallerLineNumber] int line = 0) where T : Exception
    {
        try { object result = action(); failed++; Console.WriteLine($"FAILED line {line}: no error, but {result}"); }
        catch (T e) when (code == ErrorCode.None || (e as DatetimeException)?.Code == code) { passed++; }
        catch (Exception e) { failed++; Console.WriteLine($"FAILED line {line}: {e.GetType().Name}: {e.Message}"); }
    }

    private static int Main()
    {
        try { Utc(); Errors(); Comparisons(); Local(); FromText(); Calendars(); Lengths(); Version23(); Saving(); Threads(); }
        catch (Exception e) { failed++; Console.WriteLine("FAILED with an unexpected error: " + e); }
        Console.WriteLine($"{passed} checks passed, {failed} failed on .NET {Environment.Version}");
        return failed == 0 ? 0 : 1;
    }

    private static void Utc()
    {
        var t = new UTCDatetime(2019, 7, 23, 10, 30, 15, 123456789, 987654321);
        Check((t.Year, t.Month, t.Day, t.Hour, t.Minute, t.Second, t.Nanosecond) == (2019, 7, 23, 10, 30, 15, 123456789) && t.Attosecond == 987654321);
        Text(t, "23-Jul-2019 10:30:15.123456789 987654321 UTC");
        Check(UTCDatetime.FromTai(t.Tai) == t && t.Precision == Precision.Exact);
        foreach (long year in new[] { -13826151187, -4540000000, -1000000000, -43, 0, 1, 1000000000, 99999999999 }) Check(new UTCDatetime(year).Year == year);
        Text(new UTCDatetime(-4_539_999_999, precision: (Precision)12, uncertainty: 5), "4,540,000,000 BCE ± 50 megayears UTC");
        Text(new UTCDatetime(2019, 7, 23, precision: Precision.Day), "23-Jul-2019 UTC");
        var wholeDay = new UTCDatetime(2019, 7, 23, precision: Precision.Day);
        Check(!wholeDay.CanEqual(new UTCDatetime(2019, 7, 22, 15)) && wholeDay.CanEqual(new UTCDatetime(2019, 7, 23, 15)) && !wholeDay.MustEqual(wholeDay));
        Text(wholeDay + new TAIRelDatetime(hours: 1), "23-Jul-2019 13h ± 12 hours UTC");
        Text(wholeDay + new TAIRelDatetime(hours: 24), "24-Jul-2019 UTC");
        Text(new UTCDatetime(2020, 3, 15, precision: Precision.Day, uncertainty: 2).CalendarDifference(
            new UTCDatetime(2019, 1, 10, precision: Precision.Day, uncertainty: 1)), "1 year 2 months 5 days ± 3 days");
        Text(new LocalDatetime("America/New_York", 2024, 3, 10, 12).CalendarDifference(new UTCDatetime(2024, 3, 9, 17)), "23h");
        // A day with 23 hours
        var spring = new LocalDatetime("America/New_York", 2024, 3, 10, precision: Precision.Day);
        var midnight = new UTCDatetime(2024, 3, 11, 4);
        Check(!spring.CanEqual(midnight) && !midnight.CanEqual(spring) && spring < midnight && midnight > spring);
        Check(new UTCDatetime(2019, precision: Precision.Second, uncertainty: -8).UncertaintySeconds == 0.8);
        Text(UTCDatetime.FromDayFraction(2019, 7, 23, 0.75, Precision.Second), "23-Jul-2019 18:00:00 UTC");
        Text(UTCDatetime.FromSecondFraction(2019, 7, 23, 10, 0, 15.25, (Precision)(-2)), "23-Jul-2019 10:00:15.25 UTC");
        Check(new UTCDatetime(2017) - new UTCDatetime(2016, 12, 31) == new TAIRelDatetime(days: 1, seconds: 1));
        Check(new UTCDatetime(2016, 12, 31, 23, 59, 59) + new TAIRelDatetime(seconds: 1) == new UTCDatetime(2016, 12, 31, 23, 59, 60));
        Check(new UTCDatetime(2019, 1, 31) + new RelCalCoords(months: 1) == new UTCDatetime(2019, 2, 28));
        Check((new UTCDatetime(2030, futureAdjust: FutureAdjust.KeepInstant) + new TAIRelDatetime(1)).FutureAdjust == FutureAdjust.KeepInstant);
        var british = new UTCDatetime(1752, 9, 2, calendar: Calendar.Britain);
        Check(british.Day == 13 && british.ToString(Calendar.Britain).StartsWith("02-Sep-1752"));
        Check(new UTCDatetime(2030).Adjust() == new UTCDatetime(2030));
        var random = new Random(1);
        for (int i = 0; i < 2000; i++)
        {
            var clock = new DateTimeOffset(new DateTime(1583, 1, 1).Ticks + (long)(random.NextDouble() * 2.6e18), TimeSpan.Zero);
            if (UTCDatetime.FromDateTimeOffset(clock).ToDateTimeOffset() != clock) Check(false);
        }
        Check((UTCDatetime.Now().ToDateTimeOffset() - DateTimeOffset.UtcNow).Duration() < TimeSpan.FromSeconds(5));
    }

    private static void Errors()
    {
        Throws<DatetimeException>(() => new UTCDatetime(2019, 13), ErrorCode.Month);
        Throws<DatetimeException>(() => new UTCDatetime(2019, 257), ErrorCode.Month);
        Throws<DatetimeException>(() => new UTCDatetime(2019, -1), ErrorCode.Month);
        Throws<DatetimeException>(() => new UTCDatetime(2019, 2, 29), ErrorCode.Day);
        Throws<DatetimeException>(() => new UTCDatetime(2019, nanosecond: 5000000000), ErrorCode.Nanosecond);
        Throws<DatetimeException>(() => new UTCDatetime(2015, 12, 31, 23, 59, 60), ErrorCode.NotALeapSecond);
        Throws<DatetimeException>(() => new UTCDatetime(2019, precision: (Precision)300), ErrorCode.Precision);
        Throws<DatetimeException>(() => new UTCDatetime(2019, calendar: (Calendar)5), ErrorCode.Calendar);
        Throws<DatetimeException>(() => new LocalDatetime("Nowhere", 2019), ErrorCode.Zone);
        Throws<DatetimeException>(() => new LocalDatetime("São Paulo", 2019), ErrorCode.Zone);
        Throws<DatetimeException>(() => new LocalDatetime(new string('x', 500), 2019), ErrorCode.Zone);
        Throws<ArgumentNullException>(() => new LocalDatetime(null!, 2019));
        foreach (long year in new[] { 100000000001, long.MaxValue, long.MinValue, -13826151189 }) Throws<DatetimeException>(() => new UTCDatetime(year));
        Throws<ArgumentException>(() => new UTCDatetime(2019, 13));
        Throws<DateRangeException>(() => new UTCDatetime(99999999999, 12, 31) + new TAIRelDatetime(2));
        Throws<DateRangeException>(() => new UTCDatetime(-13826151188, 12, 26) - new TAIRelDatetime(2));
        Throws<SkippedTimeException>(() => new LocalDatetime(NewYork, 2019, 3, 10, 2, 30));
        Throws<RepeatedTimeException>(() => new LocalDatetime(NewYork, 2019, 11, 3, 1, 30));
        Throws<DatetimeException>(() => UTCDatetime.FromDayFraction(2019, 1, 1, double.NaN));
        Throws<DatetimeException>(() => new UTCDatetime(2016, 12, 31, 23, 59, 60).ToDateTimeOffset());
        Throws<DatetimeException>(() => new UTCDatetime(1500).ToDateTimeOffset());
        Throws<DatetimeException>(() => new DateCoords(2019, 1, 1).ToCalendar((Calendar)7));
    }

    private static void Comparisons()
    {
        var a = new UTCDatetime(2019, 7, 23, 10, 0, precision: Precision.Minute, uncertainty: 5);
        var b = new UTCDatetime(2019, 7, 23, 10, 8, precision: Precision.Minute, uncertainty: 5);
        var copy = new UTCDatetime(2019, 7, 23, 10, 0, precision: Precision.Minute, uncertainty: 5);
        Check(a == copy && !(a != copy) && !a.MustEqual(copy) && a.Equals(copy) && a.GetHashCode() == copy.GetHashCode());
        Check(!(a < b) && a.CanBeLess(b) && a.IsLessMidpoint(b) && a.CanEqual(b) && a < new UTCDatetime(2019, 7, 23, 11));
        var here = new LocalDatetime(NewYork, 2019, 7, 23, 10, precision: Precision.Minute, uncertainty: 5);
        LocalDatetime there = here.ToZone("Asia/Tokyo");
        Check(here == there && here == here.ToUtc() && here.ToUtc() == here && here.CanEqual(there) && here.Equals((object)here.ToUtc()));
        Check(here - there.ToUtc() == new TAIRelDatetime(precision: Precision.Minute, uncertainty: 10));
        Check(new HashSet<object> { here, there, here.ToUtc(), a }.Count == 2 && !here.Equals(null) && a != null! && !(a == null!));
        var times = Enumerable.Range(0, 100).Select(i => new UTCDatetime(1900 + i * 37 % 100, precision: Precision.Year)).ToList();
        times.Sort();
        Check(times.Select(t => t.Year).SequenceEqual(Enumerable.Range(1900, 100).Select(y => (long)y)));
        // Compare the 20 methods with their definitions, for exact ranges in seconds
        int bad = 0;
        for (int i = 0; i < 24 * 24; i++)
        {
            int m1 = i % 8, u1 = i / 8 % 3, m2 = i / 24 % 8, u2 = i / 192;
            UTCDatetime Make(int m, int u) => new UTCDatetime(2019, 1, 1, 0, 0, m, precision: u > 0 ? Precision.Second : Precision.Exact, uncertainty: u);
            UTCDatetime x = Make(m1, u1), y = Make(m2, u2);
            int low1 = m1 - u1, high1 = m1 + u1, low2 = m2 - u2, high2 = m2 + u2;
            bool same = m1 == m2 && u1 == u2, overlap = low1 <= high2 && low2 <= high1;
            if (x.MustEqual(y) != (same && u1 == 0) || x.MayNotEqual(y) == (same && u1 == 0) || x.IsEqualMidpoint(y) != (m1 == m2) ||
                x.IsNotEqualMidpoint(y) == (m1 == m2) || x.CanEqual(y) != overlap || x.CannotEqual(y) == overlap || x.IsEqualRange(y) != same ||
                x.IsNotEqualRange(y) == same || x.MustBeGreater(y) != low1 > high2 || x.MayBeLessOrEqual(y) != low1 <= high2 ||
                x.IsGreaterMidpoint(y) != m1 > m2 || x.IsLessOrEqualMidpoint(y) != m1 <= m2 || x.CanBeGreater(y) != high1 > low2 ||
                x.MustBeLessOrEqual(y) != high1 <= low2 || x.MustBeLess(y) != high1 < low2 || x.MayBeGreaterOrEqual(y) != high1 >= low2 ||
                x.IsLessMidpoint(y) != m1 < m2 || x.IsGreaterOrEqualMidpoint(y) != m1 >= m2 || x.CanBeLess(y) != low1 < high2 ||
                x.MustBeGreaterOrEqual(y) != low1 >= high2 || (x == y) != same || (x < y) != high1 < low2 || (x <= y) != high1 <= low2 ||
                (x > y) != low1 > high2 || (x >= y) != low1 >= high2) bad++;
        }
        Check(bad == 0);
    }

    private static void FromText()
    {
        var day = new UTCDatetime(2019, 3, 4, precision: Precision.Day);
        foreach (string form in new[] { "20190304", "2019-03-04", "4 March 2019", "03/04/2019", "04.03.2019", day.ToString(), day.ToIso() }) Check(UTCDatetime.Parse(form) == day);
        Check(UTCDatetime.Parse("03.04.2019").Month == 4);
        Text(UTCDatetime.Parse("2019-07-23T10:00-04:00 ± 5 minutes"), "23-Jul-2019 14:00 ± 5 minutes UTC");
        var t = new LocalDatetime(NewYork, 2018, 11, 4, 1, 30, occurrence: Occurrence.Second, precision: Precision.Minute, uncertainty: -30);
        Check(LocalDatetime.Parse(t.ToString()) == t && t.ToIso() == "2018-11-04T01:30-05:00" && LocalDatetime.Parse(t.ToIso(), NewYork).ToUtc().Hour == 6);
        ErrorCode CodeOf(Action action) { try { action(); return ErrorCode.None; } catch (DatetimeException e) { return e.Code; } }
        foreach (string bad in new[] { "", "03/04/19", "20190304\0", "é", "2019-03-04 10:00 10:00" }) Check(CodeOf(() => UTCDatetime.Parse(bad)) == ErrorCode.Unreadable);
        Check(CodeOf(() => LocalDatetime.Parse("20190304")) == ErrorCode.Zone && CodeOf(() => UTCDatetime.Parse("2019-02-30")) == ErrorCode.Day);
        Check(CodeOf(() => LocalDatetime.Parse("2018-11-04 01:30", NewYork)) == ErrorCode.Repeated && CodeOf(() => LocalDatetime.Parse("2019-03-10 02:30", NewYork)) == ErrorCode.Skipped);
        LocalDatetime summer = new(NewYork, 2026, 7, 4), tokyo = new("Asia/Tokyo", 2026, 7, 4);
        Check(summer.NextClockChange()?.ToIso() == "2026-11-01T01:00:00-05:00" && summer.PreviousClockChange()?.ToIso() == "2026-03-08T03:00:00-04:00");
        Check(tokyo.NextClockChange() is null && tokyo.PreviousClockChange() is not null && new LocalDatetime("Asia/Tokyo", 1800).PreviousClockChange() is null);
        Check(Library.Version.Length >= 5 && Library.TimeZoneVersion.Length == 5 && Library.LastLeapSecond >= new DateCoords(2016, 12, 31));
    }

    private static void Local()
    {
        var t = new LocalDatetime(NewYork, 2019, 7, 23, 10, precision: Precision.Minute, uncertainty: 1);
        Text(t.ToZone("Asia/Kathmandu"), "23-Jul-2019 19:45 ± 1 minute Asia/Kathmandu");
        Check(t.ToFrame(Frame.Standard).Hour == 9 && t.UtcOffset == new TAIRelDatetime(hours: -4) && t.DaylightSavingMinutes == 60);
        Check(t.Zone == NewYork && t.Frame == Frame.Wall && t.Occurrence == Occurrence.None && new LocalDatetime("US/Eastern", 2019).Zone == NewYork);
        LocalDatetime first = new(NewYork, 2019, 11, 3, 1, 30, occurrence: Occurrence.First), second = new(NewYork, 2019, 11, 3, 1, 30, occurrence: Occurrence.Second);
        Check(second - first == new TAIRelDatetime(hours: 1) && first + new TAIRelDatetime(hours: 1) == second);
        Check(first.Occurrence == Occurrence.First && second.Occurrence == Occurrence.Second);
        var noon = new LocalDatetime(NewYork, 2019, 11, 2, 12);
        Check((noon + new TAIRelDatetime(1)).Hour == 11 && (noon + new RelCalCoords(days: 1)).Hour == 12 && (noon - new RelCalCoords(months: 1)).Month == 10);
        Text(new LocalDatetime(NewYork, 1850, 1, 1, 12).UtcOffset, "-4h 56m 1.600000000 000000000s TAI");
        Text(new LocalDatetime("Europe/Moscow", 1917, 10, 25, calendar: Calendar.Russia).Date, "25-Oct-1917 Julian");
        Check(TimeZones.Names().Count >= 440 && TimeZones.Names(true).All(zone => new LocalDatetime(zone, 2019, 7, 1, 12).Hour == 12));
        LocalCalCoordsDT c = t.ToLocalCalCoords();
        Check(c == c.ToZone("Asia/Tokyo") && c.GetHashCode() == c.ToZone("Asia/Tokyo").GetHashCode() && c < c + new TAIRelDatetime(hours: 1) && c.Zone == NewYork);
        Check((c + new RelCalCoords(months: 1)).CalCoords.Month == 8 && c.ToUtc().Hour == 14 && new LocalCalCoordsDT(NewYork, new CalCoords(2019, 7, 23, 10)) == c);
        Check(t.ToDateTimeOffset() == new DateTimeOffset(2019, 7, 23, 10, 0, 0, TimeSpan.FromHours(-4)) && t.ToDateTimeOffset().Hour == 10);
        Check(LocalDatetime.FromDateTime(NewYork, new DateTime(2019, 11, 3, 1, 30, 0), Occurrence.Second) == second && LocalDatetime.Now("Asia/Tokyo").Zone == "Asia/Tokyo");
        // Compare with the time zones of .NET, for recent years, if this computer has them
        TimeZoneInfo? zone;
        try { zone = TimeZoneInfo.FindSystemTimeZoneById(NewYork); } catch (Exception) { zone = null; }
        var random = new Random(2);
        int bad = 0;
        for (int i = 0; zone != null && i < 2000; i++)
        {
            DateTimeOffset moment = new DateTimeOffset(2008, 1, 1, 0, 0, 0, TimeSpan.Zero).AddMinutes(random.Next(12 * 525960));
            LocalDatetime local = UTCDatetime.FromDateTimeOffset(moment).ToZone(NewYork);
            DateTimeOffset expected = TimeZoneInfo.ConvertTime(moment, zone);
            if (local.ToDateTimeOffset() != expected || local.ToDateTimeOffset().Offset != expected.Offset || local.Hour != expected.Hour) bad++;
        }
        Check(bad == 0);
    }

    private static void Calendars()
    {
        var d = new DateCoords(1776, 7, 4);
        Text(d.ToJulian(), "23-Jun-1776 Julian");
        Check(d == d.ToJulian() && d.GetHashCode() == d.ToJulian().GetHashCode() && d.DayOfWeek == DayOfWeek.Thursday && d < new DateCoords(1776, 7, 5));
        Check(new DateCoords(2019, 7, 4).DayOfYear == 185 && DateCoords.FromDayOfYear(2019, 185) == new DateCoords(2019, 7, 4));
        Check(DateCoords.FromWeekdayRule(2019, 11, 4, DayOfWeek.Thursday) == new DateCoords(2019, 11, 28));
        Check(DateCoords.FromWeekdayRule(2019, 5, DateCoords.LastWeek, DayOfWeek.Monday) == new DateCoords(2019, 5, 27));
        Throws<DatetimeException>(() => DateCoords.FromWeekdayRule(2019, 11, 5, DayOfWeek.Monday));
        Throws<DatetimeException>(() => DateCoords.FromWeekdayRule(2019, 3, DateCoords.LastWeek, DayOfWeek.Tuesday, 27));
        Throws<DatetimeException>(() => new DateCoords(1752, 9, 5, Calendar.Britain));
        Text(new DateCoords(-43, 3, 15), "15-Mar-44 BCE");
        Throws<DatetimeException>(() => new DateCoords(1958, 12, 26, (Calendar)19588218));
        Throws<DatetimeException>(() => new DateCoords(1958, 12, 26).ToCalendar((Calendar)19588218));
        Throws<DatetimeException>(() => new DateCoords(1000000100, 2, 29));
        Check(new DateCoords(1000000100, 3, 1).DayOfWeek == DayOfWeek.Monday && new DateCoords(2000001935, 7, 23) == new DateCoords(2000001935, 7, 23).ToJulian());
        Text(new UTCDatetime(2019, 7, 23) + new RelCalCoords(months: 1, precision: Precision.Month, uncertainty: 1), "Aug-2019 ± 1 month UTC");
        CalCoords jan31 = new(2019, 1, 31), c = new(1752, 9, 2, 9, calendar: Calendar.Britain);
        Check(jan31 + new RelCalCoords(months: 1) == new CalCoords(2019, 2, 28) && jan31 + new RelCalCoords(months: 1, endOfMonth: EndOfMonth.NDONM) == new CalCoords(2019, 3, 3));
        Throws<DatetimeException>(() => jan31 + new RelCalCoords(months: 1, endOfMonth: EndOfMonth.Error));
        Text(new CalCoords(2019, 7, 23) - new CalCoords(1776, 7, 4), "243 years 19 days");
        Text(c + new RelCalCoords(days: 1), "14-Sep-1752 09:00:00.000000000 000000000");
        Check(c.Date == new DateCoords(1752, 9, 13) && c.GetHashCode() == c.ToGregorian().GetHashCode() && new UTCDatetime(c).CalCoords == c);
        Text(new RelCalCoords(1, 14, hours: 30), "2 years 2 months 1 day 6h");
        Check(new RelCalCoords(-1, -2).Months == -2 && new RelCalCoords(seconds: 1000000, nanoseconds: 1000000000000) == new RelCalCoords(days: 11, hours: 14, minutes: 3, seconds: 20));
        Throws<DatetimeException>(() => new RelCalCoords(1, -1));
        var est = new UTCOffset(-5);
        Text(est + new UTCOffset(1, kind: "s-w"), "-04:00 u-w");
        Check(est.TotalSeconds == -18000 && est.Kind == "u-s" && new CalCoords(2019, 7, 23, 2) + est == new CalCoords(2019, 7, 22, 21));
        Throws<DatetimeException>(() => est + est);
    }

    private static void Lengths()
    {
        var hour = new TAIRelDatetime(hours: 1);
        Text(-3 * hour, "-3h 0m 0.000000000 000000000s TAI");
        Text(3 * new TAIRelDatetime(hours: 10, minutes: 30, precision: Precision.Minute, uncertainty: 2), "1d 7h 30m ± 6 minutes TAI");
        Check(new TAIRelDatetime(1, -1) == new TAIRelDatetime(hours: 23) && (-hour).Abs() == hour && hour + hour - hour == hour && -hour < hour);
        foreach (BigInteger total in new BigInteger[] { 0, 1, -1, BigInteger.Pow(10, 18), -BigInteger.Pow(10, 35) * 3 - 7 }) Check(TAIRelDatetime.FromAttoseconds(total).TotalAttoseconds == total);
        Check((hour * 2.5).TotalSeconds == 9000 && (hour / 2).TotalSeconds == 1800 && (new TAIRelDatetime(hours: 3) / new TAIRelDatetime(hours: 2)).Value == 1.5);
        Check(hour != new TAIRelDatetime(hours: 1, precision: Precision.Second, uncertainty: 1));
        Throws<DivideByZeroException>(() => hour / new TAIRelDatetime());
        Throws<DateRangeException>(() => new TAIRelDatetime(100000000000000));
        Throws<DateRangeException>(() => new TAIRelDatetime(long.MaxValue));
        Throws<DateRangeException>(() => new TAIRelDatetime(40000000000000) * 2);
        Check(TAIRelDatetime.FromTimeSpan(TimeSpan.FromSeconds(-1.5)).ToTimeSpan() == TimeSpan.FromSeconds(-1.5));
        UncertainDouble a = new(10, 1, 2), b = new(5, 0.1, 3);
        Text(a + b, "15 ± 2"); Text(a * b, "50 ± 10"); Text(a / b, "2.0 ± 0.5"); Text(3 * a + 1, "31 ± 6"); Text(-a, "-10 ± 2");
        Text(new UncertainDouble(0.1), "1.000 000 000 000 000 x 10⁻¹ ± 2 x 10⁻¹⁷");
        Check(new UncertainDouble(3) == 3 && new UncertainDouble(1.5).Value == 1.5 && a > 7 && a.CanEqual(12) && a != 10);
        Throws<DivideByZeroException>(() => a / 0);
    }

    private static void Version23()
    {
        ErrorCode CodeOf(Action action) { try { action(); return ErrorCode.None; } catch (DatetimeException e) { return e.Code; } }
        Text(TAIRelDatetime.Parse("3d 4h ± 5 minutes"), "3d 4h 0m ± 5 minutes TAI");
        foreach (string form in new[] { "90 min", "1.5 hours", "1:30", "PT1H30M", "1h 30m" }) Check(TAIRelDatetime.Parse(form) == new TAIRelDatetime(minutes: 90));
        Text(RelCalCoords.Parse("-P1Y2M3DT4H"), "-1 year 2 months 3 days 4h");
        foreach (string bad in new[] { "", "5", "1 month", "4h 3d", "3d\0" }) Check(CodeOf(() => TAIRelDatetime.Parse(bad)) == ErrorCode.Unreadable);
        Check(CodeOf(() => RelCalCoords.Parse("1 month 1 year")) == ErrorCode.Unreadable);
        Throws<DateRangeException>(() => TAIRelDatetime.Parse("99999999999999 days"));
        var t = new UTCDatetime(2019, 7, 23, 14, 30, 15, 250000000);
        Check(t.ToUnix() == 1563892215 && t.ToUnix(Precision.Millisecond) == 1563892215250 && t.ToZone(NewYork).ToUnix() == t.ToUnix());
        foreach (Precision unit in new[] { Precision.Millisecond, Precision.Microsecond, Precision.Nanosecond }) Check(UTCDatetime.FromUnix(t.ToUnix(unit), unit) == t);
        Check(UTCDatetime.FromUnix(-1, Precision.Millisecond) == new UTCDatetime(1969, 12, 31, 23, 59, 59, 999000000) && UTCDatetime.FromUnix(-1, Precision.Millisecond).ToUnix() == -1);
        var system = new DateTimeOffset(2031, 5, 6, 7, 8, 9, TimeSpan.Zero);
        Check(UTCDatetime.FromUnix(system.ToUnixTimeSeconds()).ToDateTimeOffset() == system && UTCDatetime.FromDateTimeOffset(system).ToUnix(Precision.Millisecond) == system.ToUnixTimeMilliseconds());
        Throws<ArgumentException>(() => t.ToUnix(Precision.Day));
        Throws<DateRangeException>(() => new UTCDatetime(5000).ToUnix(Precision.Nanosecond));
        Throws<DateRangeException>(() => UTCDatetime.FromUnix(long.MaxValue));
        Check(new UTCDatetime(2000, 1, 1, 12).ToJulianDate() == 2451545 && UTCDatetime.FromJulianDate(2458687.9166666665) == new UTCDatetime(2019, 7, 23, 10));
        Check(UTCDatetime.FromJulianDate(2451545, 0.25) == new UTCDatetime(2000, 1, 1, 18) && UTCDatetime.FromJulianDate(2451545) == new UTCDatetime(2000, 1, 1, 12));
        Throws<DateRangeException>(() => UTCDatetime.FromJulianDate(1e30));
        Check(t.ToGps() == (2063, 225033.25) && UTCDatetime.FromGps(2063, 225033.25) == t && UTCDatetime.FromGps(0, 604800) == UTCDatetime.FromGps(1));
        var local = new LocalDatetime(NewYork, 2019, 8, 16, 10, 7, 30);
        Check(local.RoundTo(Precision.Minute, 15) == new LocalDatetime(NewYork, 2019, 8, 16, 10, 15) && local.RoundDown(Precision.Day) == new LocalDatetime(NewYork, 2019, 8, 16));
        Check(local.RoundUp(Precision.Month, 3) == new LocalDatetime(NewYork, 2019, 10, 1) && t.RoundDown(Precision.Year) == new UTCDatetime(2019));
        Throws<DatetimeException>(() => local.RoundTo(Precision.Minute, 7));
        Check(local.ZoneAbbreviation == "EDT" && new LocalDatetime(NewYork, 2019).ZoneAbbreviation == "EST");
        UTCDatetime a = new(2019, 7, 23, 10, precision: Precision.Minute, uncertainty: 10), b = new(2019, 7, 23, 10, 15, precision: Precision.Minute, uncertainty: 10);
        Check(UTCDatetime.CommonRange(a, b) is (UTCDatetime first, UTCDatetime last) && first == new UTCDatetime(2019, 7, 23, 10, 5) && last == new UTCDatetime(2019, 7, 23, 10, 10));
        Check(UTCDatetime.CommonRange(a, new UTCDatetime(2020)) is null && UTCDatetime.CommonRange(a, b, new UTCDatetime(2019, 7, 23, 10, 11)) is null);
        Check(LocalDatetime.CommonRange(b.ToZone(NewYork), a.ToZone("Asia/Tokyo"))!.Value.Earliest.ToString() == new LocalDatetime(NewYork, 2019, 7, 23, 6, 5).ToString());
        Throws<ArgumentException>(() => UTCDatetime.CommonRange()!);
        Check(a.ProbabilityBefore(b) == 0.96875 && b.ToZone(NewYork).ProbabilityBefore(a) == 0.03125 && a.ProbabilityBefore(new UTCDatetime(2020)) == 1);
    }

    private static void Saving()
    {
        var t = new LocalDatetime("Europe/London", 2030, 7, 4, 10);
        byte[] bytes = t.ToBytes();
        Check(bytes.Length == 48 && LocalDatetime.FromBytes(bytes) == t && LocalDatetime.FromBytes(bytes).Adjust().ToString() == t.ToString());
        Check(UTCDatetime.FromBytes(t.ToUtc().ToBytes()) == t && TAIRelDatetime.FromBytes(new TAIRelDatetime(5).ToBytes()) == new TAIRelDatetime(5));
        Throws<ArgumentException>(() => LocalDatetime.FromBytes(new byte[3]));
    }

    private static void Threads()
    {
        static string Result(int i) => (new LocalDatetime("Asia/Tokyo", 2019, i + 1, 2 * i + 3, 12, precision: Precision.Minute, uncertainty: 5) +
            new TAIRelDatetime(hours: 1)).ToZone(NewYork).ToString() + new DateCoords(2019, i + 1, 5).ToJulian();
        string[] expected = Enumerable.Range(0, 8).Select(Result).ToArray();
        int wrong = 0;
        var threads = Enumerable.Range(0, 8).Select(i => new Thread(() =>
        {
            for (int n = 0; n < 10000; n++) if (Result(i) != expected[i]) Interlocked.Increment(ref wrong);
        })).ToList();
        threads.ForEach(thread => thread.Start());
        threads.ForEach(thread => thread.Join());
        Check(wrong == 0);
    }
}
