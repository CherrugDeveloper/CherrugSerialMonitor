# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.12] - 2026-12-22

### Fixed
 - Fixed Pester 6.3.0 scope isolation affecting 99 test failures by adding `global:` prefix to function definitions and `-Global` parameter to `Import-Module` calls across all PowerShell test files
 - Added `$repoRoot` and `$global:RepoRoot` variable definitions in test files (`CherrugPlatform.Tests.ps1`, `BilingualDocs.Tests.ps1`) for proper module path resolution
 - Fixed missing `$repoRoot` variable in `CherrugPlatform.Tests.ps1` causing test discovery failure
 - Fixed missing `$RepoRoot` variable in `BilingualDocs.Tests.ps1` causing path null errors in document validation tests
 - Fixed Pester 6.3.0 scope isolation across test files (`BrandGuard.Tests.ps1`, `DriverSigning.Tests.ps1`, `Package.Tests.ps1`, `SetupScriptContract.Tests.ps1`, etc.) using `BeforeAll` blocks and `$script:` scope prefix
 - Fixed .NET Framework 4.8 compatibility in PowerShell 5.1 tests by replacing `string.Contains(string, StringComparison)` with `string.IndexOf(..., [StringComparison]::Ordinal) -ge 0`
 - Added platform-aware PowerShell test detection in `scripts/Build-All.ps1` using `$IsWindows` built-in variable for PowerShell 7+, ensuring compatibility across PowerShell versions
 - Added path separator handling in `scripts/Build-All.ps1` using `[IO.Path]::DirectorySeparatorChar` for cross-platform compatibility
 - Added missing wrapper functions `Invoke-CherrugSerialMonitorWindowsProfileListProbe`, `Invoke-CherrugSerialMonitorWindowsKnownFolderProbe`, `Invoke-CherrugSerialMonitorWindowsPathProbe`, and `Invoke-CherrugSerialMonitorWindowsLegacyMarkerProbe` in `scripts/CherrugSerialMonitor.InstallHelpers.psm1` to resolve "CommandNotFoundException" errors during PowerShell Pester tests
 - Exported the newly added wrapper functions in the module's `Export-ModuleMember` list for proper visibility in test scope
### Changed
- Updated version references from 0.1.11 to 0.1.12 across all `.csproj` files and build/install scripts
- Added wrapper functions in `scripts/CherrugSerialMonitor.InstallHelpers.psm1` for ownership and terminal cleanup operations mapping `CherrugSerialMonitor-*` to `CherrugMonitor-*` implementations

## [0.1.11] - 2026-12-20

### Fixed
- Added missing wrapper functions for `CherrugSerialMonitor-*` in `scripts/CherrugSerialMonitor.InstallHelpers.psm1` to map them to `CherrugMonitor-*` implementations, resolving 888 Pester test failures.
- Fixed `AppArchitectureTests.App_assembly_uses_the_CherrugMonitor_publish_identity_without_renaming_its_namespace` by updating all references from 0.1.10 to 0.1.11

### Changed
- Updated project version from 0.1.10 to 0.1.11 in all `.csproj` files