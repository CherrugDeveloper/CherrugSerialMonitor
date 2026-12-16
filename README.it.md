# Lemon Serial Monitor

[English](README.en.md) | [中文](README.zh-CN.md)

[![Latest Version](https://img.shields.io/github/v/release/CherrugDeveloper/LemonSerialMonitor?display_name=tag&sort=semver&label=release)](https://github.com/CherrugDeveloper/LemonSerialMonitor/releases/latest) [![Total Downloads](https://img.shields.io/github/downloads/CherrugDeveloper/LemonSerialMonitor/total?label=downloads)](https://github.com/CherrugDeveloper/LemonSerialMonitor/releases) [![MIT License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

Lemon Serial Monitor è un programma gratuito e open source (licenza MIT) sviluppato da qingningmneg per il monitoraggio della porta seriale COM in modalità sola lettura, che permette l'uso commerciale. Ideale per la cattura di pacchetti COM, l'intercettazione di comunicazioni seriali e l'analisi dei protocolli.

Il driver filtrante a livello kernel copia solo gli eventi di lettura, scrittura e controllo già avvenuti; l'applicazione desktop non apre né occupa le porte COM monitorate. L'interfaccia WPF, la CLI e le funzionalità MCP permettono la visualizzazione manuale, l'automazione e l'assistenza AI per il debug hardware/software.

Compatibile con Windows 10/11 x64 e Windows Server 2019/2022/2025/2026 x64. Server Core installa solo i componenti senza interfaccia grafica.

Versione corrente: `0.1.5`, rilasciata sotto licenza [MIT](LICENSE). È consentito l'uso personale e commerciale, il profitto, la modifica, la ridistribuzione, la concessione in licenza e la vendita. La distribuzione di copie o parti sostanziali del software richiede il mantenimento del credito `Copyright (c) 2026 qingningmneg` e della dichiarazione di licenza MIT.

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
5. Se l'installer richiede il riavvio, salva prima il lavoro e segui le indicazioni; riavvia dopo il riavvio e apri l'applicazione.

Il driver utilizza un certificato di test locale, non una firma digitale ufficiale Microsoft. L'installer verifica automaticamente l'integrità del package, importa la chiave pubblica allegata e abilita `TESTSIGNING` quando necessario. Non disattiva l'avvio sicuro né modifica BitLocker. L'installazione si ferma se l'avvio sicuro è abilitato.

Il certificato di test richiede i permessi di amministratore per essere importato, quindi alla prima esecuzione Windows potrebbe mostrare SmartScreen o "Publishers sconosciuti". L'installer firmato della versione 0.1.5 ha una firma di test locale ma nessuna catena di fiducia Microsoft né timestamp UTB RFC 3161; scarica solo dalla pagina Release del progetto e verifica `SHA256SUMS.txt`.

La versione 0.1.5 non supporta aggiornamenti in place. Prima dell'aggiornamento, ferma la monitorizzazione e crea un backup dei dati; utilizza la disinstallazione completa della vecchia versione, riavvia se richiesto, poi installa la nuova versione.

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

Per dettagli sulle validazioni, vedi le [Note di Rilascio 0.1.5](docs/RELEASE_NOTES_0.1.5.md).

## Differenze rispetto a terminali/serial assistant tradizionali

| Aspetto | Lemon Serial Monitor | Metodo tipico di terminale/serial assistant |
|---------|---------------|---------------------------------------------|
| Relazione con porta COM | L'interfaccia desktop non apre né detiene il controllo della porta COM monitorata; il driver kernel filtra le attività di lettura/scrittura già avvenute | Gli strumenti aprono direttamente la porta COM e partecipano alla comunicazione |
| Direzione dati | Solo monitoraggio in lettura, non invia, inietta né riproduce dati | Solitamente permette l'invio attivo di dati |
| Debug AI | Attraverso CLI/MCP locale protetto, lettura paginata di eventi catturati per il debug AI hardware/software | L'automazione e le interfacce paginate dipendono dagli strumenti specifici |

## Funzionalità Principali

- Non blocca la porta COM con l'applicazione desktop, monitora uno o più porte seriali per eventi Read, Write e controlli di configurazione
- Tre modalità di visualizzazione: Lista, Dump, Terminale
- Mostra timestamp, processo, porta, direzione, opcode, stato, lunghezza, flag, HEX e testo
- Ricerca ciclica per HEX e testo; HEX supporta wildcard di byte singolo `??`
- Dopo la selezione multipla, puoi copiare in formato: HEX spazio, HEX compatto, testo, array C, `bytes` Python, TSV, CSV o JSON
- `Ctrl+C` copia con il formato corrente; `Ctrl+Shift+C` copia solo dati HEX contigui
- Le sessioni vengono scritte automaticamente in un database locale protetto; dopo lo stop, esporta in CSV, TXT o RAW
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

Vedi la [Guida Utente](docs/USER_GUIDE.it.md) per il manuale dell'interfaccia, e [Troubleshooting](docs/TROUBLESHOOTING.it.md) per la risoluzione dei problemi.

## Integrazione AI

Il client AI post-installato si trova per default in:

```text
C:\Program Files\Lemon串口监控\ai\Lemon.SerialMonitor.AI.exe
```

Se hai scelto una posizione diversa durante l'installazione, usa il percorso effettivo.

Controllo rapido da riga di comando:

```powershell
& 'C:\Program Files\Lemon串口监控\ai\Lemon.SerialMonitor.AI.exe' status --json
& 'C:\Program Files\Lemon串口监azione\ai\Lemon.SerialMonitor.AI.exe' ports --json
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

Vedi la [Guida all'integrazione AI](docs/AI_INTEGRATION.md) per i passaggi dettagliati, e [Riferimento API AI](docs/AI_API_REFERENCE.md) per comandi, strumenti, campi e regole di integrità.

## Dati e Disinstallazione

Le sessioni e i file di esportazione sono salvati per default nella directory dati protetta `%ProgramData%`. Il programma di disinstallazione avvisa chiaramente: **La disinstallazione completa eliminerà permanentemente tutte le sessioni, esportazioni, impostazioni, log e stato AI generati da questo software**. I dati che devi conservare devono essere esportati o salvati prima della disinstallazione.

Puoi avviare la disinstallazione completa da "Impostazioni → App → App installate → Lemon串口监控 → Disinstalla". Il programma di disinstallazione chiude prima l'applicazione desktop, il client AI e il servizio di back-end; continua la pulizia e la verifica finale al riavvio solo se il kernel Windows sta ancora usando il driver, se la policy di avvio richiede il ripristino o se i file sono ancora bloccati dal sistema.

## Compilazione dal Codice Sorgente

Il repository include la documentazione MANUALE accreditata DOCX/PDF. Per compilare dal codice sorgente serve: Visual Studio 2022, WDK, librerie Spectre, .NET SDK, Pester e Inno Setup 6.7.3. Vedi [Istruzioni di Build](docs/BUILD.it.md) per i comandi di build, firma, test e creazione dell'installer.

> **Nota:** Se ricevi un prompt per il parametro `Actor` durante l'esecuzione di `Build-Installer.ps1`, questo indica un'invocazione anomala. Vedi la sezione **"Importante: Il parametro Actor"** nelle [Istruzioni di Build](docs/BUILD.it.md) per la soluzione.

**Nota sulla policy di esecuzione PowerShell:**

Se ricevi l'errore "Script execution is disabled on this system", puoi utilizzare una di queste due soluzioni:

1. **Esecuzione con bypass della policy** (consigliata):
```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Build-Installer.ps1 -Configuration Release
```

2. **Configurazione permanente della policy** (se necessario):
```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

Entrambi i metodi consentono l'esecuzione degli script PowerShell necessari per la build.

Vedi [Modello di Sicurezza](docs/SECURITY.it.md) e [Note di Rilascio 0.1.5](docs/RELEASE_NOTES_0.1.5.md) per i dettagli.

## Licenza MIT

Lemon Serial Monitor è un progetto open source creato da qingningmneg sotto licenza [MIT](LICENSE). La licenza MIT permette l'uso e il commercio, le modifiche, la ridistribuzione, la concessione in licenza e la vendita; la distribuzione di copie o parti sostanziali richiede il mantenimento del credito `Copyright (c) 2026 qingningmneg` e della dichiarazione di licenza MIT. Il software è fornito "come è", senza alcuna garanzia espressa o implicita; vedi [LICENSE](LICENSE) per i termini completi.

## Implementazione Indipendente

Il codice, i protocolli, i formati di sessione, i flussi di installazione e l'interfaccia di questo progetto sono implementazioni indipendenti, non includono codice binario, icone, marchi, codice privato o materiali di altri software serial.