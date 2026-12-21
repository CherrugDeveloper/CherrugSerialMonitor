# ReleasePackageFunctions.psm1 - PowerShell functions extracted from ReleasePackage.Tests.ps1
# This module provides the necessary helper functions for Pester 6 compatibility on Linux

$ErrorActionPreference = 'Stop'

function ConvertFrom-TestCodePoints {
    param([Parameter(Mandatory)][int[]] $CodePoints)
    return -join @($CodePoints | ForEach-Object { [char]$_ })
}

function Get-ReleaseScriptAst {
    param(
        [Parameter()]
        [string] $ScriptPath
    )

    # Usa $script:releaseScriptPath come fallback se ScriptPath non è specificato
    $pathToUse = if ($ScriptPath) { $ScriptPath } else { $script:releaseScriptPath }

    $tokens = $null
    $errors = $null
    $ast = [Management.Automation.Language.Parser]::ParseFile(
        $pathToUse,
        [ref]$tokens,
        [ref]$errors)
    return $ast
}

function Get-ReleaseArrayAssignments {
    param(
        [Parameter(Mandatory)]
        [Management.Automation.Language.ScriptBlockAst] $Ast,
        [Parameter(Mandatory)][string] $VariableName
    )

    return @($Ast.FindAll({
            param($node)
            $node -is
                [Management.Automation.Language.AssignmentStatementAst] -and
            $node.Operator -eq
                [Management.Automation.Language.TokenKind]::Equals -and
            $node.Left -is
                [Management.Automation.Language.VariableExpressionAst] -and
            [string]::Equals(
                $node.Left.VariablePath.UserPath,
                $VariableName,
                [StringComparison]::OrdinalIgnoreCase)
        }, $true))
}

function Get-ReleaseArrayMemberNames {
    param(
        [Parameter(Mandatory)]
        [Management.Automation.Language.AssignmentStatementAst] $Assignment
    )

    return @([regex]::Matches(
            $Assignment.Right.Extent.Text,
            '\$(?<name>[A-Za-z][A-Za-z0-9]*FileName)\b') |
            ForEach-Object { $_.Groups['name'].Value })
}

function Test-AstContainsAssignment {
    param(
        [Parameter(Mandatory)][Management.Automation.Language.Ast] $Container,
        [Parameter(Mandatory)]
        [Management.Automation.Language.AssignmentStatementAst] $Assignment
    )

    return $Assignment.Extent.StartOffset -ge $Container.Extent.StartOffset -and
        $Assignment.Extent.EndOffset -le $Container.Extent.EndOffset
}

function Get-NormalizedAstText {
    param([Parameter(Mandatory)][string] $Text)

    return ([regex]::Replace($Text, '\s+', ' ').Trim()).Replace('` ', '')
}

function Get-SingleReleaseAssignmentRightText {
    param(
        [Parameter(Mandatory)]
        [Management.Automation.Language.ScriptBlockAst] $Ast,
        [Parameter(Mandatory)][string] $VariableName
    )

    $assignments = @(Get-ReleaseArrayAssignments `
            -Ast $Ast `
            -VariableName $VariableName)
    if ($assignments.Count -ne 1) {
        return ''
    }
    return Get-NormalizedAstText $assignments[0].Right.Extent.Text
}

