# AGENTS.md

Questo file fornisce indicazioni agli agenti quando si lavora con il codice in questo repository.

## Dettagli Non-Ovvios Specifici al Progetto

**Piattaforma**: Progetto C# .NET 10.0 Windows-only con componente driver kernel. L'esecuzione dei test su Linux fallirà per i test Service (PlatformNotSupportedException) e i test App (WindowsDesktop.App framework non disponibile).

**Sicurezza SQLite**: `SQLitePCLRaw.bundle_e_sqlite3` versione **3.0.5+** è richiesta per evitare la CVE-2025-6965 (GHSA-2m69-gcr7-jv3q). Microsoft.Data.Sqlite 10.x utilizza il bundle vulnerabile 2.1.11 transitivamente; aggiornare a 11.x per versioni sicure.

**Build Driver**: Richiedono Windows Driver Kit (WDK) - vedi `scripts/Build-Driver.ps1`.

**Versioning Pacchetto**: La versione è memorizzata nei file `.csproj` (es. `<Version>0.1.10</Version>`), non in `package.json`.
- La stringa di versione richiede tre segmenti per `<Version>` e `<InformationalVersion>` (es. `0.1.10`), ma **quattro segmenti** per `<FileVersion>` (es. `0.1.10.0`) per le versioni file Windows.

**Formato ProductMarker**: In `src/CherrugMonitor.UninstallHelper/Manifest/UninstallWorkBuilder.cs`, il ProductMarker deve usare il formato `CherrugMonitor:0.X.Y.Z` (es. `CherrugMonitor:0.1.10.0`) con **quattro segmenti di versione** per corrispondere ai file .csproj. Il pattern di validazione Regex `^CherrugMonitor:[0-9]+\.[0-9]+\.[0-9]+(?:[-+][A-Za-z0-9.-]+)?$` richiede almeno tre gruppi numerici, quindi il ProductMarker deve essere nel formato `CherrugMonitor:0.1.10.0` (quattro segmenti, con il quarto segmento opzionale per la compatibilità con la regex).

**Pattern Pulizia Test SQLite**: I test che creano database SQLite devono usare un modello robusto `SafeDeleteDirectory` (5 retry con sleep 50ms-100ms e `SqliteConnection.ClearAllPools()`) per evitare `IOException` dovuti a lock file durante l'esecuzione parallela dei test. `CherrugMonitor.Service.Tests` usa `TestHelpers.SafeDeleteDirectory` o `TestHelpers.SafeDeleteDirectoryWithGC`; `CherrugMonitor.Core.Tests` usa implementazioni locali dello stesso pattern per evitare dipendenze cross-project.

**Compatibilità Pester Versione (PowerShell 5.1 / Pester 3.4.0)**:
- Il parametro `-Output` NON esiste
- Usare `-OutputFormat LegacyNUnitXml` o `-OutputFormat NUnitXml` per output JUnit XML
- Per output plain, eseguire i test senza parametro di formato output
- Il test `Test-PackagedMarkdownLinks` in Package.Tests.ps1 copia documenti usando una lista locale che deve essere sincronizzata con `$publicDocumentNames` in Build-All.ps1 - nuovi documenti bilingue aggiunti allo script di build richiedono aggiornamenti corrispondenti nei test.

## Comandi di Testing

- **PowerShell 5.1 con Pester 3.4.0 (Windows)**: `Invoke-Pester -Path .\tests\powershell` o `Invoke-Pester -Path .\tests\powershell -OutputFormat LegacyNUnitXml`
- **PowerShell 7+ con Pester 5+**: `Invoke-Pester -Path .\tests\powershell -Output Detailed`
- **Build Installer**: `.\scripts\Build-Installer.ps1 -Configuration Release`
- **Full Build**: `.\scripts\Build-All.ps1`

## Sincronizzazione Documenti Critica

Quando si aggiungono file di documentazione bilingue (BUILD.it.md, SECURITY.it.md, SECURITY.zh-CN.md, ecc.):
1. Aggiornare `$publicDocumentNames` in `scripts/Build-All.ps1`
2. Aggiornare l'elenco dei documenti in `tests/powershell/Package.Tests.ps1` (due location)
3. Aggiornare il loop `Convert-LemonPackagedRepositoryLicenseLink` se il file contiene link `../LICENSE`