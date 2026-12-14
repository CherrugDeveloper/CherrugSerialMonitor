# Piano di Localizzazione in Italiano con i18n

## Panoramica

Questo piano descrive come tradurre l'applicazione **Lemon Serial Monitor** in italiano utilizzando la strategia i18n (internationalizzazione) per applicazioni WPF/.NET.

## Analisi Preliminare

### Stringhe da Localizzare

L'applicazione contiene le seguenti stringhe hardcoded che necessitano di traduzione:

#### Interfaccia Utente (MainWindow.xaml)
- Barra degli strumenti: "刷新端口", "会话", "开始", "暂停", "继续", "停止", "清空", "导出", "复制数据", "查找", "上一个", "下一个"
- Colonne DataGrid: "序号", "时间", "进程", "COM", "方向", "操作", "状态", "长度", "标志", "HEX", "文本"
- TabControl: "列表", "Dump", "终端"
- Impostazioni terminale: "编码", "时间", "端口", "方向", "自动换行", "自动滚动"
- StatusBar: "服务：", "驱动：", "事件：", "丢失："

#### ViewModel (MainViewModel.cs)
- Stato servizio: "\u672A\u8FDE\u63A5" (Non connesso)
- Stato driver: "\u672A\u77E5" (Sconosciuto)
- Valori default: "capture.db", "capture.csv", "csv", "txt", "raw"

#### Formati di Copia (MainWindow.xaml)
- "HEX（空格）", "HEX（紧凑）", "文本", "C 数组", "Python bytes", "TSV", "CSV", "JSON"

#### Formati di Ricerca
- "HEX", "文本"

#### Messaggi di Dialogo (WpfConfirmationService.cs)
- "清空会永久删除当前会话中的全部捕获记录，且无法撤销。是否继续？"
- "确认清空会话"

#### AssemblyInfo (.csproj)
- Product, Title, AssemblyTitle, Description

---

## Struttura del Progetto di Localizzazione

```
src/CommMonitor.App/
├── Resources/
│   ├── Strings.it.resx          # Stringhe italiane
│   ├── Strings.resx             # Stringhe predefinite (inglesi/cinesi)
│   └── Strings.zh.resx          # Stringhe cinesi (riferimento)
└── Localization/
    ├── IStringLocalizer.cs      # Interfaccia per il localizzatore
    └── StringLocalizer.cs       # Implementazione del localizzatore
```

---

## Sequenza delle Operazioni

### Fase 1: Creazione della Struttura delle Risorse

```mermaid
graph TD
    A[Creare cartella Resources] --> B[Creare file Strings.resx predefinito]
    B --> C[Creare file Strings.it.resx italiano]
    A --> D[Creare cartella Localization]
    D --> E[Creare IStringLocalizer.cs]
    D --> F[Creare StringLocalizer.cs]
```

### Fase 2: Implementazione del Localizer

```mermaid
graph TD
    G[Definire interfaccia IStringLocalizer] --> H[Implementare StringLocalizer con ResourceDictionary]
    H --> I[Aggiungere metodo GetString stringa chiave]
    H --> J[Aggiungere overload con argomenti formattazione]
```

### Fase 3: Aggiornamento Applicazione

```mermaid
graph TD
    K[Modificare App.xaml] --> L[Aggiungere application culture detection]
    L --> M[Caricare resource dictionary appropriato]
    N[Modificare MainWindow.xaml] --> O[Sostituire stringhe con StaticResource Binding]
    P[Modificare ViewModel] --> Q[Usare loc:Translate markup extension]
```

### Fase 4: Stringhe Italiane

#### File: `Strings.it.resx`

