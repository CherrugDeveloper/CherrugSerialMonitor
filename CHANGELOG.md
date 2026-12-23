# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.14] - 2026-12-23

### Fixed
- Fixed Pester test mock mismatch in `tests/powershell/InstallerTransaction.Tests.ps1` where `$profileListProbe` was returning all captured records without filtering by SID, causing `Resolve-CherrugMonitorAuthorizedUser` tests to fail. The mock now correctly filters records by `AuthorizedUserSid` parameter matching the `Sid` property.
- Fixed `RuntimeException` and `ParameterBindingValidationException` in Pester tests by explicitly using `-Global` for module imports and ensuring proper variable scoping in `DriverSigning.Tests.ps1`, `Package.Tests.ps1`, `License.Tests.ps1`, and `BilingualDocs.Tests.ps1`.
- Standardized variable naming (`$repoRoot`, `$utf8NoBom`) across PowerShell test files to ensure strict-mode compliance.
- Fixed `CherrugMonitor.Service.Tests.Sessions.AiSessionServiceTests.Wait_reads_after_a_commit_notification_not_from_in_memory_events` C# test by adding an initial event to the session creation to ensure the session catalog is populated, and using `AfterSequence: "1"` to read only events after the initial event.

## [0.1.11] - 2026-12-20

### Fixed
- Added missing wrapper functions for `CherrugSerialMonitor-*` in `scripts/CherrugSerialMonitor.InstallHelpers.psm1` to map them to `CherrugMonitor-*` implementations, resolving 888 Pester test failures.
- Fixed `AppArchitectureTests.App_assembly_uses_the_CherrugMonitor_publish_identity_without_renaming_its_namespace` by updating all references from 0.1.10 to 0.1.11

### Changed
- Updated project version from 0.1.10 to 0.1.11 in all `.csproj` files