// Copyright (c) Cherrug serial monitor Team
// Licensed under the MIT License.

using System.Globalization;
using System.Threading;
using System.Windows;
using CherrugMonitor.App.Localization;

namespace CherrugMonitor.App;

/// <summary>
/// Classe principale dell'applicazione che gestisce l'avvio e la localizzazione.
/// </summary>
public partial class App : Application
{
    /// <summary>
    /// Inizializza l'applicazione e imposta la cultura corrente.
    /// </summary>
    protected override void OnStartup(StartupEventArgs e)
    {
        base.OnStartup(e);
        
        // Imposta la cultura principale dell'applicazione
        // Puoi modificare qui per aggiungere supporto a più lingue
        // o leggere da configurazione utente
        var uiCulture = DetermineUICulture();
        Thread.CurrentThread.CurrentUICulture = uiCulture;
        Thread.CurrentThread.CurrentCulture = new CultureInfo(uiCulture.Name);
        
        // Aggiorna il localizer globale
        Strings.SetCulture(uiCulture);
    }

    /// <summary>
    /// Determina la cultura dell'interfaccia utente.
    /// Attualmente usa la cultura cinese locale come default.
    /// Modifica questo metodo per aggiungere altre lingue.
    /// </summary>
    /// <returns>La cultura da utilizzare per l'UI.</returns>
    private static CultureInfo DetermineUICulture()
    {
        // Per testare la traduzione in italiano, puoi:
        // 1. Modificare il valore di default qui sotto
        // 2. Cambiare le impostazioni regionali di Windows
        // 3. Aggiungere logica per rilevare la lingua preferita
        
        // Default: cinese semplificato (lingua originale)
        // Per italiano, usa: return new CultureInfo("it");
        
        // Rilevamento automatico basato su cultura corrente
        var currentCulture = CultureInfo.CurrentUICulture;
        
        // Se la cultura corrente è italiana, usa il file .it.resx
        if (currentCulture.Name.StartsWith("it", StringComparison.OrdinalIgnoreCase))
        {
            return new CultureInfo("it");
        }
        
        // Fallback alla cultura cinese
        if (currentCulture.Name.StartsWith("zh", StringComparison.OrdinalIgnoreCase))
        {
            return new CultureInfo("zh-CN");
        }
        
        // Default alla cultura corrente
        return currentCulture;
    }
}