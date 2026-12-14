# AGENTS.md

This file provides guidance to agents when working with code in this repository.

## Project-Specific Non-Obvious Details

**Platform**: Windows-only .NET 10.0 C# project with kernel driver component. Running tests on Linux will fail for Service tests (PlatformNotSupportedException).

**Build Commands**: 
```powershell
dotnet restore CommMonitor.sln
dotnet test CommMonitor.sln -c Release  # May have platform-specific failures on non-Windows
```

**SQLite Package**: Use `SQLitePCLRaw.bundle_e_sqlite3` instead of individual packages (`SQLitePCLRaw.core`, `provider.e_sqlite3`, `lib.e_sqlite3`) to avoid CVE-2025-23097 vulnerability.

**Driver Builds**: Require Windows Driver Kit (WDK) - see `scripts/Build-Driver.ps1`.

**Package Versioning**: Version is stored in `.csproj` files (e.g., `<Version>0.1.1</Version>`), not `package.json`.

**Sensitive Files**: `.env`, `.env.*`, `*.key`, `*.pem`, `*.cert` are blocked by `.gitignore`.