# Guida all'Integrazione AI di Cherrug串口监控

[中文版](AI_INTEGRATION.md) | [English](AI_INTEGRATION.en.md)

Cherrug串口监控 fornisce due ingressi per automazione: servizio MCP stdio standard e interfaccia a righe di comando JSON. Entrambi si connettono al servizio in background tramite cliente fidato locale, senza aprire direttamente le porte COM né aprire ascolto di rete.

## Cosa si PuòFare

- Consultare lo stato del servizio, driver, acquisizione e integrità dati
- Elencare porte seriali correntmente attive e identificatori dispositivo stabili
- Avvia, pausa, riavvio, ferma l'acquisizione
- Elencare sessioni persistite in modo paginato
- Leggere eventi tramite cursore o attendere eventi nuovi
- Filtrare per porta, tipo evento e tempo UTC
- Leggere HEX, Base64 e anteprime testo limitate
- Esportare in JSON, JSONL, CSV, TXT o RAW
- Leggere campi, codici errore e descrizioni protocollo

L'interfaccia è intenzionalmente limitata e non fornisce capacità di invio, iniezione, replay, modifica, svuotamento, cancellazione, sovrascrittura o lettura/scrittura di file arbitrari.

## Modello di Sicurezza

L'interfaccia AI utilizza solo pipe di naming locale. Il servizio in background verifica prima dell'accettazione della richiesta:

- SID utente Windows autorizzato durante l'installazione
- Identità sessione di login corrente
- Percorso immagine processo cliente
- Hash SHA-256 del file cliente
- Controllo accesso pipe e versione protocollo

La chiave di lease è protetta tramite DPAPI dell'utente Windows corrente, non scritta in output standard, valori di ritorno MCP o documentazione. Non eseguare il file AI da altre directory né far condividere il lease directory con altri utenti.

## Trovare il Cliente

Percorso predefinito:

```text
C:\Program Files\Cherrug串口监控\ai\Cherrug.SerialMonitor.AI.exe
```

Se durante l'installazione è stato selezionato un'altra directory, sostituire il percorso negli esempi qui sotto con la posizione reale dell'installazione. Server Core può prima eseguire `%ProgramData%\CherrugSerialMonitor\Installer\scripts\Get-CommMonitorStatus.ps1`, dal cui estrarre `CoreRoot` dall'output; il client AI si trova in `ai\Cherrug.SerialMonitor.AI.exe` sotto quella directory.

## Configurazione MCP

Sostituire il percorso assoluto in [mcp-config.json](../examples/ai/mcp-config.json) con la posizione reale dell'installazione, quindi unirlo alla configurazione del client che supporta MCP stdio:

```json
{
  "mcpServers": {
    "lemon-serial-monitor": {
      "command": "C:\\Program Files\\Cherrug串口监控\\ai\\Cherrug.SerialMonitor.AI.exe",
      "args": ["mcp"]
    }
  }
}
```

L'avvio dell'AI client senza parametri entra anche nella modalità MCP, ma specificare `mcp` è più facile per l'audit.

Dopo il collegamento si dovrebbero vedere 11 strumenti e 4 risorse. Prima chiamare `lemon_get_status`, poi `lemon_list_ports`.

Senza dispositivi seriale collegati, `lemon_get_status` deve comunque restituire `serviceState=available`, `driverState=unavailable`, `captureState=stopped`; le warnings possono includere `DriverUnavailable`, `lemon_list_ports` restituisce un array vuoto. Questo è uno stato di nessun dispositivo determinabile, non dovrebbe essere interpretato come crash del servizio, né richiedere reinstallazione ripetuta; dopo aver collegato un dispositivo, chiamare nuovamente strumenti stato e porte.

## Sequenza Consigliata di Lavoro con AI:

1. `lemon_get_status`: verificare stato servizio, driver e acquisizione.
2. `lemon_list_ports`: ottenere `deviceId` esadecimale a 16 bit.
3. `lemon_start_capture`: passare uno o più `deviceId`, conservare `leaseId` restituito.
4. Far operare il software business sull'hardware.
5. `lemon_list_sessions`: ottenere `sessionId`.
6. `lemon_read_events` o `lemon_wait_events`: leggere tramite cursore.
7. Controllare ogni pagina `integrity` e `warnings`, conservare `nextCursor` e `resumeReceipt`.
8. `lemon_stop_capture`: fermare con lo stesso `leaseId` originale.
9. Se serve file, chiamare `lemon_export_session`.