function Convert-CherrugReleaseNotesForBundle {
    param(
        [Parameter(Mandatory)][string] $LiteralPath,
        [Parameter(Mandatory)][string] $EnglishLiteralPath
    )

    $simplifiedChineseLabel = -join ([char[]]@(
            0x7b80, 0x4f53, 0x4e2d, 0x6587))
    $chineseSourceFileName = [IO.Path]::GetFileName($LiteralPath)
    $englishSourceFileName = [IO.Path]::GetFileName($EnglishLiteralPath)
    if ([string]::IsNullOrWhiteSpace($chineseSourceFileName) -or
        [string]::IsNullOrWhiteSpace($englishSourceFileName) -or
        $chineseSourceFileName -ceq $englishSourceFileName) {
        throw 'Chinese and English release-note sources must have distinct filenames.'
    }
    $sourceNavigation = "[$simplifiedChineseLabel]($chineseSourceFileName) | " +
        "[English]($englishSourceFileName)"
    $repositoryTarget = '](../LICENSE)'
    $bundleTarget = '](LICENSE.txt)'

    $convertedSources = @()
    foreach ($sourcePath in @($LiteralPath, $EnglishLiteralPath)) {
        if (-not (Test-Path -LiteralPath $sourcePath -PathType Leaf)) {
            throw "Release notes source was not found: $sourcePath"
        }
        $bytes = [IO.File]::ReadAllBytes($sourcePath)
        if ($bytes.Length -ge 3 -and
            $bytes[0] -eq 0xEF -and
            $bytes[1] -eq 0xBB -and
            $bytes[2] -eq 0xBF) {
            throw 'Release notes source must be strict UTF-8 without a BOM.'
        }
        $strictUtf8 = [Text.UTF8Encoding]::new($false, $true)
        $text = $strictUtf8.GetString($bytes)
        $lines = [Text.RegularExpressions.Regex]::Split($text, '\r?\n')
        $titleMatch = [Text.RegularExpressions.Regex]::Match(
            $lines[0],
            '^# (?<title>\S.*)$')
        if ($lines.Count -lt 3 -or
            -not $titleMatch.Success -or
            @($lines | Where-Object { $_ -match '^# ' }).Count -ne 1) {
            throw 'Each release-note source must contain exactly one leading level-one title.'
        }
        $title = [string]$titleMatch.Groups['title'].Value
        if (@($lines | Where-Object { $_ -ceq $sourceNavigation }).Count -ne 1) {
            throw 'Each release-note source must contain the exact reciprocal language navigation.'
        }

        $repositoryCount = [Text.RegularExpressions.Regex]::Matches(
            $text,
            [Text.RegularExpressions.Regex]::Escape($repositoryTarget)).Count
        $bundleCount = [Text.RegularExpressions.Regex]::Matches(
            $text,
            [Text.RegularExpressions.Regex]::Escape($bundleTarget)).Count
        if ($repositoryCount -ne 1 -or $bundleCount -ne 0) {
            throw 'Each release-note source must contain exactly one repository LICENSE link and no bundle LICENSE link.'
        }

        $bodyLines = @($lines | Select-Object -Skip 1 | Where-Object {
                $_ -cne $sourceNavigation
            })
        $body = ($bodyLines -join "`n").Trim()
        if ([string]::IsNullOrWhiteSpace($body) -or
            $body.Contains("]($chineseSourceFileName)") -or
            $body.Contains("]($englishSourceFileName)")) {
            throw 'Release-note source body must be non-empty and free of source-note links.'
        }
        $body = $body.Replace($repositoryTarget, $bundleTarget)
        $body = [Text.RegularExpressions.Regex]::Replace(
            $body,
            '(?m)^(#{2,5})(\s)',
            '#$1$2')
        $convertedSources += [pscustomobject][ordered]@{
            Title = $title
            Body = $body
        }
    }

    $internalNavigation = "[$simplifiedChineseLabel](#zh-cn) | " +
        '[English](#english)'
    return @(
        "# $($convertedSources[0].Title) / $($convertedSources[1].Title)",
        '',
        $internalNavigation,
        '',
        '<a id="zh-cn"></a>',
        '',
        "## $simplifiedChineseLabel",
        '',
        $convertedSources[0].Body,
        '',
        '<a id="english"></a>',
        '',
        '## English',
        '',
        $convertedSources[1].Body,
        ''
    ) -join "`n"
}

function Assert-CherrugBundleReleaseNotesLicenseLink {
    param([Parameter(Mandatory)][string] $LiteralPath)

    if (-not (Test-Path -LiteralPath $LiteralPath -PathType Leaf)) {
        throw "Release notes asset was not found: $LiteralPath"
    }
    $bytes = [IO.File]::ReadAllBytes($LiteralPath)
    if ($bytes.Length -ge 3 -and
        $bytes[0] -eq 0xEF -and
        $bytes[1] -eq 0xBB -and
        $bytes[2] -eq 0xBF) {
        throw 'Release notes asset must be strict UTF-8 without a BOM.'
    }
    $strictUtf8 = [Text.UTF8Encoding]::new($false, $true)
    $text = $strictUtf8.GetString($bytes)
    $repositoryTarget = '](../LICENSE)'
    $bundleTarget = '](LICENSE.txt)'
    $repositoryCount = [Text.RegularExpressions.Regex]::Matches(
        $text,
        [Text.RegularExpressions.Regex]::Escape($repositoryTarget)).Count
    $bundleCount = [Text.RegularExpressions.Regex]::Matches(
        $text,
        [Text.RegularExpressions.Regex]::Escape($bundleTarget)).Count
    if ($repositoryCount -ne 0 -or $bundleCount -ne 2) {
        throw 'Bilingual release notes must link exactly twice to the flat-bundle LICENSE.txt.'
    }
}

