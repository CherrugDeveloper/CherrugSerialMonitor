# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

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