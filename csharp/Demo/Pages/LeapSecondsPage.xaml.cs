using System.Windows.Shapes;
using System.Windows.Threading;

namespace UltimateDatetimeDemo.Pages;

public partial class LeapSecondsPage : UserControl
{
    private const int Before = 3; // Begin this many seconds before the leap second
    private const int FirstYear = 1972, LastYear = 2030, TaiAheadIn1972 = 10;
    private readonly List<UTCDatetime> leaps = new();
    private readonly DispatcherTimer timer = new() { Interval = TimeSpan.FromSeconds(1) };
    private int seconds;

    public LeapSecondsPage()
    {
        InitializeComponent();
        // Ask the library which days had a leap second
        for (int year = FirstYear; year < LastYear; year++)
            foreach (var (month, day) in new[] { (6, 30), (12, 31) })
            {
                try { leaps.Add(new UTCDatetime(year, month, day, 23, 59, 60)); }
                catch (DatetimeException) { } // An ordinary day
            }
        foreach (UTCDatetime leap in leaps) Dates.Items.Add(leap.CalCoords.Date.ToString());
        timer.Tick += (_, _) => Move(1);
        Unloaded += (_, _) => Stop();
        Dates.SelectedIndex = leaps.Count - 1;
    }

    private UTCDatetime Leap => leaps[Math.Max(0, Dates.SelectedIndex)];
    private UTCDatetime Start => Leap - new TAIRelDatetime(seconds: Before);

    private void Update()
    {
        UTCDatetime now = Start + new TAIRelDatetime(seconds: seconds);
        ClockDate.Text = now.CalCoords.Date.ToString();
        Clock.Text = $"{now.Hour:00}:{now.Minute:00}:{now.Second:00}";
        Clock.Foreground = now.Second == 60 ? new SolidColorBrush(Color.FromRgb(0xFB, 0xBF, 0x24)) : Brushes.White;
        double passed = (now - Start).TotalSeconds;
        Elapsed.Text = now.Second == 60 ? "The leap second" : $"{passed:0} {(passed == 1 ? "second" : "seconds")} since {Start.Hour:00}:{Start.Minute:00}:{Start.Second:00}";
    }

    private void Move(int change)
    {
        seconds = Math.Max(0, seconds + change);
        if (seconds >= Before + 5) Stop();
        Update();
    }

    private void Stop()
    {
        timer.Stop();
        Play.Content = "Play";
    }

    private void DateSelected(object sender, SelectionChangedEventArgs e)
    {
        Stop();
        seconds = Before;
        Update();
        Draw();
    }

    private void PlayClicked(object sender, RoutedEventArgs e)
    {
        if (timer.IsEnabled)
        {
            Stop();
            return;
        }
        seconds = 0;
        Update();
        Play.Content = "Stop";
        timer.Start();
    }

    private void StepBack(object sender, RoutedEventArgs e)
    {
        Stop();
        Move(-1);
    }

    private void StepForward(object sender, RoutedEventArgs e)
    {
        Stop();
        Move(1);
    }

    private void ChartSized(object sender, SizeChangedEventArgs e) => Draw();

    private void Draw()
    {
        Chart.Children.Clear();
        double width = Chart.ActualWidth, height = Chart.ActualHeight, bottom = height - 24;
        if (width < 100 || height < 80) return;
        const int most = 40;
        double X(double year) => 34 + (year - FirstYear) / (LastYear - FirstYear) * (width - 50);
        double Y(double value) => bottom - value / most * (bottom - 8);
        void Text(string text, double x, double y)
        {
            var block = new TextBlock { Text = text, FontSize = 11, Foreground = (Brush)FindResource("Muted") };
            Canvas.SetLeft(block, x);
            Canvas.SetTop(block, y);
            Chart.Children.Add(block);
        }
        for (int value = 0; value <= most; value += 10)
        {
            Chart.Children.Add(new Line { X1 = X(FirstYear), X2 = X(LastYear), Y1 = Y(value), Y2 = Y(value), Stroke = (Brush)FindResource("Line") });
            Text($"{value}", 8, Y(value) - 8);
        }
        for (int year = 1980; year <= LastYear; year += 10) Text($"{year}", X(year) - 13, bottom + 4);
        var line = new Polyline { Stroke = (Brush)FindResource("Accent"), StrokeThickness = 2.5 };
        double ahead = TaiAheadIn1972;
        line.Points.Add(new Point(X(FirstYear), Y(ahead)));
        for (int i = 0; i < leaps.Count; i++)
        {
            double year = leaps[i].Year + (leaps[i].Month == 6 ? .5 : 1);
            line.Points.Add(new Point(X(year), Y(ahead)));
            line.Points.Add(new Point(X(year), Y(++ahead)));
            if (i != Dates.SelectedIndex) continue;
            var dot = new Ellipse { Width = 12, Height = 12, Fill = (Brush)FindResource("Second") };
            Canvas.SetLeft(dot, X(year) - 6);
            Canvas.SetTop(dot, Y(ahead) - 6);
            Panel.SetZIndex(dot, 1);
            Chart.Children.Add(dot);
            Text($"{ahead} seconds", X(year) - 72, Y(ahead) - 18);
        }
        line.Points.Add(new Point(X(DateTime.UtcNow.Year), Y(ahead)));
        Chart.Children.Add(line);
    }
}
