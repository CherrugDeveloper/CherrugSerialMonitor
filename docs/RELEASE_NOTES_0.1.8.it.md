# Cherrug串口监控 0.1.8 Nota di Rilascio

[简体中文](RELEASE_NOTES_0.1.8.zh-CN.md) | [English](RELEASE_NOTES_0.1.8.en.md)

0.1.8 è un aggiornamento di manutenzione e integrità, focalizzato sulla standardizzazione del nome del prodotto "Cherrug Serial Monitor" e sull'allineamento delle versioni.

## Cambiamenti in questa versione

- Corretto il nome del file di configurazione dell'installer Inno Setup.
- Aggiornata la versione di tutti i progetti alla 0.1.8.
- Corretto il `ProductMarker` in `UninstallWorkBuilder.cs` per aderire al formato richiesto `CommMonitor:0.X.Y`.
- Aggiornata la documentazione e i riferimenti al brand per garantire coerenza con "Cherrug Serial Monitor".

## File di rilascio

Solo sei file che possono essere caricati pubblicamente:

1. `CherrugSerialMonitor-Setup-x64.exe`
2. `CherrugSerialMonitor-User-Manual-zh-CN.pdf`
3. `RELEASE-NOTES.md`
4. `BUILD-INFO.json`
5. `LICENSE.txt`
6. `SHA256SUMS.txt`

SHA256SUMS.txt copre gli altri cinque asset. Dopo il download, verificare la lista della stessa versione prima di eseguire l'installer.

## Installazione e sicurezza

0.1.8 utilizza ancora certificati di test locali, non firme Microsoft WHQL, Attestation o firme di produzione. I file di rilascio non hanno una catena di fiducia di produzione Microsoft né un timestamp pubblico RFC 3161; la firma di test locale non sostituisce le firme di rilascio ufficiali.

L'installer verifica il carico, i certificati e gli hash, importa il certificato pubblico con accordo chiaro e abilita `TESTSIGNING` quando necessario. Cambiamenti di policy e il caricamento di filtri di Port potrebbero richiedere riavvio. Il software non chiude l'avvio sicuro; quando Secure Boot è abilitato o le policy aziendali disabilitano `TESTSIGNING`, l'installazione si ferma.

0.1.8 non esegue sovrascrittura in-place su installazioni esistenti nuove, né sovrascrivere direttamente servizi, driver o registri di installazione protetti in esecuzione.

## Limiti funzionali

- Monitoraggio passivo e solo lettura: l'applicazione desktop e il client AI non aprono la porta COM monitorata, il driver di filtro kernel copia solo letture, scritture e eventi di controllo supportati già avvenuti.
- Il software non fornisce capacità di invio attivo, iniezione, modifica, interruzione o replay di dati di porta seriale.
- CLI e MCP funzionano solo attraverso interfacce locali protette, lettura paginata di eventi di acquisizione persistente; non ascoltano HTTP/TCP né forniscono accesso a file arbitrario.

## Limiti delle prova di conformità

0.1.8 prosegue la linea storica, senza aggiungere la prova fisica di dispositivi di porta seriale né la prova end-to-end del driver Windows Server. Gli ambienti pertinenti devono seguire la documentazione della linea storica per la verifica.

## Aggiornamento e disinstallazione

Durante gli aggiornamenti, fermare prima il monitoraggio e esportare o eseguire il backup di eventuali dati da conservare, quindi eseguire la disinstallazione completa con il vecchio programma di disinstallazione; riavviare e attendere il completamento della pulizia, quindi installare 0.1.8. Non effettuare sovrascritture in-place della vecchia versione.

La disinstallazione completa cancellerà permanentemente sessioni, esportazioni, impostazioni, log, cache e stato AI, nonché servizi, driver, filtri, certificati e file di programma di questo software. I dati che devono essere conservati devono essere copiati fuori dalla directory di gestione del software prima dell'installazione.
