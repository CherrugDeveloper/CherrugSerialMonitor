# AGENTS.md

This file provides guidance to agents when working with code in this repository.

## Project-Specific Information

**Platform**: Windows-only C# .NET 10.0 project with kernel driver component.

**Versioning**: Version stored in `.csproj` files as `<Version>0.1.19</Version>`. Three segments for `<Version>` and `<InformationalVersion>`, but four segments for `<FileVersion>` (e.g., `0.1.19.0`).

**Detailed rules** (non-obvious, mode-specific) are maintained in `.roo/rules-code/AGENTS.md` and `.roo/rules-debug/AGENTS.md`.

## Testing notes

- xUnit tests: run with `dotnet test` (solution `CherrugSerialMonitor.sln`).
- Pester tests (in `tests/powershell`): use Pester 3.4.0 on Windows PowerShell 5.1; they are skipped on Linux via `-Skip:(-not $IsWindows)`. **Note:** PowerShell tests use Pester 3.4.0 (Windows PowerShell 5.1): `-Output` parameter does NOT exist; use `-OutputFormat LegacyNUnitXml`.
- SQLite tests require the `SafeDeleteDirectory` pattern (5 retries with sleep 50ms-100ms + `SqliteConnection.ClearAllPools()`) to avoid file locks.
- PowerShell modules in tests must be imported with `-Global` for Pester 5/6 compatibility.
- Standardize variable naming (`$repoRoot`, `$utf8NoBom`) in PowerShell tests for StrictMode compliance.
- For async commit-notification tests: use `OnRegister` callback pattern; never await `Registered.Task` before `WaitAsync` completes.
- Environment is Linux; live test execution fails with `PlatformNotSupportedException`. Debug via code analysis only.
- The App test project (net10.0-windows) requires Microsoft.WindowsDesktop.App runtime; on Linux it cannot run. Run only non-desktop test projects or skip App tests.
- Root debug scripts (check_*.ps1, debug_*.ps1, verify_*.ps1, fix_*.ps1, match_test.ps1, etc.) are temporary and must be deleted before finalization.

## Additional Non‑Obvious Rules

- Always add wrapper functions in `scripts/CherrugSerialMonitor.InstallHelpers.psm1` for functions exported with `CherrugSerialMonitor-*` names, delegating to the `CherrugMonitor-*` implementations.
- Version must use three segments in `<Version>` and `<InformationalVersion>`, and four segments in `<FileVersion>`.
- All `.csproj` version fields must be updated together.
- ExtractTemporaryFiles regex pattern must match `ExtractTemporaryFiles\('CherrugPayload\\*'\)` (2 backslashes) in .iss files; use `fix_iss_backslashes.ps1` to update .iss file backslashes to match test expectations.
- ProfileList test helper throws "ProfileList must contain exactly one record for 'S-1-5-21-111-222-333-1001'" if `$matching.Count -ne 1` - verify `$_.Sid -eq $AuthorizedUserSid` explicitly.
- Get-Command parameter binding errors occur when wrapper functions use `[CmdletBinding()]` - ensure test expectations account for common parameters.
- Bilingual doc tests pass on Linux but fail on Windows due to PowerShell version/UTF-8 differences - verify PowerShell version compatibility.
- InstallHelpers module parameter binding issues stem from `[CmdletBinding()]` adding common parameters that affect Get-Command discovery.
- Native kernel driver builds require Windows Driver Kit (WDK) and `scripts/Build-Driver.ps1`.
- Tests using `WaitAsync` with commit notifications must use `OnRegister` callback pattern to avoid race conditions. Never await `Registered.Task` before `WaitAsync` completes - the service performs synchronous `ReadCoreAsync` calls before registering.