## Controllo Rapido da Riga di Comando

PowerShell:

```powershell
$lemon = 'C:\Program Files\Cherrug串口监控\ai\Cherrug.SerialMonitor.AI.exe'
& $lemon status --json
& $lemon ports --json
& $lemon schema --json
```

Prima dell'avvio dell'acquisizione, copiare il valore restituito da `ports --json` con il completo `deviceId` a 16 bit:

```powershell
& $lemon capture start --device-id 0000000000000011 --label board-test --json
```

Il valore restituito include `leaseId`. Pausa, riavvio, ferma:

```powershell
& $lemon capture pause  --lease-id '<leaseId>' --json
& $lemon capture resume --lease-id '<leaseId>' --json
& $lemon capture stop   --lease-id '<leaseId>' --json
```

Elencare sessioni:

```powershell
& $lemon sessions list --limit 100 --json
```

Leggere una pagina di eventi:

```powershell
& $lemon events read `
  --session-id '<sessionId>' `
  --limit 100 `
  --include-hex `
  --include-text-preview `
  --json
```

Attendere eventi nuovi, massimo 30 secondi, in output JSONL:

```powershell
& $lemon events wait `
  --session-id '<sessionId>' `
  --cursor '<nextCursor>' `
  --resume-receipt '<resumeReceipt>' `
  --limit 100 `
  --timeout-seconds 30 `
  --include-hex `
  --jsonl
```

Esportazione:

```powershell
& $lemon export --session-id '<sessionId>' --format jsonl --label board-test --json
```

Formati disponibili: `json`, `jsonl`, `csv`, `txt`, `raw`. Il `label` è un'etichetta sicura, non un percorso file; la posizione di output è gestita dal servizio, l'interfaccia non sovrascrive file esistenti.

## Lettura e Riprenda Paginata

Usare i valori restituiti dal servizio `nextCursor` e `resumeReceipt`, non indovinare manualmente numeri di database. Cursore e ricevuta comprovano che la posizione di ripresa è nella stessa sessione, nello stesso stato di acquisizione.

Solo quando si accetta esplicitamente "impossibile verificare continuità", usare:

```text
--after-sequence <numero sequenza decimale> --allow-unverified-seek
```

Questa lettura potrebbe mancare, duplicare o attraversare intervalli non verificabili, i risultati devono essere annotati come posizione non verificata.

## Decisione di Integrità

Ogni pagina deve verificare almeno:

```text
integrity.completeForReturnedRange
integrity.driverDropped
integrity.serviceDropped
integrity.truncationSeen
integrity.gapDetected
integrity.continuityProven
warnings
```

Solo con `completeForReturnedRange` uguale a `true` si può dire "l'intervallo restituito nella pagina è completo". Altrimenti l'AI deve specificare espressamente la presenza di dropout, truncation, lacune o evidenze di continuità insufficiente, non può compensare i dati mancanti come fatti reali.

## Utilizzo del Corpo Evento

- `payloadBase64`: forma più stabile per lettura macchina, adatta per ripristino byte originali.
- `payloadHex`: restituito solo con richiesta `includeHex`, utile per analisi protocollo e umana.
- `textPreview`: anteprima lunghezza limitata, decodificata per confine, non sostituisce byte originali.
- `capturedLength`: lunghezza effettivamente salvata.
- `completedLength`: lunghezza operazione seriale completata.
- `truncated` o flag di troncatura: indica che l'evento originale supera il limite di acquisizione.

L'analisi protocollo hardware deve basarsi su byte originali Base64/HEX e documentazione protocollo, non solo anteprime testo.

## Script Esempio

- [PowerShell: Leggere ultima sessione](../examples/ai/read-latest-session.ps1)
- [Python: Chiamare JSON CLI](../examples/ai/read_events.py)
- [Configurazione MCP](../examples/ai/mcp-config.json)

Parametri strumenti completi, URI risorsa, codici uscita e codici errore stabili vedi [Riferimento Interfaccia AI](AI_API_REFERENCE.md).