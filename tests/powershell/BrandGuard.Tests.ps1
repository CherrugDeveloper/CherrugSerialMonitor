$ErrorActionPreference = 'Stop'

Set-StrictMode -Version Latest

Import-Module "$PSScriptRoot\PackageModule.psm1" -Force -Global
Import-Module "$PSScriptRoot\LicenseModule.psm1" -Force -Global

Describe 'Cherrug visible-brand guard' {
    BeforeAll {
        $script:guardPath = $guardPath
        $script:workflowPath = $workflowPath
        $script:utf8NoBom = $utf8NoBom
    }

    It 'accepts clean UTF-8 content' {
        $cleanPath = Join-Path $TestDrive 'README.md'
        Set-Content `
            -LiteralPath $cleanPath `
            -Value '# Cherrug serial monitor' `
            -Encoding UTF8

        { & $script:guardPath -RepositoryRoot $TestDrive } |
            Should -Not Throw
    }

    It 'rejects the forbidden visible name in UTF-8 content' {
        $badPath = Join-Path $TestDrive 'legacy.md'
        Set-Content `
            -LiteralPath $badPath `
            -Value (Get-ForbiddenBrandForTest) `
            -Encoding UTF8
        
        { & $script:guardPath -RepositoryRoot $TestDrive } |
            Should -Throw
    }

    It 'rejects the forbidden visible name in UTF-16 content' {
        $badPath = Join-Path $TestDrive 'legacy-utf16.txt'
        Set-Content `
            -LiteralPath $badPath `
            -Value (Get-ForbiddenBrandForTest) `
            -Encoding Unicode

        { & $script:guardPath -RepositoryRoot $TestDrive } |
            Should -Throw
    }

    It 'rejects the forbidden visible name in a relative file path' {
        $badDirectory = Join-Path $TestDrive (Get-ForbiddenBrandForTest)
        [void][IO.Directory]::CreateDirectory($badDirectory)
        $cleanPath = Join-Path $badDirectory 'clean.txt'
        Set-Content -LiteralPath $cleanPath -Value 'clean' -Encoding ASCII

        { & $script:guardPath -RepositoryRoot $TestDrive } |
            Should -Throw
    }

    It 'keeps the forbidden literal out of the guard and its tests' {
        $forbidden = Get-ForbiddenBrandForTest
        $guardText = [IO.File]::ReadAllText($script:guardPath, $script:utf8NoBom)
        $testPath = Join-Path $PSScriptRoot 'BrandGuard.Tests.ps1'
        $testText = [IO.File]::ReadAllText($testPath, $script:utf8NoBom)

        $guardText.Contains($forbidden) | Should -Be $false
        $testText.Contains($forbidden) | Should -Be $false
    }

    It 'uses the repository root when invoked without parameters' -Skip:(!$IsWindows) {
        $output = & powershell.exe `
            -NoLogo `
            -NoProfile `
            -ExecutionPolicy Bypass `
            -File $script:guardPath 2>&1

        $LASTEXITCODE | Should -Be 0
        ($output -join [Environment]::NewLine).Contains('BRAND_GUARD_OK=') |
            Should -Be $true
    }

    It 'runs the guard for pushes and pull requests on GitHub' {
        $workflowText = [IO.File]::ReadAllText($script:workflowPath, $script:utf8NoBom)

        $workflowText.Contains('push:') | Should -Be $true
        $workflowText.Contains('pull_request:') | Should -Be $true
        $workflowText.Contains('scripts/Test-BilingualDocs.ps1') | Should -Be $true
    }
}
