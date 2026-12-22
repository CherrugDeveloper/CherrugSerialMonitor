# Test fixture generation and pattern matching
Import-Module "/home/marco/Workspace_vscode/CherrugSerialMonitor/tests/powershell/BilingualDocsModule.psm1" -Force

$root = "/home/marco/Workspace_vscode/CherrugSerialMonitor/test-fixture-output"
New-BilingualDocsFixture -Root $root

# Check the generated files
$files = Get-ChildItem -Path $root -Recurse -File
foreach ($file in $files) {
    $content = [IO.File]::ReadAllText($file.FullName)
    Write-Host "=== $($file.Name) ==="
    Write-Host $content
    Write-Host ""
}

# Now test the pattern on the English file
$englishFile = Join-Path $root "README.en.md"
$englishContent = [IO.File]::ReadAllText($englishFile)
Write-Host "=== Testing pattern on README.en.md ==="
$target = "README.zh-CN.md"
$escapedTarget = [regex]::Escape($target)
$pattern = '\]\(' + $escapedTarget + '\)'
Write-Host "Pattern: $pattern"
Write-Host "Content: $englishContent"
$result = [regex]::IsMatch($englishContent, $pattern, [Text.RegularExpressions.RegexOptions]::CultureInvariant)
Write-Host "IsMatch: $result"

# Also test Chinese file
$chineseFile = Join-Path $root "README.zh-CN.md"
$chineseContent = [IO.File]::ReadAllText($chineseFile)
Write-Host ""
Write-Host "=== Testing pattern on README.zh-CN.md ==="
$target2 = "README.en.md"
$escapedTarget2 = [regex]::Escape($target2)
$pattern2 = '\]\(' + $escapedTarget2 + '\)'
Write-Host "Pattern: $pattern2"
Write-Host "Content: $chineseContent"
$result2 = [regex]::IsMatch($chineseContent, $pattern2, [Text.RegularExpressions.RegexOptions]::CultureInvariant)
Write-Host "IsMatch: $result2"

# Clean up
Remove-Item -Recurse -Force $root