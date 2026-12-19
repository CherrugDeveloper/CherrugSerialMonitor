$ErrorActionPreference = 'Stop'

Import-Module "$PSScriptRoot\PackageModule.psm1" -Force
Import-Module "$PSScriptRoot\LicenseModule.psm1" -Force

Set-StrictMode -Version Latest

Describe 'Cherrug driver signing verification' {
    It 'uses the PnP Authenticode policy for test-signed SYS and CAT verification' {
        $signingText = [IO.File]::ReadAllText($signingPath, $utf8NoBom)
        ($signingText -match '(?s)''verify'',\s*''/pa''.*?\$sysPath') |
            Should -Be $true
        ($signingText -match '(?s)''verify'',\s*''/pa''.*?\$catPath') |
            Should -Be $true
    }

    It 'does not apply release-signing kernel policy to a local test certificate' {
        $signingText = [IO.File]::ReadAllText($signingPath, $utf8NoBom)
        ($signingText -match "(?s)'verify',\s*'/kp'") |
            Should -Be $false
    }

    It 'verifies both INF and SYS membership in the generated catalog' {
        $signingText = [IO.File]::ReadAllText($signingPath, $utf8NoBom)
        $signingText.Contains(
            'foreach ($catalogMember in @($infPath, $sysPath))') |
            Should -Be $true
        ($signingText -match '(?s)''verify'',\s*''/pa''.*?''/c'',\s*\$catPath,\s*\$catalogMember') |
            Should -Be $true
    }
}

Describe 'Cherrug visible Windows metadata' {
    It 'uses the Cherrug name in the certificate confirmation dialog' {
        $signingText = [IO.File]::ReadAllText($signingPath, $utf8NoBom)
        $signingText.Contains(
            "`$subject = 'CN=Cherrug Serial Monitor Local Test Driver'") |
            Should -Be $true
    }

    It 'uses the Cherrug name in driver package descriptions' {
        $driverInfText = [IO.File]::ReadAllText($driverInfPath, $utf8NoBom)
        $driverInfText.Contains(
            'ProviderName = "Cherrug Serial Monitor"') |
            Should -Be $true
        $driverInfText.Contains(
            'ServiceName = "Cherrug Serial Monitor Port Filter"') |
            Should -Be $true
        $driverInfText.Contains(
            'DiskName = "Cherrug Serial Monitor Driver Installation Media"') |
            Should -Be $true
    }

    It 'uses the Cherrug name for the Windows service host' {
        $serviceProgramText = [IO.File]::ReadAllText($serviceProgramPath, $utf8NoBom)
        $serviceProgramText.Contains(
            'options.ServiceName = "Cherrug Serial Monitor Capture Service";') |
            Should -Be $true
    }

    It 'uses Cherrug product metadata for the service executable' {
        $serviceProjectText = [IO.File]::ReadAllText($serviceProjectPath, $utf8NoBom)
        $serviceProjectText.Contains("<Product>$serviceProductName</Product>") |
            Should -Be $true
        $serviceProjectText.Contains("<Title>$serviceProductName</Title>") |
            Should -Be $true
        $serviceProjectText.Contains('<Company>Cherrug Serial Monitor</Company>') |
            Should -Be $true
        $serviceProjectText.Contains("<Description>$serviceDescription</Description>") |
            Should -Be $true
    }

    It 'uses Cherrug product metadata for every managed Windows component' {
        $coreProjectText = [IO.File]::ReadAllText($coreProjectPath, $utf8NoBom)
        $appProjectText = [IO.File]::ReadAllText($appProjectPath, $utf8NoBom)
        $aiProjectText = [IO.File]::ReadAllText($aiProjectPath, $utf8NoBom)
        $helperProjectText = [IO.File]::ReadAllText($helperProjectPath, $utf8NoBom)

        $coreProjectText.Contains("<Product>$publicProductName</Product>") |
            Should -Be $true
        $coreProjectText.Contains("<AssemblyTitle>$coreTitle</AssemblyTitle>") |
            Should -Be $true
        $coreProjectText.Contains('<Company>Cherrug Serial Monitor</Company>') |
            Should -Be $true
        $appProjectText.Contains('<Company>Cherrug Serial Monitor</Company>') |
            Should -Be $true
        $aiProjectText.Contains("<AssemblyTitle>$aiTitle</AssemblyTitle>") |
            Should -Be $true
        $aiProjectText.Contains('<Company>Cherrug Serial Monitor</Company>') |
            Should -Be $true
        $aiProjectText.Contains('<FileVersion>0.1.8.0</FileVersion>') |
            Should -Be $true
        $helperProjectText.Contains("<Product>$helperTitle</Product>") |
            Should -Be $true
        $helperProjectText.Contains("<AssemblyTitle>$helperTitle</AssemblyTitle>") |
            Should -Be $true
        $helperProjectText.Contains('<Company>Cherrug Serial Monitor</Company>') |
            Should -Be $true
        $helperProjectText.Contains('<FileVersion>0.1.8.0</FileVersion>') |
            Should -Be $true
    }
}

Describe 'Windows PowerShell source encoding' {
    It 'keeps scripts ASCII or marks UTF-8 text with a BOM' {
        $invalidFiles = @()
        foreach ($file in Get-ChildItem -LiteralPath (
                Join-Path $repoRoot 'scripts') -File |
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