using System.Windows;
using CherrugMonitor.App.Localization;

namespace CherrugMonitor.App.Services;

public sealed class WpfConfirmationService : IConfirmationService
{
    private readonly Func<string, string, MessageBoxButton, MessageBoxImage, MessageBoxResult>
        _showMessage;

    public WpfConfirmationService()
        : this(MessageBox.Show)
    {
    }

    internal WpfConfirmationService(
        Func<string, string, MessageBoxButton, MessageBoxImage, MessageBoxResult> showMessage)
    {
        _showMessage = showMessage ?? throw new ArgumentNullException(nameof(showMessage));
    }

    public bool ConfirmClearSession() =>
        _showMessage(
            Strings.GetString("ConfirmClearSessionMessage"),
            Strings.GetString("ConfirmClearSession"),
            MessageBoxButton.YesNo,
            MessageBoxImage.Warning) == MessageBoxResult.Yes;
}