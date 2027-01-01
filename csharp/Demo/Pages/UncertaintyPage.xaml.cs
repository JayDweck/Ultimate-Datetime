using System.Windows.Shapes;

namespace UltimateDatetimeDemo.Pages;

public partial class UncertaintyPage : UserControl
{
    private static readonly (string Name, string Meaning, Func<UTCDatetime, UTCDatetime, bool> Test)[] Tests =
    {
        ("MustEqual", "Must be equal", (a, b) => a.MustEqual(b)),
        ("MayNotEqual", "May not be equal", (a, b) => a.MayNotEqual(b)),
        ("CanEqual", "Can be equal", (a, b) => a.CanEqual(b)),
        ("CannotEqual", "Cannot be equal", (a, b) => a.CannotEqual(b)),
        ("IsEqualMidpoint", "The midpoints are equal", (a, b) => a.IsEqualMidpoint(b)),
        ("IsNotEqualMidpoint", "The midpoints are different", (a, b) => a.IsNotEqualMidpoint(b)),
        ("IsEqualRange", "The ranges are the same:  a == b", (a, b) => a.IsEqualRange(b)),
        ("IsNotEqualRange", "The ranges are different:  a != b", (a, b) => a.IsNotEqualRange(b)),
        ("MustBeLess", "Must be before:  a < b", (a, b) => a.MustBeLess(b)),
        ("MustBeGreater", "Must be after:  a > b", (a, b) => a.MustBeGreater(b)),
        ("CanBeLess", "Can be before", (a, b) => a.CanBeLess(b)),
        ("CanBeGreater", "Can be after", (a, b) => a.CanBeGreater(b)),
        ("IsLessMidpoint", "The midpoint is before", (a, b) => a.IsLessMidpoint(b)),
        ("IsGreaterMidpoint", "The midpoint is after", (a, b) => a.IsGreaterMidpoint(b)),
        ("MustBeLessOrEqual", "Must be before or equal:  a <= b", (a, b) => a.MustBeLessOrEqual(b)),
        ("MustBeGreaterOrEqual", "Must be after or equal:  a >= b", (a, b) => a.MustBeGreaterOrEqual(b)),
        ("MayBeLessOrEqual", "Can be before or equal", (a, b) => a.MayBeLessOrEqual(b)),
        ("MayBeGreaterOrEqual", "Can be after or equal", (a, b) => a.MayBeGreaterOrEqual(b)),
        ("IsLessOrEqualMidpoint", "The midpoint is before or equal", (a, b) => a.IsLessOrEqualMidpoint(b)),
        ("IsGreaterOrEqualMidpoint", "The midpoint is after or equal", (a, b) => a.IsGreaterOrEqualMidpoint(b)),
    };
    private bool setting;

    public UncertaintyPage()
    {
        InitializeComponent();
        Example("Overlapping", 10, 8, Precision.Minute, 5, 5);
        Example("Separate", 10, 20, Precision.Minute, 5, 5);
        Example("Touching", 10, 10, Precision.Minute, 5, 5);
        Example("One inside the other", 0, 3, Precision.Minute, 20, 2);
        Example("The same range", 10, 0, Precision.Minute, 5, 5);
        Example("The same minute", 10, 0, Precision.Minute, 0, 0);
        Example("Equal and exact", 10, 0, Precision.Exact, 0, 0);
        A.Changed += Update;
        B.Changed += Update;
        ((Button)Examples.Children[0]).RaiseEvent(new RoutedEventArgs(System.Windows.Controls.Primitives.ButtonBase.ClickEvent));
    }

    private void Example(string name, int minute, int later, Precision precision, int uncertaintyA, int uncertaintyB)
    {
        var button = new Button { Content = name };
        button.Click += (_, _) =>
        {
            setting = true;
            A.Set(2019, 7, 23, 10, minute, 0, precision, uncertaintyA);
            B.Set(2019, 7, 23, 10, minute + later, 0, precision, uncertaintyB);
            setting = false;
            Update();
        };
        Examples.Children.Add(button);
    }

