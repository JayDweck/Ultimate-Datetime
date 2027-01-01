using System.Globalization;

namespace UltimateDatetimeDemo.Controls;

/// <summary>Boxes to enter a date and time, with a precision, an uncertainty and a time zone</summary>
public partial class TimeEditor : UserControl
{
    private static readonly (string Name, Precision Value)[] Precisions =
    {
        ("Exact", Precision.Exact), ("Nanosecond", Precision.Nanosecond), ("Microsecond", Precision.Microsecond),
        ("Millisecond", Precision.Millisecond), ("Second", Precision.Second), ("Minute", Precision.Minute), ("Hour", Precision.Hour),
        ("Day", Precision.Day), ("Month", Precision.Month), ("Year", Precision.Year), ("Decade", Precision.Decade),
        ("Century", Precision.Century), ("Millennium", Precision.Millennium), ("10,000 years", (Precision)9), ("100,000 years", (Precision)10),
        ("Million years", Precision.Megayear), ("10 million years", (Precision)12), ("100 million years", (Precision)13),
        ("Billion years", Precision.Gigayear),
    };
    private static readonly IReadOnlyList<string> ZoneNames = TimeZones.Names();
    private bool setting;

    /// <summary>Raised when anything is changed, by the user or by Set</summary>
    public event Action? Changed;

    public TimeEditor()
    {
        InitializeComponent();
        foreach (string month in CultureInfo.InvariantCulture.DateTimeFormat.AbbreviatedMonthNames.Take(12)) Month.Items.Add(month);
        Era.Items.Add("CE");
        Era.Items.Add("BCE");
        foreach (var precision in Precisions) PrecisionBox.Items.Add(precision.Name);
        foreach (string zone in ZoneNames) Zone.Items.Add(zone);
        Set(new LocalDatetime("America/New_York", 2019, 7, 23, 10, precision: Precision.Minute, uncertainty: 1));
        foreach (var box in new[] { Day, Year, Hour, Minute, Second, Uncertainty }) box.TextChanged += (_, _) => Notify();
        foreach (var box in new[] { Month, Era, PrecisionBox }) box.SelectionChanged += (_, _) => Notify();
        Zone.AddHandler(System.Windows.Controls.Primitives.TextBoxBase.TextChangedEvent, new TextChangedEventHandler((_, _) => Notify()));
        Zone.SelectionChanged += (_, _) => Dispatcher.BeginInvoke(Notify); // The text changes after the selection
        FirstTime.Checked += (_, _) => Notify();
        SecondTime.Checked += (_, _) => Notify();
    }

    /// <summary>Whether to ask for a time zone.  Otherwise, times are in UTC.</summary>
    public bool ShowZone
    {
        get => ZonePanel.Visibility == Visibility.Visible;
        set => ZonePanel.Visibility = value ? Visibility.Visible : Visibility.Collapsed;
    }

    private void Notify()
    {
        if (setting) return;
        ShowHint();
        Changed?.Invoke();
    }

    /// <summary>Explain an uncertainty of 0, which is not the same as exact</summary>
    private void ShowHint()
    {
        string unit = (string)PrecisionBox.SelectedItem;
        bool exact = Precisions[PrecisionBox.SelectedIndex].Value == Precision.Exact;
        Uncertainty.IsEnabled = !exact; // An exact time has no uncertainty
        bool zero = !exact && int.TryParse(Uncertainty.Text.Trim(), out int value) && value == 0;
        Hint.Visibility = zero ? Visibility.Visible : Visibility.Collapsed;
        Hint.Text = (Precisions[PrecisionBox.SelectedIndex].Value <= Precision.Year ? $"0 means the whole {unit.ToLowerInvariant()}." : "0 means half a unit either way.") + "  For no uncertainty, choose the precision Exact.";
    }

    public void Set(LocalDatetime value) =>
        Set(value.Year, value.Month, value.Day, value.Hour, value.Minute, value.Second, value.Precision, value.Uncertainty, value.Zone, value.Occurrence);

    public void Set(long year, int month, int day, int hour, int minute, int second, Precision precision, int uncertainty,
                    string? zone = null, Occurrence occurrence = Occurrence.None)
    {
        setting = true;
        (Day.Text, Hour.Text, Minute.Text, Second.Text) = ($"{day}", $"{hour:00}", $"{minute:00}", $"{second:00}");
        Month.SelectedIndex = month - 1;
        Year.Text = (year > 0 ? year : 1 - year).ToString("N0", CultureInfo.InvariantCulture);
        if (Math.Abs(year) < 10000) Year.Text = Year.Text.Replace(",", "");
        Era.SelectedIndex = year > 0 ? 0 : 1;
        PrecisionBox.SelectedIndex = Math.Max(0, Array.FindIndex(Precisions, p => p.Value == precision));
        Uncertainty.Text = $"{uncertainty}";
        if (zone != null) Zone.Text = zone;
        (occurrence == Occurrence.Second ? SecondTime : FirstTime).IsChecked = true;
        setting = false;
        ShowHint();
        Changed?.Invoke();
    }

    private static long Number(TextBox box, string name)
    {
        if (long.TryParse(box.Text.Trim(), NumberStyles.AllowLeadingSign | NumberStyles.AllowThousands, CultureInfo.InvariantCulture, out long value)) return value;
        throw new FormatException($"The {name} must be a whole number");
    }

    // The constructors report an error for any number that is out of range, but take integers
    private static int Small(TextBox box, string name) => (int)Math.Clamp(Number(box, name), -1000, 1000);

    private int ReadUncertainty() => Uncertainty.IsEnabled ? Small(Uncertainty, "uncertainty") : 0;

    private long ReadYear()
    {
        long year = Number(Year, "year");
        if (year < 1) throw new FormatException("The year must be 1 or more.  Choose BCE for an earlier one.");
        return Era.SelectedIndex == 0 ? year : 1 - year;
    }

    /// <summary>The time in UTC.  Throws a DatetimeException or a FormatException if it is not valid.</summary>
    public UTCDatetime ReadUtc() =>
        new(ReadYear(), Month.SelectedIndex + 1, Small(Day, "day"), Small(Hour, "hour"), Small(Minute, "minute"), Small(Second, "second"),
            precision: Precisions[PrecisionBox.SelectedIndex].Value, uncertainty: ReadUncertainty());

    /// <summary>The time in the time zone.  Asks which one it is, if the time was repeated.</summary>
    public LocalDatetime ReadLocal()
    {
        RepeatedPanel.Visibility = Visibility.Collapsed;
        try { return ReadLocal(Occurrence.None); }
        catch (RepeatedTimeException)
        {
            RepeatedPanel.Visibility = Visibility.Visible;
            return ReadLocal(SecondTime.IsChecked == true ? Occurrence.Second : Occurrence.First);
        }
    }

    private LocalDatetime ReadLocal(Occurrence occurrence) =>
        new(Zone.Text.Trim(), ReadYear(), Month.SelectedIndex + 1, Small(Day, "day"), Small(Hour, "hour"), Small(Minute, "minute"),
            Small(Second, "second"), precision: Precisions[PrecisionBox.SelectedIndex].Value, uncertainty: ReadUncertainty(),
            occurrence: occurrence);
}
