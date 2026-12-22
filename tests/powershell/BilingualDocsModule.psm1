$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$guardPath = Join-Path $repoRoot 'scripts/Test-BilingualDocs.ps1'
$workflowPath = Join-Path $repoRoot '.github/workflows/brand-guard.yml'
$utf8NoBom = [Text.UTF8Encoding]::new($false, $true)

$docPairs = [ordered]@{
    'README.it.md' = 'README.en.md'
    'docs/INSTALL.md' = 'docs/INSTALL.en.md'
    'docs/USER_GUIDE.md' = 'docs/USER_GUIDE.en.md'
    'docs/AI_INTEGRATION.md' = 'docs/AI_INTEGRATION.en.md'
    'docs/AI_API_REFERENCE.md' = 'docs/AI_API_REFERENCE.en.md'
    'docs/TROUBLESHOOTING.md' = 'docs/TROUBLESHOOTING.en.md'
    'docs/SECURITY.md' = 'docs/SECURITY.en.md'
    'docs/BUILD.md' = 'docs/BUILD.en.md'
    'docs/RELEASE_NOTES_0.1.0.md' = 'docs/RELEASE_NOTES_0.1.0.en.md'
    'docs/RELEASE_NOTES_0.1.1.md' = 'docs/RELEASE_NOTES_0.1.1.en.md'
    'docs/RELEASE_NOTES_0.1.5.md' = 'docs/RELEASE_NOTES_0.1.5.en.md'
    'docs/RELEASE_NOTES_0.1.6.md' = 'docs/RELEASE_NOTES_0.1.6.en.md'
    'docs/RELEASE_NOTES_0.1.7.md' = 'docs/RELEASE_NOTES_0.1.7.en.md'
    'docs/RELEASE_NOTES_0.1.8.md' = 'docs/RELEASE_NOTES_0.1.8.en.md'
    'docs/RELEASE_NOTES_0.1.10.md' = 'docs/RELEASE_NOTES_0.1.10.en.md'
    'docs/RELEASE_NOTES_0.1.12.md' = 'docs/RELEASE_NOTES_0.1.12.en.md'
    'docs/RELEASE_NOTES_0.1.12.it.md' = 'docs/RELEASE_NOTES_0.1.12.en.md'
    'docs/RELEASE_NOTES_0.1.12.zh-CN.md' = 'docs/RELEASE_NOTES_0.1.12.en.md'
}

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
    'README.md',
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

        $englishLines = @(
            '# English fixture',
            "[Chinese]($chineseBaseName)"
        )
        if ($installerDownloadPaths -contains $pair.Value) {
            $englishLines += "Download $installerAssetName."
        }
        if ($pair.Value -eq 'README.en.md') {
            $englishLines += $safetyTerms
        }

        Write-TestUtf8File `
            -Path $chinesePath `
            -Content (($chineseLines -join "`n") + "`n")
        Write-TestUtf8File `
            -Path $englishPath `
            -Content (($englishLines -join "`n") + "`n")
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

    return [IO.File]::ReadAllText((Join-Path $repoRoot $RelativePath), $utf8NoBom)
}

function Get-RepositoryDocumentLines {
    param([Parameter(Mandatory)][string] $RelativePath)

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
