// Copyright (c) Cherrug serial monitor Team
// Licensed under the MIT License.

using System.Globalization;

namespace CherrugMonitor.App.Localization;

/// <summary>
/// Interfaccia per la localizzazione delle stringhe dell'applicazione.
/// Permette di recuperare stringhe tradotte in base alla cultura corrente.
/// </summary>
public interface IStringLocalizer
{
    /// <summary>
    /// Ottiene la stringa localizzata per la chiave specificata.
    /// </summary>
    /// <param name="key">La chiave della stringa da recuperare.</param>
    /// <returns>La stringa localizzata, o la chiave se non trovata.</returns>
    string this[string key] { get; }

    /// <summary>
    /// Recupera la stringa localizzata per la chiave specificata.
    /// </summary>
    /// <param name="key">La chiave della stringa da recuperare.</param>
    /// <returns>La stringa localizzata, o la chiave se non trovata.</returns>
    string GetString(string key);

    /// <summary>
    /// Recupera la stringa localizzata con formattazione per i parametri forniti.
    /// </summary>
    /// <param name="key">La chiave della stringa da recuperare.</param>
    /// <param name="args">I valori da inserire nei segnaposto della stringa.</param>
    /// <returns>La stringa localizzata e formattata, o la chiave se non trovata.</returns>
    string GetString(string key, params object?[] args);

    /// <summary>
    /// Recupera la stringa localizzata per la cultura specificata.
    /// </summary>
    /// <param name="key">La chiave della stringa da recuperare.</param>
    /// <param name="culture">La cultura per la quale recuperare la stringa.</param>
    /// <returns>La stringa localizzata, o la chiave se non trovata.</returns>
    string GetString(string key, CultureInfo culture);

    /// <summary>
    /// Recupera la stringa localizzata con formattazione per la cultura specificata.
    /// </summary>
    /// <param name="key">La chiave della stringa da recuperare.</param>
    /// <param name="culture">La cultura per la quale recuperare la stringa.</param>
    /// <param name="args">I valori da inserire nei segnaposto della stringa.</param>
    /// <returns>La stringa localizzata e formattata, o la chiave se non trovata.</returns>
    string GetString(string key, CultureInfo culture, params object?[] args);
}