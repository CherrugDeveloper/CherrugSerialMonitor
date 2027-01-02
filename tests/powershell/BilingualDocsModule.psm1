Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if (-not $PSScriptRoot) {
    $PSScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
}
if (-not $PSScriptRoot) {
    $PSScriptRoot = Join-Path $PWD 'tests/powershell'
}

$script:repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not (Test-Path (Join-Path $script:repoRoot 'CherrugSerialMonitor.sln'))) {
    $script:repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
}
$repoRoot = $script:repoRoot
$guardPath = Join-Path $repoRoot 'scripts/Test-BilingualDocs.ps1'
$workflowPath = Join-Path $repoRoot '.github/workflows/brand-guard.yml'
$utf8NoBom = [Text.UTF8Encoding]::new($false, $true)

# These pairs MUST match the $pairs in scripts/Test-BilingualDocs.ps1 exactly
$docPairs = [ordered]@{
    'README.zh-CN.md' = 'README.en.md'
    'README.it.md' = 'README.en.md'
    'docs/INSTALL.md' = 'docs/INSTALL.en.md'
    'docs/USER_GUIDE.md' = 'docs/USER_GUIDE.en.md'
    'docs/AI_INTEGRATION.md' = 'docs/AI_INTEGRATION.en.md'
    'docs/AI_API_REFERENCE.md' = 'docs/AI_API_REFERENCE.en.md'
    'docs/TROUBLESHOOTING.md' = 'docs/TROUBLESHOOTING.en.md'
    'docs/SECURITY.md' = 'docs/SECURITY.en.md'
    'docs/BUILD.md' = 'docs/BUILD.en.md'
    # Release notes with base .md file that links to both .zh-CN.md and .en.md
    # Only the .zh-CN.md variants are in $docPairs; base .md handled by $releaseNotesWithChinese
    'docs/RELEASE_NOTES_0.1.0.zh-CN.md' = 'docs/RELEASE_NOTES_0.1.0.en.md'
    'docs/RELEASE_NOTES_0.1.1.zh-CN.md' = 'docs/RELEASE_NOTES_0.1.1.en.md'
    'docs/RELEASE_NOTES_0.1.5.zh-CN.md' = 'docs/RELEASE_NOTES_0.1.5.en.md'
    'docs/RELEASE_NOTES_0.1.6.zh-CN.md' = 'docs/RELEASE_NOTES_0.1.6.en.md'
    'docs/RELEASE_NOTES_0.1.8.zh-CN.md' = 'docs/RELEASE_NOTES_0.1.8.en.md'
    'docs/RELEASE_NOTES_0.1.9.zh-CN.md' = 'docs/RELEASE_NOTES_0.1.9.en.md'
    'docs/RELEASE_NOTES_0.1.10.zh-CN.md' = 'docs/RELEASE_NOTES_0.1.10.en.md'
    'docs/RELEASE_NOTES_0.1.12.zh-CN.md' = 'docs/RELEASE_NOTES_0.1.12.en.md'
    'docs/RELEASE_NOTES_0.1.13.zh-CN.md' = 'docs/RELEASE_NOTES_0.1.13.en.md'
    # Release notes with base .md files (Chinese) and corresponding .zh-CN.md and .en.md
    'docs/RELEASE_NOTES_0.1.15.md' = 'docs/RELEASE_NOTES_0.1.15.en.md'
    'docs/RELEASE_NOTES_0.1.15.it.md' = 'docs/RELEASE_NOTES_0.1.15.en.md'
    'docs/RELEASE_NOTES_0.1.15.zh-CN.md' = 'docs/RELEASE_NOTES_0.1.15.en.md'
    # RELEASE_NOTES_0.1.16 has no .zh-CN.md in $releaseNotesWithChinese (base .md is Chinese already)
    'docs/RELEASE_NOTES_0.1.16.md' = 'docs/RELEASE_NOTES_0.1.16.en.md'
    'docs/RELEASE_NOTES_0.1.16.it.md' = 'docs/RELEASE_NOTES_0.1.16.en.md'
    'docs/RELEASE_NOTES_0.1.16.zh-CN.md' = 'docs/RELEASE_NOTES_0.1.16.en.md'
    # Version 0.1.17 release notes
    'docs/RELEASE_NOTES_0.1.17.md' = 'docs/RELEASE_NOTES_0.1.17.en.md'
    'docs/RELEASE_NOTES_0.1.17.it.md' = 'docs/RELEASE_NOTES_0.1.17.en.md'
    'docs/RELEASE_NOTES_0.1.17.zh-CN.md' = 'docs/RELEASE_NOTES_0.1.17.en.md'
    # Version 0.1.23 release notes
    'docs/RELEASE_NOTES_0.1.23.md' = 'docs/RELEASE_NOTES_0.1.23.en.md'
    'docs/RELEASE_NOTES_0.1.23.it.md' = 'docs/RELEASE_NOTES_0.1.23.en.md'
    'docs/RELEASE_NOTES_0.1.23.zh-CN.md' = 'docs/RELEASE_NOTES_0.1.23.en.md'
}