function Assert-CherrugBundleReleaseNotesBilingualContent {
    param(
        [Parameter(Mandatory)][string] $LiteralPath,
        [Parameter(Mandatory)]
        [ValidatePattern('^\d+\.\d+\.\d+$')]
        [string] $ExpectedVersion
    )

    if (-not (Test-Path -LiteralPath $LiteralPath -PathType Leaf)) {
        throw "Release notes asset was not found: $LiteralPath"
    }
    $bytes = [IO.File]::ReadAllBytes($LiteralPath)
    if ($bytes.Length -ge 3 -and
        $bytes[0] -eq 0xEF -and
        $bytes[1] -eq 0xBB -and
        $bytes[2] -eq 0xBF) {
        throw 'Release notes asset must be strict UTF-8 without a BOM.'
    }
    $strictUtf8 = [Text.UTF8Encoding]::new($false, $true)
    $text = $strictUtf8.GetString($bytes)
    $simplifiedChineseLabel = -join ([char[]]@(
            0x7b80, 0x4f53, 0x4e2d, 0x6587))
    $releaseNotesWords = -join ([char[]]@(
            0x53d1, 0x5e03, 0x8bf4, 0x660e))
    $internalNavigation = "[$simplifiedChineseLabel](#zh-cn) | " +
        '[English](#english)'
    $requiredExactLines = [string[]]@(
        $internalNavigation,
        '<a id="zh-cn"></a>',
        "## $simplifiedChineseLabel",
        '<a id="english"></a>',
        '## English')
    foreach ($requiredLine in $requiredExactLines) {
        if ([Text.RegularExpressions.Regex]::Matches(
                $text,
                '(?m)^' + [Text.RegularExpressions.Regex]::Escape(
                    $requiredLine) + '$').Count -ne 1) {
            throw "Release notes asset is missing a unique bilingual marker: $requiredLine"
        }
    }
    $chineseBodyMarker = -join ([char[]]@(
            0x4e2d, 0x6587, 0x6b6f, 0x6587))
    $expectedTitle = "# Cherrug Serial Monitor $ExpectedVersion $releaseNotesWords / " +
        "Cherrug Serial Monitor $ExpectedVersion Release Notes"
    if ([Text.RegularExpressions.Regex]::Matches(
            $text,
            '(?m)^# ').Count -ne 1 -or
            [Text.RegularExpressions.Regex]::Matches(
            $text,
            '(?m)^' + [Text.RegularExpressions.Regex]::Escape(
                $expectedTitle) + '$').Count -ne 1) {
        throw 'Release notes asset must have the exact bilingual title for the expected version.'
    }

    $linkTargets = [string[]]@(
        [Text.RegularExpressions.Regex]::Matches(
            $text,
            '\]\((?<target>[^)\r\n]+)\)') | ForEach-Object {
            $_.Groups['target'].Value
        })
    $expectedLinkTargets = [string[]]@(
        '#english',
        '#zh-cn',
        'LICENSE.txt',
        'LICENSE.txt')
    if ((@($linkTargets | Sort-Object) -join "`n") -cne
        (@($expectedLinkTargets | Sort-Object) -join "`n") -or
        [Text.RegularExpressions.Regex]::IsMatch(
            $text,
            '(?m)^[ \t]{0,3}\[[^\]\r\n]+\]:[ \t]*\S+') -or
        [Text.RegularExpressions.Regex]::IsMatch(
            $text,
            '(?<!!)\[[^\]\r\n]+\]\[[^\]\r\n]*\]')) {
        throw 'Release notes asset may link only to its two language anchors and bundled LICENSE.txt.'
    }

    $chineseIndex = $text.IndexOf("## $simplifiedChineseLabel")
    $englishAnchorIndex = $text.IndexOf('<a id="english"></a>')
    $englishIndex = $text.IndexOf('## English')
    if ($chineseIndex -lt 0 -or
        $englishAnchorIndex -le $chineseIndex -or
        $englishIndex -le $englishAnchorIndex) {
        throw 'Release notes language sections are missing or out of order.'
    }
    $chineseSection = $text.Substring(
        $chineseIndex,
        $englishAnchorIndex - $chineseIndex)
    $englishSection = $text.Substring($englishIndex)
    $bundleTargetPattern = [Text.RegularExpressions.Regex]::Escape(
        '](LICENSE.txt)')
    $chineseBody = $chineseSection.Substring(
        $chineseSection.IndexOf("## $simplifiedChineseLabel") +
            ("## $simplifiedChineseLabel").Length).TrimStart()
    $englishBody = $englishSection.Substring(
        $englishSection.IndexOf('## English') +
            '## English'.Length).TrimStart()
    if ([Text.RegularExpressions.Regex]::Matches(
            $chineseSection,
            $bundleTargetPattern).Count -ne 1 -or
        [Text.RegularExpressions.Regex]::Matches(
            $englishSection,
            $bundleTargetPattern).Count -ne 1 -or
        -not $chineseBody.StartsWith(
            $ExpectedVersion + ' ',
            [StringComparison]::Ordinal) -or
        -not $englishBody.StartsWith(
            'Version ' + $ExpectedVersion + ' ',
            [StringComparison]::Ordinal)) {
        throw 'Both release-note language sections must be complete and independently licensed.'
    }
}

