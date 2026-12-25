$ErrorActionPreference = 'Stop'

Set-StrictMode -Version Latest

Import-Module (Join-Path $PSScriptRoot 'PackageModule.psm1') -Force -Global
Import-Module (Join-Path $PSScriptRoot 'LicenseModule.psm1') -Force -Global

# Fallback per $PSScriptRoot se è null (Pester 6 su Linux)
if (-not $PSScriptRoot) {
    $PSScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
}
if (-not $PSScriptRoot) {
    $PSScriptRoot = Join-Path $PWD 'tests/powershell'
}

# Initialize variables in script scope for visibility in It blocks
$script:repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$script:guardPath = Join-Path $repoRoot 'scripts\Test-BilingualDocs.ps1'
$script:workflowPath = Join-Path $repoRoot '.github\workflows\brand-guard.yml'
$script:utf8NoBom = [Text.UTF8Encoding]::new($false, $true)

Describe 'Cherrug visible-brand guard' -Skip:(-not $IsWindows) {
    It 'accepts clean UTF-8 content' -Skip:(!$IsWindows) {
        $tempRoot = Join-Path $TestDrive 'repo'
        $null = New-Item -ItemType Directory -Path $tempRoot -Force
        
        # Copy necessary document structure for the guard to validate
        Copy-Item -Path (Join-Path $repoRoot 'README.md') -Destination $tempRoot -Force
        Copy-Item -Path (Join-Path $repoRoot 'README.en.md') -Destination $tempRoot -Force
        
        # Create docs directory structure
        $docsDir = Join-Path $tempRoot 'docs'
        $null = New-Item -ItemType Directory -Path $docsDir -Force
        
        # Create minimal bilingual docs structure
        Set-Content -Path (Join-Path $docsDir 'INSTALL.md') -Value '# INSTALL' -Encoding UTF8
        Set-Content -Path (Join-Path $docsDir 'INSTALL.en.md') -Value '# INSTALL' -Encoding UTF8
        Set-Content -Path (Join-Path $docsDir 'INSTALL.it.md') -Value '# INSTALL' -Encoding UTF8
        Set-Content -Path (Join-Path $docsDir 'INSTALL.zh-CN.md') -Value '# 安装' -Encoding UTF8
        
        Set-Content -Path (Join-Path $docsDir 'USER_GUIDE.md') -Value '# USER_GUIDE' -Encoding UTF8
        Set-Content -Path (Join-Path $docsDir 'USER_GUIDE.en.md') -Value '# USER_GUIDE' -Encoding UTF8
        Set-Content -Path (Join-Path $docsDir 'USER_GUIDE.it.md') -Value '# GUIDA' -Encoding UTF8
        Set-Content -Path (Join-Path $docsDir 'USER_GUIDE.zh-CN.md') -Value '# 用户指南' -Encoding UTF8
        
        Set-Content -Path (Join-Path $docsDir 'TROUBLESHOOTING.md') -Value '# TROUBLESHOOTING' -Encoding UTF8
        Set-Content -Path (Join-Path $docsDir 'TROUBLESHOOTING.en.md') -Value '# TROUBLESHOOTING' -Encoding UTF8
        Set-Content -Path (Join-Path $docsDir 'TROUBLESHOOTING.it.md') -Value '# RISOLUZIONE' -Encoding UTF8
        Set-Content -Path (Join-Path $docsDir 'TROUBLESHOOTING.zh-CN.md') -Value '# 故障排查' -Encoding UTF8

        { & $guardPath -RepositoryRoot $tempRoot } |
            Should -Not Throw
    }

    It 'rejects the forbidden visible name in UTF-8 content' {
        $badPath = Join-Path $TestDrive 'legacy.md'
        Set-Content `
            -LiteralPath $badPath `
            -Value (Get-ForbiddenBrandForTest) `
            -Encoding UTF8
        
        { & $guardPath -RepositoryRoot $TestDrive } |
            Should -Throw
    }

    It 'rejects the forbidden visible name in UTF-16 content' {
        $badPath = Join-Path $TestDrive 'legacy-utf16.txt'
        Set-Content `
            -LiteralPath $badPath `
            -Value (Get-ForbiddenBrandForTest) `
            -Encoding Unicode

        { & $guardPath -RepositoryRoot $TestDrive } |
            Should -Throw
    }

    It 'rejects the forbidden visible name in a relative file path' {
        $badDirectory = Join-Path $TestDrive (Get-ForbiddenBrandForTest)
        [void][IO.Directory]::CreateDirectory($badDirectory)
        $cleanPath = Join-Path $badDirectory 'clean.txt'
        Set-Content -LiteralPath $cleanPath -Value 'clean' -Encoding ASCII

        { & $guardPath -RepositoryRoot $TestDrive } |
            Should -Throw
    }

    It 'keeps the forbidden literal out of the guard and its tests' {
        $forbidden = Get-ForbiddenBrandForTest
        $guardText = [IO.File]::ReadAllText($guardPath, $utf8NoBom)
        $testPath = Join-Path $PSScriptRoot 'BrandGuard.Tests.ps1'
        $testText = [IO.File]::ReadAllText($testPath, $utf8NoBom)

        $guardText.Contains($forbidden) | Should -Be $false
        $testText.Contains($forbidden) | Should -Be $false
    }

    It 'uses the repository root when invoked without parameters' -Skip:(!$IsWindows) {
        $output = & powershell.exe `
            -NoLogo `
            -NoProfile `
            -ExecutionPolicy Bypass `
            -File $guardPath 2>&1

        $LASTEXITCODE | Should -Be 0
        ($output -join [Environment]::NewLine).Contains('BRAND_GUARD_OK=') |
            Should -Be $true
    }

    It 'runs the guard for pushes and pull requests on GitHub' {
        $workflowText = [IO.File]::ReadAllText($workflowPath, $utf8NoBom)

        $workflowText.Contains('push:') | Should -Be $true
        $workflowText.Contains('pull_request:') | Should -Be $true
        $workflowText.Contains('scripts/Test-BilingualDocs.ps1') | Should -Be $true
    }
}
