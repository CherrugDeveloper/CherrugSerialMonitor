# Cherrug Serial Monitor 0.1.16 Release Notes

[简体中文](RELEASE_NOTES_0.1.16.zh-CN.md) | [English](RELEASE_NOTES_0.1.16.en.md) | [Italiano](RELEASE_NOTES_0.1.16.it.md) | [中文简体](RELEASE_NOTES_0.1.16.md)

0.1.16 is a maintenance release aimed at adapting to the Pester 6.3.0 test environment and improving version consistency.

## Changes

### Fixed
- Fixed `RuntimeException` issues in installation safety tests caused by variable scoping in Pester 6.3.0.
- Resolved version expectation mismatches in the test environment on Windows runners (0.1.15 vs 0.1.16).

### Changed
- Updated version references from 0.1.15 to 0.1.16 across all project files, build scripts, and documentation.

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

0.1.16 still uses local test certificates without Microsoft WHQL, Attestation, or production signatures. Release files lack the Microsoft production trust chain and RFC 3161 public timestamps; local test signing is not a substitute for production release signing.

The installer verifies the payload, certificates, and hashes, and may enable `TESTSIGNING` after importing the public certificate. System policy changes and loading port class filters may require a restart. The software does not disable Secure Boot; installation will halt when Secure Boot is enabled or organizational policy prohibits `TESTSIGNING`.

0.1.16 will not perform in-place upgrades of existing modern installations. Do not directly overwrite running services, loaded drivers, or protected installation records.

## Functional Boundaries

- Monitoring is passive and read-only: The desktop application and AI client do not open monitored serial ports; the kernel filter driver only duplicates read, write, and supported control events that have already occurred.
- The software does not provide active sending, injection, modification, blocking, or serial data replay.
- CLI and MCP work only through protected local interfaces and persist captured events via paginated reading. They do not listen on HTTP/TCP or provide arbitrary file access.

## Verification Evidence Boundaries

0.1.16 continues the historical baseline, adding acceptance of new physical serial devices or Windows Server kernel driver end-to-end acceptance. Critical environments must still follow historical baseline documentation for verification.

## Updates and Uninstall

To update from an older version, first stop the monitor, export or back up data you need to retain, and then perform a full uninstall using the old version's uninstaller. Wait for cleanup to finish after restart, then install 0.1.16. Do not perform in-place overwrites of old versions.

A full uninstall permanently deletes the software's sessions, exports, settings, logs, cache, and AI state, as well as software-owned services, drivers, filters, certificates, and program files. First, copy data you must retain outside the software management directory.

[MIT LICENSE](../LICENSE)