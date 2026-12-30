using System.Windows.Threading;

namespace UltimateDatetimeDemo;

public partial class App : Application
{
    /// <summary>With "--pictures folder", press every button, save a picture of each result and exit.  Otherwise, show the window.</summary>
    protected override void OnStartup(StartupEventArgs e)
    {
        base.OnStartup(e);
        if (e.Args.Length == 2 && e.Args[0] == "--pictures")
        {
            Directory.CreateDirectory(e.Args[1]);
            try
            {
                new MainWindow().SavePictures(e.Args[1]);
                Shutdown(0);
            }
            catch (Exception error)
            {
                File.WriteAllText(Path.Combine(e.Args[1], "error.txt"), error.ToString());
                Shutdown(1);
            }
            return;
        }
        DispatcherUnhandledException += ShowError;
        try { new MainWindow().Show(); }
        catch (Exception error)
        {
            MessageBox.Show(error.GetBaseException().Message, "Ultimate Datetime", MessageBoxButton.OK, MessageBoxImage.Error);
            Shutdown(1);
        }
    }

    private void ShowError(object sender, DispatcherUnhandledExceptionEventArgs e)
    {
        MessageBox.Show(e.Exception.GetBaseException().Message, "Ultimate Datetime", MessageBoxButton.OK, MessageBoxImage.Warning);
        e.Handled = true;
    }
}
