# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.10] - 2026-12-19

### Fixed
- Added `CommMonitor-*` alias functions in `scripts/CherrugMonitor.InstallHelpers.psm1` to map them to the existing `CherrugMonitor-*` functions, resolving Pester test failures in `tests/powershell/InstallerTransaction.Tests.ps1` and `tests/powershell/InstallHelpers.Tests.ps1`
- Updated all `CherrugMonitor.InstallHelpers` → `CherrugSerialMonitor.InstallHelpers` references in test files
- Removed undefined variables `chineseLanguagePath` and `chineseLanguageLicensePath` from `PackageModule.psm1`
- Added wrapper function `Assert-CherrugSerialMonitorLegacyDataRootMarker` for Pester compatibility
- Removed non-existent `.zh-CN.md` files from `$publicDocumentNames` in `scripts/Build-All.ps1`

### Changed
- Updated project version from 0.1.9 to 0.1.10 in all `.csproj` files

## [0.1.9] - 2026-12-19

### Fixed
- Refactor: improved hard link test diagnostics and path verification in `tests/CommMonitor.Service.Tests/Ipc/ServiceStorageSecurityTests.cs`
- Fixed race condition in `ServiceStorageBoundary.VerifySessionPath()` that caused `System.IO.FileNotFoundException` when validating SQLite WAL/SHM/journal files after checkpoint operations
  - Added `ValidateExistingSqliteAuxiliaryFile()` method for SQLite auxiliary files
  - SQLite auxiliary files may exist in transient states after `PRAGMA wal_checkpoint(TRUNCATE)`
  - Ownership validation is skipped for these files to avoid race conditions

## [0.1.8] - 2026-12-17

### Security
- Updated `SQLitePCLRaw.bundle_e_sqlite3` package to version 3.0.5+ to mitigate vulnerability CVE-2025-6965 (GHSA-2m69-gcr7-jv3q)

### Changed
- Updated all product version references from 0.1.7 to 0.1.8 across project files, installer scripts, and tests

### Added
- Created bilingual release notes for version 0.1.8 in four languages: Chinese (default), English, Italian, and Simplified Chinese

## [0.1.7] - 2026-12-17

### Fixed
- Standardized repository naming convention by renaming `src/CherrugMonitor.Driver` to `src/CommMonitor.Driver` and updating `CommMonitor.sln` to resolve build path inconsistencies
- Renamed source directories from `CherrugMonitor.*` to `CommMonitor.*` for consistent naming convention
- Updated solution file `CommMonitor.sln` with corrected project paths and names
- Updated project display names in solution file to use `CommMonitor.*` prefix instead of `Cherrug.*`

## [0.1.6] - 2026-12-16

### Fixed
- Resolved README test failures by updating README files with correct installer asset names and version references
- Fixed self-referencing link in README.md: changed `[Italiano](README.md)` to `[Italiano](README.it.md)`
- Added fork attribution to README files: project forked from qingningmneg/CherrugSerialMonitor, maintained by CherrugDeveloper
- Updated README.md front matter to include "Windows Server 2019/2022/2025 x64" requirement

### Changed
- Updated README.zh-CN.md with corrected download links pointing to CherrugDeveloper repository
- Added CherrugSerialMonitor-Setup-x64.exe download badge to README.md and README.zh-CN.md

## [0.1.5] - 2026-12-15

### Fixed
- Resolved Pester test failures by completing bilingual documentation setup:
  - Added `BUILD.it.md`, `SECURITY.it.md`, and `SECURITY.zh-CN.md` to `$publicDocumentNames` in Build-All.ps1
  - Added `RELEASE_NOTES_0.1.5.zh-CN.md` to license link conversion loop in Build-All.ps1
  - Synchronized `Package.Tests.ps1` document lists with build script changes
  - Added missing `docs/RELEASE_NOTES_0.1.0.zh-CN.md`
  - Restored historical 0.1.0 release-note links in bilingual files
  - Created missing `docs/RELEASE_NOTES_0.1.0.zh-CN.md` to satisfy bilingual documentation contract tests
  - Restored historical 0.1.0 release-note links in `docs/RELEASE_NOTES_0.1.0.md`, `docs/RELEASE_NOTES_0.1.0.en.md`, and `docs/RELEASE_NOTES_0.1.0.zh-CN.md` to point to `.md` per bilingual test contract for historical 0.1.0 release notes (0.1.5 uses `.zh-CN.md` links)
  - Resolved Windows file lock contention by adding `SqliteConnection.ClearAllPools()` before `File.Move` in `CaptureAuthority.PublishInitializedSessionAsync` to release pooled SQLite connections before atomic file operations
  - Resolved WPF XAML compilation error MC3074: replaced non-functional `{local:Localization ...}` markup extension (missing `[MarkupExtensionQualify]` support) with standard `{x:Static local:Strings.PropertyName}` syntax in `MainWindow.xaml`
    - Tab headers: "List", "Dump", "Terminal" → localized strings from resource files
    - Copy button: "Copy Data" → "复制数据" (zh-CN)
    - DataGrid column headers: "Index", "Time", "Process", "Port", "Direction", "Operation", "Status", "Length", "Flags" → localized strings
  - Added missing `Dump` property to `Strings.cs` class for Dump tab header localization
  - Removed duplicate `Direction` property from `Strings.cs` column headers section (already existed in checkboxes section)
  - Fixed test `AppArchitectureTests.App_assembly_uses_the_Cherrug_publish_identity_without_renaming_its_namespace()` to expect version "0.1.6"
  - Fixed ProductMarker format in `UninstallWorkBuilder.cs` from "CommMonitor:0.1.5" to "CommMonitor:0.1.5.0" (three version segments required by validation regex)
  - Fixed test `UninstallWorkBuilderTests.Builds_a_canonical_authenticated_work_manifest_from_one_owned_root()` to verify the corrected ProductMarker format

