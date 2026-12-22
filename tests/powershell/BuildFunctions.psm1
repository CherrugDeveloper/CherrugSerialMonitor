# BuildFunctions.psm1 - PowerShell functions extracted from Build-All.ps1 for testing
# This module provides the necessary functions for Package.Tests.ps1 to run on Linux

$ErrorActionPreference = 'Stop'

function Convert-CherrugPackagedRepositoryLicenseLink {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string] $Path)

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Packaged Markdown document was not found: '$Path'."
    }

    $utf8NoBomStrict = [Text.UTF8Encoding]::new($false, $true)
    $content = [IO.File]::ReadAllText($Path, $utf8NoBomStrict)
    $repositoryTarget = '](../LICENSE)'
    $packagedTarget = '](LICENSE.txt)'
    $targetCount = [Text.RegularExpressions.Regex]::Matches(
        $content,
        [Text.RegularExpressions.Regex]::Escape($repositoryTarget)).Count
    if ($targetCount -ne 1) {
        throw "Expected exactly one repository LICENSE link in '$Path'; found $targetCount."
    }

    [IO.File]::WriteAllText(
        $Path,
        $content.Replace($repositoryTarget, $packagedTarget),
        $utf8NoBomStrict)
}

function Test-PackagedMarkdownLinks {
    param([Parameter(Mandatory)][string] $PackageRoot)

    $packagePrefix = [IO.Path]::GetFullPath($PackageRoot).TrimEnd('\') + '\'
    $brokenLinks = [Collections.Generic.List[string]]::new()
    foreach ($markdownFile in Get-ChildItem `
            -LiteralPath $PackageRoot `
            -Filter '*.md' `
            -File `
            -Recurse) {
        $content = [IO.File]::ReadAllText(
            $markdownFile.FullName,
            [Text.Encoding]::UTF8)
        foreach ($match in [Text.RegularExpressions.Regex]::Matches(
                $content,
                '(?<!!)\[[^\]]+\]\((?<target>[^)]+)\)')) {
            $target = $match.Groups['target'].Value.Trim()
            if ($target.StartsWith('<') -and $target.EndsWith('>')) {
                $target = $target.Substring(1, $target.Length - 2)
            }
            elseif ($target -match '^([^\s]+)\s+["'']') {
                $target = $Matches[1]
            }
            if ([string]::IsNullOrWhiteSpace($target) -or
                $target.StartsWith('#') -or
                $target -match '^[a-z][a-z0-9+.-]*:') {
                continue
            }

            $pathOnly = ($target -split '[?#]', 2)[0]
            $decodedPath = [Uri]::UnescapeDataString($pathOnly).Replace(
                '/',
                [IO.Path]::DirectorySeparatorChar)
            $candidate = [IO.Path]::GetFullPath((Join-Path `
                $markdownFile.DirectoryName `
                $decodedPath))
            if (-not [string]::Equals(
                    $candidate.Substring(0, $packagePrefix.Length),
                    $packagePrefix,
                    [StringComparison]::OrdinalIgnoreCase) -or
                -not (Test-Path -LiteralPath $candidate)) {
                $relativeMarkdown = $markdownFile.FullName.Substring(
                    $packagePrefix.Length)
                $brokenLinks.Add("$relativeMarkdown -> $target")
            }
        }
    }

    if ($brokenLinks.Count -ne 0) {
        throw "Broken packaged Markdown link(s): $($brokenLinks -join '; ')"
    }
}

function Reset-CherrugAppPublishOutput {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string] $PhaseRoot,
        [Parameter(Mandatory)][string] $AppOutput
    )

    $trimCharacters = [char[]] @(
        [IO.Path]::DirectorySeparatorChar,
        [IO.Path]::AltDirectorySeparatorChar)
    $normalizedPhaseRoot = [IO.Path]::GetFullPath($PhaseRoot).TrimEnd(
        $trimCharacters)
    $normalizedAppOutput = [IO.Path]::GetFullPath($AppOutput).TrimEnd(
        $trimCharacters)
    $phasePrefix = $normalizedPhaseRoot + [IO.Path]::DirectorySeparatorChar
    if (-not [string]::Equals(
            $normalizedAppOutput.Substring(0, $phasePrefix.Length),
            $phasePrefix,
            [StringComparison]::OrdinalIgnoreCase)) {
        throw "Desktop output '$normalizedAppOutput' is outside '$normalizedPhaseRoot'."
    }

    [void] [IO.Directory]::CreateDirectory($normalizedPhaseRoot)
    Remove-VerifiedDirectoryTree `
        -RootPath $normalizedPhaseRoot `
        -TargetPath $normalizedAppOutput
    [void] [IO.Directory]::CreateDirectory($normalizedAppOutput)
}

