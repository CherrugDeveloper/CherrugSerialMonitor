# AGENTS.md

This file provides guidance to agents when working with code in this repository.

## Project-Specific Non-Obvious Details

**Platform**: Windows-only .NET 10.0 C# project with kernel driver component. Running tests on Linux will fail for Service tests (PlatformNotSupportedException) and App tests (WindowsDesktop.App framework not available).

**Build Commands**:
```powershell
dotnet restore CommMonitor.sln
dotnet test CommMonitor.sln -c Release  # May have platform-specific failures on non-Windows
```

**SQLite Security**: `SQLitePCLRaw.bundle_e_sqlite3` version **3.0.5+** is required to avoid CVE-2025-6965 (GHSA-2m69-gcr7-jv3q). Microsoft.Data.Sqlite 10.x uses the vulnerable bundle 2.1.11 transitively; upgrade to 11.x for secure versions.

**Driver Builds**: Require Windows Driver Kit (WDK) - see `scripts/Build-Driver.ps1`.

**Package Versioning**: Version is stored in `.csproj` files (e.g., `<Version>0.1.4</Version>`), not `package.json`.

**SQLite Test Cleanup Pattern**: Tests that create SQLite databases must use a robust `SafeDeleteDirectory` pattern (5 retries with 50ms-100ms sleep and `SqliteConnection.ClearAllPools()`) to avoid file lock `IOException` on parallel test execution. `CommMonitor.Service.Tests` uses `TestHelpers.SafeDeleteDirectory` or `TestHelpers.SafeDeleteDirectoryWithGC`; `CommMonitor.Core.Tests` uses local implementations of the same pattern to avoid cross-project dependencies.

**Sensitive Files**: `.env`, `.env.*`, `*.key`, `*.pem`, `*.cert` are blocked by `.gitignore`.