# Debug script to test bilingual docs validation
$repoRoot = '/home/marco/Workspace_vscode/CherrugSerialMonitor'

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
    'docs/RELEASE_NOTES_0.1.0.md' = 'docs/RELEASE_NOTES_0.1.0.en.md'
    'docs/RELEASE_NOTES_0.1.1.md' = 'docs/RELEASE_NOTES_0.1.1.en.md'
    'docs/RELEASE_NOTES_0.1.5.md' = 'docs/RELEASE_NOTES_0.1.5.en.md'
    'docs/RELEASE_NOTES_0.1.6.md' = 'docs/RELEASE_NOTES_0.1.6.en.md'
    'docs/RELEASE_NOTES_0.1.7.md' = 'docs/RELEASE_NOTES_0.1.7.en.md'
    'docs/RELEASE_NOTES_0.1.8.md' = 'docs/RELEASE_NOTES_0.1.8.en.md'
    'docs/RELEASE_NOTES_0.1.10.md' = 'docs/RELEASE_NOTES_0.1.10.en.md'
    'docs/RELEASE_NOTES_0.1.12.md' = 'docs/RELEASE_NOTES_0.1.12.en.md'
}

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

$root = [IO.Path]::GetFullPath($repoRoot).TrimEnd('\', '/')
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

    Write-Host "Checking: $chineseRelativePath -> $englishBaseName"
    $result = Test-MarkdownLinkToBasename -Content $documents[$chineseRelativePath] -TargetBaseName $englishBaseName
    if (-not $result) {
        Write-Host "  ERROR: $chineseRelativePath does not link to $englishBaseName"
        Write-Host "  Content preview: $($documents[$chineseRelativePath].Substring(0, [Math]::Min(200, $documents[$chineseRelativePath].Length)))"
    } else {
        Write-Host "  OK"
    }
}

Write-Host "BILINGUAL_DOCS_OK=$($pairs.Count)"