# Release notes that have a base .md file which should link to both .zh-CN.md and .en.md
# Use just the filename without path for comparison with $baseNameWithoutLang
$releaseNotesWithChinese = @(
    'RELEASE_NOTES_0.1.0',
    'RELEASE_NOTES_0.1.1',
    'RELEASE_NOTES_0.1.5',
    'RELEASE_NOTES_0.1.6',
    'RELEASE_NOTES_0.1.8',
    'RELEASE_NOTES_0.1.9',
    'RELEASE_NOTES_0.1.10',
    'RELEASE_NOTES_0.1.12',
    'RELEASE_NOTES_0.1.13',
    'RELEASE_NOTES_0.1.15',
    'RELEASE_NOTES_0.1.16',
    'RELEASE_NOTES_0.1.17',
    'RELEASE_NOTES_0.1.23'
)

$safetyTerms = @(
    'test certificate',
    'Secure Boot',
    'TESTSIGNING',
    'restart',
    'uninstall',
    'Windows Server',
    'not hardware certification'
)

$installerAssetName = 'CherrugSerialMonitor-Setup-x64.exe'
$installerDownloadPaths = @(
    'README.it.md',
    'README.en.md',
    'README.zh-CN.md',
    'docs/INSTALL.md',
    'docs/INSTALL.en.md'
)

function Write-TestUtf8File {
    param(
        [Parameter(Mandatory)][string] $Path,
        [Parameter(Mandatory)][string] $Content
    )

    $parent = Split-Path -Parent $Path
    [void][IO.Directory]::CreateDirectory($parent)
    [IO.File]::WriteAllText($Path, $Content, $utf8NoBom)
}

