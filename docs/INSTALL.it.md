# Installazione e Disinstallazione di Cherrug串口监控

[简体中文](INSTALL.zh-CN.md) | [English](INSTALL.en.md) | [Italiano](INSTALL.it.md)

Questo documento spiega l'installazione, il riavvio, la verifica, la migrazione e la disinstallazione completa del pacchetto di installazione ufficiale. Gli utenti normali non hanno bisogno di aprire la console, basta fare doppio clic sull'installer.

## Prima dell'Installazione

L'installer accetta i seguenti target x64 compatibili:

- Windows 10, Windows 11 (incluso 24H2)
- Windows Server 2019, 2022, 2025, 2026 Desktop Experience
- Windows Server 2019, 2022, 2025, 2026 Server Core

L'installazione richiede i permessi di amministratore locale. Il driver utilizza attualmente un certificato di test locale, non una firma digitale ufficiale Microsoft, quindi sono richiesti ulteriori condizioni:

- Secure Boot deve essere disabilitato; l'installer si arresta se rileva Secure Boot attivo.
- Se BitLocker o la crittografia del dispositivo sono attivate, verificare di avere la chiave di recupero disponibile.
- L'installer potrebbe abilitare `TESTSIGNING`, una modifica che richiede un riavvio per effettuare i cambiamenti.
- Computer gestiti aziendali devono prima ottenere l'autorizzazione dell'amministratore o del team di sicurezza.

L'installer non disabilita Secure Boot, non mette in pausa né modifica BitLocker, e non utilizza `nointegritychecks` per bypassare i meccanismi di sicurezza di Windows.

I file di installazione versione 0.1.15 utilizzano firma digitale locale di test, senza catena di fiducia Microsoft né marcatura temporale pubblica RFC 3161. Il certificato di test deve essere importato dopo che l'installer ha ottenuto i permessi di amministratore, quindi il primo avvio potrebbe mostrare SmartScreen o "Editore sconosciuto"; questo non è una firma di codice ufficiale. Eseguire l'installer solo dalla pagina Releases del progetto e verificare lo SHA-256.

## Verifica del File dopo il Download

Scaricare l'installazione solo dalla pagina GitHub Releases del progetto. La pagina di rilascio fornisce anche `SHA256SUMS.txt` per la verifica opzionale con PowerShell:

```powershell
Get-FileHash '.\CherrugSerialMonitor-Setup-x64.exe' -Algorithm SHA256
```

Lo SHA-256 mostrato deve corrispondere a quello della stessa pagina di rilascio. Non eseguire il file se l'origine o l'hash non coincidono.

## Installazione Rapida

1. Fare doppio clic su `CherrugSerialMonitor-Setup-x64.exe`.
2. Se Windows mostra SmartScreen o "Controllo Account Utente", continuare solo se l'origine del download e lo SHA-256 coincidono con il rilascio corrente.
3. Leggere attentamente le informazioni sul certificato di test, accettare e continuare.
4. Selezionare la posizione di installazione del programma desktop. Predefinito:

   ```text
   C:\Program Files\Cherrug串口监控
   ```

5. Selezionare se creare un collegamento desktop.
6. Verificare la modalità di installazione, la destinazione e le informazioni sulla firma digitale nella pagina "Preparazione all'Installazione".
7. Cliccare "Installa". L'installer verifica automaticamente il carico, i certificati, il sistema, le directory e lo stato esistente.
8. Al termine dell'installazione, seguire le istruzioni per il riavvio. Non valutare l'operatività del driver prima del riavvio.

Durante l'installazione, se appare una finestra di conferma del certificato Windows, verificare che l'impronta digitale mostrata corrisponda a quella del file `BUILD-INFO.json` dello stesso rilascio; in caso di discrepanza scegliere "No" e annullare l'installazione.

Il processo di installazione completa automaticamente le seguenti operazioni:

- Verifica dell'elenco SHA-256 di tutti i file nel pacchetto installer.
- Verifica della relazione tra firme di driver, directory e certificati di test.
- Importazione precisa del certificato pubblico nel portafoglio certificati Root e TrustedPublisher locale.
- Abilitazione di `TESTSIGNING` se necessario.
- Installazione del driver di filtro seriale e del servizio in background LocalSystem.
- Aggiunta del filtro alla lista dei filtri di classe Ports, mantenendo gli altri inserimenti esistenti e l'ordine.
- Installazione del programma desktop, interfaccia AI/righe di comando, documentazione, voce Start Menu e programma di disinstallazione.
- Scrittura di un registro di installazione protetto con integrità, per rollback in caso di fallimento e disinstallazione successiva.

