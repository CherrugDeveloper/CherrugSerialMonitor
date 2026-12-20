// Copyright (c) Cherrug serial monitor Team
// Licensed under the MIT License.

using System;
using System.Globalization;
using System.Windows.Markup;

namespace CherrugMonitor.App.Localization;

/// <summary>
/// Classe base per i markup extension di localizzazione.
/// </summary>
[ContentProperty("Key")]
public abstract class LocalizationExtensionBase : MarkupExtension
{
    protected LocalizationExtensionBase() { }

    protected LocalizationExtensionBase(string key)
    {
        Key = key ?? throw new ArgumentNullException(nameof(key));
    }

    public string Key { get; set; } = string.Empty;

    public string? Args { get; set; }

    public string? Culture { get; set; }

    public override object? ProvideValue(IServiceProvider serviceProvider)
    {
        throw new NotImplementedException("ProvideValue must be overridden in derived classes.");
    }
}