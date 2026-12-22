# Cherrug Serial Monitor 0.1.13 Release Notes

[简体中文](RELEASE_NOTES_0.1.13.zh-CN.md) | [English](RELEASE_NOTES_0.1.13.en.md) | [Italiano](RELEASE_NOTES_0.1.13.it.md) | [中文简体](RELEASE_NOTES_0.1.13.md)

0.1.13 is a maintenance release that fixes PowerShell module export issues, ensuring Pester tests run correctly in Windows environments.

## Changes

### Fixed
- Exported `New-CherrugSerialMonitorWindowsOwnershipProbeCapability` in `scripts/CherrugSerialMonitor.InstallHelpers.psm1` to resolve `CommandNotFoundException` during Pester tests.
- Added missing wrapper function `Invoke-CherrugSerialMonitorWindowsProfilePathExpansionProbe` in `scripts/CherrugSerialMonitor.InstallHelpers.psm1` to ensure correct naming convention and test compatibility.

### Changed
- Updated version references from 0.1.12 to 0.1.13 across all project files, build scripts, and documentation.

## Release Files

Six publicly loadable files:

1. `CherrugSerialMonitor-Setup-x64.exe`
2. `Cherrug串口监控-完整操作手册-zh-CN.pdf`
3. `RELEASE-NOTES.md`
4. `BUILD-INFO.json`
5. `LICENSE.txt`
6. `SHA256SUMS.txt`

SHA256SUMS.txt covers the other five assets. After downloading, verify against the list of the same version before running Setup.

## Installation and Security

0.1.13 still uses local test certificates without Microsoft WHQL, Attestation, or production signatures. Release files lack the Microsoft production trust chain and RFC 3161 public timestamps; local test signing is not a substitute for production release signing.

The installer verifies the payload, certificates, and hashes, and may enable `TESTSIGNING` after importing the public certificate. System policy changes and loading port class filters may require a restart. The software does not disable Secure Boot; installation will halt when Secure Boot is enabled or organizational policy prohibits `TESTSIGNING`.

0.1.13 will not perform in-place upgrades of existing modern installations. Do not directly overwrite running services, loaded drivers, or protected installation records.

## Functional Boundaries

- Monitoring is passive and read-only: The desktop application and AI client do not open monitored serial ports; the kernel filter driver only duplicates read, write, and supported control events that have already occurred.
- The software does not provide active sending, injection, modification, blocking, or serial data replay.
- CLI and MCP work only through protected local interfaces and persist captured events via paginated reading. They do not listen on HTTP/TCP or provide arbitrary file access.

## Verification Evidence Boundaries

0.1.13 continues the historical baseline, adding acceptance of new physical serial devices or Windows Server kernel driver end-to-end acceptance. Critical environments must still follow historical baseline documentation for verification.

## Updates and Uninstall

To update from an older version, first stop the monitor, export or back up data you need to retain, and then perform a full uninstall using the old version's uninstaller. Wait for cleanup to finish after restart, then install 0.1.13. Do not perform in-place overwrites of old versions.

A full uninstall permanently deletes the software's sessions, exports, settings, logs, cache, and AI state, as well as software-owned services, drivers, filters, certificates, and program files. First, copy data you must retain outside the software management directory.

[MIT LICENSE](../LICENSE)