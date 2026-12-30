using System.Windows.Input;

namespace UltimateDatetimeDemo.Pages;

public partial class TourPage : UserControl
{
    private readonly List<TourStep> steps = Tour.Run();

    public TourPage()
    {
        InitializeComponent();
        foreach (var step in steps)
        {
            if (step.StartsChapter)
                List.Items.Add(new ListBoxItem { Content = step.Chapter, IsEnabled = false, FontWeight = FontWeights.SemiBold, Padding = new Thickness(6, 8, 6, 3) });
            List.Items.Add(new ListBoxItem
            {
                Tag = step, Padding = new Thickness(14, 3, 6, 3),
                Content = new TextBlock { Text = step.Description, TextTrimming = TextTrimming.CharacterEllipsis, ToolTip = step.Description }
            });
        }
        Show(0);
    }

    private int Current => List.SelectedItem is ListBoxItem { Tag: TourStep step } ? steps.IndexOf(step) : 0;

    private void Show(int index)
    {
        if (index < 0 || index >= steps.Count) return;
        var item = List.Items.Cast<ListBoxItem>().First(i => ReferenceEquals(i.Tag, steps[index]));
        List.SelectedItem = item;
        List.ScrollIntoView(item);
    }

    private void StepSelected(object sender, SelectionChangedEventArgs e)
    {
        var step = steps[Current];
        (Chapter.Text, Description.Text, Code.Text, Result.Text) = (step.Chapter, step.Description, step.Code, step.Result);
        ResultLabel.Text = step.Failed ? "Error, as expected" : "Result";
        Result.Foreground = (Brush)FindResource(step.Failed ? "Wrong" : "Accent");
        Position.Text = $"Step {Current + 1} of {steps.Count}";
        Back.IsEnabled = Current > 0;
        Next.IsEnabled = Current < steps.Count - 1;
    }

    private void GoBack(object sender, RoutedEventArgs e) => Show(Current - 1);
    private void GoNext(object sender, RoutedEventArgs e) => Show(Current + 1);

    private void KeyPressed(object sender, KeyEventArgs e)
    {
        if (e.Key != Key.PageDown && e.Key != Key.PageUp) return;
        Show(Current + (e.Key == Key.PageDown ? 1 : -1));
        e.Handled = true;
    }
}
