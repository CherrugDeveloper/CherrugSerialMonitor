[CmdletBinding()]
param(
    [string] $RepositoryRoot
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($RepositoryRoot)) {
    $RepositoryRoot = Split-Path -Parent $PSScriptRoot
}

$pairs = [ordered]@{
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
    # Only the .zh-CN.md variants are in $pairs; base .md handled by $releaseNotesWithChinese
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
    # Version 0.1.20 release notes
    'docs/RELEASE_NOTES_0.1.20.md' = 'docs/RELEASE_NOTES_0.1.20.en.md'
    'docs/RELEASE_NOTES_0.1.20.it.md' = 'docs/RELEASE_NOTES_0.1.20.en.md'
    'docs/RELEASE_NOTES_0.1.20.zh-CN.md' = 'docs/RELEASE_NOTES_0.1.20.en.md'
}

# Additional pairs for release notes with Chinese characters in the base file
$releaseNotesWithChinese = @(
    'docs/RELEASE_NOTES_0.1.0.en.md',
    'docs/RELEASE_NOTES_0.1.1.en.md',
    'docs/RELEASE_NOTES_0.1.5.en.md',
    'docs/RELEASE_NOTES_0.1.6.en.md',
    'docs/RELEASE_NOTES_0.1.8.en.md',
    'docs/RELEASE_NOTES_0.1.9.en.md',
    'docs/RELEASE_NOTES_0.1.10.en.md',
    'docs/RELEASE_NOTES_0.1.12.en.md',
    'docs/RELEASE_NOTES_0.1.13.en.md',
    'docs/RELEASE_NOTES_0.1.15.en.md',
    'docs/RELEASE_NOTES_0.1.16.en.md',
    'docs/RELEASE_NOTES_0.1.17.en.md',
    'docs/RELEASE_NOTES_0.1.20.en.md'
)

$requiredSafetyTerms = @(
    'test certificate',
    'Secure Boot',
    'TESTSIGNING',
    'restart',
    'uninstall',
    'Windows Server',
    'not hardware certification'
)

$strictUtf8 = [Text.UTF8Encoding]::new($false, $true)

function Read-StrictUtf8Document {
    param(
        [Parameter(Mandatory)][string] $FullPath,
        [Parameter(Mandatory)][string] $RelativePath
    )

    try {
        $bytes = [IO.File]::ReadAllBytes($FullPath)
        return $strictUtf8.GetString($bytes)
    } catch [Text.DecoderFallbackException] {
        throw "Invalid UTF-8 in $RelativePath`: $($_.Exception.Message)"
    }
}

function Test-MarkdownLinkToBasename {
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][string] $Content,
        [Parameter(Mandatory)][string] $TargetBaseName
    )

    $escapedTarget = [regex]::Escape($TargetBaseName)
    $pattern = '\]\(' + $escapedTarget + '\)'
    return [regex]::IsMatch(
        $Content,
        $pattern,
        [Text.RegularExpressions.RegexOptions]::CultureInvariant)
}

function Test-BaseDocLinksToLanguageVariants {
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][string] $Content,
        [Parameter(Mandatory)][string] $BaseNameWithoutLang
    )

    # The base file should link to .zh-CN.md and .en.md
    $zhPattern = '\]\(' + [regex]::Escape("$BaseNameWithoutLang.zh-CN.md") + '\)'
    $enPattern = '\]\(' + [regex]::Escape("$BaseNameWithoutLang.en.md") + '\)'
    
    $hasZhLink = [regex]::IsMatch($Content, $zhPattern, [Text.RegularExpressions.RegexOptions]::CultureInvariant)
    $hasEnLink = [regex]::IsMatch($Content, $enPattern, [Text.RegularExpressions.RegexOptions]::CultureInvariant)
    
    return $hasZhLink -and $hasEnLink
}

$root = [IO.Path]::GetFullPath($RepositoryRoot).TrimEnd('\', '/')
if (-not (Test-Path -LiteralPath $root -PathType Container)) {
    throw "Repository root not found: $root"
}

$documents = @{}
foreach ($pair in $pairs.GetEnumerator()) {
    foreach ($relativePath in @($pair.Key, $pair.Value)) {
        $fullPath = Join-Path $root $relativePath
        if (-not (Test-Path -LiteralPath $fullPath -PathType Leaf)) {
            throw "Bilingual document not found: $relativePath"
        }

        $documents[$relativePath] = Read-StrictUtf8Document `
            -FullPath $fullPath `
            -RelativePath $relativePath
    }
}

foreach ($pair in $pairs.GetEnumerator()) {
    $chineseRelativePath = $pair.Key
    $englishRelativePath = $pair.Value
    $chineseBaseName = [IO.Path]::GetFileName($chineseRelativePath)
    $englishBaseName = [IO.Path]::GetFileName($englishRelativePath)

    if (-not (Test-MarkdownLinkToBasename `
            -Content $documents[$chineseRelativePath] `
            -TargetBaseName $englishBaseName)) {
        throw "$chineseRelativePath does not link to $englishBaseName"
    }
    if (-not (Test-MarkdownLinkToBasename `
            -Content $documents[$englishRelativePath] `
            -TargetBaseName $chineseBaseName)) {
        throw "$englishRelativePath does not link to $chineseBaseName"
    }
}

# For release notes with Chinese characters in the base file, verify the base file links to both variants
foreach ($englishPath in $releaseNotesWithChinese) {
    $baseRelativePath = $englishPath -replace '\.en\.md$', '.md'
    $fullBasePath = Join-Path $root $baseRelativePath
    if (Test-Path -LiteralPath $fullBasePath -PathType Leaf) {
        # Read base file content (it's not in $documents because it's not a key in $pairs)
        $baseContent = Read-StrictUtf8Document `
            -FullPath $fullBasePath `
            -RelativePath $baseRelativePath
        $baseNameWithoutLang = [IO.Path]::GetFileNameWithoutExtension($baseRelativePath)
        if (-not (Test-BaseDocLinksToLanguageVariants `
                -Content $baseContent `
                -BaseNameWithoutLang $baseNameWithoutLang)) {
            throw "$baseRelativePath does not link to all language variants"
        }
    }
}

$placeholderPattern = '\b(?:TBD|TODO|FIXME)\b'
foreach ($relativePath in $documents.Keys) {
    $match = [regex]::Match(
        $documents[$relativePath],
        $placeholderPattern,
        [Text.RegularExpressions.RegexOptions]::IgnoreCase -bor
            [Text.RegularExpressions.RegexOptions]::CultureInvariant)
    if ($match.Success) {
        throw "Placeholder marker $($match.Value) found in $relativePath"
    }
}

$installerAssetName = 'CherrugSerialMonitor-Setup-x64.exe'
$installerDownloadPaths = @(
    'README.it.md',
    'README.en.md',
    'README.zh-CN.md',
    'docs/INSTALL.md',
    'docs/INSTALL.en.md'
)
foreach ($relativePath in $installerDownloadPaths) {
    if ($documents[$relativePath].IndexOf($installerAssetName, [StringComparison]::Ordinal) -lt 0) {
        throw "$relativePath must contain installer asset name $installerAssetName"
    }
}

$englishCorpus = @(
    foreach ($englishRelativePath in $pairs.Values) {
        $documents[$englishRelativePath]
    }
) -join "`n"
foreach ($term in $requiredSafetyTerms) {
    if ($englishCorpus.IndexOf($term, [StringComparison]::Ordinal) -lt 0) {
        throw "English documentation is missing required safety term: $term"
    }
}

Write-Output "BILINGUAL_DOCS_OK=$($pairs.Count)"