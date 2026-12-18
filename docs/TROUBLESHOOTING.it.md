# Risoluzione Problemi di Cherrug串口监控

[中文版](TROUBLESHOOTING.md) | [English](TROUBLESHOOTING.en.md)

## Nessun Dato Visibile

Controllare in questo ordine:

1. Cliccare "Aggiorna porte" e confermare che la porta COM target esista.
2. Selezionare la porta target.
3. Cliccare "Avvia" e verificare che lo stato del pulsante cambi.
4. Dopo aver cliccato "Avvia", far comunicare realmente inviare o ricevere dati il software business originale.
5. Verificare che il numero COM del software business originale coincida con quello selezionato.
6. Controllare gli errori rossi nella barra di stato e lo stato del driver.
7. Se l'elenco mostra solo Ioctl e il terminale è vuoto, significa che c'è solo un'operazione di configurazione, senza veri/RW contenti.

Il software non invia dati per test. Se il software business non ha comunicazione, l'assenza di dati nell'interfaccia è normale.

## Elenco Porte Vuoto o Mancanti

- Se anche in Gestione Dispositivi non appare alcuna porta seriale disponibile, l'elenco vuoto è normale. Il servizio in background deve rimanere attivo; se lo stato mostra "driver temporanemente non disponibile" non significa che il servizio non sia avviato.
- Verificare che Gestione Dispositivi mostri la porta.
- Scollegare e ri Collegare l'adattatore USB-Seriale, quindi cliccare "Aggiorna porte".
- Verificare che il servizio in background sia avviato. Senza dispositivi seriale, il filtro driver fermo per necessità è uno stato normale; con dispositivi ancora non pronti controllare nuovamente driver e eventi dispositivo.
- Prima di procedere, riavviare se l'installazione non è stata riavviata.
- Bluetooth, porte virtuali o stack di dispositivi specifici del produttore potrebbero differire dalla classe Ports standard; conservare le informazioni sull'hardware e validare separatamente.

## Servizio Non Connesso

Controllare con PowerShell come amministratore:

```powershell
sc.exe query CommMonitorService
sc.exe qc CommMonitorService
sc.exe query CommMonitorFilter
```

Se il servizio non è in esecuzione:

```powershell
Start-Service CommMonitorService
```

Se si ferma immediatamente, consultare Visualizzatore Eventi Windows in Applicazioni e Sistema. Non modificare il servizio per essere eseguito come utente normale, né avviarlo manualmente da un percorso scrivibile.

## Driver Non Pronto

Prima verificare che esistano realmente dispositivi seriale disponibili al momento. Senza dispositivi, il filtro driver non ha stack di dispositivo su cui fare binding, l'interfaccia mostra "driver temporanemente non disponibile" è normale; dopo aver collegato un dispositivo, cliccare "Aggiorna porte" e verificare nuovamente.

Cause comuni:

- Non è avvenuto il riavvio dopo l'installazione.
- Secure Boot è ancora attivo.
- `TESTSIGNING` non è ancora attivo.
- Certificato di test non importato o firma del driver non corrispondente.
- Pacchetto driver bloccato da software di sicurezza o policy aziendali.
- Filtro di classe Ports non caricato correttamente.

Amministratori possono controllare:

```powershell
bcdedit.exe /enum '{current}' | Select-String testsigning
sc.exe query CommMonitorFilter
```

Non abilitare `nointegritychecks`, non scaricare patch firme driver da siti sconosciuti.

## Installatore Mostra Messaggio "Secure Boot Attivo"

Questo è un controllo di sicurezza previsto. L'installatore non disattiva Secure Boot.

1. Prima verificare che la chiave di recupero BitLocker/crittografia dispositivo sia disponibile.
2. Il proprietario del computer decide se disattivare Secure Boot in UEFI.
3. Se non si vuole modificare la policy, annullare l'installazione e attendere la versione con firma ufficiale.

Le interfacce UEFI di ogni computer sono diverse, non possono essere sostituite con script generici sicuri.

## Richiesto Riavvio Dopo l'Installazione

Quando si modifica il filtro driver, lo stack di dispositivi di classe Ports o `TESTSIGNING` è necessario un riavvio. Salvare il lavoro, riavviare, quindi procedere con i test seriali reali. Non disinstallare/riinstallare ripetutamente o modificare manualmente i filtri prima del riavvio.

## Codifica Terminale Errata

