// Copyright (c) Cherrug serial monitor Team
// Licensed under the MIT License.

using System.Globalization;

namespace CherrugMonitor.App.Localization;

/// <summary>
/// Classe statica di utilità per l'accesso alle stringhe localizzate.
/// Fornisce un accesso rapido alle stringhe comuni tramite proprietà statiche.
/// </summary>
public static class Strings
{
    private static readonly ThreadLocal<StringLocalizer> _localizer = 
        new(() => new StringLocalizer());

    /// <summary>
    /// Ottiene il localizer corrente.
    /// </summary>
    internal static IStringLocalizer Localizer => _localizer.Value!;

    // Window/General
    public static string WindowTitle => Localizer.GetString("WindowTitle");
    public static string ProductName => Localizer.GetString("ProductName");
    public static string ProductDescription => Localizer.GetString("ProductDescription");
    
    // Buttons
    public static string RefreshPorts => Localizer.GetString("RefreshPorts");
    public static string Start => Localizer.GetString("Start");
    public static string Pause => Localizer.GetString("Pause");
    public static string Resume => Localizer.GetString("Resume");
    public static string Stop => Localizer.GetString("Stop");
    public static string Clear => Localizer.GetString("Clear");
    public static string Export => Localizer.GetString("Export");
    public static string CopyData => Localizer.GetString("CopyData");
    public static string Search => Localizer.GetString("Search");
    public static string Previous => Localizer.GetString("Previous");
    public static string Next => Localizer.GetString("Next");

    // Tooltips
    public static string SessionTooltip => Localizer.GetString("SessionTooltip");
    public static string ExportTooltip => Localizer.GetString("ExportTooltip");
    public static string SearchTooltip => Localizer.GetString("SearchTooltip");

    // Labels
    public static string Session => Localizer.GetString("Session");
    public static string MonitorPorts => Localizer.GetString("SerialPorts");
    public static string List => Localizer.GetString("CaptureList");
    public static string Dump => Localizer.GetString("Dump");
    public static string Terminal => Localizer.GetString("Terminal");
    public static string Encoding => Localizer.GetString("Encode");
    
    // Checkboxes
    public static string Timestamp => Localizer.GetString("Timestamp");
    public static string Port => Localizer.GetString("Port");
    public static string Direction => Localizer.GetString("Direction");
    public static string AutoWrap => Localizer.GetString("AutoWrap");
    public static string AutoScroll => Localizer.GetString("AutoScroll");

    // Status bar
    public static string ServiceLabel => Localizer.GetString("ServiceLabel");
    public static string DriverLabel => Localizer.GetString("DriverLabel");
    public static string EventLabel => Localizer.GetString("EventLabel");
    public static string DropLabel => Localizer.GetString("DroppedLabel");

    // Statuses
    public static string Disconnected => Localizer.GetString("Disconnected");
    public static string Unknown => Localizer.GetString("Unknown");

    // Column headers (DataGrid)
    public static string Index => Localizer.GetString("Index");
    public static string TimeColumn => Localizer.GetString("TimeColumn");
    public static string ProcessColumn => Localizer.GetString("ProcessColumn");
    public static string PortColumn => Localizer.GetString("Port");
    public static string OperationColumn => Localizer.GetString("OperationColumn");
    public static string StatusColumn => Localizer.GetString("StatusColumn");
    public static string LengthColumn => Localizer.GetString("LengthColumn");
    public static string FlagsColumn => Localizer.GetString("FlagsColumn");
    public static string HexColumn => Localizer.GetString("HexColumn");
    public static string TextColumn => Localizer.GetString("TextColumn");

    // Dialog
    public static string ConfirmClearSession => Localizer.GetString("ConfirmClearSession");
    public static string ConfirmClearSessionMessage => Localizer.GetString("ConfirmClearSessionMessage");
    
    // Export formats
    public static string ExportCSV => Localizer.GetString("ExportCSV");
    public static string ExportTXT => Localizer.GetString("ExportTXT");
    public static string ExportRAW => Localizer.GetString("ExportRAW");

    // Copy formats
    public static string CopyHexSpaced => Localizer.GetString("CopyHexSpaced");
    public static string CopyHexCompact => Localizer.GetString("CopyHexCompact");
    public static string CopyText => Localizer.GetString("CopyText");
    public static string CopyCArray => Localizer.GetString("CopyCArray");
    public static string CopyPythonBytes => Localizer.GetString("CopyPythonBytes");
    public static string CopyTSV => Localizer.GetString("CopyTSV");
    public static string CopyCSV => Localizer.GetString("CopyCSV");
    public static string CopyJSON => Localizer.GetString("CopyJSON");

    // Search types
    public static string SearchHex => Localizer.GetString("SearchHex");
    public static string SearchText => Localizer.GetString("SearchText");

    // Default file names
    public static string DefaultSessionFile => Localizer.GetString("DefaultSessionFile");
    public static string DefaultExportFile => Localizer.GetString("DefaultExportFile");

    /// <summary>
    /// Recupera una stringa localizzata arbitraria tramite chiave.
    /// </summary>
    /// <param name="key">La chiave della stringa.</param>
    /// <returns>La stringa localizzata.</returns>
    public static string GetString(string key) => Localizer.GetString(key);

    /// <summary>
    /// Recupera una stringa localizzata con formattazione.
    /// </summary>
    /// <param name="key">La chiave della stringa.</param>
    /// <param name="args">I parametri per la formattazione.</param>
    /// <returns>La stringa localizzata formattata.</returns>
    public static string GetString(string key, params object?[] args) => 
        Localizer.GetString(key, args);

    /// <summary>
    /// Imposta la cultura corrente per il localizer.
    /// </summary>
    /// <param name="culture">La cultura da utilizzare.</param>
    public static void SetCulture(CultureInfo culture)
    {
        _localizer.Value = new StringLocalizer(culture);
    }
}