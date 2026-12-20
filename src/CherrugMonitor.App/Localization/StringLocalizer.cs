// Copyright (c) Cherrug serial monitor Team
// Licensed under the MIT License.

using System.Globalization;
using System.Reflection;
using System.Resources;
using System.Windows;
using System.Windows.Markup;

namespace CherrugMonitor.App.Localization;

/// <summary>
/// Implementazione del localizzatore che recupera stringhe da file .resx.
/// Supporta la carica dinamica di risorse in base alla cultura corrente.
/// </summary>
public sealed class StringLocalizer : IStringLocalizer, IModuleScope
{
    private readonly ResourceManager _resourceManager;
    private readonly CultureInfo _culture;

    /// <summary>
    /// Inizializza una nuova istanza del <see cref="StringLocalizer"/>.
    /// </summary>
    /// <param name="culture">La cultura da utilizzare per la localizzazione. Se null, usa la cultura corrente.</param>
    public StringLocalizer(CultureInfo? culture = null)
    {
        _culture = culture ?? CultureInfo.CurrentUICulture;
        
        // Cerca il file di risorse nel progetto corrente
        _resourceManager = new ResourceManager(
            "CherrugMonitor.App.Resources.Strings",
            Assembly.GetAssembly(typeof(StringLocalizer))!);
    }

    /// <summary>
    /// Recupera la stringa localizzata per la chiave specificata.
    /// </summary>
    /// <param name="key">La chiave della stringa da recuperare.</param>
    /// <returns>La stringa localizzata, o la chiave se non trovata.</returns>
    public string this[string key] => GetString(key);

    /// <summary>
    /// Recupera la stringa localizzata per la chiave specificata.
    /// </summary>
    /// <param name="key">La chiave della stringa da recuperare.</param>
    /// <returns>La stringa localizzata, o la chiave se non trovata.</returns>
    public string GetString(string key)
    {
        if (string.IsNullOrEmpty(key))
            return string.Empty;

        try
        {
            return _resourceManager.GetString(key, _culture) ?? key;
        }
        catch (MissingManifestResourceException)
        {
            // Se il file di risorse non esiste, torna alla chiave
            return key;
        }
    }

    /// <summary>
    /// Recupera la stringa localizzata con formattazione per i parametri forniti.
    /// </summary>
    /// <param name="key">La chiave della stringa da recuperare.</param>
    /// <param name="args">I valori da inserire nei segnaposto della stringa.</param>
    /// <returns>La stringa localizzata e formattata, o la chiave se non trovata.</returns>
    public string GetString(string key, params object?[] args)
    {
        var template = GetString(key);
        if (args == null || args.Length == 0)
            return template;

        try
        {
            return string.Format(_culture, template, args);
        }
        catch (FormatException)
        {
            // Se la formattazione fallisce, restituisci la stringa senza formattazione
            return template;
        }
    }

    /// <summary>
    /// Recupera la stringa localizzata per la cultura specificata.
    /// </summary>
    /// <param name="key">La chiave della stringa da recuperare.</param>
    /// <param name="culture">La cultura per la quale recuperare la stringa.</param>
    /// <returns>La stringa localizzata, o la chiave se non trovata.</returns>
    public string GetString(string key, CultureInfo culture)
    {
        if (string.IsNullOrEmpty(key))
            return string.Empty;

        try
        {
            return _resourceManager.GetString(key, culture) ?? key;
        }
        catch (MissingManifestResourceException)
        {
            return key;
        }
    }

    /// <summary>
    /// Recupera la stringa localizzata con formattazione per la cultura specificata.
    /// </summary>
    /// <param name="key">La chiave della stringa da recuperare.</param>
    /// <param name="culture">La cultura per la quale recuperare la stringa.</param>
    /// <param name="args">I valori da inserire nei segnaposto della stringa.</param>
    /// <returns>La stringa localizzata e formattata, o la chiave se non trovata.</returns>
    public string GetString(string key, CultureInfo culture, params object?[] args)
    {
        var template = GetString(key, culture);
        if (args == null || args.Length == 0)
            return template;

        try
        {
            return string.Format(culture, template, args);
        }
        catch (FormatException)
        {
            return template;
        }
    }

    // Implementazione di IModuleScope per il supporto XAML
    // Questo permette a StringLocalizer di essere usato come risorsa XAML
}

// Interfaccia di segnalazione per supportare l'uso in XAML
internal interface IModuleScope
{
}