# Cherrug串口监控 0.1.5 Nota di Rilascio

[简体中文](RELEASE_NOTES_0.1.5.zh-CN.md) | [English](RELEASE_NOTES_0.1.5.en.md) | [中文简体](RELEASE_NOTES_0.1.5.md)

0.1.5 è un aggiornamento di manutenzione e integrità, focalizzato sulla coerenza della versione e sull'ottimizzazione dei test; non è una versione con nuove capacità di acquisizione, funzionalità dell'interfaccia o funzionalità AI.

## Cambiamenti in questa versione

- Il file di licenza MIT nella radice [**MIT License**](../LICENSE) è il testo di licenza canonico. Persone e aziende possono usarlo gratuitamente, sono ammessi uso commerciale e profitto, modifiche, fusioni, pubblicazioni, ridistribuzione, sublicenza e vendita di copie; quando si copia o distribuisce questo software o parti sostanziali, si deve mantenere il dichiarazione di copyright `Copyright (c) 2026 qingningmneg` e la dichiarazione di licenza MIT.
- La directory di installazione include `docs\LICENSE.txt`. Il pacchetto include anche le traduzioni in cinese semplificato di Inno Setup di terze parti; le traduzioni di terze parti solo aiutano a comprendere, non sostituiscono i termini di licenza ufficiali.
- Il Release pubblico include una licenza indipendente `LICENSE.txt` come sesto file pubblico.
- README, Installazione, Costruzione, Sicurezza, Documentazione e Istruzioni sono state synchronize come contenuto cinese-inglese equivalente.
- Versione prodotto, versione file Windows, installer, installazione, disinstallazione, compiler e verificatori di costruzione sono allineati alla versione prodotto `0.1.5`; la versione file Windows è sincronizzata a `0.1.5.0`.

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

0.1.5 utilizza ancora certificati di test locali, non firme Microsoft WHQL, Attestation o firme di produzione. I file di rilascio non hanno una catena di fiducia di produzione Microsoft né un timestamp pubblico RFC 3161; la firma di test locale non sostituisce le firme di rilascio ufficiali.

L'installer verifica il carico, i certificati e gli hash, importa il certificato pubblico con accordo chiaro e abilita `TESTSIGNING` quando necessario. Cambiamenti di policy e il caricamento di filtri di Port potrebbero richiedere riavvio. Il software non chiude l'avvio sicuro; quando Secure Boot è abilitato o le policy aziendali disabilitano `TESTSIGNING`, l'installazione si ferma.

0.1.5 non esegue sovrascrittura in-place su installazioni esistenti nuove, né sovrascrivere direttamente servizi, driver o registri di installazione protetti in esecuzione.

## Limiti funzionali

- Monitoraggio passivo e solo lettura: l'applicazione desktop e il client AI non aprono la porta COM monitorata, il driver di filtro kernel copia solo letture, scritture e eventi di controllo supportati già avvenuti.
- Il software non fornisce capacità di invio attivo, iniezione, modifica, interruzione o replay di dati di porta seriale.
- CLI e MCP funzionano solo attraverso interfacce locali protette, lettura paginata di eventi di acquisizione persistente; non ascoltano HTTP/TCP né forniscono accesso a file arbitrario.

## Limiti delle prova di conformità

0.1.5 prosegue la linea storica, senza aggiungere la prova fisica di dispositivi di porta seriale né la prova end-to-end del driver Windows Server. Gli ambienti pertinenti devono seguire la documentazione della linea storica per la verifica.

## Aggiornamento e disinstallazione

Durante gli aggiornamenti, fermare prima il monitoraggio e esportare o eseguire il backup di eventuali dati da conservare, quindi eseguire la disinstallazione completa con il vecchio programma di disinstallazione; riavviare e attendere il completamento della pulizia, quindi installare 0.1.5. Non effettuare sovrascritture in-place della vecchia versione.

La disinstallazione completa cancellerà permanentemente sessioni, esportazioni, impostazioni, log, cache e stato AI, nonché servizi, driver, filtri, certificati e file di programma di questo software. I dati che devono essere conservati devono essere copiati fuori dalla directory di gestione del software prima dell'installazione.