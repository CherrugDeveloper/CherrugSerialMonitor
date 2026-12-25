# Istruzioni di Build di Cherrug Serial Monitor

[Italiano](BUILD.it.md) | [English](BUILD.en.md) | [简体中文](BUILD.zh-CN.md)

Questo documento è destinato agli sviluppatori che necessitano di compilare, testare e generare il pacchetto di installazione dai sorgenti. Gli utenti normali dovrebbero scaricare direttamente l'installer dalla pagina delle Releases.

*Nota: La generazione del pacchetto di installazione (`.exe`) richiede un ambiente Windows.*

## Policy di Esecuzione PowerShell

Se ricevi l'errore **"Script execution is disabled on this system"** quando esegui gli script PowerShell, utilizza il flag `-ExecutionPolicy Bypass` come mostrato negli esempi di questo documento, oppure configura la policy permanentemente:

```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

## Requisiti della Macchina di Sviluppo

- Windows x64
- Visual Studio 2022
- Strumenti C++ MSVC x64
- Componente Visual Studio WDK e WDK 10.0.26100
- Librerie Spectre-mitigated per il toolset corrispondente
- .NET SDK 10.0.115+ (o 11.0+) come specificato in `global.json`
- PowerShell 5.1 o superiore
- Pester 4.10.1
- Inno Setup 6.7.3 ufficiale

Installazione di Inno Setup:

```powershell
winget install --id JRSoftware.InnoSetup --version 6.7.3 --exact
```

## Eseguire Solo i Test Gestiti

```powershell
dotnet restore .\CherrugSerialMonitor.sln
dotnet test .\CherrugSerialMonitor.sln --configuration Release --no-restore --nologo
```

## Eseguire i Test di Sicurezza dell'Installazione

```powershell
Import-Module Pester
Invoke-Pester -Path .\tests\powershell -Output Detailed
```

## Costruire il Payload Completo

Build di sviluppo non firmata:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass `
  -File .\scripts\Build-All.ps1 `
  -Configuration Release -Version 0.1.15
```

Generare un payload per un installer firmato localmente per test:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass `
  -File .\scripts\Build-All.ps1 `
  -Configuration Release `
  -TestSignDriver -Version 0.1.15
```

Questo comando:

- Ripristina le dipendenze ed esegue tutti i test gestiti
- Esegue tutti i test di sicurezza di installazione/disinstallazione Pester
- Pubblica l'applicazione desktop self-contained x64, il servizio, il client AI e l'helper di disinstallazione
- Compila il driver KMDF x64 in Release ed esegue l'analisi del codice
- Genera il CAT e crea o riutilizza un certificato di firma di test non esportabile per l'utente corrente
- Firma localmente per test il driver, il catalogo, l'applicazione desktop, il servizio, il client AI e l'helper di disinstallazione
- Assembla `artifacts\phase1`
- Genera un `SHA256SUMS.txt` rigoroso

## Generare l'Installer Grafico a File Singolo

### Parametri disponibili

Lo script `Build-Installer.ps1` accetta i seguenti parametri:

| Parametro | Tipo | Valori | Default | Note |
|-----------|------|--------|---------|------|
| `Configuration` | Stringa | `Debug`, `Release` | `Release` | Tipo di build |
| `SkipPayloadBuild` | Switch | — | `false` | Salta la costruzione del payload |
| `SkipSigning` | Switch | — | `false` | Genera l'installer non firmato (solo debug) |
| `TimestampUrl` | Stringa | URL HTTPS RFC 3161 | Nessuno | Per timestamp di firma pubblico |

> **Nota importante**: Questo script **non richiede** il parametro `-Version`. Il valore della versione è internamente hardcoded a `0.1.15` per corrispondere al progetto principale. Alcune guide precedenti potrebbero mostrare `-Version 0.1.15` come esempio errato.

### Generazione dell'installer

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass `
  -File .\scripts\Build-Installer.ps1 `
  -Configuration Release
```

Per impostazione predefinita, questo richiama prima la build completa del payload. Se hai già un payload verificato, puoi usare `-SkipPayloadBuild`. Usa `-SkipSigning` solo quando devi esplicitamente mantenere un installer non firmato per il debug.

La build di firma di test predefinita non richiede un timestamp pubblico. Passa `-TimestampUrl` solo quando hai un servizio HTTPS RFC 3161 disponibile ed è esplicitamente richiesto. I record di rilascio devono indicare accuratamente se i file portano effettivamente un timestamp; non descrivere una firma Authenticode ordinaria come una firma di produzione con timestamp pubblico.

### Importante: il parametro "Actor"

La funzione `Update-CherrugMonitorOwnershipManifestCas` nel modulo di installazione (`CherrugMonitor.InstallHelpers.psm1`) richiede un parametro `Actor` con valori consentiti `Task5` o `Helper`. **Tuttavia, questo parametro NON è usato da `Build-Installer.ps1`** né da nessuno degli script di build standard.

Se durante l'esecuzione di `Build-Installer.ps1` ricevi un prompt per il parametro `Actor`, indica che:

1. **Non stai eseguendo lo script corretto** - `Build-Installer.ps1` non chiama mai `Update-CherrugMonitorOwnershipManifestCas`
2. Potresti avere un modulo PowerShell precedente caricato globalmente
3. Potresti essere in un ambiente di test accidentale

**Risoluzione**: Prima di generare l'installer, assicurati che il modulo non sia caricato:
```powershell
Remove-Module CherrugMonitor.InstallHelpers -Force -ErrorAction SilentlyContinue
```

## Costruire il Manuale d'Uso

La directory `manual` del repository contiene già file DOCX e PDF ispezionati pagina per pagina. Una normale build da sorgente utilizza questi due file direttamente e non richiede l'installazione preventiva di Python o LibreOffice.

Rigenera il manuale solo quando modifichi lo script di generazione o il contenuto del manuale. Installa prima Python 3.12 e LibreOffice 26.2.4, quindi crea un ambiente isolato e installa le versioni bloccate:

```powershell
py -3.12 -m venv .\.venv-docs
& .\.venv-docs\Scripts\python.exe -m pip install `
  -r .\scripts\docs\requirements.txt
& .\.venv-docs\Scripts\python.exe `
  .\scripts\docs\build_cherrugmonitor_manual.py
```
## Controlli Finali

```powershell
git diff --check
dotnet test .\CherrugSerialMonitor.sln --configuration Release --no-restore --nologo
Invoke-Pester -Path .\tests\powershell -Output Detailed
```

## Gestire i File Temporanei

Se lo script di build segnala che l'albero sorgenti non è pulito (ad esempio, mostrando un avviso come `?? src/CherrugMonitor.App/CherrugMonitor.App_2pvalsym_wpftmp.csproj`), pulisci prima i file temporanei:

```powershell
# Pulisci i file di progetto WPF temporanei
Get-ChildItem -Path .\src -Recurse -Filter "*_wpftmp.csproj" -ErrorAction SilentlyContinue | Remove-Item -Force
Get-ChildItem -Path .\src -Recurse -Filter "*2pvalsym*" -ErrorAction SilentlyContinue | Remove-Item -Force
```

Questi file temporanei vengono generati da Visual Studio / il compilatore WPF durante le compilazioni e sono artefatti di build, non codice sorgente. Il file `.gitignore` è configurato per ignorare questi pattern, garantendo che l'installer possa essere compilato solo su un albero sorgenti pulito.

