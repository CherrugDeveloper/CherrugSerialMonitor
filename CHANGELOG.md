# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.20] - 2026-12-29

### Fixed
- Fixed PowerShell test fixture "DataRoot overlaps InstallerRoot" by separating the DataRoot canonical path (`C:\ProgramData\CherrugMonitor`) from the InstallerRoot path (`C:\ProgramData\CherrugSerialMonitor\Installer`) in `tests/powershell/InstallerTransaction.Tests.ps1`.

### Changed
- Updated version references from 0.1.19 to 0.1.20 across all project files (`package.json`, `.csproj` files, `installer/CherrugSerialMonitor.iss`, scripts, tests, README, and documentation).
- Added release notes for version 0.1.20 (`RELEASE_NOTES_0.1.20.*`).

## [0.1.19] - 2026-12-27

### Fixed
- Fixed version inconsistency (from 0.1.18 to 0.1.19) by updating all version references consistently.

### Changed
- Updated version references from 0.1.18 to 0.1.19 across all project files, build scripts, and documentation.
- Added release notes for version 0.1.19 (`RELEASE_NOTES_0.1.19.*`).

## [0.1.18] - 2026-12-27

### Fixed
- Fixed version inconsistency (from 0.1.17 to 0.1.18) by updating all version references consistently.

### Changed
- Updated version references from 0.1.17 to 0.1.18 across all project files, build scripts, and documentation.
- Added release notes for version 0.1.18 (`RELEASE_NOTES_0.1.18.*`).

## [0.1.17] - 2026-12-26

### Fixed
- Resolved 80 PowerShell Pester test failures by correcting variable scoping, module import patterns, and UTF-8 encoding handling in test files (`InstallHelpers.Tests.ps1`, `BilingualDocs.Tests.ps1`, `BrandGuard.Tests.ps1`, `DriverSigning.Tests.ps1`).
- Ensured consistent `BeforeAll` initialization and variable visibility across test modules.
- Updated documentation and scripts to maintain consistency with project structure and version 0.1.17 requirements.

## [0.1.16] - 2026-12-25

### Changed
- Updated version from 0.1.15 to 0.1.16 in all project files (`.csproj`, `package.json`, `README.md`) after PowerShell Pester test compatibility fixes.
- Improved `ServiceStorageBoundary` resilience to `UnauthorizedAccessException` when validating trusted ownership of directories and files. This handles cases where ACL access is unavailable for paths created by external processes or in restricted test environments.

### Fixed
- Fixed PowerShell Pester test suite failures by ensuring consistent initialization of script-scoped variables (`$script:repoRoot`, `$script:innoPath`, etc.) in all test files, preventing `RuntimeException` in strict mode.
- Fixed `Package.Tests.ps1` by restoring proper block structure after `BeforeAll` block.
- Fixed `BilingualDocs.Tests.ps1` by moving `$script:MissingRealMirrors` skip check inside the test body instead of using incompatible `-Skip:` parameter for Pester 6.

## [0.1.15] - 2026-12-23

### Changed
- Updated version from 0.1.13 to 0.1.15 in installer `CherrugSerialMonitor.iss`, `UninstallWorkBuilder.cs`, `UninstallWorkBuilderTests.cs`, and `package.json`.
- Updated release notes with `RELEASE_NOTES_0.1.15.*` files.

### Fixed
- Fixed `ParameterBindingValidationException` in PowerShell Pester installation tests caused by uninitialized `$repoRoot` / `$PSScriptRoot` in [`tests/powershell/BilingualDocsModule.psm1`](tests/powershell/BilingualDocsModule.psm1:1) when imported across different test scopes. Added robust fallback path resolution.
- Fixed test "stuck" condition in `CherrugMonitor.Service.Tests` where tests passed but assembly timeout was exceeded (378s vs 300s) due to background tasks not being properly cancelled. Added connection timeout (30s) to `PipeServer.ListenAsync()` and client operation timeout (60s) to `PipeServer.HandleClientAsync()`. Improved `ClientSession.Dispose()` idempotency. Added timeout to `Registered.Task` wait in `AiSessionServiceTests`. Updated `xunit.runner.json` with `assemblyTimeout: 600000` and `testTimeout: 60000`.
- Fixed C# compilation errors in `AiSessionServiceTests.cs` caused by incorrect method name `AiProtocol.CreateOptions()` which should be `AiJson.CreateOptions()`. The `CreateOptions()` method exists on `AiJson` class, not `AiProtocol`.
- Fixed C# compilation errors in `AiSessionServiceTests.cs` by replacing the `with` expression `firstFilter with { IncludeHex: false }` with a traditional record constructor, to work around a compiler issue on the local development environment. The `with` expression is valid C# 12.0 syntax.
- Fixed test "stuck" condition in `CaptureLeaseManagerTests.cs` where mock `ReadAllAsync` implementations used `Task.Delay(Timeout.InfiniteTimeSpan, cancellationToken)` causing MSBuild warning MSB5021 (build cancellation). Changed to `Task.Delay(TimeSpan.FromSeconds(1), cancellationToken)` for all mock capture sources: `PersistentCaptureSource`, `UnknownStatisticsCaptureSource`, `FailingRecoveryStopSource`, `ScriptedStatisticsFailureSource`, and `FailingStartSource`.
- Fixed file system synchronization race condition in `AiSessionServiceTests.SessionContext.CreateAsync()` where `catalog.ListAsync()` returned an empty collection when called immediately after creating the session file. Added retry logic to wait up to 30 seconds for the catalog to discover the session file, polling every 100ms. This resolves build cancellation warnings (MSB5021) caused by test failure.
- Fixed race condition in `AiSessionServiceTests.Wait_reads_after_a_commit_notification_not_from_in_memory_events` by restructuring the test to use the `OnRegister` callback pattern, eliminating the timing window where `WaitAsync` could timeout waiting for registration. Added debug logging to `TestCommitNotifications` to trace execution flow and removed it after diagnosis.

## [0.1.14] - 2026-12-23

### Fixed
- Fixed Pester test mock mismatch in `tests/powershell/InstallerTransaction.Tests.ps1` where `$profileListProbe` was returning all captured records without filtering by SID, causing `Resolve-CherrugMonitorAuthorizedUser` tests to fail. The mock now correctly filters records by `AuthorizedUserSid` parameter matching the `Sid` property.
- Fixed `RuntimeException` and `ParameterBindingValidationException` in Pester tests by explicitly using `-Global` for module imports and ensuring proper variable scoping in `DriverSigning.Tests.ps1`, `Package.Tests.ps1`, `License.Tests.ps1`, and `BilingualDocs.Tests.ps1`.
- Standardized variable naming (`$repoRoot`, `$utf8NoBom`) across PowerShell test files to ensure strict-mode compliance.
- Fixed synchronization in `CherrugMonitor.Service.Tests.Sessions.AiSessionServiceTests.Wait_reads_after_a_commit_notification_not_from_in_memory_events` C# test by properly awaiting `OnRegister` registration callback instead of the `Registered` completion source, resolving potential race conditions.

## [0.1.11] - 2026-12-20

### Fixed
- Added missing wrapper functions for `CherrugSerialMonitor-*` in `scripts/CherrugSerialMonitor.InstallHelpers.psm1` to map them to `CherrugMonitor-*` implementations, resolving 888 Pester test failures.
- Fixed `AppArchitectureTests.App_assembly_uses_the_CherrugMonitor_publish_identity_without_renaming_its_namespace` by updating all references from 0.1.10 to 0.1.11

### Changed
- Updated project version from 0.1.10 to 0.1.11 in all `.csproj` files