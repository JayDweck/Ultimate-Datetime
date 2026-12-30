using System.Globalization;

namespace UltimateDatetimeDemo.Pages;

public partial class ArithmeticPage : UserControl
{
    private static readonly string[] Units = { "seconds", "minutes", "hours", "days", "weeks", "months", "years" };
    private bool setting;

    public ArithmeticPage()
    {
        InitializeComponent();
        foreach (string unit in Units) Unit.Items.Add(unit);
        Unit.SelectedIndex = 3;
        ShowClocks(this, new RoutedEventArgs());
        Start.Changed += Update;
        End.Changed += Update;
        Amount.TextChanged += (_, _) => Update();
        Unit.SelectionChanged += (_, _) => Update();
        LastDay.Checked += (_, _) => Update();
        Continue.Checked += (_, _) => Update();
    }

    /// <summary>Show a result, or why there is none</summary>
    private static void Show(TextBlock block, Func<string> result)
    {
        try
        {
            block.Text = result();
            block.Opacity = 1;
        }
        catch (Exception error) when (error is DatetimeException or FormatException)
        {
            block.Text = error.Message;
            block.Opacity = .6;
        }
    }

    private long ReadAmount() =>
        long.TryParse(Amount.Text.Trim(), NumberStyles.AllowLeadingSign | NumberStyles.AllowThousands, CultureInfo.InvariantCulture, out long n) &&
            Math.Abs(n) <= 100_000_000_000 ? n : throw new FormatException("The amount must be a whole number, up to 100 billion");

    private TAIRelDatetime ExactLength(long n) => Unit.SelectedIndex switch
    {
        0 => new TAIRelDatetime(seconds: n),
        1 => new TAIRelDatetime(minutes: n),
        2 => new TAIRelDatetime(hours: n),
        3 => new TAIRelDatetime(days: n),
        4 => new TAIRelDatetime(days: 7 * n),
        _ => throw new FormatException("A month or a year has no exact length"),
    };

    private RelCalCoords CalendarPeriod(long n)
    {
        EndOfMonth end = Continue.IsChecked == true ? EndOfMonth.NDONM : EndOfMonth.LDOM;
        return Unit.SelectedIndex switch
        {
            0 => new RelCalCoords(seconds: n),
            1 => new RelCalCoords(minutes: n),
            2 => new RelCalCoords(hours: n),
            3 => new RelCalCoords(days: n),
            4 => new RelCalCoords(days: 7 * n),
            5 => new RelCalCoords(months: n, endOfMonth: end),
            _ => new RelCalCoords(years: n, endOfMonth: end),
        };
    }

    private void Update()
    {
        if (setting) return;
        Show(Exact, () => (Start.ReadLocal() + ExactLength(ReadAmount())).ToString());
        Show(Period, () => (Start.ReadLocal() + CalendarPeriod(ReadAmount())).ToString());
        Show(ExactBetween, () => (End.ReadLocal() - Start.ReadLocal()).ToString());
        Show(PeriodBetween, () => (End.ReadLocal().CalCoords - Start.ReadLocal().CalCoords).ToString());
    }

    private void Example(LocalDatetime start, LocalDatetime end, int amount, string unit)
    {
        setting = true;
        Start.Set(start);
        End.Set(end);
        Amount.Text = $"{amount}";
        Unit.SelectedIndex = Array.IndexOf(Units, unit);
        setting = false;
        Update();
    }

    private void ShowClocks(object sender, RoutedEventArgs e) => Example(
        new LocalDatetime("America/New_York", 2019, 11, 2, 12, precision: Precision.Minute, uncertainty: 1),
        new LocalDatetime("America/New_York", 2019, 11, 3, 12, precision: Precision.Minute, uncertainty: 1), 1, "days");

    private void ShowMonth(object sender, RoutedEventArgs e) => Example(
        new LocalDatetime("Europe/London", 2019, 1, 31, 9, precision: Precision.Minute, uncertainty: 1),
        new LocalDatetime("Europe/London", 2019, 3, 1, 9, precision: Precision.Minute, uncertainty: 1), 1, "months");

    private void ShowLeap(object sender, RoutedEventArgs e) => Example(
        new LocalDatetime("Etc/UTC", 2016, 12, 31, 23, 59, 59), new LocalDatetime("Etc/UTC", 2017, 1, 1), 1, "seconds");

    private void ShowRome(object sender, RoutedEventArgs e) => Example(
        new LocalDatetime("Europe/Rome", 1582, 10, 4, 12, precision: Precision.Hour, uncertainty: 1),
        new LocalDatetime("Europe/Rome", 1582, 10, 15, 12, precision: Precision.Hour, uncertainty: 1), 1, "days");
}
