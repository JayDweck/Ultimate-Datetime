using System.Runtime.CompilerServices;
using UltimateDatetime;

namespace CSharpDemo;

using Values = IReadOnlyDictionary<string, string>;

/// <summary>The answers to the questions from the pages.  Each is an object that becomes JSON.</summary>
public static class Answers
{
    public static readonly IReadOnlyDictionary<string, Func<Values, object>> All = new Dictionary<string, Func<Values, object>>
    {
        ["ping"] = _ => new { }, ["info"] = _ => new { language = "C#", zones = TimeZones.Names() }, ["tour"] = _ => Tour(), ["now"] = Now, ["zones"] = Zones,
        ["arithmetic"] = Arithmetic, ["compare"] = Compare, ["calendar"] = CalendarMonth, ["leaps"] = _ => Leaps(), ["timeline"] = _ => Timeline(),
    };

    private static object Tour()
    {
        var steps = new List<object>();
        // The compiler supplies the text of the code, so what is shown is always what runs
        void Show(Func<object> run, [CallerArgumentExpression("run")] string code = "")
        {
            string result;
            bool failed = false;
            try { result = run().ToString()!; }
            catch (DatetimeException error) { (result, failed) = (error.Message, true); }
            steps.Add(new { code = code[(code.IndexOf("=>", StringComparison.Ordinal) + 2)..].Trim(), result, failed });
        }
        LocalDatetime meet = null!, depart = null!, arrive = null!, noon = null!, first = null!, second = null!, holiday = null!, paris = null!;
        UncertainDouble a = null!, b = null!;
        UTCDatetime before = null!;
        Show(() => meet = new LocalDatetime("America/New_York", 2019, 7, 23, 10, precision: Precision.Minute, uncertainty: 1));
        Show(() => meet.ToZone("Europe/London"));
        Show(() => meet.ToZone("Asia/Kathmandu"));
        Show(() => meet.ToUtc());
        Show(() => meet.ToBytes().Length);
        Show(() => depart = new LocalDatetime("America/New_York", 2019, 7, 23, 19, 30, precision: Precision.Minute, uncertainty: 5));
        Show(() => arrive = new LocalDatetime("Europe/London", 2019, 7, 24, 7, 35, precision: Precision.Minute, uncertainty: 5));
        Show(() => arrive - depart);
        Show(() => noon = new LocalDatetime("America/New_York", 2019, 11, 2, 12, precision: Precision.Minute, uncertainty: 1));
        Show(() => noon + new TAIRelDatetime(days: 1));
        Show(() => noon + new RelCalCoords(days: 1));
        Show(() => new LocalDatetime("America/New_York", 2019, 11, 3, 1, 30));
        Show(() => first = new LocalDatetime("America/New_York", 2019, 11, 3, 1, 30, occurrence: Occurrence.First));
        Show(() => second = new LocalDatetime("America/New_York", 2019, 11, 3, 1, 30, occurrence: Occurrence.Second));
        Show(() => second - first);
        Show(() => new LocalDatetime("America/New_York", 2019, 3, 10, 2, 30));
        Show(() => new LocalDatetime("America/Chicago", 1870, 5, 15, 4).ToZone("America/New_York"));
        Show(() => new CalCoords(2019, 1, 31) + new RelCalCoords(months: 1));
        Show(() => new CalCoords(2019, 1, 31) + new RelCalCoords(months: 1, endOfMonth: EndOfMonth.NDONM));
        Show(() => new CalCoords(2019, 7, 23) - new CalCoords(1776, 7, 4));
        Show(() => DateCoords.FromWeekdayRule(2019, 11, 4, DayOfWeek.Thursday));
        Show(() => holiday = new LocalDatetime("America/New_York", 2019, 7, 4, precision: Precision.Day, uncertainty: 1));
        Show(() => paris = new LocalDatetime("Europe/Paris", 2019, 7, 4, 15, precision: Precision.Second, uncertainty: 1));
        Show(() => holiday.CanEqual(paris));
        Show(() => holiday.MustEqual(paris));
        Show(() => holiday < paris);
        Show(() => holiday.CanBeLess(paris));
        Show(() => a = new UncertainDouble(10, precision: 1, uncertainty: 2));
        Show(() => b = new UncertainDouble(8, precision: 1, uncertainty: 1));
        Show(() => a + b);
        Show(() => a * b);
        Show(() => new TAIRelDatetime(hours: 3, precision: Precision.Minute, uncertainty: 1) / new TAIRelDatetime(hours: 2));
        Show(() => new UTCDatetime(1582, 10, 4, 12, precision: Precision.Day) + new RelCalCoords(days: 1));
        Show(() => new UTCDatetime(1582, 10, 5));
        Show(() => new CalCoords(1752, 9, 1, calendar: Calendar.Britain) + new RelCalCoords(days: 2));
        Show(() => new DateCoords(1712, 2, 30, Calendar.Swedish).ToGregorian());
        Show(() => new DateCoords(1917, 10, 25, Calendar.Russia).ToGregorian());
        Show(() => new UTCDatetime(2016, 12, 31, 23, 59, 60));
        Show(() => new UTCDatetime(2017, 1, 1) - new UTCDatetime(2016, 12, 31, 23, 59, 59));
        Show(() => new UTCDatetime(2016, 12, 31, 23, 58, 60));
        Show(() => before = new UTCDatetime(1964, 3, 31, 23, 59, 59));
        Show(() => new UTCDatetime(1964, 4, 1) - before);
        Show(() => new UTCDatetime(-4_539_999_999, precision: (Precision)12, uncertainty: 5));
        Show(() => new UTCDatetime(99_999_999_999, 12, 31, 23, 59, 59, 999_999_999, 999_999_999));
        Show(() => new TAIRelDatetime(attoseconds: 1));
        return new { steps };
    }

