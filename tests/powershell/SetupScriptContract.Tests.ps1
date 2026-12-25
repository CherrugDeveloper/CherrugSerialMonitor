
# Fallback per $PSScriptRoot se è null (Pester 6 su Linux)
if (-not $PSScriptRoot) {
    $PSScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
}
if (-not $PSScriptRoot) {
    $PSScriptRoot = Join-Path $PWD 'tests/powershell'
}
Set-StrictMode -Version Latest

BeforeAll {
    $script:root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
    $script:installPath = Join-Path $script:root 'scripts/Install-CherrugMonitor.ps1'
    $script:uninstallPath = Join-Path $script:root 'scripts/Uninstall-CherrugMonitor.ps1'
    $script:statusPath = Join-Path $script:root 'scripts/Get-CherrugMonitorStatus.ps1'
}

function global:Get-TestScriptAst {
    param([Parameter(Mandatory)][string] $Path)

    $tokens = $null
    $errors = $null
    $ast = [Management.Automation.Language.Parser]::ParseFile(
        $Path,
        [ref]$tokens,
        [ref]$errors)
    @($errors).Count | Should -Be 0
    return $ast
}

function global:Get-TestParameterNames {
    param([Parameter(Mandatory)][string] $Path)

    $ast = Get-TestScriptAst -Path $Path
    if ($null -eq $ast.ParamBlock) {
        return @()
    }
    return @($ast.ParamBlock.Parameters | ForEach-Object {
            $_.Name.VariablePath.UserPath
        })
}