function Get-CherrugNormalizedThumbprint {
    param([Parameter(Mandatory)][string] $Thumbprint)

    $normalized = ($Thumbprint -replace '[^0-9A-Fa-f]', '').ToUpperInvariant()
    if ($normalized -notmatch '^[0-9A-F]{40,64}$') {
        throw 'The signer thumbprint is not a valid hexadecimal certificate identity.'
    }
    return $normalized
}

function Assert-CherrugOrdinaryFile {
    param(
        [Parameter(Mandatory)][string] $LiteralPath,
        [Parameter(Mandatory)][string] $Role
    )

    if (-not (Test-Path -LiteralPath $LiteralPath -PathType Leaf)) {
        throw "$Role was not found: $LiteralPath"
    }
    $item = Get-Item -LiteralPath $LiteralPath -Force
    if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
        throw "$Role must not be a reparse point: $LiteralPath"
    }
    return $item
}

function Assert-CherrugMitLicense {
    param(
        [Parameter(Mandatory)][string] $LiteralPath,
        [Parameter(Mandatory)][string] $Role
    )

    $text = [IO.File]::ReadAllText($LiteralPath, [Text.Encoding]::UTF8)
    $normalizedText = [regex]::Replace($text, '\s+', ' ').Trim()
    foreach ($requiredText in @(
            'MIT License',
            'Copyright (c) 2026 qingningmneg',
            'The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.')) {
        if (-not $normalizedText.Contains($requiredText)) {
            throw "$Role does not contain the required MIT notice: $requiredText"
        }
    }
}

