# Guida Utente di Cherrug串口监控

[中文版](USER_GUIDE.md) | [English](USER_GUIDE.en.md)

## Quattro Cose da Ricordare all'Inizio

1. Il software monitora solo la comunicazione già avvenuta; non invia dati verso il dispositivo.
2. Dopo aver selezionato le porte, è necessario cliccare "Avvia".
3. Il software business deve leggere e scrivere nella stessa porta COM in seguito all'avvio.
4. Alla fine, prima cliccare "Ferma", quindi copiare, esportare o chiudere la finestra.

## Prima Volta

1. Avviare il software che utilizza la seriale, connettere il dispositivo come al solito.
2. Avviare Cherrug串口监控 (file eseguibile principale: `Cherrug.SerialMonitor.exe`).
3. Cliccare "Aggiorna porte". A sinistra verrà elencate le porte COM rilevate.
4. Selezionare una o più porte da monitorare.
5. Nella casella "Sessione" inserire un nome file, ad esempio `board-test.db`. Qui si inserisce solo il nome del file, non directory.
6. Cliccare "Avvia".
7. Tornare al software business per inviare, leggere, aggiornare o eseguire altre operazioni di comunicazione.
8. Verificare che l'elenco mostri gli eventi.

Monitorando più porte contemporaneamente, selezionare più porte e avviare. Il software non apre queste porte COM per conto suo quando monitora.

Se il computer non ha dispositivi seriale collegati, l'elenco vuoto dopo l'aggiornamento è normale. Il servizio in background deve rimanere attivo; la barra di stato può mostrare "Servizio connesso, driver temporanemente non disponibile, porte vuote"; dopo aver collegato un dispositivo, aggiornare nuovamente.

## Avvia, Pausa, Riavvia, Ferma e Pulisci

- **Avvia**: apre o continua la scrittura nella sessione specificata e inizia a ricevere le copie di acquisizione delle porte selezionate.
- **Pausa**: la comunicazione sulla porta seriale continua normalmente, ma durante la pausa non vengono registrati i log di acquisizione.
- **Riavvia**: riprende la registrazione della sessione corrente.
- **Ferma**: termina l'acquisizione corrente; i dati registrati e il contenuto dell'interfaccia vengono mantenuti.
- **Pulisci**: elimina permanentemente i registri nel database della sessioneassociata al servizio e pulisce l'interfaccia. L'operazione richiede ulteriore conferma.

"Pulisci" non è una semplice pulizia dello schermo. Per iniziare un nuovo log, prima fermare, usare un nuovo nome file di sessione, quindi riavviare.

Chiudere la finestra desktop non ferma automaticamente il monitoraggio. Seguire l'ordine "Ferma → Esporta/registra → Chiudi".

## Salvataggio Automatico Sessione

Cliccare "Avvia", gli eventi vengono scritti continuativamente nel database locale protetto, senza bisogno di premere "Salva". Il nome sessione predefinito è `capture.db`.

Riutilizzare lo stesso nome file di sessione continua a scrivere nel database. Modificare il nome della sessione durante l'esecuzione influisce solo sulla prossima avvio, non sposta l'acquisizione in corso in un nuovo file.

L'interfaccia desktop mostra principalmente gli eventi in tempo reale ricevuti connessi; per lettura automatica di sessioni storiche usare l'interfaccia AI/righe di comando. Per consegnare dati ad altri strumenti o persone, usare "Esporta".

## Tre Modalità di Visualizzazione

### Elenco

L'elenco è adatto per l'analisi riga per riga, contiene:

- Numero e tempo
- Processo che ha avviato l'operazione
- Porta COM
- Direzione/tipo Read, Write o Ioctl
- Codice operazione IOCTL e NTSTATUS
- Lunghezza completata e flag evento
- Dati HEX e anteprima testo

Tenere premuti `Ctrl` o `Shift` per selezionare più righe. Eventi selezionati in Elenco, Dump e Terminale si sincronizzano alla stessa evento sottostante.

### Dump

Dump mostra 16 byte per riga: offset a sinistra, HEX al centro, ASCII stampabile a destra. Adatto per verificare frame di protocollo, offset campi, bit di controllo e contenuto binario.

### Terminale

Il terminale mostra solo il contenuto di Read e Write, non mostra Ioctl di configurazione pura. Colori predefiniti: Read in blu, Write in rosso.

Codifiche disponibili:

- ANSI
- UTF-7
- UTF-8
- UTF-16LE
- UTF-16BE

Può mostrare/nascondere tempo, porta, direzione, passare a auto-riavvio e auto-scrolling. Cambiare la codifica influisce solo sui nuovi dati in arrivo, non riinterpreta il contenuto già mostrato.

## Ricerca

### Ricerca HEX

Nel tipo di ricerca selezionare "HEX", inserire i byte separati da spazi:

```text
01 03 00 FF
```

`??` rappresenta un byte qualsiasi:

```text
03 ?? FF
```

Non usare prefisso `0x`, né scrivere senza spazi `010300FF`. Cliccare "Precedente" o "Successivo" cerca ciclicamente dalla posizione corrente.

### Ricerca Testo

