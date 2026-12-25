# AGENTS.md

This file provides guidance to agents when working with code in this repository.

## Project-Specific Information

**Platform**: Windows-only C# .NET 10.0 project with kernel driver component.

**Security (SQLite)**: `SQLitePCLRaw.bundle_e_sqlite3` version **3.0.5+** is required to avoid CVE-2025-6965. Microsoft.Data.Sqlite 10.x transitively uses the vulnerable 2.1.11 bundle; update to 11.x for secure versions.

**Driver Build**: Requires Windows Driver Kit (WDK) - see `scripts/Build-Driver.ps1`.

**Versioning**: Version stored in `.csproj` files as `<Version>0.1.15</Version>`. Three segments for `<Version>` and `<InformationalVersion>`, but four segments for `<FileVersion>` (e.g., `0.1.15.0`).

**PowerShell Tests**: PowerShell 5.1 with Pester 3.4.0 - use `-OutputFormat LegacyNUnitXml`. Mocks in `InstallerTransaction.Tests.ps1` require precise filtering (e.g., `Where-Object { $_.Sid -eq $AuthorizedUserSid }`) to avoid `RuntimeException`. Under Pester 6 isolated runspaces, all `$script:` variables must be initialized inside `BeforeAll` blocks rather than at file scope.

**Test Cleanup**: SQLite tests must use `SafeDeleteDirectory` pattern (5 retry with sleep 50ms-100ms + `SqliteConnection.ClearAllPools()`) to avoid file locks.

## Testing

Run tests from PowerShell: `.\scripts\test-debug.ps1` or `dotnet test tests/CherrugMonitor.Service.Tests/CherrugMonitor.Service.Tests.csproj`.

## Async Test Patterns

Tests using `WaitAsync` with commit notifications must use the `OnRegister` callback pattern to avoid race conditions.
