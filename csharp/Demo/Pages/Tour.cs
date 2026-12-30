using System.Runtime.CompilerServices;

namespace UltimateDatetimeDemo.Pages;

public record TourStep(string Chapter, bool StartsChapter, string Description, string Code, string Result, bool Failed);

/// <summary>The steps of the tour, which follow the Julia demonstration</summary>
public static class Tour
{
    /// <summary>Run every step, in order, since some use values from the ones before</summary>
    public static List<TourStep> Run()
    {
        var steps = new List<TourStep>();
        string chapter = "";
        bool starts = false;

        void Chapter(string name) => (chapter, starts) = (name, true);

        // The compiler supplies the text of the code, so what is shown is always what runs
        void Show(string description, Func<object> run, bool fails = false, [CallerArgumentExpression("run")] string code = "")
        {
            string result;
            bool failed = false;
            try { result = run().ToString()!; }
            catch (DatetimeException error) { (result, failed) = (error.Message, true); }
            if (failed != fails) throw new InvalidOperationException($"Unexpected result of {code}: {result}");
            code = code[(code.IndexOf("=>", StringComparison.Ordinal) + 2)..].Trim();
            steps.Add(new TourStep(chapter, starts, description, code, result, failed));
            starts = false;
        }

        Chapter("A meeting");
        LocalDatetime meet = null!, depart = null!, arrive = null!;
        Show("A meeting in New York, to the nearest minute.",
            () => meet = new LocalDatetime("America/New_York", 2019, 7, 23, 10, precision: Precision.Minute, uncertainty: 1));
        Show("What time is the meeting in London?", () => meet.ToZone("Europe/London"));
        Show("And in Kathmandu, which is 5 hours and 45 minutes ahead of UTC?", () => meet.ToZone("Asia/Kathmandu"));
        Show("In UTC.", () => meet.ToUtc());
        Show("All of that information only needs 48 bytes.", () => meet.ToBytes().Length);
        Show("A flight leaves New York in the evening...",
            () => depart = new LocalDatetime("America/New_York", 2019, 7, 23, 19, 30, precision: Precision.Minute, uncertainty: 5));
        Show("... and arrives in London the next morning.",
            () => arrive = new LocalDatetime("Europe/London", 2019, 7, 24, 7, 35, precision: Precision.Minute, uncertainty: 5));
        Show("How long was the flight?  The time zones and the uncertainties are both considered.", () => arrive - depart);

        Chapter("When the clocks change");
        LocalDatetime noon = null!, first = null!, second = null!;
        Show("A day does not always have 24 hours.  Begin at noon on the day before the clocks go back.",
            () => noon = new LocalDatetime("America/New_York", 2019, 11, 2, 12, precision: Precision.Minute, uncertainty: 1));
        Show("Exactly 24 hours later, it is only 11:00.", () => noon + new TAIRelDatetime(days: 1));
        Show("One calendar day later, it is noon again.", () => noon + new RelCalCoords(days: 1));
        Show("1:30 happens twice that night, so the library asks which one.", () => new LocalDatetime("America/New_York", 2019, 11, 3, 1, 30), fails: true);
        Show("This is the first one...", () => first = new LocalDatetime("America/New_York", 2019, 11, 3, 1, 30, occurrence: Occurrence.First));
        Show("... and this is the second one.", () => second = new LocalDatetime("America/New_York", 2019, 11, 3, 1, 30, occurrence: Occurrence.Second));
        Show("They are an hour apart.", () => second - first);
        Show("In March, 2:30 did not happen at all.", () => new LocalDatetime("America/New_York", 2019, 3, 10, 2, 30), fails: true);
        Show("Before there were time zones, each city used the sun.  4:00 in Chicago in 1870 was this time in New York.",
            () => new LocalDatetime("America/Chicago", 1870, 5, 15, 4).ToZone("America/New_York"));

        Chapter("Periods on a calendar");
        CalCoords january = null!;
        Show("What is 1 month after January 31?", () => (january = new CalCoords(2019, 1, 31)) + new RelCalCoords(months: 1));
        Show("Another convention continues the missing days in the next month.",
            () => january + new RelCalCoords(months: 1, endOfMonth: EndOfMonth.NDONM));
        Show("How old was the United States on the day of the meeting?", () => new CalCoords(2019, 7, 23) - new CalCoords(1776, 7, 4));
        Show("Thanksgiving is the 4th Thursday in November.", () => DateCoords.FromWeekdayRule(2019, 11, 4, DayOfWeek.Thursday));

        Chapter("Uncertainty");
        LocalDatetime holiday = null!, paris = null!;
        UncertainDouble a = null!, b = null!;
        Show("A day is a range of time.  July 4th in New York...",
            () => holiday = new LocalDatetime("America/New_York", 2019, 7, 4, precision: Precision.Day, uncertainty: 1));
        Show("... and a time in Paris.", () => paris = new LocalDatetime("Europe/Paris", 2019, 7, 4, 15, precision: Precision.Second, uncertainty: 1));
        Show("They can be equal, since the time is within the range...", () => holiday.CanEqual(paris));
        Show("... but do not have to be.", () => holiday.MustEqual(paris));
        Show("It cannot be said that the day must be before the time...", () => holiday < paris);
        Show("... only that it can be.", () => holiday.CanBeLess(paris));
        Show("Numbers can be uncertain too.", () => a = new UncertainDouble(10, precision: 1, uncertainty: 2));
        Show("Another uncertain number.", () => b = new UncertainDouble(8, precision: 1, uncertainty: 1));
        Show("Adding them adds their uncertainties.", () => a + b);
        Show("Multiplying them adds the fractions that are uncertain.", () => a * b);
        Show("Dividing two lengths of time gives an uncertain number.",
            () => new TAIRelDatetime(hours: 3, precision: Precision.Minute, uncertainty: 1) / new TAIRelDatetime(hours: 2));

        Chapter("Calendars");
        Show("In 1582, the day after October 4 was October 15.",
            () => new UTCDatetime(1582, 10, 4, 12, precision: Precision.Day) + new RelCalCoords(days: 1));
        Show("The days between them never happened.", () => new UTCDatetime(1582, 10, 5), fails: true);
        Show("Britain changed in 1752.  Two days after September 1 was September 14.",
            () => new CalCoords(1752, 9, 1, calendar: Calendar.Britain) + new RelCalCoords(days: 2));
        Show("Sweden once had a February 30.", () => new DateCoords(1712, 2, 30, Calendar.Swedish).ToGregorian());
        Show("Russia's October Revolution was in November, for the rest of Europe.", () => new DateCoords(1917, 10, 25, Calendar.Russia).ToGregorian());

        Chapter("Atomic time");
        UTCDatetime before = null!;
        Show("This is a leap second.  Notice the seconds.", () => new UTCDatetime(2016, 12, 31, 23, 59, 60));
        Show("So these times are 2 seconds apart.", () => new UTCDatetime(2017, 1, 1) - new UTCDatetime(2016, 12, 31, 23, 59, 59));
        Show("Other minutes do not have a 60th second.", () => new UTCDatetime(2016, 12, 31, 23, 58, 60), fails: true);
        Show("In 1964, UTC seconds were a little longer than atomic seconds, and UTC sometimes jumped by a tenth of a second.",
            () => before = new UTCDatetime(1964, 3, 31, 23, 59, 59));
        Show("The next midnight was more than a second later.", () => new UTCDatetime(1964, 4, 1) - before);

        Chapter("Extremes");
        Show("The age of the Earth, in units of 10 million years.", () => new UTCDatetime(-4_539_999_999, precision: (Precision)12, uncertainty: 5));
        Show("The last attosecond that the library can represent.",
            () => new UTCDatetime(99_999_999_999, 12, 31, 23, 59, 59, 999_999_999, 999_999_999));
        Show("One attosecond is a billionth of a billionth of a second.", () => new TAIRelDatetime(attoseconds: 1));
        return steps;
    }
}