Con "Testo" selezionato, inserire testo normale. La ricerca interpreta il payload come UTF-8 e ignora maiuscole/minuscole. Per protocolli binari o dati non UTF-8, preferire la ricerca HEX.

## Copia Dati

Funzione più utilizzata del software:

1. Selezionare una o più righe nell'elenco; oppure selezionare l'evento corrispondente in Dump/Terminale.
2. A destra di "Copia dati" selezionare il formato.
3. Cliccare "Copia dati", oppure premere `Ctrl+C`.

Formati supportati (otto):

- **HEX (spazi)**: `01 03 00 00 00 02`
- **HEX (compatto)**: `010300000002`
- **Testo**: copia il payload come UTF-8
- **Array C**: adatto per firmware o codici di test C/C++
- **Python bytes**: adatto per script Python
- **TSV**: adatto per incollare direttamente in fogli di calcolo
- **CSV**: adatto per salvare o importare in tool di dati
- **JSON**: preserva i campi evento, adatto per elaborazione programmatica

Tasti veloci:

- `Ctrl+C`: usa il formato selezionato nel menu a tendina corrente.
- `Ctrl+Shift+C`: ignora i metadati, copia solo gli eventi selezionati HEX concatenati.

Con più righe selezionate, HEX, testo, array C e Python bytes concatenano in ordine gli originali payload. Per preservare porta, direzione, tempo e confini evento, selezionare TSV, CSV o JSON.

## Esporta

L'esportazione è disponibile solo nello stato fermo:

1. Cliccare "Ferma".
2. Inserire nome file sicuro nella casella esportazione, ad esempio `board-test.csv`.
3. Selezionare CSV, TXT o RAW.
4. Cliccare "Esporta".
5. All'estremità destra della barra di stato appare il percorso di output.

Si esporta l'intero log persistente nella sessione associata al servizio, non solo le righe selezionate, né necessariamente uguale a ciò che rimane visibile nell'interfaccia.

- **CSV**: include campi strutturati, adatto per Excel, script e archiviazione.
- **TXT**: rappresentazione testuale per visualizzazione manuale.
- **RAW**: payload originale concatenati in ordine, adatto per elaborazione binaria successiva; non preserva confini evento e metadati.

Export con lo stesso nome sovrascrive il file precedente. Per conservare risultati precedenti, cambiare nome prima dell'esportazione.

L'interfaccia AI supporta anche esportazione JSON e JSONL.

## Leggere la Barra di Stato

- **Servizio**: connessione con il servizio di acquisizione in background.
- **Driver**: stato del driver o fonte dati di sviluppo.
- **Eventi**: numero totale di eventi ricevuti dalla schermata.
- **Persi**: numero di eventi persi a causa di overflow della coda o notifiche di perdita ricevute.
- Testo verde a destra: percorso risultato operazioni esportazione.
- Testo rosso a destra: errore corrente.

Senza dispositivi seriale, il filtro driver non ha stack di dispositivo su cui fare binding, "Servizio connesso, driver temporanemente non disponibile, porte vuote" è una combinazione normale, non indica crash del servizio né necessità di reinstallazione ripetuta.

"Persi = 0" non garantisce che l'intera catena sia priva di perdita. Per conclusioni rigorous, controllare anche flag `Truncated`/perso sugli eventi, campi di integrità AI, log del software business e contatori invio/ricezione indipendenti.

## Limiti di Capacità

- Un singolo evento di acquisizione kernel salva al massimo 4096 byte; dati più lunghi hanno flag di troncatura.
- L'elenco mantiene le ultime 100,000 righe, righe vecchie rimosse dallo schermo ma eventi persistenti rimangono nella sessione.
- Il terminale mantiene circa 2 MiB di testo visibile, oltre quel limite taglia gli segmenti più vecchi.
- La coda di attesa UI ha limite massimo di 10,000 elementi, la coda si colma l'interfaccia non processa in tempo, i eventi vengono registrati persi.

Test ad alta velocità o a lungo termine: preferire database sessione e lettura pagine AI, non si basano solo sul contenuto visibile attualmente.

## Convenzioni Direzione

- `Write` / `TX`: computer verso dispositivo.
- `Read` / `RX`: dispositivo verso computer.
- `Ioctl`: operazioni di controllo linea, baud rate, timeout, flow control, DTR/RTS, pulizia buffer.

## Controlli Quotidiani alla Fine

- Si è cliccato "Ferma".
- Si sono esportati o copiati i dati da conservare.
- Per analisi senza perdita, si ha registrato nome sessione, intervallo temporale e log software business.
- Prima della disinstallazione completa, i file da conservare sono stati copiati al di fuori della directory del software.

## AI e Automazione

AI, script o tool di sviluppo possono elencare porte, controllare acquisizione, leggere sessioni storiche, attendere eventi nuovi ed esportare senza aprire l'interfaccia grafica. L'interfaccia opera solo tramite pipe di naming locale, non invia dati seriale.

Vedi [Guida all'Integrazione AI](AI_INTEGRATION.md) per iniziare, campi e decisioni di integrità vedi [Riferimento Interfaccia AI](AI_API_REFERENCE.md).