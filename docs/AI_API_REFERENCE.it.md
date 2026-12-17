# Riferimento API AI di Cherrug Serial Monitor

[Italiano](AI_API_REFERENCE.it.md) | [简体中文](AI_API_REFERENCE.md) | [English](AI_API_REFERENCE.en.md)

## Trasporto e Versioni

- MCP: standard input/standard output (stdio)
- CLI: lo standard output contiene JSON o JSONL in formato UTF-8; la diagnostica viene scritta sullo standard error
- Trasporto servizio: solo Named Pipe locale
- Listener di rete: nessuno
- Dimensione pagina: 1–1000; default 100
- Timeout di attesa: 1–30 secondi; default 30 secondi
- Limite anteprima testo: 1–4096 byte; default 256 byte

Eseguire `schema --json` o chiamare `lemon_get_schema` per leggere la versione attuale del protocollo, i comandi consentiti, i campi degli eventi e i codici di errore.

## Strumenti MCP

### `lemon_get_status`

Legge una panoramica dello stato del servizio, del driver, dell'acquisizione, della proprietà e dell'integrità dei dati. Nessun parametro.

### `lemon_list_ports`

Elenca le porte seriali correnti. Restituisce il nome visualizzato e un `deviceId` esadecimale a 16 cifre. Non apre le porte COM.

### `lemon_start_capture`

Parametri:

- `deviceIds`: uno o più identificatori di dispositivo esadecimali a 16 cifre
- `label`: etichetta di sessione opzionale, non un percorso

Restituisce `leaseId`, `sessionId`, `generation` e lo stato dell'acquisizione. Il segreto del lease non viene restituito.

### `lemon_pause_capture`

Parametro: `leaseId`. Sospende l'acquisizione di proprietà di tale lease.

### `lemon_resume_capture`

Parametro: `leaseId`. Riprende l'acquisizione di proprietà di tale lease.

### `lemon_stop_capture`

Parametro: `leaseId`. `lemon_stop_capture` interrompe l'acquisizione e quindi rimuove il lease dall'archivio dei lease protetti dell'utente corrente.

### `lemon_list_sessions`

Parametri:

- `cursor`: cursore di paginazione opzionale
- `limit`: 1–1000

Restituisce un `sessionId` sicuro per ogni sessione persistente. Un `sessionId` non è un percorso di file.

### `lemon_read_events`

Parametri:

- `sessionId`: obbligatorio
- `cursor`: cursore per la continuazione normale alla pagina successiva
- `resumeReceipt`: ricevuta di ripresa corrispondente alla pagina precedente
- `afterSequence`: numero di sequenza decimale opzionale, solo per ricerche non verificate
- `allowUnverifiedSeek`: deve essere `true` quando si utilizza `afterSequence`
- `limit`: 1–1000
- `deviceIds`: filtri dispositivo ripetibili
- `kinds`: filtri tipo di evento ripetibili, come `Read` e `Write`
- `includeHex`: se restituire `payloadHex`
- `includeTextPreview`: se restituire un'anteprima del testo limitata

Lo strumento MCP fornisce campi di filtro comunemente usati. La CLI fornisce inoltre `fromUtc`, `toUtc` e la lunghezza dell'anteprima del testo.

### `lemon_wait_events`

Utilizza gli stessi parametri di `lemon_read_events`, più `timeoutSeconds` (1–30). Restituisce una pagina al timeout o quando sono disponibili eventi commitati. Non restituisce eventi in memoria non ancora commitati.

### `lemon_export_session`

Parametri:

- `sessionId`
- `format`: `json`, `jsonl`, `csv`, `txt`, o `raw`
- `label`: etichetta sicura opzionale

Il servizio crea un nuovo file univoco. Non accetta una directory e non sovrascrive un file esistente.

### `lemon_get_schema`

Legge la versione del protocollo, i comandi, i campi degli eventi e i codici di errore stabili.

## Risorse MCP

- `lemon://docs/ai-interface`: istruzioni per l'uso sicuro
- `lemon://schema/capture-event`: campi evento e descrizioni del payload
- `lemon://schema/errors`: envelope di errore e codici di errore
- `lemon://schema/integrity`: campi di integrità e regole di valutazione

## Comandi CLI

```text
status --json
ports --json
capture start --device-id <16hex> [--device-id <16hex> ...] [--label <text>] --json
capture pause --lease-id <id> --json
capture resume --lease-id <id> --json
capture stop --lease-id <id> --json
sessions list [--cursor <cursor>] [--limit 1..1000] --json
events read --session-id <id> [options] --json
events wait --session-id <id> [options] --jsonl
export --session-id <id> --format <json|jsonl|csv|txt|raw> [--label <text>] --json
schema --json
```