function Assert-CherrugAppPublishOutput {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string] $AppOutput)

    $normalizedAppOutput = [IO.Path]::GetFullPath($AppOutput)
    if (-not (Test-Path `
            -LiteralPath $normalizedAppOutput `
            -PathType Container)) {
        throw "Desktop publish output was not created: '$normalizedAppOutput'."
    }

    $legacyDesktopBaseName = 'Comm' + 'Monitor.App'
    $unexpectedFiles = @(
        Get-ChildItem -LiteralPath $normalizedAppOutput -File -Recurse |
            Where-Object {
                [string]::Equals($_.Extension, '.pdb', [StringComparison]::OrdinalIgnoreCase) -or
                [string]::Equals($_.Name, $legacyDesktopBaseName, [StringComparison]::OrdinalIgnoreCase) -or
                [string]::Equals($_.Name.Substring(0, ($legacyDesktopBaseName + '.').Length), $legacyDesktopBaseName + '.', [StringComparison]::OrdinalIgnoreCase)
            }
    )
    if ($unexpectedFiles.Count -ne 0) {
        $unexpectedRelativePaths = $unexpectedFiles |
            ForEach-Object {
                $_.FullName.Substring($normalizedAppOutput.Length + 1)
            }
        throw "Forbidden desktop publish file(s): $($unexpectedRelativePaths -join '; ')"
    }
}

function Assert-NoVerifiedDirectoryTree {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string] $DirectoryPath)

    $normalizedDirectory = [IO.Path]::GetFullPath($DirectoryPath)
    if (-not (Test-Path `
            -LiteralPath $normalizedDirectory `
            -PathType Container)) {
        throw "Directory tree was not found: '$normalizedDirectory'."
    }

    $rootItem = Get-Item -LiteralPath $normalizedDirectory -Force
    if (($rootItem.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne
        0) {
        throw "Refusing directory tree rooted at a reparse point: '$normalizedDirectory'."
    }

    $directoriesToInspect = [Collections.Generic.Stack[string]]::new()
    $directoriesToInspect.Push($normalizedDirectory)
    while ($directoriesToInspect.Count -ne 0) {
        $currentDirectory = $directoriesToInspect.Pop()
        foreach ($entryPath in [IO.Directory]::EnumerateFileSystemEntries(
                $currentDirectory)) {
            $entryAttributes = [IO.File]::GetAttributes($entryPath)
            if (($entryAttributes -band [IO.FileAttributes]::ReparsePoint) -ne
                0) {
                throw "Refusing directory tree containing a reparse point: '$entryPath'."
            }
            if (($entryAttributes -band [IO.FileAttributes]::Directory) -ne
                0) {
                $directoriesToInspect.Push($entryPath)
            }
        }
    }
}

function Remove-VerifiedDirectoryTree {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string] $RootPath,
        [Parameter(Mandatory)][string] $TargetPath
    )

    $normalizedTarget = [IO.Path]::GetFullPath($TargetPath)
    Assert-NoReparsePointInPath `
        -RootPath $RootPath `
        -TargetPath $normalizedTarget
    if (-not (Test-Path -LiteralPath $normalizedTarget)) {
        return
    }

    Assert-NoReparsePointInDirectoryTree -DirectoryPath $normalizedTarget
    Remove-Item -LiteralPath $normalizedTarget -Recurse -Force
}