    /// <summary>The time from the page, and whether it happened twice</summary>
    private static (LocalDatetime Time, bool Repeated) ReadLocal(string text)
    {
        string[] parts = text.Split(',');
        long[] n = parts.Take(8).Select(long.Parse).ToArray();
        LocalDatetime Create(Occurrence occurrence) => new(parts[8], n[0], (int)n[1], (int)n[2], (int)n[3], (int)n[4], (int)n[5],
            precision: (Precision)n[6], uncertainty: (int)n[7], occurrence: occurrence);
        try { return (Create(Occurrence.None), false); }
        catch (RepeatedTimeException) { return (Create((Occurrence)int.Parse(parts[9])), true); }
    }

    private static double Difference(UTCDatetime b, UTCDatetime a) => (double)(b.Tai - a.Tai) / 1e18;

    private static object Now(Values values)
    {
        try
        {
            LocalDatetime t = LocalDatetime.Now(values["zone"], Precision.Second, 1);
            return new { time = new object[] { t.Year, t.Month, t.Day, t.Hour, t.Minute, t.Second, 0, 1, t.Zone, Math.Max(1, (int)t.Occurrence) } };
        }
        catch (DatetimeException error) { return new { error = error.Message }; }
    }

    private static object Zones(Values values)
    {
        try
        {
            var (time, repeated) = ReadLocal(values["a"]);
            var cards = new List<object>();
            foreach (string zone in values["zones"].Split(',', StringSplitOptions.RemoveEmptyEntries))
            {
                try
                {
                    LocalDatetime t = time.ToZone(zone);
                    cards.Add(new { zone = t.Zone, hour = t.Hour, minute = t.Minute, second = t.Second, date = t.Date.ToString(), day = Math.Sign(t.Date.CompareTo(time.Date)),
                        offset = t.UtcOffset.TotalSeconds, saving = t.DaylightSavingMinutes });
                }
                catch (DatetimeException) { } // There is no such zone, or it would be before the Big Bang or after the last year
            }
            return new { utc = time.ToUtc().ToString(), repeated, cards };
        }
        catch (DatetimeException error) { return new { error = error.Message, repeated = false }; }
    }

    private static object Arithmetic(Values values)
    {
        long n = long.Parse(values["n"]);
        string unit = values["unit"];
        if (unit == "weeks") (n, unit) = (7 * n, "days");
        bool repeatedA = false, repeatedB = false;
        LocalDatetime Start() { (LocalDatetime time, repeatedA) = ReadLocal(values["a"]); return time; }
        LocalDatetime End() { (LocalDatetime time, repeatedB) = ReadLocal(values["b"]); return time; }
        object Attempt(Func<object> function)
        {
            try { return new { text = function().ToString() }; }
            catch (DatetimeException error) { return new { error = error.Message }; }
        }
        TAIRelDatetime Length() => unit switch
        {
            "seconds" => new TAIRelDatetime(seconds: n), "minutes" => new TAIRelDatetime(minutes: n), "hours" => new TAIRelDatetime(hours: n), _ => new TAIRelDatetime(days: n),
        };
        EndOfMonth end = values["next"] == "1" ? EndOfMonth.NDONM : EndOfMonth.LDOM;
        RelCalCoords Period() => unit switch
        {
            "seconds" => new RelCalCoords(seconds: n), "minutes" => new RelCalCoords(minutes: n), "hours" => new RelCalCoords(hours: n), "days" => new RelCalCoords(days: n),
            "months" => new RelCalCoords(months: n, endOfMonth: end), _ => new RelCalCoords(years: n, endOfMonth: end),
        };
        object exact = unit is "months" or "years" ? new { error = "A month or a year has no exact length" } : Attempt(() => Start() + Length());
        object period = Attempt(() => Start() + Period()), exactBetween = Attempt(() => End() - Start());
        object periodBetween = Attempt(() => End().CalCoords - Start().CalCoords);
        return new { exact, period, exactBetween, periodBetween, repeatedA, repeatedB };
    }