Se lo script di installazione rileva discrepanze in identità, percorsi, permessi, hash o firme, si arresta e tenta di annullare le operazioni completate.

## Posizione di Installazione

La finestra di selezione dell'installer indica la posizione del programma desktop. Per evitare che gli utenti possano sostituire file ad alto privilegio da parte di un servizio, le seguenti directory sono fisse e protette dall'installer:

- File di servizio e driver: directory core interna sotto `%ProgramFiles%`
- Sessioni, esportazioni e log: directory dati interna sotto `%ProgramData%`
- Stato di installazione e helper di disinstallazione: `%ProgramData%\CherrugSerialMonitor\Installer`
- Lease AI dell'utente autorizzato corrente: `%LocalAppData%\CherrugSerialMonitor\AI`

Queste directory interne non vanno modificate manualmente. Il file principale del programma desktop è `Cherrug.SerialMonitor.exe`. Dopo l'installazione della versione desktop, avviare dal collegamento Start Menu o Desktop, oppure aprire direttamente il manuale PDF completo dal menu Start.

## Windows Server

La versione Desktop Experience installa il programma desktop completo, servizio, driver, interfaccia AI e documentazione.

Server Core salta automaticamente il programma desktop WPF e i collegamenti, installando solo:

- Driver di filtro seriale
- Servizio di acquisizione in background
- Interfaccia AI/MCP/righe di comando
- File di supporto per stato, installazione e disinstallazione
- Documentazione

Server Core utilizza l'interfaccia righe di comando AI o MCP per le operazioni. L'installer accetta solo le costruzioni note 2019, 2022, 2025; le costruzioni Sconosciute del Server vengono bloccate per evitare di considerarle versioni compatibili non verificate.

Windows Server 2022/2025 sono stati testati su GitHub Hosted Desktop Runner per identificazione della piattaforma, verifica e controllo contratto di installazione, ma senza caricamento del driver kernel. Server Core ha solo test di contratto della disposizione dei componenti; il Server 2019 non è stato eseguito in task auto-gestiti. Prima della versione 0.1.0 non esistevano test end-to-end su macchine reali o virtuali per driver, riavvio, acquisizione, AI e disinstallazione, quazi queste versioni sono solo obiettivi di compatibilità, non certificazioni hardware completate. Gli ambienti critici devono prima completare la verifica end-to-end su macchine di test della stessa versione.

## Migrazione da Installazione Manuale Precedente

Se sul computer esistono versioni precedenti installate tramite script del progetto, l'installer mostra la modalità "Migrazione". La migrazione si esegue solo se record di installazione precedente, backup, percorsi servizio, pacchetto driver, filtri e certificati possono essere mutualmente verificati.

Il processo di migrazione crea prima un backup protetto, ferma il servizio esistente, sposta i file vecchi e installa la nuova versione. In caso di fallimento durante il processo, ripristina i servizi e file precedenti secondo i record transazionali. Se vengono rilevate identità sconosciute, pacchetti driver candidati multipli o file modificati precedenti, la migrazione viene rifiitata; non eliminare manualmente i record e forzare l'overwrite.

## Verifica Dopo il Riavvio

 sistema desktop:

1. Aprire Cherrug串口监控.
2. Cliccare "Aggiorna porte".
3. La barra di stato deve mostrare che il servizio è connesso e lo stato del driver non deve mostrare fonte dati di test in sviluppo.
4. Selezionare una porta e cliccare "Avvia", lasciando che il software business originale completi una reale operazione di invio/ricezione.
5. Nell'elenco devono apparire eventi Read, Write o Ioctl.

Se il computer non ha dispositivi seriale attualmente disponibili, il servizio in background deve rimanere attivo. Dopo aver cliccato "Aggiorna porte", mostrare "Servizio connesso", elenco porte vuoto e driver temporanemente non disponibile è uno stato normale; dopo aver collegato un vero dispositivo seriale, aggiornare nuovamente senza necessario reinstallare per questo stato.

Gli amministratori possono eseguire lo script di stato fornito con l'installazione:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass `
  -File "$env:ProgramData\CherrugSerialMonitor\Installer\scripts\Get-CommMonitorStatus.ps1"
