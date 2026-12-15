# AGENTS.md

This file provides guidance to agents when working with code in this repository.

## Project-Specific Non-Obvious Details

**Platform**: Windows-only .NET 10.0 C# project with kernel driver component. Running tests on Linux will fail for Service tests (PlatformNotSupportedException) and App tests (WindowsDesktop.App framework not available).

**SQLite Security**: `SQLitePCLRaw.bundle_e_sqlite3` version **3.0.5+** is required to avoid CVE-2025-6965 (GHSA-2m69-gcr7-jv3q). Microsoft.Data.Sqlite 10.x uses the vulnerable bundle 2.1.11 transitively; upgrade to 11.x for secure versions.

**Driver Builds**: Require Windows Driver Kit (WDK) - see `scripts/Build-Driver.ps1`.

**Package Versioning**: Version is stored in `.csproj` files (e.g., `<Version>0.1.5</Version>`), not `package.json`.

**ProductMarker Format**: In `src/Lemon.UninstallHelper/Manifest/UninstallWorkBuilder.cs`, the ProductMarker must use format `CommMonitor:X.Y.Z` (three version segments) to match the regex validation pattern `^CommMonitor:[0-9]+\.[0-9]+\.[0-9]+(?:[-+][A-Za-z0-9.-]+)?$`. Version `0.1.5` must be formatted as `CommMonitor:0.1.5`.

**SQLite Test Cleanup Pattern**: Tests that create SQLite databases must use a robust `SafeDeleteDirectory` pattern (5 retries with 50ms-100ms sleep and `SqliteConnection.ClearAllPools()`) to avoid file lock `IOException` on parallel test execution. `CommMonitor.Service.Tests` uses `TestHelpers.SafeDeleteDirectory` or `TestHelpers.SafeDeleteDirectoryWithGC`; `CommMonitor.Core.Tests` uses local implementations of the same pattern to avoid cross-project dependencies.
