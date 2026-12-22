# Debug pattern matching
$content = '[English](README.en.md)'
$target = 'README.en.md'
$escapedTarget = [regex]::Escape($target)

# Different patterns to test
$pattern1 = '\]\(\\s*<?(?:\\./)?' + $escapedTarget + '(?:#[^>\s)]*)?>?(?:\\s+"[^"]*")?\\s*\)'
$pattern2 = '\)\s*<?' + $escapedTarget + '>?'
$pattern3 = '\)\s*' + $escapedTarget

Write-Host "Content: $content"
Write-Host "Target: $target"
Write-Host "Escaped target: $escapedTarget"
Write-Host ""
Write-Host "Pattern1: $pattern1"
Write-Host "Pattern1 match: " ([regex]::IsMatch($content, $pattern1, [Text.RegularExpressions.RegexOptions]::CultureInvariant))
Write-Host ""
Write-Host "Pattern2: $pattern2"
Write-Host "Pattern2 match: " ([regex]::IsMatch($content, $pattern2, [Text.RegularExpressions.RegexOptions]::CultureInvariant))
Write-Host ""
Write-Host "Pattern3: $pattern3"
Write-Host "Pattern3 match: " ([regex]::IsMatch($content, $pattern3, [Text.RegularExpressions.RegexOptions]::CultureInvariant))
Write-Host ""

# Test with actual file content
$content = '[Italiano](README.it.md) | [English](README.en.md) | [中文](README.zh-CN.md)'
Write-Host "Actual content: $content"
Write-Host "Pattern1 match on actual: " ([regex]::IsMatch($content, $pattern1, [Text.RegularExpressions.RegexOptions]::CultureInvariant))