$ErrorActionPreference = 'Stop'


# Fallback per $PSScriptRoot se è null (Pester 6 su Linux)
if (-not $PSScriptRoot) {
    $PSScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
}
if (-not $PSScriptRoot) {
    $PSScriptRoot = Join-Path $PWD 'tests/powershell'
}
$script:repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)

Describe 'Cherrug user-visible runtime branding' -Skip:(-not $IsWindows) {
    It 'keeps the internal identifier out of service-facing messages' {
        $checks = @(
            @{
                Path = 'src/CherrugMonitor.Service/Driver/DriverCaptureSource.cs'
                OldPhrase = 'CommMonitor'
                NewPhrase = 'Cherrug serial monitor'
            },
            @{
                Path = 'src/CherrugMonitor.Service/Driver/WindowsDriverDevice.cs'
                OldPhrase = 'CommMonitor'
                NewPhrase = 'Cherrug serial monitor'
            },
            @{
                Path = 'src/CherrugMonitor.Service/Driver/NativeMethods.cs'
                OldPhrase = 'CommMonitor'
                NewPhrase = 'Cherrug serial monitor'
            },
            @{
                Path = 'src/CherrugMonitor.Service/Ipc/PipeServer.cs'
                OldPhrase = 'CommMonitor'
                NewPhrase = 'Cherrug serial monitor'
            },
            @{
                Path = 'src/CherrugMonitor.Service/Ipc/ServiceStorageBoundary.cs'
                OldPhrase = 'CommMonitor'
                NewPhrase = 'Cherrug serial monitor'
            },
            @{
                Path = 'src/CherrugMonitor.Service/Program.cs'
                OldPhrase = 'CommMonitor'
                NewPhrase = 'Cherrug serial monitor'
            }
        )

        foreach ($check in $checks) {
            $text = Get-Content `
                -Raw `
                -LiteralPath (Join-Path $repoRoot $check.Path) `
                -Encoding UTF8
            $text.Contains($check.OldPhrase) | Should -Be $false
            $text.Contains($check.NewPhrase) | Should -Be $true
        }
    }

    It 'keeps the internal identifier out of installer-facing errors' {
        $installerText = Get-Content `
            -Raw `
            -LiteralPath (Join-Path $repoRoot 'scripts/CherrugSerialMonitor.InstallHelpers.psm1') `
            -Encoding UTF8
        $signingText = Get-Content `
            -Raw `
            -LiteralPath (Join-Path $repoRoot 'scripts/Test-SignDriver.ps1') `
            -Encoding UTF8

        foreach ($phrases in @(
                @(
                    "CommMonitor install backup schema",
                    'Cherrug serial monitor install backup schema'),
                @(
                    "inside the CommMonitor tree",
                    'inside the Cherrug serial monitor tree'),
                @(
                    "CommMonitor installation requires",
                    'Cherrug serial monitor installation requires'))) {
            $installerText.Contains($phrases[0]) | Should -Be $false
            $installerText.Contains($phrases[1]) | Should -Be $true
        }
        $signingText.Contains("selected CommMonitor signing certificate") |
            Should -Be $false
        $signingText.Contains('selected Cherrug serial monitor signing certificate') |
            Should -Be $true
    }
}
