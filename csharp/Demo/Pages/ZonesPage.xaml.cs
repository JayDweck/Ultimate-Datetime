using System.Windows.Threading;
using UltimateDatetimeDemo.Controls;

namespace UltimateDatetimeDemo.Pages;

public partial class ZonesPage : UserControl
{
    private readonly List<string> zones = new()
    {
        "America/Los_Angeles", "America/New_York", "Europe/London", "Europe/Paris", "Asia/Kolkata", "Asia/Kathmandu", "Asia/Tokyo", "Pacific/Auckland"
    };
    private readonly DispatcherTimer timer = new() { Interval = TimeSpan.FromSeconds(1) };

    public ZonesPage()
    {
        InitializeComponent();
        foreach (string zone in TimeZones.Names()) NewZone.Items.Add(zone);
        NewZone.Text = "Australia/Lord_Howe";
        Editor.Changed += Update;
        timer.Tick += (_, _) => SetNow();
        Unloaded += (_, _) => Stop();
        Update();
    }

    private void Stop()
    {
        timer.Stop();
        Live.IsChecked = false;
    }

    private void Update()
    {
        LocalDatetime time;
        Cards.Children.Clear();
        try { time = Editor.ReadLocal(); }
        catch (Exception error) when (error is DatetimeException or FormatException)
        {
            Summary.Text = error.Message;
            Summary.Foreground = (Brush)FindResource("Wrong");
            return;
        }
        Summary.Text = time.ToUtc().ToString();
        Summary.Foreground = (Brush)FindResource("Accent");
        foreach (string zone in zones)
        {
            try { Cards.Children.Add(Card(time, time.ToZone(zone))); }
            catch (DatetimeException) { } // It would be before the Big Bang, or after the last year
        }
    }

    private Border Card(LocalDatetime original, LocalDatetime time)
    {
        var text = new StackPanel { Margin = new Thickness(14, 0, 0, 0), VerticalAlignment = VerticalAlignment.Center };
        void Add(string value, double size, string color, FontWeight weight) => text.Children.Add(
            new TextBlock { Text = value, FontSize = size, FontWeight = weight, Foreground = (Brush)FindResource(color), TextTrimming = TextTrimming.CharacterEllipsis });
        string name = time.Zone.Split('/')[^1].Replace('_', ' ');
        Add(name, 14, "Ink", FontWeights.SemiBold);
        Add($"{time.Hour:00}:{time.Minute:00}:{time.Second:00}", 20, "Ink", FontWeights.Normal);
        int days = Math.Sign(time.Date.CompareTo(original.Date));
        Add(time.Date + (days > 0 ? "  (next day)" : days < 0 ? "  (day before)" : ""), 12, "Muted", FontWeights.Normal);
        Add(Offset(time), 12, time.DaylightSavingMinutes > 0 ? "Second" : "Muted", FontWeights.Normal);
        var remove = new Button { Content = "×", Padding = new Thickness(6, 0, 6, 2), Margin = new Thickness(0), BorderBrush = Brushes.Transparent, ToolTip = "Remove " + name };
        remove.VerticalAlignment = VerticalAlignment.Top;
        remove.HorizontalAlignment = HorizontalAlignment.Right;
        remove.Click += (_, _) =>
        {
            zones.Remove(time.Zone);
            Update();
        };
        var row = new StackPanel { Orientation = Orientation.Horizontal };
        row.Children.Add(new ClockFace(time.Hour, time.Minute, time.Second));
        row.Children.Add(text);
        return new Border
        {
            Style = (Style)FindResource("Card"), Width = 298, Padding = new Thickness(14, 12, 6, 12), Margin = new Thickness(0, 0, 12, 12),
            Child = new Grid { Children = { row, remove } }
        };
    }

    private static string Offset(LocalDatetime time)
    {
        double total = time.UtcOffset.TotalSeconds;
        var size = TimeSpan.FromSeconds(Math.Abs(total));
        string text = $"UTC{(total < 0 ? "−" : "+")}{(int)size.TotalHours}:{size.Minutes:00}" + (size.Seconds > 0 ? $":{size.Seconds:00}" : "");
        return time.DaylightSavingMinutes > 0 ? text + ", daylight saving" : text;
    }

    private void SetNow()
    {
        LocalDatetime now;
        try { now = LocalDatetime.Now(Editor.Zone.Text.Trim(), Precision.Second, 1); }
        catch (DatetimeException) { now = LocalDatetime.Now("America/New_York", Precision.Second, 1); }
        Editor.Set(now);
    }

    private void ShowNow(object sender, RoutedEventArgs e) => SetNow();

    private void LiveClicked(object sender, RoutedEventArgs e)
    {
        if (Live.IsChecked != true)
        {
            timer.Stop();
            return;
        }
        SetNow();
        timer.Start();
    }

    private void ShowRepeated(object sender, RoutedEventArgs e)
    {
        Stop();
        Editor.Set(2019, 11, 3, 1, 30, 0, Precision.Minute, 1, "America/New_York");
    }

    private void ShowSkipped(object sender, RoutedEventArgs e)
    {
        Stop();
        Editor.Set(2019, 3, 10, 2, 30, 0, Precision.Minute, 1, "America/New_York");
    }

    private void ShowOld(object sender, RoutedEventArgs e)
    {
        Stop();
        Editor.Set(1870, 5, 15, 4, 0, 0, Precision.Second, 1, "America/New_York");
    }

    private void AddZone(object sender, RoutedEventArgs e)
    {
        string zone = NewZone.Text.Trim();
        try { zone = new UTCDatetime(2000).ToZone(zone).Zone; }
        catch (DatetimeException)
        {
            MessageBox.Show($"There is no time zone named {zone}.", "Ultimate Datetime", MessageBoxButton.OK, MessageBoxImage.Information);
            return;
        }
        if (!zones.Contains(zone)) zones.Add(zone);
        Update();
    }
}
