# Lemon Serial Monitor (Lemon串口监控)

[简体中文](README.md) | [English](README.en.md) | [Italiano](README.it.md)

[![Latest Version](https://img.shields.io/github/v/release/CherrugDeveloper/LemonSerialMonitor?display_name=tag&sort=semver&label=release)](https://github.com/CherrugDeveloper/LemonSerialMonitor/releases/latest) [![Total Downloads](https://img.shields.io/github/downloads/CherrugDeveloper/LemonSerialMonitor/total?label=downloads)](https://github.com/CherrugDeveloper/LemonSerialMonitor/releases) [![MIT License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE) [![Windows x64](https://img.shields.io/badge/Windows-x64-0078D4?logo=windows&logoColor=white)](#compatibility-targets)

Ho sviluppato Lemon串口监控 (Lemon Serial Monitor), uno strumento gratuito e open source MIT che permette l'uso commerciale, per il monitoraggio della porta seriale COM e del traffico su porte seriali in modalità solo lettura. Ideale per il catturamento di pacchetti COM, l'intercettazione di comunicazioni seriali e l'analisi dei protocolli. Il driver filtrante a livello di kernel copia solo gli eventi di lettura, scrittura e controllo che già sono avvenuti; l'applicazione desktop non apre né occupa le porte COM monitorate; l'interfaccia WPF, CLI e MCP permettono la visione manuale, l'automazione e l'assistenza AI per il debug hardware/software. Compatibile con Windows 10/11 x64, Windows Server 2019/2022/2025/2026 x64; Server Core installa solo i componenti senza interfaccia grafica. Vedi la sezione seguente per i limiti di validazione.

Versione corrente: `0.1.1`, rilasciata sotto licenza [MIT](LICENSE). È consentita l'uso personale e commerciale, il profitto, le modifiche, la ridistribuzione, la relicenza e la vendita; la distribuzione di copie o parti substantiali del software richiede il mantinimento del credito `Copyright (c) 2026 qingningmneg` e della dichiarazione di licenza MIT.

**[Scarica direttamente `LemonSerialMonitor-Setup-x64.exe`](https://github.com/CherrugDeveloper/LemonSerialMonitor/releases/latest/download/LemonSerialMonitor-Setup-x64.exe)**

Dopo il download, verifica l'installer controllando il file `SHA256SUMS.txt` allegato alla relativa release.

## Download e Installazione

L'installer rilasciato è pubblicato nella pagina **Releases** di GitHub con nome file:

```text
LemonSerialMonitor-Setup-x64.exe
```

L'installazione non richiede l'apertura di PowerShell:

1. Fai clic destro sul file e scegli "Esegui".
2. Leggi e accetta le "Informazioni sull'utilizzo del certificato di test locale".
3. Scegli la posizione di installazione per l'applicazione desktop.
4. Clicca "Installa" e, se necessario, concedi i permessi di amministratore.
5. Se l'installer richiede il riavvio, salva prima il lavoro e segui le indicazioni; riavvía dopo il riavvio e apri l'applicazione.

Il driver utilizza un certificato di test locale, non una firma digitale ufficiale Microsoft. L'installer verifica automaticamente l'integrità del package, importa la chiave pubblica allegata e abilita `TESTSIGNING` quando necessario. Non disattiva l'avvio sicuro né modifica BitLocker. L'installazione si ferma se l'avvio sicuro è abilitato.

Il certificato di test richiede i permessi di amministratore per essere importato, quindi alla prima esecuzione Windows potrebbe mostrare SmartScreen o "Publishers sconosciuti". L'installer firmato della versione 0.1.1 ha una firma di test locale ma nessuna catena di fiducia Microsoft né timestamp UTB RFC 3161; scarica solo dalla pagina Release del progetto e verifica `SHA256SUMS.txt`.

La versione 0.1.1 non supporta aggiornamenti in place. Prima dell'aggiornamento, ferma la monitorizzazione e crea un backup dei dati; utilizza la disinstallazione completa della vecchia versione, riavvia se richiesto, poi installa la nuova versione.

Vedi [Installazione e Disinstallazione](docs/INSTALL.it.md) per dettagli completi.

Il manuale d'uso è disponibile per il download diretto: [PDF](manual/Lemon串口监控-完整操作手册.pdf), [Word](manual/Lemon串口监控-完整操作手册.docx).

## Obiettivi di Compatibilità

- Windows 10 x64
- Windows 11 x64 (incluso 24H2)
- Windows Server 2019 x64 (Desktop Experience / Server Core)
- Windows Server 2022 x64 (Desktop Experience / Server Core)
- Windows Server 2025 x64 (Desktop Experience / Server Core)
- Windows Server 2026 x64 (Desktop Experience / Server Core)

Server Core non installa l'applicazione desktop WPF, solo driver, servizio di back-end, interfaccia AI/righe di comando e documentazione. Vengono rifiutati i build x86, ARM64, build Windows Server sconosciuti e gli ambienti con avvio sicuro abilitato.

La baseline storica 0.1.0 è stata verificata su Windows 11 x64 con installazione grafica, riavvio, avvio a freddo del servizio, connessione desktop, CLI JSON e MCP; la catena di validazione candidate ha completato anche la disinstallazione pulita del candidato precedente e l'installazione pulita del nuovo candidato. Quando non è presente alcun dispositivo seriale, il servizio rimane in esecuzione; al refresh delle porte, l'elenco vuoto e il driver "temporaneamente non disponibile" è uno stato normale; collegando un dispositivo reale e refreshando, l'elenco si popola correttamente. Questo è un evidenza storica 0.1.0, non un risultato di validazione nuovo per 0.1.1.

La baseline 0.1.0 su Windows Server 2022/2025 è stata testata solo su runner desktop ospitati da GitHub per la rilevazione della piattaforma, i test ospitati e il controllo degli accordi di installazione; non è stato caricato alcun driver kernel. Server Core ha eseguito solo i test sull'organizzazione dei componenti. Il task su Windows Server 2019 autogestito non è stato eseguito. La versione 0.1.1 non aggiunge test end-to-end su macchine reali o virtuali per driver, riavvio, cattura, AI o disinstallazione, quindi quei target rimangono solo obiettivi di compattibilità, non certificazioni hardware completate. Vedi le [Note di Rilascio 0.1.1](docs/RELEASE_NOTES_0.1.1.md) per i dettagli.

## Differenze rispetto a terminali/serial assistant tradizionali

| Aspetto | Lemon串口监控 | Metodo tipico di terminale/serial assistant |
|---------|---------------|---------------------------------------------|
| Relazione con COM port | L'interfaccia desktop non apre né detiene il proprietario della porta COM monitorata; il driver kernel filtra le attività di lettura/scrittura già avvenute | Gli strumenti apriranno direttamente la porta COM e parteciperanno alla comunicazione |
| Direzione dati | Solo monitoraggio in lettura, non invia, inietta né riproduce dati | Solitamente permette l'invio attivo di dati |
| Debug AI | Attraverso CLI/MCP locale protetto, lettura paginata di eventi catturati per il debug AI hardware/software | L'automazione e le interfacce paginate dipendono dagli strumenti specifici |

## Funzionalità Principali

- Non blocca la porta COM con l'applicazione desktop, monitora uno o più serial port per eventi Read, Write e controlli di configurazione
- Tre modalità di visualizzazione: Lista, Dump, Terminale
- Mostra timestamp, processo, porta, direzione, opcode, stato, lunghezza, flag, HEX e testo
- Ricerca ciclica per HEX e testo; HEX supporta wildcard di byte singolo `??`
- Dopo la selezione multipla, puoi copiare in formato: HEX spazio, HEX compatto, testo, array C, `bytes` Python, TSV, CSV o JSON
- `Ctrl+C` copia con il formato corrente; `Ctrl+Shift+C` copia solo dati HEX contigui
- Le sessioni vengono scritte automaticamente in un database locale protetto; dopo la stop, esporta in CSV, TXT o RAW
- Interfaccia AI locale supporta: stato, porte, start/pause/continue/stop, elenco sessioni, lettura paginata, attesa eventi nuovi, esportazione e descrizione protocollo
- L'interfaccia AI fornisce servizi stdio MCP standard, senza porte HTTP aperte né invio, iniezione, replay o accesso a file arbitrario
- Disinstallazione grafica completa; rimuove in modo preciso file, servizi, driver, filtri, certificati e dati secondo i registri di installazione protetti

## Iniziare in 3 Minuti

1. Apri il software che utilizza normalmente la porta seriale e connettigli il dispositivo.
2. Apri Lemon Serial Monitor e clicca "Refresh Ports".
3. Seleziona le porte da monitorare e imposta un nome file per la sessione, ad esempio `board-test.db`.
4. Clicca "Start".
5. Fai inviare o leggere dati dal software originale.
6. Passa tra "List", "Dump", "Terminal" per visualizzare i dati.
7. Alla fine, clicca prima "Stop", poi esporta o copia i dati come necessario.

Se l'elenco è vuoto, verifica di aver cliccato "Start" e che il software originale abbia effettivamente effettuato operazioni di lettura/scrittura sulla stessa porta COM dopo l'avvio del monitor. Lo strumento di monitoraggio non invia dati ai dispositivi.

Quando non c'è alcun dispositivo seriale connesso, vedere "servizio connesso", elenco porte vuoto e driver "temporaneamente non disponibile" è uno stato corretto, non un fallimento dell'avvio del servizio.

Vedi la [Guida Utente](docs/USER_GUIDE.it.md) per il manuale dell'interfaccia, [Troubleshooter](docs/TROUBLESHOOTING.it.md) per la risoluzione problemi.

## Integrazione AI

Il client AI post-installato si trova per default in:

```text
C:\Program Files\Lemon串口监控\ai\Lemon.SerialMonitor.AI.exe
```

Se hai scelto una posizione diversa durante l'installazione, usa il percorso effettivo.

Controllo rapido da righe di comando:

```powershell
& 'C:\Program Files\Lemon串口监控\ai\Lemon.SerialMonitor.AI.exe' status --json
& 'C:\Program Files\Lemon串口监控\ai\Lemon.SerialMonitor.AI.exe' ports --json
```

Esempio di configurazione MCP:

```json
{
  "mcpServers": {
    "lemon-serial-monitor": {
      "command": "C:\\Program Files\\Lemon串口监控\\ai\\Lemon.SerialMonitor.AI.exe",
      "args": ["mcp"]
    }
  }
}
```

Vedi la [Guida all'integrazione AI](docs/AI_INTEGRATION.it.md) per i passaggi dettagliati, e [Riferimento API AI](docs/AI_API_REFERENCE.md) per comandi, strumenti, campi e regole di integrità.

## Dati e Disinstallazione

Le sessioni e i file di esportazione sono salvate per default nella directory dati protetta `%ProgramData%`. Il programma di disinstallazione avvisa chiaramente: **La disinstallazione completa eliminerà permanentemente tutte le sessioni, esportazioni, impostazioni, log e stato AI generati da questo software**. I dati che devi conservare devono essere esportati o esportati prima della disinstallazione.

Puoi avviare la disinstallazione completa da "Impostazioni → App → App installati → Lemon串口监控 → Disinstalla". Il programma di disinstallazione chiude prima l'applicazione desktop, il client AI e il servizio di back-end; continua la pulizia e la verifica finale al riavvio solo se il kernel Windows sta ancora usando il driver, se la policy di avvio richiede il ripristino o se i file sono ancora bloccati dal sistema.

## Compilazione dal Codice Sorgente

Il repository include la documentazione MANUALE accreditata DOCX/PDF. Per compilare dal codice sorgente serve: Visual Studio 2022, WDK, librerie Spectre, .NET SDK, Pester e Inno Setup 6.7.3. Vedi [Istruzioni di Build](docs/BUILD.it.md) per i comandi di build, firma, test e creazione dell'installer.

Vedi [Modello di Sicurezza](docs/SECURITY.md) e [Note di Rilascio 0.1.1](docs/RELEASE_NOTES_0.1.1.md) per i dettagli.

## Licenza MIT

Lemon串口监控 è open source da `qingningmneg` sotto licenza [MIT](LICENSE). La licenza MIT permette l'uso e il commercio, le modifiche, la ridistribuzione, la relicenza e la vendita; la distribuzione di copie o parti substantiali richiede il mantinimento del credito `Copyright (c) 2026 qingningmneg` e della dichiarazione di licenza MIT. Il software è fornito "come è", senza alcuna garanzia espressa o implicita; vedi [LICENSE](LICENSE) per i termini completi.

## Implementazione Indipendente

Il codice, i protocolli, i formati di sessione, i flussi di installazione e l'interfaccia di questo progetto sono implementazioni indipendenti, non includono codice binario, icone, marchi, codice privato o materiali di altri software serial.