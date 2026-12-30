using System.Globalization;
using System.Runtime.CompilerServices;
using System.Windows.Shapes;

namespace UltimateDatetimeDemo.Pages;

public partial class TimelinePage : UserControl
{
    private record Event(string Name, UTCDatetime Time, string Code);

    private static Event Make(string name, UTCDatetime time, [CallerArgumentExpression("time")] string code = "") => new(name, time, code);

    // The dates and uncertainties of the oldest events are approximate
    private readonly List<Event> events = new()
    {
        Make("Oldest stars", new UTCDatetime(-13_400_000_000, precision: (Precision)13, uncertainty: 2)),
        Make("Earth forms", new UTCDatetime(-4_539_999_999, precision: (Precision)12, uncertainty: 5)),
        Make("First animals", new UTCDatetime(-574_999_999, precision: (Precision)12, uncertainty: 3)),
        Make("Dinosaurs die out", new UTCDatetime(-65_999_999, precision: Precision.Megayear, uncertainty: 1)),
        Make("First modern humans", new UTCDatetime(-299_999, precision: (Precision)9, uncertainty: 3)),
        Make("First farms", new UTCDatetime(-9499, precision: Precision.Century, uncertainty: 5)),
        Make("Great Pyramid", new UTCDatetime(-2559, precision: Precision.Decade, uncertainty: 3)),
        Make("Printing press", new UTCDatetime(1450, precision: Precision.Year, uncertainty: 5)),
        Make("First flight", new UTCDatetime(1903, 12, 17, 15, 35, precision: Precision.Minute, uncertainty: 1)),
        Make("Moon landing", new UTCDatetime(1969, 7, 20, 20, 17, 40, precision: Precision.Second, uncertainty: 1)),
        Make("Last leap second", new UTCDatetime(2016, 12, 31, 23, 59, 60)),
        Make("Halley's Comet returns", new UTCDatetime(2061, 7, 28, precision: Precision.Day, uncertainty: 1)),
        Make("Sun becomes a red giant", new UTCDatetime(5_000_000_000, precision: Precision.Gigayear, uncertainty: 1)),
        Make("Last date in the library", new UTCDatetime(99_999_999_999, 12, 31)),
    };
    private readonly UTCDatetime now = UTCDatetime.Now(Precision.Second, 1);
    private int chosen = 9;

    public TimelinePage()
    {
        InitializeComponent();
        ShowEvent();
    }

    private void PictureSized(object sender, SizeChangedEventArgs e) => Draw();

    private double Years(UTCDatetime time) => (double)(time.Tai - now.Tai) / 1e18 / (365.2425 * 86400);

    private void ShowEvent()
    {
        Event item = events[chosen];
        Title.Text = item.Name;
        When.Text = item.Time.ToString();
        CodeText.Text = item.Code;
        bool past = item.Time.CompareTo(now) < 0;
        DistanceLabel.Text = past ? "How long before today" : "How long after today";
        Distance.Text = (past ? now - item.Time : item.Time - now).ToString();
        Atomic.Text = item.Time.Tai.ToString("N0", CultureInfo.InvariantCulture);
    }

    private void Draw()
    {
        Picture.Children.Clear();
        double width = Picture.ActualWidth, height = Picture.ActualHeight, axis = height - 40;
        if (width < 200 || height < 100) return;
        // Powers of 10 from 1 year, with the past to the left.  The past needs 11 of them, and so does the future.
        const double most = 11.2;
        double today = width / 2;
        double X(double years) => today + Math.Sign(years) * Math.Log10(1 + Math.Abs(years)) / most * (width / 2 - 14);
        void Add(UIElement element, double x, double y)
        {
            Canvas.SetLeft(element, x);
            Canvas.SetTop(element, y);
            Picture.Children.Add(element);
        }
        TextBlock Label(string text, string color, double size = 12) => new() { Text = text, FontSize = size, Foreground = (Brush)FindResource(color) };
        double Width(TextBlock block)
        {
            block.Measure(new Size(double.PositiveInfinity, double.PositiveInfinity));
            return block.DesiredSize.Width;
        }

        Picture.Children.Add(new Line { X1 = 0, X2 = width, Y1 = axis, Y2 = axis, Stroke = (Brush)FindResource("Ink"), StrokeThickness = 2 });
        foreach (var (years, name) in new[] { (10.0, "10"), (1e3, "1,000"), (1e5, "100,000"), (1e7, "10 million"), (1e9, "1 billion"), (1e11, "100 billion") })
            foreach (int side in new[] { -1, 1 })
            {
                if (side < 0 && years > 1e10) continue; // Before the Big Bang
                double x = X(side * years);
                Picture.Children.Add(new Line { X1 = x, X2 = x, Y1 = axis - 4, Y2 = axis + 4, Stroke = (Brush)FindResource("Ink") });
                TextBlock text = Label(name, "Muted", 11);
                Add(text, Math.Min(x - Width(text) / 2, width - Width(text)), axis + 7);
            }
        TextBlock middle = Label("Today", "Ink");
        Add(middle, today - Width(middle) / 2, axis + 20);
        Add(Label("← years ago", "Muted", 11), 0, axis + 22);
        TextBlock future = Label("years from now →", "Muted", 11);
        Add(future, width - Width(future), axis + 22);

        // Put each name in the lowest row that has room
        const int rows = 4;
        double spacing = Math.Clamp((axis - 60) / rows, 36, 84);
        var ends = new List<double>();
        for (int i = 0; i < events.Count; i++)
        {
            Event item = events[i];
            int index = i;
            double x = X(Years(item.Time));
            var button = new Button
            {
                Content = item.Name, FontFamily = new FontFamily("Segoe UI"), FontSize = 13, Padding = new Thickness(8, 3, 8, 3), Margin = new Thickness(0),
                Style = (Style)FindResource(i == chosen ? "Primary" : typeof(Button)), ToolTip = item.Time.ToString()
            };
            button.Click += (_, _) =>
            {
                chosen = index;
                ShowEvent();
                Draw();
            };
            button.Measure(new Size(double.PositiveInfinity, double.PositiveInfinity));
            double size = button.DesiredSize.Width, left = Math.Clamp(x - size / 2, 0, width - size);
            int row = ends.FindIndex(end => end + 6 < left);
            if (row < 0)
            {
                row = ends.Count;
                ends.Add(0);
            }
            ends[row] = left + size;
            double top = axis - 24 - spacing / 2 - row * spacing;
            var stem = new Line { X1 = x, X2 = x, Y1 = top + 20, Y2 = axis, Stroke = (Brush)FindResource(i == chosen ? "Accent" : "Line"), StrokeThickness = i == chosen ? 2 : 1 };
            Panel.SetZIndex(stem, -1);
            Picture.Children.Add(stem);
            Add(button, left, top);
            Add(new Ellipse { Width = 9, Height = 9, Fill = (Brush)FindResource(i == chosen ? "Accent" : "Muted") }, x - 4.5, axis - 4.5);
        }
    }
}