Opzioni per `events read` / `events wait`:

```text
--cursor <cursor>
--resume-receipt <receipt>
--after-sequence <decimal> --allow-unverified-seek
--limit 1..1000
--device-id <16hex>              ripetibile
--kind <Read|Write|...>          ripetibile
--from-utc <ISO-8601>
--to-utc <ISO-8601>
--include-hex
--include-text-preview
--text-preview-max-bytes 1..4096
--timeout-seconds 1..30          solo wait
```

Con `events wait --jsonl`, ogni evento viene scritto come una riga di JSON, seguita da una riga finale di metadati `_page` contenente il cursore, la ricevuta, se sono disponibili più dati, il numero di sequenza scansionato, l'integrità e gli avvisi.

## Codici di Uscita CLI

| Codice uscita | Significato |
|---:|---|
| 0 | Successo |
| 2 | Argomenti non validi |
| 3 | Accesso negato o mancata corrispondenza del protocollo |
| 4 | Servizio o driver non disponibile |
| 5 | Conflitto di acquisizione o errore di lease |
| 6 | Lacuna nei dati o prove di integrità insufficienti |
| 7 | Timeout o annullamento |
| 10 | Errore imprevisto |

Anche in caso di fallimento, lo standard output contiene ancora un envelope di errore strutturato:

```json
{
  "success": false,
  "error": {
    "code": "SERVICE_UNAVAILABLE",
    "message": "...",
    "retryable": true,
    "correlationId": "..."
  }
}
```

I programmi di automazione dovrebbero valutare il codice di uscita del processo e analizzare `error.code`; non dovrebbero confrontare il testo del messaggio localizzato.

## Campi Principali dell'Evento

| Campo | Descrizione |
|---|---|
| `sequence` | Numero di sequenza persistente all'interno della sessione |
| `wireSequence` | Prova della sequenza di trasporto del driver/servizio |
| `timestampUtc` | Ora UTC |
| `qpcTicks` | Prova di temporizzazione del contatore ad alta risoluzione |
| `deviceId` | Identificatore di dispositivo stabile |
| `portName` | Nome COM per la visualizzazione |
| `processId` / `processName` | Informazioni sul processo di inizializzazione |
| `kind` | Read, Write, Ioctl, DropNotice, e altri tipi |
| `ioctlCodeHex` | Valore esadecimale IOCTL |
| `ntStatusHex` | Valore esadecimale NTSTATUS |
| `requestedLength` | Lunghezza richiesta |
| `completedLength` | Lunghezza completata |
| `capturedLength` | Lunghezza effettivamente salvata |
| `flags` | Flag di troncamento, perdita, ecc. |
| `payloadBase64` | Byte grezzi in Base64 |
| `payloadHex` | Vista HEX opzionale |
| `textPreview` | Anteprima di testo limitata opzionale |

## Campi di Integrità

| Campo | Descrizione |
|---|---|
| `statsKnown` | Se è stata ottenuta la prova statistica del driver/servizio |
| `driverDropped` | Conteggio eliminazioni buffer circolare driver |
| `serviceDropped` | Conteggio eliminazioni lato servizio |
| `truncationSeen` | Se si è verificato un troncamento nell'intervallo restituito |
| `gapDetected` | Se è stata riscontrata una lacuna nella sequenza o nel commit |
| `continuityProven` | Se la continuità della ripresa del cursore è stabilita |
| `completeForReturnedRange` | Se l'intervallo restituito può essere dichiarato completo |
| `statisticsSampledAtUtc` | Ora di campionamento delle statistiche |
| `generation` | Generazione acquisizione |

Regola: solo quando `completeForReturnedRange == true` il chiamante può contrassegnare l'intervallo restituito come completo.

## Concorrenza e Lease

- Uno stato di acquisizione è di proprietà del client desktop o di un lease AI. Richieste in conflitto restituiscono un errore stabile.
- L'avvio dell'AI utilizza un flusso preparativo/commit a due fasi. Il client esegue il commit solo dopo aver scritto il segreto del lease nel vault DPAPI dell'utente corrente.
- Quando il client si riavvia, esegue prima la riconciliazione dei lease. I lease scaduti, non validi o non appartenenti alla sessione di accesso corrente vengono ripuliti.
- Non trattare `leaseId` come un segreto. È solo un riferimento; la prova effettiva è conservata nello stato locale protetto.