function New-BilingualDocsFixture {
    param([Parameter(Mandatory)][string] $Root)

    # Build a reverse mapping: English file -> list of Chinese/Italian files that link to it
    # Also track which English files have .zh-CN.md variants
    $englishToChinese = @{}
    foreach ($pair in $docPairs.GetEnumerator()) {
        $englishPath = $pair.Value
        if (-not $englishToChinese.ContainsKey($englishPath)) {
            $englishToChinese[$englishPath] = @()
        }
        $englishToChinese[$englishPath] += $pair.Key
    }

    # First pass: generate all Chinese/Italian files (each links to its English counterpart)
    foreach ($pair in $docPairs.GetEnumerator()) {
        $chinesePath = Join-Path $Root $pair.Key
        $englishPath = Join-Path $Root $pair.Value
        $chineseBaseName = [IO.Path]::GetFileName($pair.Key)
        $englishBaseName = [IO.Path]::GetFileName($pair.Value)

        $chineseLines = @(
            '# Chinese fixture',
            "[English]($englishBaseName)"
        )
        if ($installerDownloadPaths -contains $pair.Key) {
            $chineseLines += "Download $installerAssetName."
        }

        Write-TestUtf8File `
            -Path $chinesePath `
            -Content (($chineseLines -join "`n") + "`n")
    }

    # Second pass: generate English files and base files for release notes
    foreach ($englishPathKey in $englishToChinese.Keys) {
        $englishFullPath = Join-Path $Root $englishPathKey
        $englishBaseName = [IO.Path]::GetFileName($englishPathKey)

        # Collect all Chinese/Italian files that link to this English file
        $chineseFiles = $englishToChinese[$englishPathKey]

        # Build English lines starting with the header
        $englishLines = @('# English fixture')

        # Add all Chinese/Italian links
        foreach ($chineseFile in $chineseFiles) {
            $chineseBaseName = [IO.Path]::GetFileName($chineseFile)
            $englishLines += "[Chinese]($chineseBaseName)"
        }

        if ($installerDownloadPaths -contains $englishPathKey) {
            $englishLines += "Download $installerAssetName."
        }
        if ($englishPathKey -eq 'README.en.md') {
            $englishLines += $safetyTerms
        }

        Write-TestUtf8File `
            -Path $englishFullPath `
            -Content (($englishLines -join "`n") + "`n")

        # If this is a release note with a base file, generate the base file
        $baseNameWithoutLang = $englishBaseName -replace '\.en\.md$', ''
        if ($releaseNotesWithChinese -contains $baseNameWithoutLang) {
            $basePath = Join-Path $Root "${baseNameWithoutLang}.md"
            $zhBaseName = "${baseNameWithoutLang}.zh-CN.md"
            $enBaseName = "${baseNameWithoutLang}.en.md"

            # The base file links to both .zh-CN.md and .en.md
            $baseLines = @(
                '# Base fixture',
                "[Chinese]($zhBaseName) | [English]($enBaseName)"
            )

            Write-TestUtf8File `
                -Path $basePath `
                -Content (($baseLines -join "`n") + "`n")
        }
    }
}

function Invoke-TestBilingualGuard {
    param([Parameter(Mandatory)][string] $Root)

    if (-not (Test-Path -LiteralPath $guardPath -PathType Leaf)) {
        throw "Guard script not found: $guardPath"
    }

    return @(& $guardPath -RepositoryRoot $Root)
}

function Get-BilingualGuardError {
    param([Parameter(Mandatory)][string] $Root)

    try {
        Invoke-TestBilingualGuard -Root $Root | Out-Null
    } catch {
        return $_.Exception.Message
    }

    return $null
}

function Get-RepositoryDocumentText {
    param([Parameter(Mandatory)][string] $RelativePath)

    if ([string]::IsNullOrEmpty($repoRoot)) {
        $repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
    }
    return [IO.File]::ReadAllText((Join-Path $repoRoot $RelativePath), $utf8NoBom)
}

function Get-RepositoryDocumentLines {
    param([Parameter(Mandatory)][string] $RelativePath)

    if ([string]::IsNullOrEmpty($repoRoot)) {
        $repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
    }
    $fullPath = Join-Path $repoRoot $RelativePath
    (Test-Path -LiteralPath $fullPath -PathType Leaf) | Should -Be $true
    return @([IO.File]::ReadAllLines($fullPath, $utf8NoBom))
}

$missingRealMirrors = @(
    foreach ($englishRelativePath in $docPairs.Values) {
        if (-not (Test-Path `
                -LiteralPath (Join-Path $repoRoot $englishRelativePath) `
                -PathType Leaf)) {
            $englishRelativePath
        }
    }
)

$DocPairs = $docPairs
$SafetyTerms = $safetyTerms
$InstallerAssetName = $installerAssetName
$InstallerDownloadPaths = $installerDownloadPaths
$GuardPath = $guardPath
$WorkflowPath = $workflowPath
$RepoRoot = $repoRoot
$Utf8NoBom = $utf8NoBom
$MissingRealMirrors = $missingRealMirrors

Export-ModuleMember -Function Write-TestUtf8File, New-BilingualDocsFixture, Invoke-TestBilingualGuard, Get-BilingualGuardError, Get-RepositoryDocumentText, Get-RepositoryDocumentLines -Variable DocPairs, SafetyTerms, InstallerAssetName, InstallerDownloadPaths, GuardPath, WorkflowPath, RepoRoot, Utf8NoBom, MissingRealMirrors