$content = [IO.File]::ReadAllText('/home/marco/Workspace_vscode/CherrugSerialMonitor/README.md', [Text.UTF8Encoding]::new($false, $true))
$target = 'README.en.md'
$escapedTarget = [regex]::Escape($target)
$pattern = '\]\(\s*<?(?:\./)?' + $escapedTarget + '(?:#[^>\s)]*)?>?(?:\s+"[^"]*")?\s*\)'
Write-Host "Pattern: $pattern"
Write-Host "Content length: $($content.Length)"
Write-Host "Content snippet around line 3:"
$lines = $content -split "`n"
Write-Host "Line 3: '$($lines[2])'"
$match = [regex]::Match($content, $pattern, [Text.RegularExpressions.RegexOptions]::CultureInvariant)
Write-Host "Match success: $($match.Success)"
if ($match.Success) {
    Write-Host "Match value: '$($match.Value)'"
}