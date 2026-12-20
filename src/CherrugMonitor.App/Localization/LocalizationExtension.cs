// Copyright (c) Cherrug serial monitor Team
// Licensed under the MIT License.

using System;
using System.Globalization;
using System.Windows;
using System.Windows.Markup;

namespace CherrugMonitor.App.Localization;

/// <summary>
/// Markup extension per il binding delle stringhe localizzate in XAML.
/// Uso: {local:Localization WindowTitle} oppure {local:Localization WindowTitle, Args=item1,item2}
/// </summary>
public sealed class LocalizationExtension : MarkupExtension
{
    public LocalizationExtension() { }

    public LocalizationExtension(string key)
    {
        Key = key ?? throw new ArgumentNullException(nameof(key));
    }

    [ConstructorArgument("key")]
    public string Key { get; set; } = string.Empty;

    public string? Args { get; set; }

    public string? Culture { get; set; }

    public override object? ProvideValue(IServiceProvider serviceProvider)
    {
        if (string.IsNullOrEmpty(Key))
            return string.Empty;

        try
        {
            var localizer = GetLocalizer();
            var culture = GetCulture();

            if (!string.IsNullOrEmpty(Args))
            {
                var args = ParseArgs(Args);
                return localizer.GetString(Key, culture, args);
            }

            return localizer.GetString(Key, culture);
        }
        catch (Exception ex)
        {
            System.Diagnostics.Debug.WriteLine($"Localization error for key '{Key}': {ex.Message}");
            return Key;
        }
    }

    private IStringLocalizer GetLocalizer()
    {
        // Try to get from application resources, fallback to creating new instance
        if (Application.Current.Resources.Contains("StringLocalizer"))
        {
            var localizer = Application.Current.Resources["StringLocalizer"] as IStringLocalizer;
            if (localizer != null)
                return localizer;
        }
        return new StringLocalizer(GetCulture());
    }

    private CultureInfo GetCulture()
    {
        if (string.IsNullOrEmpty(Culture))
            return CultureInfo.CurrentUICulture;

        return new CultureInfo(Culture);
    }

    private object?[] ParseArgs(string args)
    {
        if (string.IsNullOrEmpty(args))
            return Array.Empty<object>();

        var parts = args.Split(',');
        var result = new object[parts.Length];
        for (int i = 0; i < parts.Length; i++)
        {
            var part = parts[i].Trim();
            if (int.TryParse(part, out var intVal)) result[i] = intVal;
            else if (double.TryParse(part, out var doubleVal)) result[i] = doubleVal;
            else if (bool.TryParse(part, out var boolVal)) result[i] = boolVal;
            else result[i] = part;
        }
        return result;
    }
}