    private static object Compare(Values values)
    {
        try
        {
            UTCDatetime a = ReadLocal(values["a"]).Time.ToUtc(), b = ReadLocal(values["b"]).Time.ToUtc();
            var tests = new List<bool>();
            var codes = new List<string>();
            void Test(bool value, [CallerArgumentExpression("value")] string code = "")
            {
                tests.Add(value);
                codes.Add(code);
            }
            Test(a.MustEqual(b));
            Test(a.MayNotEqual(b));
            Test(a.CanEqual(b));
            Test(a.CannotEqual(b));
            Test(a.IsEqualMidpoint(b));
            Test(a.IsNotEqualMidpoint(b));
            Test(a.IsEqualRange(b));
            Test(a.IsNotEqualRange(b));
            Test(a.MustBeLess(b));
            Test(a.MustBeGreater(b));
            Test(a.CanBeLess(b));
            Test(a.CanBeGreater(b));
            Test(a.IsLessMidpoint(b));
            Test(a.IsGreaterMidpoint(b));
            Test(a.MustBeLessOrEqual(b));
            Test(a.MustBeGreaterOrEqual(b));
            Test(a.MayBeLessOrEqual(b));
            Test(a.MayBeGreaterOrEqual(b));
            Test(a.IsLessOrEqualMidpoint(b));
            Test(a.IsGreaterOrEqualMidpoint(b));
            return new { a = new { text = a.ToString(), size = a.UncertaintySeconds }, b = new { text = b.ToString(), size = b.UncertaintySeconds },
                difference = Difference(b, a), tests, codes };
        }
        catch (DatetimeException error) { return new { error = error.Message }; }
    }

    private static object CalendarMonth(Values values)
    {
        var dates = new List<DateCoords>();
        for (int i = 1; i <= 31; i++)
        {
            try { dates.Add(new DateCoords(long.Parse(values["year"]), int.Parse(values["month"]), i, (Calendar)int.Parse(values["calendar"]))); }
            catch (DatetimeException) { }
        }
        if (dates.Count == 0) return new { error = "This month is before the Big Bang or after the last year" };
        DateCoords date = dates.Find(d => d.Day == int.Parse(values["day"])) ?? dates[0];
        string On(Calendar other)
        {
            try { return date.ToCalendar(other).ToString(); }
            catch (DatetimeException error) { return error.Message; }
        }
        return new
        {
            days = dates.Select(d => new[] { d.Day, (int)d.DayOfWeek }), day = date.Day, text = date.ToString(), weekday = (int)date.DayOfWeek, dayOfYear = date.DayOfYear,
            others = new[] { Calendar.Gregorian, Calendar.Julian, Calendar.Swedish, Calendar.Britain, Calendar.Russia, Calendar.Greece }.Select(On),
        };
    }

    private static object Leaps()
    {
        var leaps = new List<object>();
        for (int year = 1972; year < 2030; year++)
            foreach (var (month, day) in new[] { (6, 30), (12, 31) })
            {
                UTCDatetime leap;
                try { leap = new UTCDatetime(year, month, day, 23, 59, 60); }
                catch (DatetimeException) { continue; } // An ordinary day
                UTCDatetime start = leap - new TAIRelDatetime(seconds: 3);
                var ticks = Enumerable.Range(0, 9).Select(n => start + new TAIRelDatetime(seconds: n))
                    .Select(t => new object[] { t.CalCoords.Date.ToString(), t.Hour, t.Minute, t.Second, (int)Math.Round((t - start).TotalSeconds) }).ToArray();
                leaps.Add(new { date = leap.CalCoords.Date.ToString(), year, month, ticks });
            }
        return new { leaps };
    }

    private static object Timeline()
    {
        UTCDatetime today = UTCDatetime.Now(Precision.Second, 1);
        var events = new List<object>();
        void Add(UTCDatetime t, [CallerArgumentExpression("t")] string code = "")
        {
            double years = Difference(t, today) / (365.2425 * 86400);
            events.Add(new { code, text = t.ToString(), years, distance = (years < 0 ? today - t : t - today).ToString(), tai = t.Tai.ToString() });
        }
        // The dates and uncertainties of the oldest events are approximate
        Add(new UTCDatetime(-13_400_000_000, precision: (Precision)13, uncertainty: 2));
        Add(new UTCDatetime(-4_539_999_999, precision: (Precision)12, uncertainty: 5));
        Add(new UTCDatetime(-574_999_999, precision: (Precision)12, uncertainty: 3));
        Add(new UTCDatetime(-65_999_999, precision: Precision.Megayear, uncertainty: 1));
        Add(new UTCDatetime(-299_999, precision: (Precision)9, uncertainty: 3));
        Add(new UTCDatetime(-9499, precision: Precision.Century, uncertainty: 5));
        Add(new UTCDatetime(-2559, precision: Precision.Decade, uncertainty: 3));
        Add(new UTCDatetime(1450, precision: Precision.Year, uncertainty: 5));
        Add(new UTCDatetime(1903, 12, 17, 15, 35, precision: Precision.Minute, uncertainty: 1));
        Add(new UTCDatetime(1969, 7, 20, 20, 17, 40, precision: Precision.Second, uncertainty: 1));
        Add(new UTCDatetime(2016, 12, 31, 23, 59, 60));
        Add(new UTCDatetime(2061, 7, 28, precision: Precision.Day, uncertainty: 1));
        Add(new UTCDatetime(5_000_000_000, precision: Precision.Gigayear, uncertainty: 1));
        Add(new UTCDatetime(99_999_999_999, 12, 31));
        return new { events };
    }
}
