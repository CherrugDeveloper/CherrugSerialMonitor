# AGENTS.md

This file provides guidance to agents when working with code in this repository.

## Project-Specific Information

**Platform**: Windows-only C# .NET 10.0 project with kernel driver component.

**Versioning**: Version stored in `.csproj` files as `<Version>0.1.18</Version>`. Three segments for `<Version>` and `<InformationalVersion>`, but four segments for `<FileVersion>` (e.g., `0.1.18.0`).

**Detailed rules** (non-obvious, mode-specific) are maintained in `.roo/rules-debug/AGENTS.md` and `.roo/rules-code/AGENTS.md`.

## Testing notes

- xUnit tests: run with `dotnet test` (solution `CherrugSerialMonitor.sln`).
- Pester tests (in `tests/powershell`): use Pester 3.4.0 on Windows PowerShell 5.1; they are skipped on Linux via `-Skip:(-not $IsWindows)`.
- SQLite tests require the `SafeDeleteDirectory` pattern (5 retries, sleep 50ms-100ms, plus `SqliteConnection.ClearAllPools()`).