function Assert-CherrugReleaseChildPath {
    param(
        [Parameter(Mandatory)][string] $ParentPath,
        [Parameter(Mandatory)][string] $ChildPath
    )

    $parent = [IO.Path]::GetFullPath($ParentPath).TrimEnd('\', '/')
    $child = [IO.Path]::GetFullPath($ChildPath).TrimEnd('\', '/')
    if (-not $child.StartsWith(
            $parent + [IO.Path]::DirectorySeparatorChar,
            [StringComparison]::OrdinalIgnoreCase)) {
        throw "Release path '$child' is outside '$parent'."
    }
}

function Assert-CherrugNoReparseTree {
    param([Parameter(Mandatory)][string] $DirectoryPath)

    if (-not (Test-Path -LiteralPath $DirectoryPath -PathType Container)) {
        throw "Release directory was not found: $DirectoryPath"
    }
    $pending = [Collections.Generic.Stack[string]]::new()
    $pending.Push([IO.Path]::GetFullPath($DirectoryPath))
    while ($pending.Count -gt 0) {
        $current = $pending.Pop()
        $directory = Get-Item -LiteralPath $current -Force
        if (($directory.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
            throw "Release directory contains a reparse point: $current"
        }
        foreach ($entry in Get-ChildItem -LiteralPath $current -Force) {
            if (($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
                throw "Release directory contains a reparse point: $($entry.FullName)"
            }
            if ($entry.PSIsContainer) {
                $pending.Push($entry.FullName)
            }
        }
    }
}

function Remove-CherrugReleaseTree {
    param(
        [Parameter(Mandatory)][string] $ParentPath,
        [Parameter(Mandatory)][string] $TargetPath
    )

    Assert-CherrugReleaseChildPath -ParentPath $ParentPath -ChildPath $TargetPath
    if (-not (Test-Path -LiteralPath $TargetPath)) {
        return
    }
    Assert-CherrugNoReparseTree -DirectoryPath $TargetPath
    Remove-Item -LiteralPath $TargetPath -Recurse -Force
}

function Get-CherrugGitValue {
    param(
        [Parameter(Mandatory)][string] $RepoPath,
        [Parameter(Mandatory)][string[]] $Arguments
    )

    $lines = @(& git -C $RepoPath @Arguments 2>$null)
    if ($LASTEXITCODE -ne 0) {
        return $null
    }
    return (($lines | ForEach-Object { [string]$_ }) -join "`n").Trim()
}

function Get-CherrugRequiredSourceRevision {
    param([Parameter(Mandatory)][string] $RepoPath)

    $revision = Get-CherrugGitValue -RepoPath $RepoPath -Arguments @(
        'rev-parse', '--verify', 'HEAD')
    if ([string]::IsNullOrWhiteSpace($revision) -or
        $revision -notmatch '^[0-9A-Fa-f]{40,64}$') {
        throw 'Unable to resolve a valid source revision for the release bundle.'
    }
    return $revision.ToLowerInvariant()
}

function Assert-CherrugCleanSourceRevision {
    param(
        [Parameter(Mandatory)][string] $RepoPath,
        [Parameter(Mandatory)][string] $ExpectedRevision
    )

    $actualRevision = Get-CherrugRequiredSourceRevision -RepoPath $RepoPath
    if ($actualRevision -cne $ExpectedRevision.ToLowerInvariant()) {
        throw 'The source revision changed during release bundle creation.'
    }
    $status = Get-CherrugGitValue -RepoPath $RepoPath -Arguments @(
        'status', '--porcelain=v1', '--untracked-files=all')
    if ($null -eq $status) {
        throw 'Unable to determine whether the release source tree is clean.'
    }
    if (-not [string]::IsNullOrWhiteSpace($status)) {
        throw "The release source tree is not clean:`n$status"
    }
}

Export-ModuleMember -Function ConvertFrom-TestCodePoints
Export-ModuleMember -Function Get-ReleaseScriptAst
Export-ModuleMember -Function Get-ReleaseArrayAssignments
Export-ModuleMember -Function Get-ReleaseArrayMemberNames
Export-ModuleMember -Function Test-AstContainsAssignment
Export-ModuleMember -Function Get-NormalizedAstText
Export-ModuleMember -Function Get-SingleReleaseAssignmentRightText
Export-ModuleMember -Function Convert-CherrugReleaseNotesForBundle
Export-ModuleMember -Function Assert-CherrugBundleReleaseNotesLicenseLink
Export-ModuleMember -Function Assert-CherrugBundleReleaseNotesBilingualContent
Export-ModuleMember -Function Get-CherrugNormalizedThumbprint
Export-ModuleMember -Function Assert-CherrugOrdinaryFile
Export-ModuleMember -Function Assert-CherrugMitLicense
Export-ModuleMember -Function Assert-CherrugReleaseChildPath
Export-ModuleMember -Function Assert-CherrugNoReparseTree
Export-ModuleMember -Function Remove-CherrugReleaseTree
Export-ModuleMember -Function Get-CherrugGitValue
Export-ModuleMember -Function Get-CherrugRequiredSourceRevision
Export-ModuleMember -Function Assert-CherrugCleanSourceRevision