function Assert-NoReparsePointInPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string] $RootPath,
        [Parameter(Mandatory)][string] $TargetPath
    )

    $trimCharacters = [char[]] @(
        [IO.Path]::DirectorySeparatorChar,
        [IO.Path]::AltDirectorySeparatorChar)
    $normalizedRoot = [IO.Path]::GetFullPath($RootPath).TrimEnd(
        $trimCharacters)
    $normalizedTarget = [IO.Path]::GetFullPath($TargetPath).TrimEnd(
        $trimCharacters)
    $rootPrefix = $normalizedRoot + [IO.Path]::DirectorySeparatorChar
    if (-not [string]::Equals(
            $normalizedTarget.Substring(0, $rootPrefix.Length),
            $rootPrefix,
            [StringComparison]::OrdinalIgnoreCase)) {
        throw "Path '$normalizedTarget' is not a strict child of '$normalizedRoot'."
    }

    $pathsToInspect = [Collections.Generic.List[string]]::new()
    [void] $pathsToInspect.Add($normalizedRoot)
    $relativeTarget = $normalizedTarget.Substring($rootPrefix.Length)
    $currentPath = $normalizedRoot
    foreach ($segment in $relativeTarget.Split(
            $trimCharacters,
            [StringSplitOptions]::RemoveEmptyEntries)) {
        $currentPath = Join-Path $currentPath $segment
        [void] $pathsToInspect.Add($currentPath)
    }

    foreach ($pathToInspect in $pathsToInspect) {
        if (-not (Test-Path -LiteralPath $pathToInspect)) {
            continue
        }

        $pathItem = Get-Item -LiteralPath $pathToInspect -Force
        if (-not $pathItem.PSIsContainer) {
            throw "Expected a directory in the output path: '$pathToInspect'."
        }
        if (($pathItem.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne
            0) {
            throw "Refusing output path containing a reparse point: '$pathToInspect'."
        }
    }
}

function Assert-NoReparsePointInDirectoryTree {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string] $DirectoryPath)

    $normalizedDirectory = [IO.Path]::GetFullPath($DirectoryPath)
    if (-not (Test-Path `
            -LiteralPath $normalizedDirectory `
            -PathType Container)) {
        throw "Directory tree was not found: '$normalizedDirectory'."
    }

    $rootItem = Get-Item -LiteralPath $normalizedDirectory -Force
    if (($rootItem.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne
        0) {
        throw "Refusing directory tree rooted at a reparse point: '$normalizedDirectory'."
    }

    $directoriesToInspect = [Collections.Generic.Stack[string]]::new()
    $directoriesToInspect.Push($normalizedDirectory)
    while ($directoriesToInspect.Count -ne 0) {
        $currentDirectory = $directoriesToInspect.Pop()
        foreach ($entryPath in [IO.Directory]::EnumerateFileSystemEntries(
                $currentDirectory)) {
            $entryAttributes = [IO.File]::GetAttributes($entryPath)
            if (($entryAttributes -band [IO.FileAttributes]::ReparsePoint) -ne
                0) {
                throw "Refusing directory tree containing a reparse point: '$entryPath'."
            }
            if (($entryAttributes -band [IO.FileAttributes]::Directory) -ne
                0) {
                $directoriesToInspect.Push($entryPath)
            }
        }
    }
}

Export-ModuleMember -Function Convert-CherrugPackagedRepositoryLicenseLink, Test-PackagedMarkdownLinks, Reset-CherrugAppPublishOutput, Assert-CherrugAppPublishOutput, Assert-NoVerifiedDirectoryTree, Remove-VerifiedDirectoryTree, Assert-NoReparsePointInPath, Assert-NoReparsePointInDirectoryTree