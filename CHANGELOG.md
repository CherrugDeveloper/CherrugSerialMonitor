## [0.1.23] - 2026-12-30

### Fixed
- Fixed version consistency by updating all version references from 0.1.21 to 0.1.23 across all project files and documentation.
- Fixed version inconsistency in `tests/powershell/VersionConsistency.Tests.ps1` by updating expected version values to 0.1.23.
- Fixed version inconsistency in `src/CherrugMonitor.UninstallHelper/Manifest/UninstallWorkBuilder.cs` by updating the ProductMarker constant to 'CherrugSerialMonitor:0.1.23.0'.
- Fixed version inconsistency in `tests/CherrugMonitor.UninstallHelper.Tests/UninstallWorkBuilderTests.cs` by updating expected ProductMarker to 'CherrugSerialMonitor:0.1.23.0'.
- Fixed version inconsistency in `tests/CherrugMonitor.UninstallHelper.Tests/UninstallWorkManifestTests.cs` by updating version expectations to 0.1.23.
- Fixed the product marker name in `scripts/CherrugSerialMonitor.InstallHelpers.psm1` to use 'CherrugSerialMonitor:' instead of 'CherrugMonitor:'.

### Changed
- Updated version references from 0.1.21 to 0.1.23 across all project files (`package.json`, `.csproj` files, `installer/CherrugSerialMonitor.iss`, scripts, tests, README, and documentation).
- Added release notes for version 0.1.23 (`RELEASE_NOTES_0.1.23.*`).

## [0.1.21] - 2026-12-30

### Fixed
- Fixed PowerShell test fixture "DataRoot overlaps InstallerRoot" by separating the DataRoot canonical path (`C:\ProgramData\CherrugMonitor`) from the InstallerRoot path (`C:\ProgramData\CherrugSerialMonitor\Installer`) in `tests/powershell/InstallerTransaction.Tests.ps1`.

### Changed
- Updated version references from 0.1.21 to 0.1.21 across all project files (`package.json`, `.csproj` files, `installer/CherrugSerialMonitor.iss`, scripts, tests, README, and documentation).
- Added release notes for version 0.1.21 (`RELEASE_NOTES_0.1.21.*`).