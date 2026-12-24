# Piano di Analisi e Risoluzione Test Falliti

## Stato attuale
- Build C#: 625 test riusciti
- Test PowerShell: 200 riusciti, 74 falliti

## Categorie di errori identificate

### 1. Variabili non inizializzate
File: `tests/powershell/*.Tests.ps1`
Errori:
- `$script:releaseScriptPath` non impostata
- `$modulePath` non impostata  
- `$chineseLanguagePath` non impostata
- `$script:repoRoot` non impostata
- `$script:buildInstallerPath` non impostata
- `$script:innoPath` non impostata

### 2. ProfileList Windows utente di test
File: `tests/powershell/InstallerTransaction.Tests.ps1`, `tests/powershell/ResidualVerification.Tests.ps1`
Errori:
- `ProfileList must contain exactly one record for 'S-1-5-21-111-222-333-1001'`
- Problemi con creazione binding utente autorizzato

### 3. Contratti di formato output
File: `tests/powershell/ResidualVerification.Tests.ps1`
Errori:
- Atteso: `user-service|upper-filter|app-root|control-pipe|coexistence-baseline`
- Ottenuto: `user-service|app-root|control-pipe|coexistence-baseline`

### 4. Test Bilingual Docs
File: `tests/powershell/BilingualDocs.Tests.ps1`
Errori:
- `DirectoryNotFoundException` - percorso temp non creato correttamente
- `Get-RepositoryDocumentLines` e `Get-RepositoryDocumentText` con Path null

### 5. License Tests
File: `tests/powershell/License.Tests.ps1`
Errori:
- Problemi con percorso file LICENSE
- Verifiche su variabili d'ambiente non settate

## Prossimi passi

1. [ ] Esaminare la struttura dei file di test PowerShell
2. [ ] Analizzare il modulo di supporto `BilingualDocsModule.psm1`
3. [ ] Verificare `InstallHelpers.psm1` per la logica utente/profilo
4. [ ] Controllare `CherrugPlatform.psm1` per percorso moduli
5. [ ] Indagare sui test di contract per formattazione stringhe
6. [ ] Proporre correzioni specifiche per ogni categoria