| Chiave | Valore Italiano | Note |
|--------|-----------------|------|
| WindowTitle | Lemon Serial Monitor | Nome prodotto |
| ProductName | Lemon Serial Monitor | Nome prodotto |
| ProductDescription | Strumento di monitoraggio comunicazione seriale | Descrizione prodotto |
| RefreshPorts | Aggiorna porte | Pulsante |
| Session | Sessione | Etichetta |
| SessionPathTooltip | Nome file sessione (salvato nella directory Sessions del servizio) | Tooltip |
| Start | Avvia | Pulsante |
| Pause | Metti in pausa | Pulsante |
| Resume | Riprendi | Pulsante |
| Stop | Ferma | Pulsante |
| Clear | Pulisci | Pulsante |
| Export | Esporta | Pulsante |
| ExportPathTooltip | Nome file esportazione (salvato nella directory Exports del servizio) | Tooltip |
| CopyData | Copia dati | Pulsante |
| Search | Cerca | Etichetta |
| Previous | Precedente | Pulsante |
| Next | Successivo | Pulsante |
| SerialPorts | Porte seriali | Etichetta |
| CaptureList | Elenco catture | Tab |
| Dump | Dump | Tab |
| Terminal | Terminale | Tab |
| Encode | Codifica | Etichetta |
| Timestamp | Timestamp | Checkbox |
| Port | Porta | Checkbox |
| Direction | Direzione | Checkbox |
| AutoWrap | Word wrap automatico | Checkbox |
| AutoScroll | Scorrimento automatico | Checkbox |
| Service | Servizio: | StatusBar |
| Driver | Driver: | StatusBar |
| Events | Eventi: | StatusBar |
| Dropped | Perdite: | StatusBar |
| // Colonne DataGrid
| Index | # | Etichetta colonna |
| Time | Ora | Etichetta colonna |
| Process | Processo | Etichetta colonna |
| COM | COM | Etichetta colonna |
| IOType | Tipo IO | Etichetta colonna |
| Operation | Operazione | Etichetta colonna |
| Status | Stato | Etichetta colonna |
| Length | Lunghezza | Etichetta colonna |
| Flags | Flags | Etichetta colonna |
| Hex | Esadecimale | Etichetta colonna |
| Text | Testo | Etichetta colonna |
| // Formati di esportazione
| ExportCSV | CSV | Formato |
| ExportTXT | TXT | Formato |
| ExportRAW | RAW | Formato |
| // Formati di copia
| CopyHexSpaced | HEX (spaziato) | Formato |
| CopyHexCompact | HEX (compatto) | Formato |
| CopyText | Testo | Formato |
| CopyCArray | Array C | Formato |
| CopyPythonBytes | Python bytes | Formato |
| CopyTSV | TSV | Formato |
| CopyCSV | CSV | Formato |
| CopyJSON | JSON | Formato |
| // Formati di ricerca
| SearchHex | HEX | Tipo ricerca |
| SearchText | Testo | Tipo ricerca |
| // Stato
| Disconnected | Non connesso | Stato servizio |
| Unknown | Sconosciuto | Stato driver |
| // Dialoghi
| ConfirmClearSession | Pulisci sessione corrente? | Dialogo |
| ConfirmClearSessionMessage | Pulsare 'Sì' eliminerà permanentemente tutti gli eventi catturati nella sessione corrente. L'operazione non può essere annullata. | Messaggio |
| // Default file names
| DefaultSessionFile | capture.db | Nome file |
| DefaultExportFile | capture.csv | Nome file |

---

## Dettaglio Implementazione

### 1. Creazione della Struttura delle Risorse

#### Passo 1.1: Creare la cartella Resources
```
mkdir src/CommMonitor.App/Resources
mkdir src/CommMonitor.App/Localization
```

#### Passo 1.2: Creare il file di stringhe base
Creare `Strings.resx` con le stringhe originali (cinesi) come default.

#### Passo 1.3: Creare il file italiano
Creare `Strings.it.resx` con le traduzioni italiane.

### 2. Implementazione del Localizer

#### Interfaccia IStringLocalizer.cs

```csharp
namespace CommMonitor.App.Localization
{
    public interface IStringLocalizer
    {
        string this[string key] { get; }
        string GetString(string key);
        string GetString(string key, params object[] args);
        string GetString(string key, CultureInfo culture);
        string GetString(string key, CultureInfo culture, params object[] args);
    }
}
```

#### Implementazione StringLocalizer.cs

