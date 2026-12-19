# Cherrug串口监控 0.1.9 发布说明

[简体中文](RELEASE_NOTES_0.1.9.zh-CN.md) | [English](RELEASE_NOTES_0.1.9.en.md)

版本 0.1.9 是一个小的版本更新，专注于改进测试诊断和代码可维护性。

## What's Changed
- Migliorata la diagnostica dei test Pester durante la compilazione dell'installer.
- Pulizia del codice e refactoring in `CommMonitor.Service.Tests`.

## Installation and Security
La versione 0.1.9 utilizza ancora un certificato di test locale, non WHQL Microsoft, Attestation o firma di produzione. I file di rilascio non hanno una catena di fiducia Microsoft per la produzione e nessun timestamp pubblico RFC 3161; la firma di test locale non è un sostituto per la firma del rilascio di produzione.

La versione 0.1.9 non esegue una sovrascrittura in loco di una installazione moderna esistente. Non sovrascrivere direttamente un servizio in esecuzione, un driver caricato o un record di installazione protetto.

## Upgrade and Uninstall
Per aggiornare da una versione precedente, arrestare il monitoraggio e esportare o eseguire il backup dei dati che devono essere conservati, quindi eseguire una disinstallazione completa con lo strumento di disinstallazione della vecchia versione. Riavviare quando richiesto e attendere il completamento della pulizia prima di installare 0.1.9. Non eseguire la sovrascrittura in loco della vecchia versione.

La disinstallazione completa elimina permanentemente le sessioni, le esportazioni, le impostazioni, i log, la cache e lo stato AI di questo software, insieme ai servizi, driver, filtri, certificati e file di programma posseduti dal software. Prima copiare qualsiasi dato che deve essere conservato al di fuori delle directory gestite dal software.

[MIT LICENSE](../LICENSE)