- Selezionare ANSI, UTF-8, UTF-16LE o UTF-16BE in base al protocollo del dispositivo.
- Cambiare la codifica influenza solo i dati futuri; pulire l'interfaccia o riavviare il test è più facile per confrontare.
- I protocolli binari non sono adatti al testo del terminale, usare l'elenco HEX o Dump.
- GBK/pagine codice locali normalmente si sceglie ANSI, ma in fondo si basa su documentazione del protocollo del dispositivo.

## Errore Ricerca HEX

Corretto:

```text
01 03 00 FF
03 ?? FF
```

Errato:

```text
0x01 0x03
010300FF
GG
```

Ogni byte deve essere due caratteri esadecimali, separati da spazi; `??` può rappresentare solo un byte.

## Dati Mancanti Porta o Direzione Dopo la Copia

HEX, testo, array C e Python bytes sono formati payload puro, concatenati direttamente su più righe. Se serve tempo, porta, direzione, processo e confini eventi, selezionare TSV, CSV o JSON.

`Ctrl+Shift+C` copia solo HEX spazi puri senza metadata; usare `Ctrl+C` per la formattazione corrente della selezione.

## Pulsante Esporta Disabilitato

L'esportazione è abilitata solo nello stato fermo. Prima cliccare "Ferma", quindi verificare nome file e formato esportazione.

Si esporta la sessione persistita completa, non le righe selezionate. Per copiare solo il contenuto selezionato usare "Copia dati".

## Client AI Non Si Connessione

Prima eseguire:

```powershell
& '<directory installazione>\ai\Cherrug.SerialMonitor.AI.exe' status --json
```

Verificare:

- Il servizio in background sia in esecuzione.
- Usi il client AI originale nella directory installazione; copiarlo altrove lo rifiuta il servizio.
- L'utente Windows corrente sia l'utente interattivo autorizzato durante l'installazione.
- Se sia cambiato utente o sessione di login.
- Se il `command` nella configurazione MCP sia un percorso assoluto.
- Se i backslash in JSON siano scritti come `\\`.

L'interfaccia AI non ascolta TCP/HTTP, l'individuazione di porte di rete non la vede è normale.

## Integrità Lettura Sconosciuta o Con Gap

Controllare ogni pagina:

- `integrity.completeForReturnedRange`
- `integrity.driverDropped`
- `integrity.serviceDropped`
- `integrity.truncationSeen`
- `integrity.gapDetected`
- `warnings`
- `nextCursor` e `resumeReceipt`

Solo quando `completeForReturnedRange` è `true` si può dichiarare l'intervallo restituito come completo. Quando si verificano riavvio servizio, invalidated cursor, driver dropped, service dropped o truncation, segnare la conclusione come incompleto e conservare le prove correlate.

## Porta Seriale Business Originale Anomale

Prima ripristinare il business:

1. Cliccare "Ferma" nel programma desktop (se ancora operabile).
2. Chiudere il programma desktop.
3. Registrare tempo esatto, numero COM, modelo dispositivo e errore del software business.
4. Disinstallare completamente Cherrug串口监控.
5. Riavviare e verificare.
6. Verificare che il software business originale funzioni senza questo strumento.

Non tentare ripetutamente, non eliminare manualmente driver/servizio né modificare direttamente `UpperFilters` della classe Ports. Queste operazioni distruggono la baseline pre-installazione, aumentando la difficoltà di ripristino.

## Disinstallazione Errore "File Bloccati"

Il programma di disinstallazione chiude prima il programma desktop, client AI e servizio in background. Se persiste il messaggio di riavvio, di norma è il driver kernel, lo stack di dispositivi di classe Ports, policy di avvio o lock file di Windows che non sono ancora rilasciati, non richiede all'utente di terminare manualmente i processi del software. Salvare il lavoro e riavviare; dopo il riavvio il programma di disinstallazione continuerà automaticamente e verificherà i risultati.

Se dopo il riavvio persiste l'errore, conservare messaggi, log di disinstallazione, versione sistema e output dello script di stato. Se il record di installazione protetto è perso, la disinstallazione si ferma per evitare distruzione accidentale di altri software, questo è un comportamento di sicurezza.

## Raccolta Informazioni di Diagnosi

Al momento di una segnalazione, fornire almeno:

- Versione Windows, numero build, Desktop Experience o Server Core
- Modello dispositivo, chip USB-Seriale, numero COM
- Nome software business e operazione che ha causato il problema
- Timeline esatta di installazione/riavvio/test/disinstallazione
- Testo errore nella barra di stato del desktop
- Output dello script di stato eseguito come amministratore
- Eventi di sistema e applicazione Windows
- `code` e `correlationId` negli errori AI
- Esportazione minima e SHA-256 (non caricare dati business sensibili)