## [0.1.4] - 2026-12-14

### Added
- Added missing Chinese localization resource file `Strings.zh-CN.resx`

### Fixed
- Improved test stability by implementing robust SQLite cleanup with retry logic in Core tests:
  - Added retry logic with `SqliteConnection.ClearAllPools()` before deletion attempts to prevent file lock contention
  - Implemented local `SafeDeleteDirectory` helpers in `SessionStoreTests.cs`, `SessionStoreV3Tests.cs`, and `ReadOnlySessionReaderTests.cs` (Service tests use `TestHelpers`)
- Corrected `TerminalViewModel.TrimToVisibleLimit()` logic:
  - Added arithmetic overflow protection using `long`
  - Added guard to prevent unnecessary trimming operations

## [0.1.3] - 2026-12-14

### Fixed
- Resolved test failures by updating test expectations to match current code:
  - Updated `AppArchitectureTests.App_assembly_uses_the_Lemon_publish_identity_without_renaming_its_namespace()` to expect version "0.1.3" instead of "0.1.1"
  - Updated `MainViewModelTests` string assertions for Italian localization: changed Chinese strings to Italian ("Non connesso" instead of "\u5DF2\u65AD\u5F00" and "\u672F\u8FDE\u63A5")
  - Added `SafeDeleteDirectory` helper method in `SessionStoreTests` to handle SQLite connection pooling issues during parallel test execution

## [0.1.2] - 2026-12-14

### Security
- Fixed high-severity vulnerability CVE-2025-6965 (GHSA-2m69-gcr7-jv3q) by updating SQLite dependency chain:
  - Updated `Microsoft.Data.Sqlite` from 10.0.2 to 11.0.1
  - Updated `SQLitePCLRaw.bundle_e_sqlite3` from 2.1.11 to 3.0.5
  - Native SQLite library updated to 3.53.4 (addresses memory corruption issue in aggregate terms handling)
- Removed explicit `SQLitePCLRaw.bundle_e_sqlite3` version pinning in `CommMonitor.Core.csproj` (dependency now transitively resolved to secure version)

### Changed
- Reorganized documentation: Italian now the primary language (README.md, docs/SECURITY.md)
- Fixed broken navigation links in documentation files
- Updated README.en.md to use impersonal tone (removed first-person narration)
- Removed direct `.exe` download links from README files with note about Windows-only build requirements
- Removed Download section from README files (releases not yet available)
- Removed release badge and total downloads badge from README.md and README.en.md
- Updated .NET SDK version requirement from 10.0.301 to 10.0.115+ or 11.0+ in README.md, README.en.md, docs/BUILD.it.md, and docs/BUILD.en.md
- Added PowerShell execution policy documentation to README files and BUILD instructions (documenting solution for "Script execution is disabled on this system" error)

### Fixed
- Resolved 7 compiler warnings in `TerminalViewModel.cs` and `Strings.cs`:
  - Added `new` keyword to `EfficientSegmentCollection.this[int]` to explicitly hide inherited indexer
  - Added `new` keyword to `EfficientSegmentCollection.Contains()` to explicitly hide inherited method
  - Removed unused `_tail` field from `EfficientSegmentCollection`
  - Fixed nullability warnings by properly handling nullable returns from circular buffer
  - Added null-forgiving operator to `Strings.Localizer` property

### Changed (internal versions)
- Added nullability annotations to improve null safety

## [0.1.1] - 2026-12-14

### Changed
- Reorganized documentation: Italian now the primary language (README.md, docs/SECURITY.md)
- Fixed broken navigation links in documentation files
- Updated README.en.md to use impersonal tone (removed first-person narration)
- Removed direct `.exe` download links from README files with note about Windows-only build requirements
- Removed Download section from README files (releases not yet available)
- Removed release badge and total downloads badge from README.md and README.en.md
- Updated .NET SDK version requirement from 10.0.301 to 10.0.115+ or 11.0+ in README.md, README.en.md, docs/BUILD.it.md, and docs/BUILD.en.md