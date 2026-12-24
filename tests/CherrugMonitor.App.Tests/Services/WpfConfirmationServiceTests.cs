using System.Globalization;
using System.Threading;
using System.Windows;
using CherrugMonitor.App.Localization;
using CherrugMonitor.App.Services;
using System.Runtime.Versioning;

namespace CherrugMonitor.App.Tests.Services;

[SupportedOSPlatform("windows")]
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
        var originalCulture = Thread.CurrentThread.CurrentUICulture;
        
        try
        {
            // Set culture to simplified Chinese for consistent string retrieval
            var culture = new CultureInfo("zh-CN");
            Thread.CurrentThread.CurrentUICulture = culture;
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
            Thread.CurrentThread.CurrentUICulture = originalCulture;
        }
    }
}