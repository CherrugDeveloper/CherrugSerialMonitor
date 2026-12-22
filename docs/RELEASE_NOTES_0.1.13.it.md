# Note di rilascio Cherrug Serial Monitor 0.1.13

[简体中文](RELEASE_NOTES_0.1.13.zh-CN.md) | [English](RELEASE_NOTES_0.1.13.en.md) | [Italiano](RELEASE_NOTES_0.1.13.it.md) | [中文简体](RELEASE_NOTES_0.1.13.md)

0.1.13 è una versione di manutenzione che risolve i fallimenti dei test Pester legati alle funzioni di monitoraggio della proprietà.

## Modifiche

### Fixed
- Esportata `New-CherrugSerialMonitorWindowsOwnershipProbeCapability` in `scripts/CherrugSerialMonitor.InstallHelpers.psm1` per risolvere `CommandNotFoundException` durante i test Pester.
- Aggiunta la funzione wrapper mancante `Invoke-CherrugSerialMonitorWindowsProfilePathExpansionProbe` in `scripts/CherrugSerialMonitor.InstallHelpers.psm1` per garantire la corretta convenzione di denominazione e la compatibilità dei test.

### Changed
- Aggiornati i riferimenti di versione da 0.1.12 a 0.1.13 in tutti i file `.csproj` e negli script di build/installazione.

## File di rilascio

Sei file caricabili pubblicamente:

1. `CherrugSerialMonitor-Setup-x64.exe`
2. `Cherrug串口监控-完整操作手册-zh-CN.pdf`
3. `RELEASE-NOTES.md`
4. `BUILD-INFO.json`
5. `LICENSE.txt`
6. `SHA256SUMS.txt`

SHA256SUMS.txt copre gli altri cinque asset. Dopo il download, verificare rispetto all'elenco della stessa versione prima di eseguire Setup.

## Installazione e Sicurezza

0.1.13 utilizza ancora certificati di test locali senza firme Microsoft WHQL, Attestation o di produzione. I file di rilascio mancano della catena di fiducia di produzione Microsoft e dei timestamp pubblici RFC 3161; la firma di test locale non è un sostituto per la firma di rilascio di produzione.

Il programma di installazione verifica il carico utile, i certificati e gli hash, e potrebbe abilitare `TESTSIGNING` dopo l'importazione del certificato pubblico. Le modifiche ai criteri di sistema e il caricamento dei filtri di classe porta potrebbero richiedere un riavvio. Il software non disabilita Secure Boot; l'installazione si interromperà quando Secure Boot è abilitato o le politiche aziendali proibiscono `TESTSIGNING`.

0.1.13 non eseguirà aggiornamenti in-place di installazioni moderne esistenti. Non sovrascrivere direttamente servizi in esecuzione, driver caricati o record di installazione protetti.

## Confini Funzionali

- Il monitoraggio è passivo e in sola lettura: l'applicazione desktop e il client AI non aprono le porte seriali monitorate; il driver di filtro del kernel duplica solo gli eventi di lettura, scrittura e controllo supportati che si sono già verificati.
- Il software non fornisce invio attivo, iniezione, modifica, blocco o riproduzione di dati seriali.
- CLI e MCP funzionano solo attraverso interfacce locali protette e persistono gli eventi di acquisizione tramite lettura paginata. Non ascoltano su HTTP/TCP né forniscono accesso arbitrario ai file.

## Confini delle Prove di Verifica

0.1.13 continua la linea di base storica, aggiungendo l'accettazione di nuovi dispositivi seriali fisici o l'accettazione end-to-end del driver del kernel di Windows Server. Gli ambienti critici devono comunque seguire la documentazione della linea di base storica per la verifica.

## Aggiornamenti e Disinstallazione

Per aggiornare da una versione precedente, interrompere prima il monitor, esportare o eseguire il backup dei dati che è necessario conservare, quindi eseguire una disinstallazione completa utilizzando il programma di disinstallazione della vecchia versione. Attendere il completamento della pulizia dopo il riavvio, quindi installare 0.1.13. Non eseguire sovrascritture in-place di vecchie versioni.

Una disinstallazione completa elimina permanentemente le sessioni, le esportazioni, le impostazioni, i log, la cache e lo stato AI del software, nonché i servizi, i driver, i filtri, i certificati e i file di programma di proprietà del software. Per prima cosa, copiare i dati da conservare al di fuori della directory di gestione del software.

[MIT LICENSE](../LICENSE)
