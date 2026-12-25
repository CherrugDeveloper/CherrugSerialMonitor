$ErrorActionPreference = 'Stop'

# Fallback per $PSScriptRoot se è null (Pester 6 su Linux)
if (-not $PSScriptRoot) {
    $PSScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
}
if (-not $PSScriptRoot) {
    $PSScriptRoot = Join-Path $PWD 'tests/powershell'
}

Set-StrictMode -Version Latest

# Initialize variables in BeforeAll for visibility in It blocks

BeforeAll {
    $script:repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
    $script:signingPath = Join-Path $script:repoRoot 'scripts/signer.ps1'
    $script:utf8NoBom = [Text.UTF8Encoding]::new($false, $true)
    $script:driverInfPath = Join-Path $script:repoRoot 'installer/CherrugSerialMonitor.iss'
    $script:serviceProgramPath = Join-Path $script:repoRoot 'src/CherrugMonitor.Service/Program.cs'
    $script:serviceProjectPath = Join-Path $script:repoRoot 'src/CherrugMonitor.Service/CherrugMonitor.Service.csproj'
    $script:coreProjectPath = Join-Path $script:repoRoot 'src/CherrugMonitor.Core/CherrugMonitor.Core.csproj'
    $script:appProjectPath = Join-Path $script:repoRoot 'src/CherrugMonitor.App/CherrugMonitor.App.csproj'
    $script:aiProjectPath = Join-Path $script:repoRoot 'src/CherrugMonitor.SerialMonitor.AI/CherrugMonitor.SerialMonitor.AI.csproj'
    $script:helperProjectPath = Join-Path $script:repoRoot 'src/CherrugMonitor.UninstallHelper/CherrugMonitor.UninstallHelper.csproj'
}

Import-Module "$(Join-Path $PSScriptRoot 'PackageModule.psm1')" -Force -Global
Import-Module "$(Join-Path $PSScriptRoot 'LicenseModule.psm1')" -Force -Global

Describe 'Cherrug driver signing verification' -Skip:(!$IsWindows) {
    BeforeAll {
        $script:signingText = [IO.File]::ReadAllText($script:signingPath, $script:utf8NoBom)
    }

    It 'uses the PnP Authenticode policy for test-signed SYS and CAT verification' {
        ($script:signingText -match '(?s)''verify'',\s*''/pa''.*?\$sysPath') |
            Should -Be $true
        ($script:signingText -match '(?s)''verify'',\s*''/pa''.*?\$catPath') |
            Should -Be $true
    }

    It 'does not apply release-signing kernel policy to a local test certificate' {
        ($script:signingText -match "(?s)'verify',\s*'/kp'") |
            Should -Be $false
    }

    It 'verifies both INF and SYS membership in the generated catalog' {
        $script:signingText.Contains(
            'foreach ($catalogMember in @($infPath, $sysPath))') |
            Should -Be $true
        ($script:signingText -match '(?s)''verify'',\s*''/pa''.*?''/c'',\s*\$catPath,\s*\$catalogMember') |
            Should -Be $true
    }
}

