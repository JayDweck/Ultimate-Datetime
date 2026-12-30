using System.Windows.Media.Imaging;
using UltimateDatetimeDemo.Pages;

namespace UltimateDatetimeDemo;

public partial class MainWindow : Window
{
    private static readonly (string Name, Func<UserControl> Create)[] Pages =
    {
        ("Guided tour", () => new TourPage()),
        ("Time zones", () => new ZonesPage()),
        ("Arithmetic", () => new ArithmeticPage()),
        ("Uncertainty", () => new UncertaintyPage()),
        ("Calendars", () => new CalendarsPage()),
        ("Leap seconds", () => new LeapSecondsPage()),
        ("Timeline", () => new TimelinePage()),
    };
    private readonly UserControl?[] created = new UserControl?[Pages.Length];

    public MainWindow()
    {
        InitializeComponent();
        foreach (var page in Pages) Menu.Items.Add(page.Name);
        Menu.SelectedIndex = 0;
    }

    private void PageSelected(object sender, SelectionChangedEventArgs e)
    {
        int i = Menu.SelectedIndex;
        if (i >= 0) PageArea.Content = created[i] ??= Pages[i].Create();
    }

    /// <summary>Save a picture of every page, before and after pressing each of its buttons</summary>
    public void SavePictures(string folder)
    {
        File.WriteAllLines(Path.Combine(folder, "tour.txt"), Tour.Run().Select(step => $"{step.Description}\n    {step.Code}\n    {step.Result}"));
        // Lay out the contents without showing the window
        Content = null;
        var frame = new Border { Child = Everything };
        System.Windows.Documents.TextElement.SetFontFamily(frame, FontFamily);
        System.Windows.Documents.TextElement.SetFontSize(frame, FontSize);
        var size = new Size(1240, 800);
        for (int i = 0; i < Pages.Length; i++)
        {
            Menu.SelectedIndex = i;
            Save($"{i + 1} {Pages[i].Name}");
            foreach (Button button in Buttons(PageArea).ToList())
            {
                button.RaiseEvent(new RoutedEventArgs(System.Windows.Controls.Primitives.ButtonBase.ClickEvent));
                // The buttons with short names are days, arrows and crosses
                if (button.Content is string { Length: > 1 } name) Save($"{i + 1} {Pages[i].Name}, {name}");
            }
        }

        void Save(string name)
        {
            for (int pass = 0; pass < 2; pass++) // Some drawings depend on the size of the page
            {
                frame.Measure(size);
                frame.Arrange(new Rect(size));
                frame.UpdateLayout();
                Dispatcher.Invoke(() => { }, System.Windows.Threading.DispatcherPriority.ContextIdle);
            }
            var bitmap = new RenderTargetBitmap((int)size.Width, (int)size.Height, 96, 96, PixelFormats.Pbgra32);
            bitmap.Render(frame);
            var encoder = new PngBitmapEncoder();
            encoder.Frames.Add(BitmapFrame.Create(bitmap));
            using var file = File.Create(Path.Combine(folder, name + ".png"));
            encoder.Save(file);
        }
    }

    private static IEnumerable<Button> Buttons(DependencyObject parent)
    {
        for (int i = 0; i < VisualTreeHelper.GetChildrenCount(parent); i++)
        {
            DependencyObject child = VisualTreeHelper.GetChild(parent, i);
            if (child is Button button) yield return button;
            else foreach (Button inner in Buttons(child)) yield return inner;
        }
    }
}
