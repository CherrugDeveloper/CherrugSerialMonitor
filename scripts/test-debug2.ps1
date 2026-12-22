# Debug script to test bilingual docs validation
$pairs = [ordered]@{
    'README.zh-CN.md' = 'README.en.md'
    'README.it.md' = 'README.en.md'
    'docs/INSTALL.md' = 'docs/INSTALL.en.md'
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
    $pattern = (
        '\]\(\\s*<?(?:\\./)?' +
        $escapedTarget +
        '(?:#[^>\s)]*)?>?(?:\\s+"[^"]*")?\\s*\)')
    return [regex]::IsMatch(
        $Content,
        $pattern,
        [Text.RegularExpressions.RegexOptions]::CultureInvariant)
}

$root = '/home/marco/Workspace_vscode/CherrugSerialMonitor'
$documents = @{}
foreach ($pair in $pairs.GetEnumerator()) {
    foreach ($relativePath in @($pair.Key, $pair.Value)) {
        $fullPath = Join-Path $root $relativePath
        $documents[$relativePath] = Read-StrictUtf8Document -FullPath $fullPath -RelativePath $relativePath
        Write-Host "Loaded: $relativePath (length: $($documents[$relativePath].Length))"
    }
}

foreach ($pair in $pairs.GetEnumerator()) {
    $chineseRelativePath = $pair.Key
    $englishRelativePath = $pair.Value
    $chineseBaseName = [IO.Path]::GetFileName($chineseRelativePath)
    $englishBaseName = [IO.Path]::GetFileName($englishRelativePath)

    Write-Host "Checking: $chineseRelativePath -> $englishBaseName"
    $result = Test-MarkdownLinkToBasename -Content $documents[$chineseRelativePath] -TargetBaseName $englishBaseName
    Write-Host "  Check1 result: $result"
    $result2 = Test-MarkdownLinkToBasename -Content $documents[$englishRelativePath] -TargetBaseName $chineseBaseName
    Write-Host "  Check2 result: $result2"
}

Write-Host "BILINGUAL_DOCS_OK=$($pairs.Count)"