# Note di Sicurezza di Cherrug Serial Monitor

[Italiano](SECURITY.it.md) | [English](SECURITY.en.md) | [简体中文](SECURITY.zh-CN.md)

## Design e Confini

Le funzionalità di monitoraggio del software sono di sola lettura: non invia, non inietta, non modifica, non blocca e non riproduce dati seriali. L'applicazione desktop e il client AI non aprono direttamente le porte COM monitorate; il driver filtrante a livello kernel si posiziona nello stack di dispositivi di classe Ports e copia gli eventi di lettura, scrittura e controllo già completati.

Il fatto che il software "non occupi la porta COM" non implica che non vi siano driver di sistema coinvolti. Ogni driver filtrante a livello kernel deve essere verificato in un ambiente ripristnabile; per dispositivi critici per l'attività, è necessario conservare log del software originale e pianificare una strategia di ripristino in caso di disinstallazione.

## Firma di Test Locale

0.1.17 使用本地测试证书

La versione 0.1.17 utilizza un certificato di test locale, non una firma WHQL/Attestation/Produzione Microsoft:

- Il pacchetto di installazione trasporta solo la chiave pubblica `.cer`, non la chiave privata.
- La chiave privata del certificato di test della macchina di compilazione è contrassegnata come non esportabile.
- L'installer verifica le impronte digitali SYS, CAT, EXE, CER e l'hash SHA-256 del payload prima di modificare il sistema.
- L'installer importa il certificato preciso in `LocalMachine Root` e `TrustedPublisher`.
- La disinstallazione rimuove solo le voci del certificato effettivamente possedute e registrate durante l'installazione corrente.
- L'installazione può abilitare `TESTSIGNING`; la disinstallazione ripristora la disabilitazione solo se l'installazione l'ha effettivamente modificata.

L'installazione si interrompe se l'Avvio Sicuro (Secure Boot) è abilitato. Il software non disattiva l'Avvio Sicuro, non modifica BitLocker e non aggira l'integrità del codice.

Il file di rilascio 0.1.15 non possiede una catena di fiducia Microsoft né un timestamp pubblico RFC 3161. Al primo avvio dell'installer, il certificato di test non è ancora stato importato, quindi Windows potrebbe mostrare SmartScreen o "Autore Sconosciuto"; la firma di test locale non sostituisce una firma di rilascio ufficiale. Dopo il download, verificare il file con `SHA256SUMS.txt` presente nella Release; le impronte digitali del certificato corrispondono a quelle contenute nel file `BUILD-INFO.json` della stessa compilazione.

## File ad Alta Priorità

Il servizio viene eseguito come `LocalSystem`, pertanto il servizio, il driver, l'assistente alla disinstallazione e lo stato dell'installazione risiedono in directory non scrivibili dall'utente comune. L'installazione/disinstallazione rifiuta:

- Punti di rianalisi, collegamenti simbolici o escape di percorso.
- Directory non attendibili o scrivibili dall'utente comune.
- Hash, dimensioni, percorsi o marcatori di prodotto dei file incoerenti con la registrazione.
- Servizi, pacchetti driver, certificati e collegamenti con identità ambigua.
- Transazioni tra volumi non supportati o directory radice non sicure.

Lo stato di installazione utilizza chiavi protette con verifica dell'integrità HMAC; la directory radice critica registra anche l'identità fisica dei file. La disinstallazione esegue la pulizia in base alla proprietà precisa e non elimina i file per nome con caratteri jolly.

## Interfaccia AI

L'interfaccia AI non ascolta su HTTP/TCP, ma utilizza solo Named Pipes locali. Il servizio verifica il SID di Windows, il LUID di accesso, il percorso dell'immagine del client e l'hash SHA-256. La richiesta iniziale ha un timeout; se l'identità non corrisponde, la connessione viene chiusa prima di leggere la richiesta, per evitare che connessioni non autorizzate o inattive esauriscano le istanze della pipe.

Le chiavi di affitto (lease key) dell'AI sono protette dal DPAPI dell'utente corrente. I valori di ritorno di MCP/CLI non espongono la chiave di affitto. L'interfaccia non fornisce operazioni di percorso arbitrario, invio, iniezione, eliminazione, svuotamento o sovrascrittura.

## Dati

Sessioni, esportazioni, log e stato dell'installazione sono salvati localmente. Il software non carica autonomamente dati. Prima di segnalare problemi pubblicamente, verificare se il carico della porta seriale contiene chiavi, identificativi di dispositivi, account, token, informazioni sul cliente o contenuti del firmware.

La disinstallazione completa elimina per default tutti i dati del software. I dati che devono essere conservuti devono essere copiati al di fuori della directory di gestione del software prima della disinstallazione.

## Prove di Integrità

Il buffer circolare del kernel, la persistenza del servizio e la visualizzazione del client hanno limiti di capacità. Un'analisi rigorosa non può limitarsi alla visualizzazione sullo schermo:

- Controllare troncamenti, perdite del driver, perdite del servizio e lacune nella numerazione.
- L'AI verifica per ogni pagina `completeForReturnedRange` e `continuityProven`.
- Conservare log indipendenti del mittente/ricevente, conteggi degli eventi e hash SHA-256 dei file.
- Non considerare l'anteprima del testo come prova dei byte originali.

## Segnalazione di Problemi di Sicurezza

Creare una riproduzione minima che non contenga dati seriali sensibili, specificando la build di Windows, l'hardware, il metodo di installazione, la cronologia precisa e il `correlationId` pertinente. Quando si tratta di percorsi ad alto privilegio potenzialmente sfruttabili, firme, identità della pipe o problemi di proprietà della disinstallazione, non divulgare prematuramente i dati di sessione o i dettagli dell'attacco; inviare un rapporto privato in **Security → Report to vulnerability** nel repository GitHub.