    private void PictureSized(object sender, SizeChangedEventArgs e) => Update();

    private void Update()
    {
        if (setting) return;
        Picture.Children.Clear();
        Comparisons.Children.Clear();
        Message.Visibility = Visibility.Collapsed;
        UTCDatetime a, b;
        try { (a, b) = (A.ReadUtc(), B.ReadUtc()); }
        catch (Exception error) when (error is DatetimeException or FormatException)
        {
            Message.Text = error.Message;
            Message.Visibility = Visibility.Visible;
            return;
        }
        Draw(a, b);
        foreach (var test in Tests) Comparisons.Children.Add(Row(test.Name, test.Meaning, test.Test(a, b)));
    }

    private Border Row(string name, string meaning, bool answer)
    {
        var row = new DockPanel();
        var mark = new TextBlock { Text = answer ? "✓  true" : "✗  false", Width = 64, FontWeight = FontWeights.SemiBold, Foreground = (Brush)FindResource(answer ? "Accent" : "Muted") };
        var code = new TextBlock { Text = $"a.{name}(b)", FontFamily = new FontFamily("Consolas"), Foreground = (Brush)FindResource("Muted") };
        DockPanel.SetDock(mark, Dock.Left);
        DockPanel.SetDock(code, Dock.Right);
        row.Children.Add(mark);
        row.Children.Add(code);
        row.Children.Add(new TextBlock { Text = meaning, Foreground = (Brush)FindResource("Ink") });
        return new Border
        {
            Child = row, Padding = new Thickness(12, 6, 12, 6), Margin = new Thickness(0, 0, 8, 4), CornerRadius = new CornerRadius(6),
            Background = answer ? (Brush)FindResource("AccentSoft") : Brushes.White
        };
    }

    private void Draw(UTCDatetime a, UTCDatetime b)
    {
        double width = Picture.ActualWidth;
        if (width < 100) return;
        // Seconds from a, using the exact difference.  The time of a whole unit, such as a day, is its start, so its middle is later.
        static bool IsWhole(UTCDatetime time) => time.Uncertainty == 0 && time.Precision <= Precision.Year;
        double sizeA = a.UncertaintySeconds, sizeB = b.UncertaintySeconds, middleA = IsWhole(a) ? sizeA : 0;
        double middleB = (double)(b.Tai - a.Tai) / 1e18 + (IsWhole(b) ? sizeB : 0);
        double low = Math.Min(middleA - sizeA, middleB - sizeB), high = Math.Max(middleA + sizeA, middleB + sizeB);
        if (high <= low) (low, high) = (low - 1, high + 1);
        const double edge = 40;
        double X(double seconds) => edge + (seconds - low) / (high - low) * (width - 2 * edge);
        void Bar(UTCDatetime time, double middle, double size, double top, string color, string soft)
        {
            var brush = (Brush)FindResource(color);
            var bar = new Rectangle { Width = Math.Max(4, X(middle + size) - X(middle - size)), Height = 20, RadiusX = 5, RadiusY = 5, Fill = (Brush)FindResource(soft), Stroke = brush };
            Canvas.SetLeft(bar, X(middle - size) - (size == 0 ? 2 : 0));
            Canvas.SetTop(bar, top + 20);
            Picture.Children.Add(bar);
            Picture.Children.Add(new Line { X1 = X(middle), X2 = X(middle), Y1 = top + 17, Y2 = top + 43, Stroke = brush, StrokeThickness = 2 });
            var text = new TextBlock { Text = time.ToString(), Foreground = brush, FontWeight = FontWeights.SemiBold };
            text.Measure(new Size(double.PositiveInfinity, double.PositiveInfinity));
            Canvas.SetLeft(text, Math.Clamp(X(middle) - text.DesiredSize.Width / 2, 0, Math.Max(0, width - text.DesiredSize.Width)));
            Canvas.SetTop(text, top - 2);
            Picture.Children.Add(text);
        }
        Bar(a, middleA, sizeA, 2, "Accent", "AccentSoft");
        Bar(b, middleB, sizeB, 58, "Second", "SecondSoft");
    }
}
