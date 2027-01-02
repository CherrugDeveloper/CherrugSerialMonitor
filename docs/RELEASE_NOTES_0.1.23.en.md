# Cherrug Serial Monitor 0.1.23 Release Notes

[简体中文](RELEASE_NOTES_0.1.23.zh-CN.md) | [English](RELEASE_NOTES_0.1.23.en.md)

[Italiano](RELEASE_NOTES_0.1.23.it.md) | [中文简体](RELEASE_NOTES_0.1.23.md)

0.1.23 is a maintenance release.

## Changes

### Fixed
- Fixed 443 Windows-only Pester test failures, including missing wrapper functions, invalid SID values, path canonicalization failures, license AST test mismatches, and temporary file issues.
- Added 7 missing `CherrugSerialMonitor-*` wrapper functions in `scripts/CherrugSerialMonitor.InstallHelpers.psm1` delegating to `CherrugMonitor-*` core implementations.
- Fixed 24 occurrences of invalid SID `S-1-5-21-111-222-333-1001` to valid `S-1-5-21-1-2-3-1001` in `tests/powershell/InstallerTransaction.Tests.ps1`.
- Fixed license copy logic in `scripts/Build-All.ps1` so `$licenseSource` variable correctly passes AST checks, and added missing `$rootLicenseOutput` copy.

### Changed
- Version bumped from 0.1.22 to 0.1.23 (three-segment version) and 0.1.23.0 (four-segment FileVersion) across all .csproj, package.json, scripts, documentation, and installer files.

## Release Files

1. `CherrugSerialMonitor-Setup-x64.exe`
2. `Cherrug串口监控-完整操作手册-zh-CN.pdf`
3. `RELEASE-NOTES.md`
4. `BUILD-INFO.json`
5. `LICENSE.txt`
6. `SHA256SUMS.txt`

SHA256SUMS.txt covers the other five assets. After downloading, verify against the list of the same version before running Setup.

## Installation and Security

0.1.23 still uses a local test certificate, with no Microsoft WHQL, Attestation, or production signing. Release files have no Microsoft production trust chain and no RFC 3161 public timestamp; local test signing is not a substitute for production release signing.

The installer verifies payload, certificate, and hash, enabling `TESTSIGNING` after importing the public certificate. System policy changes and loading the port class filter may require a reboot. The software does not disable Secure Boot; installation stops when Secure Boot is enabled or organizational policy forbids `TESTSIGNING`.

0.1.23 does not perform in-place overwrites of existing modern installations. Do not directly overwrite running services, loaded drivers, or protected installation records.

## Feature Boundaries

- Monitoring is passive and read-only: the desktop application and AI client do not open monitored serial ports; the kernel filter driver only copies read, write, and supported control events that have already occurred.
- The software does not provide active sending, injection, modification, blocking, or serial data replay.
- CLI and MCP operate only through protected local interfaces and read persisted capture events via paged reads. They do not listen on HTTP/TCP or provide arbitrary file access.

## Verification Evidence Boundaries

0.1.23 continues the historical baseline, adding new physical serial device acceptance or Windows Server kernel driver end-to-end acceptance. Critical environments must still follow historical baseline documentation for verification.

## Update and Uninstall

To update from an older version, first stop monitoring and export or back up any data you need to keep, then perform a full uninstall using the older version's uninstaller. Wait for cleanup to complete after reboot, then install 0.1.23. Do not perform in-place overwrites of older versions.

Full uninstall permanently removes this software's sessions, exports, settings, logs, cache, AI state, and owned services, drivers, filters, certificates, and program files. First copy any data that must be retained outside the software's managed directories.

[MIT LICENSE](../LICENSE)
