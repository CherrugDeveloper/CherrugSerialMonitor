# Cherrug Serial Monitor 0.1.6 Release Notes

[简体中文](RELEASE_NOTES_0.1.6.zh-CN.md) | [English](RELEASE_NOTES_0.1.6.en.md) | [中文简体](RELEASE_NOTES_0.1.6.md)

Version 0.1.6 is a maintenance and release-integrity update. It focuses on version consistency verification and fixing README test failures; it is not a release of new capture, UI, or AI features.

## What Changed

### Fixed
- Resolved README test failures by updating README files with correct installer asset names and version references
- Fixed self-referencing link in README.md: changed `[Italiano](README.md)` to `[Italiano](README.it.md)`
- Added fork attribution to README files: project forked from qingningmneg/CherrugSerialMonitor, maintained by CherrugDeveloper
- Updated README.md front matter to include "Windows Server 2019/2022/2025 x64" requirement

### Changed
- Updated README.zh-CN.md with corrected download links pointing to CherrugDeveloper repository
- Added CherrugSerialMonitor-Setup-x64.exe download badge to README.md and README.zh-CN.md

## Release Assets

Each 0.1.6 public release directory contains only six files that can be uploaded publicly:

1. `CherrugSerialMonitor-Setup-x64.exe`
2. `CherrugSerialMonitor-User-Manual-zh-CN.pdf`
3. `RELEASE-NOTES.md`
4. `BUILD-INFO.json`
5. `LICENSE.txt` ([MIT](../LICENSE))
6. `SHA256SUMS.txt`

The `SHA256SUMS.txt` covers only other five assets besides the manifest itself. Verify the same-version manifest before running Setup.

## Installation and Security

Version 0.1.6 still uses a local test certificate, not Microsoft WHQL, Attestation, or production signing. The release files have no Microsoft production trust chain and no RFC 3161 public timestamp; local test signing is not a substitute for production release signing.

Setup verifies the payload, certificate, and hashes, imports the public certificate after explicit consent, and enables `TESTSIGNING` when required. Changes to system policy and loading the Ports class filter may require a restart. The software does not disable Secure Boot; installation stops when Secure Boot is enabled or organizational policy prohibits `TESTSIGNING`.

Version 0.1.6 does not perform an in-place overwrite of an existing modern installation. Do not directly overwrite a running service, loaded driver, or protected installation record.

## Functional Boundaries

- Monitoring is passive and read-only: the desktop application and AI client do not open the monitored COM port, and the kernel filter driver only copies read, write, and supported control events that have already occurred.
- The software does not provide active sending, injection, modification, blocking, or replay of serial data.
- The CLI and MCP work only through protected local interfaces and read persisted capture events through pagination. They do not listen on HTTP/TCP or provide arbitrary file access.

## Evidence Boundary

Version 0.1.6 continues the historical baseline without adding new physical serial device acceptance or Windows Server kernel-driver end-to-end acceptance. Important environments must still follow the historical baseline documentation for validation.

## Upgrade and Uninstall

To update from an older version, stop monitoring and export or back up the data you need to keep, then perform a full uninstall with the old version's uninstaller. Restart when prompted and wait for cleanup to finish before installing 0.1.6. Do not overwrite the old version in place.

Full uninstall permanently deletes this software's sessions, exports, settings, logs, caches, and AI state, along with the services, driver, filter, certificates, and program files owned by the software. First copy any data that must be retained outside the software-managed directories.