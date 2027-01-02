# AGENTS.md

This file provides guidance to agents when working in this repository.

- Windows-only C# .NET 10.0 solution (`CherrugSerialMonitor.sln`) with a kernel driver component; on Linux the .NET tests cannot run (PlatformNotSupportedException).
- Version format: `<Version>`/`<InformationalVersion>` use three segments, `<FileVersion>` uses four segments (e.g. `0.1.23.0`).
- All `.csproj` version fields must be updated together; also `package.json` version and `scripts/Build-All.ps1` defaults.
- `ExtractTemporaryFiles('CherrugPayload\\*')` regex must match 2 backslashes in .iss files; use `fix_iss_backslashes.ps1` to regenerate.
- Functions exported as `CherrugSerialMonitor-*` require wrappers delegating to `CherrugMonitor-*` in `scripts/CherrugSerialMonitor.InstallHelpers.psm1`.
- Mode-specific non-obvious rules: `.roo/rules-code/AGENTS.md`, `.roo/rules-debug/AGENTS.md`, `.roo/rules-ask/AGENTS.md`, `.roo/rules-architect/AGENTS.md`.
