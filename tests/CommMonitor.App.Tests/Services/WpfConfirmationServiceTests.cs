using System.Windows;
using CommMonitor.App.Localization;
using CommMonitor.App.Services;

namespace CommMonitor.App.Tests.Services;

public sealed class WpfConfirmationServiceTests
{
    [Theory]
    [InlineData(MessageBoxResult.Yes, true)]
    [InlineData(MessageBoxResult.No, false)]
    public void Clear_confirmation_requires_an_explicit_Yes(
        MessageBoxResult result,
        bool expected)
    {
        MessageBoxButton? button = null;
        MessageBoxImage? image = null;

        // Save original culture
        var originalCulture = System.Globalization.Thread.CurrentThread.CurrentUICulture;
        
        try
        {
            // Set culture to simplified Chinese for consistent string retrieval
            var culture = new System.Globalization.CultureInfo("zh-CN");
            System.Globalization.Thread.CurrentThread.CurrentUICulture = culture;
            Strings.SetCulture(culture);

            // Get expected localized strings
            string message = Strings.GetString("ConfirmClearSessionMessage");
            string caption = Strings.GetString("ConfirmClearSession");

            var service = new WpfConfirmationService((msg, cap, requestedButton, requestedImage) =>
            {
                Assert.Equal(message, msg);
                Assert.Equal(caption, cap);
                button = requestedButton;
                image = requestedImage;
                return result;
            });

            Assert.Equal(expected, service.ConfirmClearSession());
            Assert.Equal(MessageBoxButton.YesNo, button);
            Assert.Equal(MessageBoxImage.Warning, image);
        }
        finally
        {
            // Restore original culture
            System.Globalization.Thread.CurrentThread.CurrentUICulture = originalCulture;
        }
    }
}