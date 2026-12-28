# Cherrug Serial Monitor 0.1.5 Release Notes

[简体中文](RELEASE_NOTES_0.1.5.zh-CN.md) | [English](RELEASE_NOTES_0.1.5.en.md) | [中文简体](RELEASE_NOTES_0.1.5.md)

Version 0.1.5 is a maintenance and release-integrity update. It focuses on version consistency verification and test suite optimization; it is not a release of new capture, UI, or AI features.

## What Changed

- The [Chinese release notes](RELEASE_NOTES_0.1.5.zh-CN.md) and this English edition are maintained in parallel.
- The [Simplified Chinese edition](RELEASE_NOTES_0.1.5.md) corresponds to this English edition.
- The root [**MIT License**](../LICENSE) is the canonical license text. Individuals and companies may use the software free of charge, including for commercial and for-profit purposes, and may modify, merge, publish, redistribute, sublicense, and sell copies. Any copy or substantial portion of the software must retain the `Copyright (c) 2026 qingningmneg` copyright notice and the MIT license notice.
- The installed files include `docs\LICENSE.txt`. Setup also retains the third-party source and license notice for the Inno Setup Simplified Chinese translation; a third-party translation helps with understanding but does not replace the corresponding canonical license text.
- The public Release includes a separate `LICENSE.txt` as its sixth public file.
- The README, installation, build, security, discovery, and download copy is now equivalent in Chinese and English.
- The product version, Windows file version, installer, installation, uninstall, build, and release verifier are fully aligned to product version `0.1.5`; the Windows file version is synchronized to `0.1.5.0`.

## Release Assets

Each 0.1.5 public release directory contains only six files that can be uploaded publicly:

1. `CherrugSerialMonitor-Setup-x64.exe`
2. `CherrugSerialMonitor-User-Manual-zh-CN.pdf`
3. `RELEASE-NOTES.md`
4. `BUILD-INFO.json`
5. `LICENSE.txt`
6. `SHA256SUMS.txt`

The `SHA256SUMS.txt` covers only other five assets besides the manifest itself. Verify the same-version manifest before running Setup.

## Installation and Security

Version 0.1.5 still uses a local test certificate, not Microsoft WHQL, Attestation, or production signing. The release files have no Microsoft production trust chain and no RFC 3161 public timestamp; local test signing is not a substitute for production release signing.

Setup verifies the payload, certificate, and hashes, imports the public certificate after explicit consent, and enables `TESTSIGNING` when required. Changes to system policy and loading the Ports class filter may require a restart. The software does not disable Secure Boot; installation stops when Secure Boot is enabled or organizational policy prohibits `TESTSIGNING`.

Version 0.1.5 does not perform an in-place overwrite of an existing modern installation. Do not directly overwrite a running service, loaded driver, or protected installation record.

## Functional Boundaries

- Monitoring is passive and read-only: the desktop application and AI client do not open the monitored COM port, and the kernel filter driver only copies read, write, and supported control events that have already occurred.
- The software does not provide active sending, injection, modification, blocking, or replay of serial data.
- The CLI and MCP work only through protected local interfaces and read persisted capture events through pagination. They do not listen on HTTP/TCP or provide arbitrary file access.

## Evidence Boundary

Version 0.1.5 continues the historical baseline, adding no new physical serial-device acceptance or Windows Server kernel-driver end-to-end acceptance. Important environments must still follow the historical baseline documentation for validation.

## Upgrade and Uninstall

To update from an older version, stop monitoring and export or back up the data you need to keep, then perform a full uninstall with the old version's uninstaller. Restart when prompted and wait for cleanup to finish before installing 0.1.5. Do not overwrite the old version in place.

Full uninstall permanently deletes this software's sessions, exports, settings, logs, caches, and AI state, along with the services, driver, filter, certificates, and program files owned by the software. First copy any data that must be retained outside the software-managed directories.