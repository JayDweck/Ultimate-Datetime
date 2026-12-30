namespace UltimateDatetimeDemo.Controls;

/// <summary>A clock with hands.  It is dark from 18:00 to 6:00.</summary>
public class ClockFace : FrameworkElement
{
    private readonly int hour, minute, second;

    public ClockFace(int hour, int minute, int second)
    {
        (this.hour, this.minute, this.second) = (hour, minute, second);
        Width = Height = 84;
    }

    protected override void OnRender(DrawingContext drawing)
    {
        bool night = hour < 6 || hour >= 18;
        Brush face = night ? new SolidColorBrush(Color.FromRgb(0x1B, 0x2A, 0x41)) : Brushes.White;
        Brush hands = night ? Brushes.White : new SolidColorBrush(Color.FromRgb(0x1B, 0x2A, 0x41));
        double radius = ActualWidth / 2 - 2;
        var center = new Point(ActualWidth / 2, ActualHeight / 2);
        drawing.DrawEllipse(face, new Pen(new SolidColorBrush(Color.FromRgb(0x8A, 0x99, 0xAD)), 2), center, radius, radius);
        void Hand(double turn, double from, double to, double width, Brush brush)
        {
            var direction = new Vector(Math.Sin(turn * 2 * Math.PI), -Math.Cos(turn * 2 * Math.PI));
            var pen = new Pen(brush, width) { StartLineCap = PenLineCap.Round, EndLineCap = PenLineCap.Round };
            drawing.DrawLine(pen, center + direction * radius * from, center + direction * radius * to);
        }
        for (int i = 0; i < 12; i++) Hand(i / 12.0, i % 3 == 0 ? .82 : .88, .94, i % 3 == 0 ? 2 : 1, hands);
        Hand((hour % 12 + minute / 60.0) / 12, 0, .5, 3.5, hands);
        Hand((minute + second / 60.0) / 60, 0, .75, 2.5, hands);
        Hand(second / 60.0, -.15, .8, 1, new SolidColorBrush(Color.FromRgb(0xE0, 0x7A, 0x2F)));
        drawing.DrawEllipse(hands, null, center, 3, 3);
    }
}
