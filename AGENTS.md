# AGENTS.md

This file provides guidance to agents when working with code in this repository.

## Project-Specific Information

**Platform**: Windows-only C# .NET 10.0 project with kernel driver component.

**Versioning**: Version stored in `.csproj` files as `<Version>0.1.17</Version>`. Three segments for `<Version>` and `<InformationalVersion>`, but four segments for `<FileVersion>` (e.g., `0.1.17.0`).

**Detailed rules** (non-obvious, mode-specific) are maintained in `.roo/rules-debug/AGENTS.md` and `.roo/rules-code/AGENTS.md`.