Describe 'Cherrug graphical setup script contracts' -Skip:(-not $IsWindows) {
    It 'exposes the exact transactional install bridge parameters' {
        $names = Get-TestParameterNames -Path $script:installPath
        foreach ($required in @(
                'PackageRoot', 'AppRoot', 'AuthorizedUserSid',
                'ResultPath', 'Mode', 'AcceptTestCertificate')) {
            $names | Should -Contain $required
        }
        $names | Should -NotContain 'InstallRoot'
        $names | Should -NotContain 'ImportTestCertificate'
        $names | Should -NotContain 'ReplaceBackup'
    }

    It 'exposes the exact protected uninstall continuation parameters' {
        $names = Get-TestParameterNames -Path $script:uninstallPath
        foreach ($required in @('InstallId', 'ResultPath', 'Resume')) {
            $names | Should -Contain $required
        }
        $names | Should -NotContain 'KeepFiles'
        $names | Should -NotContain 'RestoreBackup'
    }

    It 'uses checked transaction execution and never best-effort native deletion' {
        $install = Get-Content -Raw -LiteralPath $script:installPath -Encoding UTF8
        $uninstall = Get-Content -Raw -LiteralPath $script:uninstallPath -Encoding UTF8
        $install | Should -Match 'Cherrug\.SetupTransactions\.psm1'
        $uninstall | Should -Match 'Cherrug\.SetupTransactions\.psm1'
        $install | Should -Match 'Invoke-CherrugCheckedNativeCommand'
        $uninstall | Should -Match 'Invoke-CherrugCheckedNativeCommand'
        ($uninstall -notmatch 'BestEffort') | Should -Be $true
        ($uninstall -notmatch 'MoveFileEx') | Should -Be $true
    }

    It 'counts residual IDs safely when PowerShell unwraps a single-item array' {
        $uninstall = Get-Content -Raw -LiteralPath $script:uninstallPath -Encoding UTF8

        $uninstall | Should -Match '@\(\$firstAssessment\.ResidualObjectIds\)\.Count'
        ($uninstall -notmatch '(?m)^\s*if \(\$firstAssessment\.ResidualObjectIds\.Count') | Should -Be $true
    }

    It 'grants reboot authority only to operation-bound current residuals' {
        $uninstall = Get-Content -Raw -LiteralPath $script:uninstallPath -Encoding UTF8

        $uninstall | Should -Match '\$pendingAuthorityIds\s*=\s*\[Collections\.Generic\.HashSet\[string\]\]'
        $uninstall | Should -Match '\$pendingAuthorityIds\.Contains\(\[string\]\$_\)'
        $uninstall | Should -Match '-AllowedPendingObjectIds\s+\$currentPendingAuthorityIds'
        ($uninstall -notmatch '-AllowedPendingObjectIds\s+\(\[string\[\]\]\$firstAssessment\.ResidualObjectIds\)') | Should -Be $true
        foreach ($requiredAuthority in @(
                'driver-package',
                'app-root',
                'ai-root',
                'ai-parent',
                'core-root',
                'data-root',
                'installer-non-authority')) {
            $uninstall | Should -Match (
                    "pendingAuthorityIds\.Add\('$([regex]::Escape($requiredAuthority))'\)")
        }
    }

    It 'preserves an empty UpperFilters snapshot as a raw string array' {
        $uninstall = Get-Content -Raw -LiteralPath $script:uninstallPath -Encoding UTF8

        $uninstall | Should -Match 'UpperFilterValues\s*=\s*\[string\[\]\]@\(\$filters\)'
        $uninstall | Should -Match 'if \(@\(\$Values\)\.Count -eq 0\)'
        $uninstall | Should -Match '\$filtersAfter\s*=\s*\[string\[\]\]\(Get-CherrugUpperFiltersAfterUninstall'
        ($uninstall -notmatch '\$filtersAfter\s*=\s*\[string\[\]\]@\(') | Should -Be $true
        ($uninstall -notmatch 'if \(\$Values\.Count -eq 0\)') | Should -Be $true
    }

    It 'protects every native-helper state boundary with explicit ACLs' {
        $install = Get-Content -Raw -LiteralPath $script:installPath -Encoding UTF8
        $uninstall = Get-Content -Raw -LiteralPath $script:uninstallPath -Encoding UTF8

        $install | Should -Match 'Set-CherrugProtectedStateAcl\s+-Path \(Join-Path \$InstallerRoot ''state''\)'
        $install | Should -Match 'Set-CherrugProtectedStateAcl\s+-Path \(Join-Path \$InstallerRoot ''state\\results''\)'
        $install | Should -Match 'Set-CherrugProtectedStateAcl\s+-Path \$statePath'
        $uninstall | Should -Match 'function Set-CherrugProtectedStateAcl'
        $uninstall | Should -Match 'Set-CherrugProtectedStateAcl\s+-Path \$workPath'
        $uninstall | Should -Match 'Set-CherrugProtectedStateAcl\s+-Path \$resultDirectory'
    }

    It 'automatically imports the disclosed test certificate after explicit acceptance' {
        $install = Get-Content -Raw -LiteralPath $script:installPath -Encoding UTF8
        $install | Should -Match 'AcceptTestCertificate'
        $install | Should -Match 'Cert:\\LocalMachine\\Root'
        $install | Should -Match 'Cert:\\LocalMachine\\TrustedPublisher'
        $install | Should -Match 'Import-Certificate'
    }

    It 'migrates only an authenticated protected manual installation' {
        $install = Get-Content -Raw -LiteralPath $script:installPath -Encoding UTF8
        $inno = Get-Content -Raw -LiteralPath (
            Join-Path $script:root 'installer/CherrugSerialMonitor.iss') -Encoding UTF8

        ($install -notmatch 'Migration requires an authenticated prior installation state; none was supplied') | Should -Be $true
        $install | Should -Match 'Get-CherrugAuthenticatedMigrationState'
        $install | Should -Match 'Test-CherrugMonitorInstallMarker'
        $install | Should -Match 'ConvertFrom-CherrugMonitorInstallBackupJson'
        $install | Should -Match 'Test-CherrugMonitorServiceImagePath'
        $install | Should -Match 'Test-CherrugMonitorDriverPackageRecord'
        $install | Should -Match 'migration-backup'
        $install.Contains('-InstallMode $Mode') | Should -Be $true
        $inno | Should -Match 'DetectInstallMode'
        $inno.Contains("' -Mode ' + InstallMode") | Should -Be $true
    }

    It 'installs and cryptographically binds the exact AI client for each platform layout' {
        $install = Get-Content -Raw -LiteralPath $script:installPath -Encoding UTF8
        $uninstall = Get-Content -Raw -LiteralPath $script:uninstallPath -Encoding UTF8
        $status = Get-Content -Raw -LiteralPath $script:statusPath -Encoding UTF8

        $install | Should -Match "'ai\\Cherrug\.SerialMonitor\.AI\.exe'"
        $install | Should -Match 'Join-Path \$resolvedAppRoot ''ai\\Cherrug\.SerialMonitor\.AI\.exe'''
        $install | Should -Match 'Join-Path \$CoreRoot ''ai\\Cherrug\.SerialMonitor\.AI\.exe'''
        $install | Should -Match 'AuthorizedClientImagePath'
        $install | Should -Match 'AuthorizedClientSha256'
        $install | Should -Match 'Storage:ManagedRoot'
        $install | Should -Match 'Storage:SessionRoot'
        $install | Should -Match 'Storage:ExportRoot'
        $install | Should -Match 'InstallSecurity:CoreRootMetadataPath'
        $install | Should -Match 'InstallSecurity:AuthorizedUserSid'
        $install | Should -Match 'Get-FileHash.*?SHA256'

        $uninstall | Should -Match 'AuthorizedClientImagePath'
        $uninstall | Should -Match 'ConvertTo-CherrugMonitorCanonicalProfileUserSid'
        $uninstall | Should -Match '-AdditionalTrustedSids\s+@\(\$authorizedUserSid\)'
        $status | Should -Match 'AuthorizedClientImagePath'
    }

    It 'installs guides examples and the complete manual on desktop and Server Core' {
        $install = Get-Content -Raw -LiteralPath $script:installPath -Encoding UTF8
        foreach ($required in @(
                "Join-Path `$resolvedPackageRoot 'docs'",
                "Join-Path `$resolvedPackageRoot 'examples'",
                "Join-Path `$resolvedPackageRoot 'manual'",
                "Join-Path `$resolvedAppRoot 'docs'",
                "Join-Path `$resolvedAppRoot 'examples'",
                "Join-Path `$resolvedAppRoot 'manual'",
                "Join-Path `$CoreRoot 'docs'",
                "Join-Path `$CoreRoot 'examples'",
                "Join-Path `$CoreRoot 'manual'")) {
            $install.Contains($required) | Should -Be $true
        }
    }

    It 'emits structured terminal states and uses all product roots' {
        $combined = (Get-Content -Raw -LiteralPath $script:installPath -Encoding UTF8) +
            (Get-Content -Raw -LiteralPath $script:uninstallPath -Encoding UTF8) +
            (Get-Content -Raw -LiteralPath $script:statusPath -Encoding UTF8)
        foreach ($state in @('Completed', 'PendingReboot', 'Failed')) {
            $combined | Should -Match $state
        }
        foreach ($rootName in @(
                'AppRoot', 'CoreRoot', 'DataRoot', 'InstallerRoot', 'AiStateRoot')) {
            $combined | Should -Match $rootName
        }
    }
}