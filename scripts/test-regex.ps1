$ErrorActionPreference = 'Stop'

$moduleContent = Get-Content -Raw '.\tests\powershell\BilingualDocsModule.psm1'

# Test with different patterns
Write-Host 'Testing pattern that should work:'
Write-Host '---'

# Count .md assignments
$count = 0
foreach ($line in $moduleContent -split "`n") {
    if ($line -match "^\s*'.*\.md'\s*=\s*'.*'") {
        $count++
        Write-Host "Found: $line"
    }
}
Write-Host '---Total found: ' + $count