```

Lo stato deve essere verificato attentamente: piattaforma, Secure Boot, TESTSIGNING, certificati di test, filtri di classe Ports, driver e servizio, dispositivi di controllo e se necessario riavvio.

## Aggiornamento in Uso Normale

L'installer corrente 0.1.15 non esegue sovrascrittura in-place su installazione esistente con nuova versione. Quando viene rilasciata una nuova versione:

1. Interrompere il monitoraggio.
2. Esportare o eseguire backup dei dati da conservare.
3. Disinstallare completamente usando il programma di disinstallazione della vecchia versione.
4. Riavviare e attendere il completamento della pulizia.
5. Installare la nuova versione.

Non sovrascrivere direttamente servizi, driver o file di stato in esecuzione.

## Disinstallazione Completa

Ingresso consigliato:

1. Aprire le "Impostazioni" di Windows.
2. Vai su "Applicazioni" → "Applicazioni installate".
3. Trovare "Cherrug串口监控".
4. Cliccare "Disinstalla".
5. Leggere l'avviso di cancellura dati e confermare.
6. Consentire i permessi di amministratore.
7. Se richiesto riavvio, salvare il lavoro e riavviare; dopo il riavvio il programma di disinstallazione continuerà automaticamente e verificherà i risultati.

Gli amministratori che riscontrano problemi con l'ingresso delle impostazioni possono eseguire il programma di disinstallazione nella directory protetta degli installer con privilegi elevati:

```text
%ProgramData%\CherrugSerialMonitor\Installer\unins000.exe
```

È normale che gli utenti normali non possano navigare in quella directory protetta; la disinstallazione quotidiana deve sempre usare l'ingresso Windows Impostazioni.

La disinstallazione completa cancellerà permanentemente:

- Programma desktop, client AI, documentazione e collegamenti
- Servizio in background e driver filtro seriale
- Voce di filtro di classe Ports aggiunta da questo software
- Certificato di test effettivamente posseduto da questa installazione
- Sessioni, esportazioni, impostazioni, log, cache e stato AI
- Registri di installazione, backup di migrazione e compiti di continuazione disinstallazione

La disinstallazione si basa solo sui registri di installazione protetti e l'identità precisa degli oggetti per pulire, senza eliminare altri software con nomi generici. Se il percorso del servizio, INF del driver, impronta certificato o identità file non coincidono, si arresta la cancellazione corrispondente per evitare distruzione accidentale di oggetti esterni.

Se l'installatore ha abilitato `TESTSIGNING`, la disinstallazione lo riporterà disattivato e richiederà un riavvio; se `TESTSIGNING` era già attivo prima dell'installazione, la disinstallazione non modificherà la policy utente corrente.

L'inizio della disinstallazione chiuderà attivamente il programma desktop, client AI e servizio in background. I file utente non dovrebbero richiedere riavvio solo perché questo software è ancora in esecuzione; i filtri di classe Ports, il driver kernel, le policies di avvio o le lock file di Windows potrebbero comunque richiedere completamento dopo il riavvio.

## Conservare i Dati Prima della Disinstallazione

Metodo più semplice: fermare il monitoraggio nel programma desktop, esportare in CSV, TXT o RAW, e copiare i file esportati al di fuori della directory dati del software.

Per conservare il database di sessioni completo, fermare il monitoraggio, quindi eseguire backup dell'intera directory Sessions da amministratore, includendo i file `-wal` e `-shm` con lo stesso nome. Non limitarsi a copiare solo il database principale e poi eliminare i file WAL.

## Disinstallazione con Errori

- File bloccati: chiudere il programma desktop e strumenti che utilizzano i file, quindi riavviare secondo le istruzioni.
- Dopo il riavvio rimangono residui: non eliminare manualmente servizi o registro. Conservare log di disinstallazione e messaggi, raccogliere lo stato su [Troubleshooter](TROUBLESHOOTING.md).
- Registro di installazione danneggiato o perso: la disinstallazione rifiuta di indovinare proprietà per nome. Questa situazione richiede il ripristino del record protetto della stessa versione o verifica manuale, non pulizia con wildcard.
- Porta seriale originale anomala dopo l'installazione: fermare il monitoraggio, eseguire disinstallazione completa e riavviare; conservare log del software business, output di stato e eventi di sistema Windows per la localizzazione.

## Log di Installazione

Il programma di installazione può mostrare errori nella pagina di errore. I log Inno Setup, i risultati transazionali protetti e gli eventi di servizio/driver Windows sono le prove principali per la localizzazione dei problemi di installazione. Al momento di una segnalazione, allegare:

- Versione Windows e numero di build
- Desktop Experience o Server Core
- Orari esatti di installazione/disinstallazione
- Testo completo dell'errore dell'installer
- Eventuale riavvio effettuato
- Stato di Secure Boot, BitLocker e `TESTSIGNING`