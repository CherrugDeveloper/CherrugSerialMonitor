## [0.1.21] - 2026-12-30

### Fixed
- Fixed PowerShell test fixture "DataRoot overlaps InstallerRoot" by separating the DataRoot canonical path (`C:\ProgramData\CherrugMonitor`) from the InstallerRoot path (`C:\ProgramData\CherrugSerialMonitor\Installer`) in `tests/powershell/InstallerTransaction.Tests.ps1`.

### Changed
- Updated version references from 0.1.21 to 0.1.21 across all project files (`package.json`, `.csproj` files, `installer/CherrugSerialMonitor.iss`, scripts, tests, README, and documentation).
- Added release notes for version 0.1.21 (`RELEASE_NOTES_0.1.21.*`).