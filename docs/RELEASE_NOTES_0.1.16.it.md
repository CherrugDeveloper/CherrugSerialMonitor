# Cherrug Monitor Serial 0.1.16 Note di rilascio

[简体中文](RELEASE_NOTES_0.1.16.zh-CN.md) | [English](RELEASE_NOTES_0.1.16.en.md) | [Italiano](RELEASE_NOTES_0.1.16.it.md) | [中文简体](RELEASE_NOTES_0.1.16.md)

0.1.16 è un rilascio di manutenzione mirato all'adattamento all'ambiente di test Pester 6.3.0 e al miglioramento della coerenza delle versioni.

## Modifiche

### Fixed
- Risolti problemi di `RuntimeException` nei test di sicurezza dell'installazione causati dallo scoping delle variabili in Pester 6.3.0.
- Risolte le discrepanze nelle aspettative di versione nell'ambiente di test sui runner Windows (0.1.15 vs 0.1.16).

### Changed
- Aggiornati i riferimenti di versione da 0.1.15 a 0.1.16 in tutti i file del progetto, script di build e documentazione.

## File di Rilascio

Sei file caricabili pubblicamente:

1. `CherrugSerialMonitor-Setup-x64.exe`
2. `Cherrug串口监控-完整操作手册-zh-CN.pdf`
3. `RELEASE-NOTES.md`
4. `BUILD-INFO.json`
5. `LICENSE.txt`
6. `SHA256SUMS.txt`

SHA256SUMS.txt copre gli altri cinque asset. Dopo il download, verificare rispetto all'elenco della stessa versione prima di eseguire l'installazione.

## Installazione e Sicurezza

0.1.16 utilizza ancora certificati di test locali senza Microsoft WHQL, Attestazione o firme di produzione. I file di rilascio mancano della catena di fiducia di produzione Microsoft e dei timestamp pubblici RFC 3161; la firma di test locale non è un sostituto per la firma di rilascio di produzione.

Il programma di installazione verifica il carico utile, i certificati e gli hash, e potrebbe abilitare `TESTSIGNING` dopo l'importazione del certificato pubblico. Le modifiche ai criteri di sistema e il caricamento di filtri di classe porta potrebbero richiedere un riavvio. Il software non disabilita il Secure Boot; l'installazione si interromperà quando il Secure Boot è abilitato o i criteri organizzativi vietano `TESTSIGNING`.

0.1.16 non eseguirà aggiornamenti in-place di installazioni moderne esistenti. Non sovrascrivere direttamente servizi in esecuzione, driver caricati o record di installazione protetti.

## Limiti Funzionali

- Il monitoraggio è passivo e di sola lettura: l'applicazione desktop e il client AI non aprono le porte seriali monitorate; il driver filtro del kernel duplica solo eventi di lettura, scrittura e controllo supportati che si sono già verificati.
- Il software non fornisce invio attivo, iniezione, modifica, blocco o riproduzione seriale dei dati.
- CLI e MCP funzionano solo attraverso interfacce locali protette e persistono gli eventi catturati tramite lettura impaginata. Non ascoltano su HTTP/TCP o forniscono accesso arbitrario ai file.

## Limiti dell'Evidenza di Verifica

0.1.16 continua la baseline storica, aggiungendo l'accettazione di nuovi dispositivi seriali fisici o l'accettazione end-to-end del driver del kernel di Windows Server. Gli ambienti critici devono comunque seguire la documentazione della baseline storica per la verifica.

## Aggiornamenti e Disinstallazione

Per aggiornare da una versione precedente, prima interrompere il monitor, esportare o eseguire il backup dei dati da conservare, quindi eseguire una disinstallazione completa utilizzando il disinstallatore della vecchia versione. Attendere il completamento della pulizia dopo il riavvio, quindi installare 0.1.16. Non eseguire sovrascritture in-place di vecchie versioni.

Una disinstallazione completa elimina permanentemente sessioni, esportazioni, impostazioni, log, cache e stato AI del software, nonché servizi, driver, filtri, certificati e file di programma di proprietà del software. Prima, copiare i dati da conservare al di fuori della directory di gestione del software.

[MIT LICENSE](../LICENSE)