```csharp
using System.Globalization;
using System.Windows;

namespace CommMonitor.App.Localization
{
    public sealed class StringLocalizer : IStringLocalizer
    {
        private readonly ResourceDictionary _resources;

        public StringLocalizer(CultureInfo? culture = null)
        {
            var cultureName = culture ?? CultureInfo.CurrentUICulture;
            var uri = new Uri($"/CommMonitor.App;component/Resources/Strings.{cultureName.Name}.resx", UriKind.Relative);
            
            // Carica il ResourceDictionary appropriato
            // ...implementazione...
        }

        public string this[string key] => GetString(key);
        
        public string GetString(string key) => 
            _resources[key]?.ToString() ?? key;

        public string GetString(string key, params object[] args) => 
            string.Format(GetString(key), args);

        // ...altri metodi...
    }
}
```

### 3. Markup Extension per XAML

Creare un markup extension `LocExtension` per l'uso in XAML:

```csharp
[ContentProperty("Key")]
public class LocExtension : MarkupExtension
{
    public string Key { get; set; } = string.Empty;
    public Type? SourceType { get; set; }
    
    public override object ProvideValue(IServiceProvider serviceProvider)
    {
        // Logica per risolvere la stringa
    }
}
```

### 4. Aggiornamento App.xaml

```xml
<Application x:Class="CommMonitor.App.App"
             xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
             xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
             StartupUri="MainWindow.xaml">
    <Application.Resources>
        <!-- Risorsa principale che cambia in base alla cultura -->
    </Application.Resources>
</Application>
```

### 5. Aggiornamento MainWindow.xaml

Sostituire le stringhe dirette con binding ai risorse:

```xml
<Window x:Class="CommMonitor.App.MainWindow"
        Title="{x:Static res:Strings.WindowTitle}"
        ...>
    <Button Content="{x:Static res:Strings.RefreshPorts}" ... />
</Window>
```

Oppure utilizzare il markup extension:

```xml
<Button Content="{loc:Loc RefreshPorts}" ... />
```

### 6. Aggiornamento MainViewModel.cs

Convertire le stringhe hardcoded in chiamate al localizer:

```csharp
private string _serviceState = Strings.Disconnected;
private string _driverState = Strings.Unknown;
```

### 7. Aggiornamento WpfConfirmationService.cs

```csharp
public bool ConfirmClearSession() =>
    _showMessage(
        Strings.ConfirmClearSessionMessage,
        Strings.ConfirmClearSession,
        MessageBoxButton.YesNo,
        MessageBoxImage.Warning) == MessageBoxResult.Yes;
```

### 8. Aggiornamento File di Progetto

Aggiungere le risorse al file `.csproj`:

```xml
<ItemGroup>
  <EmbeddedResource Include="Resources\Strings.resx" />
  <EmbeddedResource Include="Resources\Strings.it.resx" />
</ItemGroup>
```

---

## Testing

### Test Manuali
1. Avviare l'applicazione con cultura italiana
2. Verificare che tutte le stringhe siano tradotte
3. Testare i dialoghi di conferma

### Test Automatici
Aggiungere test per verificare:
- Il localizer restituisce stringhe corrette
- Le risorse vengono caricate correttamente
- La cultura corrente viene riconosciuta

---

## Considerazioni di Progetto

### Compatibilità
- Il progetto usa .NET 8 con WPF
- richiede `UseWPF=true` nel file csproj
- Le risorse .resx sono supportate nativamente

### Struttura Esistente
- Il progetto usa il pattern MVVM
- I ViewModel estendono `ObservableObject`
- IConverter esistono già per formattazione

### Possibili Miglioramenti Futuri
1. Aggiungere supporto per più lingue (inglese, tedesco, francese)
2. Utilizzare .NET ResourceManager osterrazione
3. Aggiungere hot-reload per le stringhe durante sviluppo

---

## Timeline

| Fase | Attività | Durata Stimata |
|------|----------|----------------|
| 1 | Creazione struttura risorse | 1 ora |
| 2 | Definizione stringhe italiane | 2 ore |
| 3 | Implementazione localizer | 3 ore |
| 4 | Aggiornamento codice XAML | 2 ore |
| 5 | Aggiornamento ViewModel | 2 ore |
| 6 | Aggiornamento servizi | 1 ora |
| 7 | Configurazione progetto | 30 minuti |
| 8 | Testing e verifica | 2 ore |
| **Totale** | | **13.5 ore** |

---

## Allegati

- [Riferimento] Documentazione Microsoft i18n WPF
- [Riferimento] Best practices .NET Resource files