Describe 'Cherrug visible Windows metadata' -Skip:(!$IsWindows) {
    BeforeAll {
        $script:signingText = [IO.File]::ReadAllText($script:signingPath, $script:utf8NoBom)
        $script:driverInfText = [IO.File]::ReadAllText($script:driverInfPath, $script:utf8NoBom)
        $script:serviceProgramText = [IO.File]::ReadAllText($script:serviceProgramPath, $script:utf8NoBom)
        $script:serviceProjectText = [IO.File]::ReadAllText($script:serviceProjectPath, $script:utf8NoBom)
        $script:coreProjectText = [IO.File]::ReadAllText($script:coreProjectPath, $script:utf8NoBom)
        $script:appProjectText = [IO.File]::ReadAllText($script:appProjectPath, $script:utf8NoBom)
        $script:aiProjectText = [IO.File]::ReadAllText($script:aiProjectPath, $script:utf8NoBom)
        $script:helperProjectText = [IO.File]::ReadAllText($script:helperProjectPath, $script:utf8NoBom)
    }

    It 'uses the Cherrug name in the certificate confirmation dialog' {
        $script:signingText.Contains(
            "`$subject = 'CN=Cherrug Serial Monitor Local Test Driver'") |
            Should -Be $true
    }

    It 'uses the Cherrug name in driver package descriptions' {
        $script:driverInfText.Contains(
            'ProviderName = "Cherrug Serial Monitor"') |
            Should -Be $true
        $script:driverInfText.Contains(
            'ServiceName = "Cherrug Serial Monitor Port Filter"') |
            Should -Be $true
        $script:driverInfText.Contains(
            'DiskName = "Cherrug Serial Monitor Driver Installation Media"') |
            Should -Be $true
    }

    It 'uses the Cherrug name for the Windows service host' {
        $script:serviceProgramText.Contains(
            'options.ServiceName = "Cherrug Serial Monitor Capture Service";') |
            Should -Be $true
    }

    It 'uses Cherrug product metadata for the service executable' {
        $script:serviceProjectText.Contains("<Product>$script:serviceProductName</Product>") |
            Should -Be $true
        $script:serviceProjectText.Contains("<Title>$script:serviceProductName</Title>") |
            Should -Be $true
        $script:serviceProjectText.Contains('<Company>Cherrug Serial Monitor</Company>') |
            Should -Be $true
        $script:serviceProjectText.Contains("<Description>$script:serviceDescription</Description>") |
            Should -Be $true
    }

    It 'uses Cherrug product metadata for every managed Windows component' {
        $script:coreProjectText.Contains("<Product>$script:publicProductName</Product>") |
            Should -Be $true
        $script:coreProjectText.Contains("<AssemblyTitle>$script:coreTitle</AssemblyTitle>") |
            Should -Be $true
        $script:coreProjectText.Contains('<Company>Cherrug Serial Monitor</Company>') |
            Should -Be $true
        $script:appProjectText.Contains('<Company>Cherrug Serial Monitor</Company>') |
            Should -Be $true
        $script:aiProjectText.Contains("<AssemblyTitle>$script:aiTitle</AssemblyTitle>") |
            Should -Be $true
        $script:aiProjectText.Contains('<Company>Cherrug Serial Monitor</Company>') |
            Should -Be $true
        $script:aiProjectText.Contains('<FileVersion>0.1.8.0</FileVersion>') |
            Should -Be $true
        $script:helperProjectText.Contains("<Product>$script:helperTitle</Product>") |
            Should -Be $true
        $script:helperProjectText.Contains("<AssemblyTitle>$script:helperTitle</AssemblyTitle>") |
            Should -Be $true
        $script:helperProjectText.Contains('<Company>Cherrug Serial Monitor</Company>') |
            Should -Be $true
        $script:helperProjectText.Contains('<FileVersion>0.1.8.0</FileVersion>') |
            Should -Be $true
    }
}

Describe 'Windows PowerShell source encoding' -Skip:(!$IsWindows) {
    It 'keeps scripts ASCII or marks UTF-8 text with a BOM' {
        $invalidFiles = @()
        foreach ($file in Get-ChildItem -LiteralPath (
                Join-Path $script:repoRoot 'scripts') -File |
                Where-Object Extension -In @('.ps1', '.psm1')) {
            $bytes = [IO.File]::ReadAllBytes($file.FullName)
            $hasNonAscii = @($bytes | Where-Object { $_ -gt 127 }).Count -gt 0
            $hasUtf8Bom = $bytes.Length -ge 3 -and
                $bytes[0] -eq 0xEF -and
                $bytes[1] -eq 0xBB -and
                $bytes[2] -eq 0xBF
            if ($hasNonAscii -and -not $hasUtf8Bom) {
                $invalidFiles += $file.Name
            }
        }

        ($invalidFiles -join ', ') | Should -Be ''
    }
}