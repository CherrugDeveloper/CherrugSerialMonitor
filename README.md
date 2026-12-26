# CherrugSerialMonitor

[Italiano](README.it.md) | [English](README.en.md) | [中文](README.zh-CN.md)

[![Latest Version](https://img.shields.io/github/v/release/CherrugDeveloper/CherrugSerialMonitor?display_name=tag&sort=semver&label=release)](https://github.com/CherrugDeveloper/CherrugSerialMonitor/releases/latest) [![Total Downloads](https://img.shields.io/github/downloads/CherrugDeveloper/CherrugSerialMonitor/total?label=downloads)](https://github.com/CherrugDeveloper/CherrugSerialMonitor/releases) [![MIT License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

[![Download CherrugSerialMonitor-Setup-x64.exe](https://img.shields.io/badge/download-Cherrug.SerialMonitor-Setup-x64.exe-blue?logo=download)](https://github.com/CherrugDeveloper/CherrugSerialMonitor/releases/latest/download/CherrugSerialMonitor-Setup-x64.exe)

MIT | Uso commerciale | Windows x64 | Windows Server 2019/2022/2025/2026 x64 | Monitoraggio porta seriale | COM port monitoring | Serial packet capture | Serial sniffer | Serial communication analysis | CLI | MCP | AI-assisted hardware/software debugging | Copyright (c) 2026 qingningmneg | MIT License Statement

0.1.0 storica: test su Windows 11 x64 fisico

CherrugSerialMonitor è uno strumento gratuito e open source (licenza MIT) per il monitoraggio della porta seriale COM in modalità sola lettura, che permette l'uso commerciale. È ideale per il monitoraggio di porte COM, il catturamento di pacchetti seriali e l'analisi dei protocolli di comunicazione. Compatibile con Windows 10/11 x64 e Windows Server 2019/2022/2025/2026 x64.

Il driver di filtro a livello kernel copia solo gli eventi di lettura, scrittura e controllo completati; l'applicazione desktop non apre né occupa direttamente la porta COM monitorata; l'interfaccia WPF, CLI e MCP supportano ispezione interattiva, automazione e debug AI per hardware/software. Compatibile con Windows 10/11 x64 e Windows Server 2019/2022/2025/2026 x64.

当前版本为 `0.1.17`

La versione corrente è `0.1.17`, rilasciata sotto licenza MIT. È consentito l'uso personale e commerciale (compreso l'uso a fini di profitto e vendita), modifiche, redistribuzione, concessione in licenza e vendita. La distribuzione di copie o parti sostanziali del software richiede il mantenimento del credito `Copyright (c) 2026 qingningmneg` e della dichiarazione di licenza MIT. Questo progetto è un fork del progetto originale `Cherrug Serial Monitor` di `qingningmneg`, mantenuto come `CherrugDeveloper`.

Vedi la [0.1.17 版本发布说明](docs/RELEASE_NOTES_0.1.17.zh-CN.md).

## 3 Minuti per Iniziare il Monitoraggio

1. Aprire il software che normalmente utilizza la porta seriale e conettersi al dispositivo in modo standard.
2. Aprire CherrugSerialMonitor e cliccare "Aggiorna porte".
3. Selezionare le porte da monitorare e inserire un nome file per la sessione, ad esempio `board-test.db`.
4. Cliccare "Avvia".
5. Far sì che il software originale invi o riceva dati realmente.
6. Passare tra **Elenco**, **Dump**, **Terminale** per visualizzare i dati.
7. Al termine, prima cliccare "Ferma", poi copiare o esportare i dati necessari.

Se l'elenco è vuoto, verificare di aver cliccato "Avvia" e che il software originale abbia effettivamente letto o scritto nella stessa porta COM dopo l'avvio del monitor. Lo strumento di monitoraggio non invia dati attivamente verso il dispositivo.

## Funzionalità Principali

- Monitora eventi Read, Write e controlli di configurazione su uno o più porte seriali senza occupare la porta COM dall'applicazione desktop
- Tre modalità di visualizzazione: **Elenco**, **Dump**, **Terminale**
- Visualizza timestamp, processo, porta, direzione, opcode, stato, lunghezza, flag, HEX e testo
- Ricerca ciclica per HEX e testo; HEX accetta `??` come wildcard di un singolo byte
- Dopo la selezione multipla, puoi copiare in formato: HEX spazio, HEX compatto, testo, array C, `bytes` Python, TSV, CSV o JSON
- `Ctrl+C` usa il formato di copia selezionato corrente; `Ctrl+Shift+C` copia solo i dati HEX contigui
- Le sessioni vengono scritte automaticamente in un database locale protetto; dopo lo stop, esporta in CSV, TXT o RAW
- L'interfaccia AI locale supporta: stato, porte, inizio/pausa/riavvio/ferma, elenco sessioni, lettura paginata, attesa eventi nuovi, esportazione e descrizione protocollo
- L'interfaccia AI fornisce un server MCP stdio standard. L'interfaccia AI non espone porte HTTP e non accetta invio, iniezione, replay o accesso a file arbitrario
- Disinstallazione grafica completa che rimuove in modo preciso file, servizi, driver, filtri, certificati e dati secondo i registri di installazione protetti

## Obiettivi di Compatibilità

- Windows 10 x64
- Windows 11 x64 (incluso 24H2)
- Windows Server 2019 x64 (Desktop Experience / Server Core)
- Windows Server 2022 x64 (Desktop Experience / Server Core)
- Windows Server 2025 x64 (Desktop Experience / Server Core)
- Windows Server 2026 x64 (Desktop Experience / Server Core)

Server Core non installa l'applicazione desktop WPF. Installa solo il driver, il servizio in background, le interfacce AI/righe di comando e la documentazione. L'installer rifiuta build x86, ARM64, build Windows Server sconosciute e ambienti con Secure Boot abilitato.

Vedi la [0.1.17 版本发布说明](docs/RELEASE_NOTES_0.1.17.zh-CN.md).

## Differenze rispetto ai Traditional Serial Terminal/Assistant

| Aspetto | CherrugSerialMonitor | Traditional Serial Terminal/Assistant |
|---------|----------------------|---------------------------------------|
| Relazione con COM port | L'interfaccia desktop non apre né detiene il controllo della porta COM monitorata; il driver kernel filtra le attività di lettura/scrittura già avvenute | Gli strumenti aprono direttamente la porta COM e partecipano alla comunicazione |
| Direzione dati | Solo monitoraggio in lettura; non invia, inietta né riproduce dati | Solitamente permette l'invio attivo di dati |
| Debug AI | Attraverso CLI/MCP locale protetto, ispezione paginata degli eventi catturati per il debug AI hardware/software | L'automazione e le interfacce paginate dipendono dagli strumenti specifici |

## Dati e Disinstallazione Completa

Le sessioni e i file di esportazione vengono salvati per default in una directory dati protetta `%ProgramData%`. Il programma di disinstallazione avvisa chiaramente: **una disinstallazione completa elimina permanentemente tutte le sessioni, esportazioni, impostazioni, log e stato AI generati da questo software**. Prima della disinstallazione, esportare o eseguire backup di qualsiasi dato da conservare.

Si può avviare la disinstallazione completa da **Impostazioni → App → App installate**, selezionare **CherrugSerialMonitor**, e scegliere **Disinstalla**. Il programma di disinstallazione chiude prima l'applicazione desktop, il client AI e il servizio in background. La pulizia si basa sui registri di installazione protetti e sull'identità esatta degli oggetti; se un'identità non corrisponde, la disinstallazione ferma quella cancellazione anziché indovinare la proprietà. Solo quando il kernel Windows sta ancora utilizzando il driver, una policy di avvio richiede il ripristino o un file resta bloccato dal sistema, la disinstallazione pianifica un riavvio per completare la pulizia e verificare nuovamente gli oggetti rimanenti.

## Guida All'Installazione

Vedi [Installazione e Disinstallazione](docs/INSTALL.it.md) per dettagli completi.

## Guida Utente

Vedi [Guida Utente](docs/USER_GUIDE.it.md) per le istruzioni complete dell'interfaccia.

## Risoluzione Problemi

Vedi [Risoluzione Problemi](docs/TROUBLESHOOTING.it.md) per la risoluzione dei problemi.

## Integrazione AI

Il client AI installato si trova per default in:

```text
C:\Program Files\CherrugSerialMonitor\ai\Cherrug.SerialMonitor.AI.exe
```

Se hai scelto una posizione diversa durante l'installazione, usa il percorso effettivo.

Controlli rapidi da riga di comando:

```powershell
& 'C:\Program Files\CherrugSerialMonitor\ai\Cherrug.SerialMonitor.AI.exe' status --json
& 'C:\Program Files\CherrugSerialMonitor\ai\Cherrug.SerialMonitor.AI.exe' ports --json
```

Esempio di configurazione MCP:

```json
{
  "mcpServers": {
    "lemon-serial-monitor": {
      "command": "C:\\Program Files\\CherrugSerialMonitor\\ai\\Cherrug.SerialMonitor.AI.exe",
      "args": ["mcp"]
    }
  }
}
```

Vedi [Guida all'Integrazione AI](docs/AI_INTEGRATION.it.md) per i passaggi dettagliati, e [Riferimento API AI](docs/AI_API_REFERENCE.it.md) per comandi, strumenti, campi e regole di integrità.

## Compilazione dal Codice Sorgente

Il repository include la documentazione MANUALE accreditata DOCX/PDF. Per compilare dal codice sorgente serve: Visual Studio 2022, WDK, librerie Spectre, .NET SDK, Pester e Inno Setup 6.7.3. Vedi [Istruzioni di Build](docs/BUILD.it.md) per i comandi di build, firma, test e creazione dell'installer.

> **Nota:** Se ricevi un prompt per il parametro `Actor` durante l'esecuzione di `Build-Installer.ps1`, questo indica un'invocazione anomala. Vedi la sezione **"Importante: Il parametro Actor"** nelle [Istruzioni di Build](docs/BUILD.it.md) per la soluzione.

**Nota sulla policy di esecuzione PowerShell:**

Se incontri l'errore "Script execution is disabled on this system", puoi utilizzare uno di questi due metodi:

1. **Esecuzione con bypass della policy** (consigliata):
   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Build-Installer.ps1 -Configuration Release
   ```

2. **Configurazione permanente della policy** (se necessario):
   ```powershell
   Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
   ```

Entrambi i metodi abilitano gli script PowerShell necessari per il processo di build.

Vedi il [Modello di Sicurezza](docs/SECURITY.it.md) per i limiti di sicurezza e il modello di minaccia.

## Licenza MIT

CherrugSerialMonitor è un progetto open source creato da qingningmneg sotto licenza [MIT](LICENSE). La licenza MIT permette l'uso e il commercio, le modifiche, la ridistribuzione, la concessione in licenza e la vendita; la distribuzione di copie o parti sostanziali richiede il mantenimento del credito `Copyright (c) 2026 qingningmneg` e della dichiarazione di licenza MIT. Questo progetto è un fork del progetto originale `Cherrug Serial Monitor` di `qingningmneg`. Il software è fornito "come è", senza garanzie espresse o implicite; vedi [LICENSE](LICENSE) per i termini completi.

## Implementazione Indipendente

Il codice, i protocolli, i formati di sessione, i flussi di installazione e l'interfaccia di questo progetto sono implementazioni indipendenti. Non contiene codice binario, icone, marchi, codice privato o materiali da altri software serial-port.

## Cronologia Versioni

- **0.1.17** (2026-12-25): Aggiornamento versione a 0.1.17 dopo correzioni di compatibilità Pester test. Migliorata la robustezza di `ServiceStorageBoundary` nel gestire `UnauthorizedAccessException` quando si valida la proprietà dei file e directory.
- **0.1.15** (2026-12-23): Aggiornamento versione 0.1.15
- **0.1.13** (2026-12-20): Risoluzione failure test AppArchitectureTests tramite allineamento versione assembly
- **0.1.10** (2026-12-19): Risoluzione failure nei test Pester tramite alias e aggiornamento coerenza assembly
- **0.1.9** (2026-12-19): Aggiornamento versione con miglioramenti di test e correzioni di diagnostica
- **0.1.8** (2026-12-17): Aggiornamento versione con correzioni minori e aggiornamento Sicurezza SQLite
- **0.1.7** (2026-12-17): Aggiornamento versione con correzioni minori
- **0.1.6** (2026-12-16): Aggiornamento di integrità e correzioni
- **0.1.15** (2026-12-15): Aggiornamento con nuove funzionalità
- **0.1.0**: Basestazione storica