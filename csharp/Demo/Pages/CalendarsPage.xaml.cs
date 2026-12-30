using System.Globalization;

namespace UltimateDatetimeDemo.Pages;

public partial class CalendarsPage : UserControl
{
    private static readonly Calendar[] Calendars = { Calendar.Gregorian, Calendar.Julian, Calendar.Swedish, Calendar.Britain, Calendar.Russia, Calendar.Greece };
    private int day = 1;
    private bool setting;

    public CalendarsPage()
    {
        InitializeComponent();
        foreach (string month in CultureInfo.InvariantCulture.DateTimeFormat.MonthNames.Take(12)) Month.Items.Add(month);
        foreach (Calendar calendar in Calendars) Which.Items.Add(calendar);
        foreach (string name in CultureInfo.InvariantCulture.DateTimeFormat.AbbreviatedDayNames)
            Weekdays.Children.Add(new TextBlock { Text = name, HorizontalAlignment = HorizontalAlignment.Center, Foreground = (Brush)FindResource("Muted") });
        Show(1752, 9, 2, Calendar.Britain);
    }

    private void Show(long year, int month, int newDay, Calendar calendar)
    {
        setting = true;
        Year.Text = $"{year}";
        Month.SelectedIndex = month - 1;
        Which.SelectedItem = calendar;
        day = newDay;
        setting = false;
        Update();
    }

    private void Changed(object sender, RoutedEventArgs e) => Update();

    private void Update()
    {
        if (setting || !IsInitialized) return;
        Days.Children.Clear();
        Note.Text = "";
        if (!long.TryParse(Year.Text.Trim(), out long year) || Math.Abs(year) > 9_999_999_999)
        {
            Note.Text = "The year must be a whole number.  0 is 1 BCE, and -1 is 2 BCE.";
            return;
        }
        var calendar = (Calendar)Which.SelectedItem;
        var month = new List<DateCoords>();
        var skipped = new List<int>();
        for (int i = 1; i <= 31; i++)
        {
            try { month.Add(new DateCoords(year, Month.SelectedIndex + 1, i, calendar)); }
            catch (DatetimeException) { skipped.Add(i); }
        }
        for (int i = 0; i < (int)month[0].DayOfWeek; i++) Days.Children.Add(new Border());
        if (month.All(d => d.Day != day)) day = month[0].Day;
        foreach (DateCoords date in month) Days.Children.Add(DayButton(date, skipped.Contains(date.Day - 1)));
        // Days after the end of the month are not missing, unless the month ended early
        int last = month[^1].Day;
        int length = last >= 28 ? last : DateTime.DaysInMonth((int)(((year % 400) + 400) % 400) + 1600, Month.SelectedIndex + 1);
        skipped.RemoveAll(d => d > length);
        string monthName = (string)Month.SelectedItem;
        if (skipped.Count > 0) Note.Text = $"{monthName} {skipped[0]} to {skipped[^1]} never happened, so this month had only {month.Count} days.";
        else if (Month.SelectedIndex == 1 && month.Count == 30) Note.Text = "Sweden had a February 30 in 1712, to return to the Julian calendar.  It had skipped a leap day in 1700.";
        ShowDay(month.First(d => d.Day == day));
    }

    private Button DayButton(DateCoords date, bool afterGap)
    {
        bool chosen = date.Day == day;
        var button = new Button
        {
            Content = date.Day, FontSize = 16, Margin = new Thickness(3), Height = 58, Style = (Style)FindResource(chosen ? "Primary" : typeof(Button)),
            ToolTip = afterGap ? "The first day after the gap" : null
        };
        if (afterGap && !chosen) button.Background = (Brush)FindResource("SecondSoft");
        button.Click += (_, _) =>
        {
            day = date.Day;
            Update();
        };
        return button;
    }

    private void ShowDay(DateCoords date)
    {
        Selected.Text = date.ToString();
        Details.Text = $"{date.DayOfWeek}, day {date.DayOfYear} of the year";
        Others.Children.Clear();
        foreach (Calendar calendar in Calendars)
        {
            string text;
            try { text = date.ToCalendar(calendar).ToString(); }
            catch (DatetimeException error) { text = error.Message; }
            Others.Children.Add(new TextBlock { Text = calendar.ToString(), Style = (Style)FindResource("Label") });
            Others.Children.Add(new TextBlock { Text = text, FontSize = 16, Foreground = (Brush)FindResource("Ink"), Margin = new Thickness(0, 0, 0, 10) });
        }
    }

    private void Move(int months)
    {
        if (!long.TryParse(Year.Text.Trim(), out long year) || Math.Abs(year) > 9_999_999_999) return;
        int month = Month.SelectedIndex + months;
        Show(month < 0 ? year - 1 : month > 11 ? year + 1 : year, (month + 12) % 12 + 1, 1, (Calendar)Which.SelectedItem);
    }

    private void GoBack(object sender, RoutedEventArgs e) => Move(-1);
    private void GoNext(object sender, RoutedEventArgs e) => Move(1);
    private void ShowRome(object sender, RoutedEventArgs e) => Show(1582, 10, 4, Calendar.Gregorian);
    private void ShowBritain(object sender, RoutedEventArgs e) => Show(1752, 9, 2, Calendar.Britain);
    private void ShowSweden(object sender, RoutedEventArgs e) => Show(1712, 2, 30, Calendar.Swedish);
    private void ShowRussia(object sender, RoutedEventArgs e) => Show(1918, 2, 14, Calendar.Russia);
    private void ShowGreece(object sender, RoutedEventArgs e) => Show(1923, 2, 15, Calendar.Greece);
}
