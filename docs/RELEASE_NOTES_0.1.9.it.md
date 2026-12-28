# Cherrug Serial Monitor 0.1.9 Note di Rilascio

[简体中文](RELEASE_NOTES_0.1.9.zh-CN.md) | [English](RELEASE_NOTES_0.1.9.en.md) | [中文简体](RELEASE_NOTES_0.1.9.md)

La versione 0.1.9 è un piccolo aggiornamento della versione focalizzato sull'ottimizzazione della diagnostica dei test e sulla manutenibilità del codice.

## Cosa è Cambiato

### Fixed
- Refactoring della diagnostica dei test hard link e della verifica dei percorsi in `tests/CommMonitor.Service.Tests/Ipc/ServiceStorageSecurityTests.cs`

### Changed
- Migliorata la denominazione delle variabili per maggiore chiarezza nei test: suddivisione di `outsideFile` in `outsideDir` e `outsideFile`
- Aggiornato il helper `CreateHardLink` per catturare e segnalare esplicitamente i codici di errore Windows per una migliore diagnosi
- Corretta la verifica del percorso della sessione nel test hard link per utilizzare effettivamente `linkedPath` invece di `capture.db` hardcoded

## File di Rilascio

I seguenti sei file sono caricabili pubblicamente:

1. `CherrugSerialMonitor-Setup-x64.exe`
2. `Cherrug串口监控-完整操作手册-zh-CN.pdf`
3. `RELEASE-NOTES.md`
4. `BUILD-INFO.json`
5. `LICENSE.txt`
6. `SHA256SUMS.txt`

Il file SHA256SUMS.txt copre gli altri cinque asset oltre al manifesto stesso. Verificare il manifesto della stessa versione prima di eseguire Setup.

## Installazione e Sicurezza

La versione 0.1.9 utilizza ancora un certificato di test locale, non WHQL Microsoft, Attestation o firma di produzione. I file di rilascio non hanno una catena di fiducia Microsoft per la produzione e nessun timestamp pubblico RFC 3161; la firma di test locale non è un sostituto per la firma del rilascio di produzione.

Setup verifica il payload, il certificato e gli hash, importa il certificato pubblico dopo un consenso esplicito e abilita `TESTSIGNING` quando necessario. Modifiche alla policy del sistema e al caricamento del filtro di classi Ports potrebbero richiedere un riavvio. Il software non disabilita Secure Boot; l'installazione si interrompe quando Secure Boot è abilitato o la policy aziendale vieta `TESTSIGNING`.

La versione 0.1.9 non esegue una sovrascrittura in loco di una installazione moderna esistente. Non sovrascrivere direttamente un servizio in esecuzione, un driver caricato o un record di installazione protetto.

## Limiti Funzionali

- Il monitoraggio è passivo e solo lettura: l'applicazione desktop e il client AI non aprono la porta COM monitorata, e il driver filtro kernel copia solo letture, scritture e eventi di controllo supportati che sono già avvenuti.
- Il software non fornisce invio attivo, iniezione, modifica, blocco o replay di dati seriali.
- CLI e MCP lavorano solo attraverso interfacce locali protette e leggono gli eventi di acquisizione persistiti tramite paginazione. Non ascoltano su HTTP/TCP né forniscono accesso a file arbitrario.

## Limite Evidente

La versione 0.1.9 prosegue con la linea storica senza aggiungere nuovi accettamenti di dispositivo seriale fisico o accettazione end-to-end del driver kernel Windows Server. Gli ambienti importanti devono ancora seguire la documentazione della linea storica per la validazione.

## Aggiornamento e Disinstallazione

Per aggiornare da una versione precedente, arrestare il monitoraggio e esportare o eseguire il backup dei dati che devono essere conservati, quindi eseguire una disinstallazione completa con lo strumento di disinstallazione della vecchia versione. Riavviare quando richiesto e attendere il completamento della pulizia prima di installare 0.1.9. Non eseguire la sovrascrittura in loco della vecchia versione.

La disinstallazione completa elimina permanentemente le sessioni, le esportazioni, le impostazioni, i log, la cache e lo stato AI di questo software, insieme ai servizi, driver, filtri, certificati e file di programma posseduti dal software. Prima copiare qualsiasi dato che deve essere conservato al di fuori delle directory gestite dal software.

[MIT LICENSE](../LICENSE)