# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.13] - 2026-12-22

### Fixed
- Exported `New-CherrugSerialMonitorWindowsOwnershipProbeCapability` in `scripts/CherrugSerialMonitor.InstallHelpers.psm1` to resolve `CommandNotFoundException` during Pester tests.
- Added missing wrapper function `Invoke-CherrugSerialMonitorWindowsProfilePathExpansionProbe` in `scripts/CherrugSerialMonitor.InstallHelpers.psm1` to ensure correct naming convention and test compatibility.

## [0.1.11] - 2026-12-20

### Fixed
- Added missing wrapper functions for `CherrugSerialMonitor-*` in `scripts/CherrugSerialMonitor.InstallHelpers.psm1` to map them to `CherrugMonitor-*` implementations, resolving 888 Pester test failures.
- Fixed `AppArchitectureTests.App_assembly_uses_the_CherrugMonitor_publish_identity_without_renaming_its_namespace` by updating all references from 0.1.10 to 0.1.11

### Changed
- Updated project version from 0.1.10 to 0.1.11 in all `.csproj` files