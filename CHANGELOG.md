# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.4] - 2026-12-14

### Fixed
- Further improved test stability by extending `SafeDeleteDirectory` pattern to more test suites:
  - Applied retry logic and connection pool clearing to `ReadOnlySessionReaderTests.cs` and `SessionStoreV3Tests.cs`
  - Fixed missing `using System.Threading;` in multiple test files
  - Restored missing `ClearAsync` method and fixed syntax error (double brace) in `ISessionStore.cs` interface
- Enhanced SQLite test cleanup in SessionStore tests to prevent file lock issues on Windows:
  - Added pre-emptive `ClearAllPools()`, `GC.Collect()`, and `GC.WaitForPendingFinalizers()` before deletion attempts
  - Added initial `Thread.Sleep(100)` before first deletion attempt
  - Improved retry logic with consistent cleanup steps across all iterations

## [0.1.3] - 2026-12-14

### Fixed
- Resolved test failures by updating test expectations to match current code:
  - Updated `AppArchitectureTests.App_assembly_uses_the_Lemon_publish_identity_without_renaming_its_namespace()` to expect version "0.1.3" instead of "0.1.1"
  - Updated `MainViewModelTests` string assertions for Italian localization: changed Chinese strings to Italian ("Non connesso" instead of "\u5DF2\u65AD\u5F00" and "\u672A\u8FDE\u63A5")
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

## [Unreleased]

### Added
- Italian localization support with `IStringLocalizer` interface and implementation
- `LocalizationExtensionBase` and `LocalizationExtension` for XAML localization
- Resource files `Strings.it.resx` and `Strings.resx` for string management
- Circular buffer implementation (`EfficientSegmentCollection`) in `TerminalViewModel` for performance optimization

### Changed
- Updated TargetFramework to `net10.0-windows` across all projects
- Optimized `CopyFormatter.CombinePayloads` using `ArrayPool<T>` to reduce heap fragmentation
- Enhanced `CaptureSearchMatcher` with Boyer-Moore algorithm for faster string searches
- Fixed WPF .NET 10 compatibility by removing unsupported `ContentProperty` on property
- Updated `ResourceDictionary` access pattern: using `Contains` + indexer instead of non-existent `TryGetValue`

### Fixed
- DataGrid tag closing issue in `MainWindow.xaml` (missing `>` on line 220)
- `InitialCapacity` constant visibility in `TerminalViewModel.EfficientSegmentCollection`
- `Strings` namespace reference in `MainViewModel.cs`
- `Strings.Get` method name correction to `Strings.GetString` in `WpfConfirmationService.cs`