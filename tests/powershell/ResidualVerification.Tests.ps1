Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Fallback per $PSScriptRoot se è null (Pester 6 su Linux)
if (-not $PSScriptRoot) {
    $PSScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
}
if (-not $PSScriptRoot) {
    $PSScriptRoot = Join-Path $PWD 'tests/powershell'
}

BeforeAll {
    $script:repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
    $script:modulePath = Join-Path $script:repoRoot 'scripts/Cherrug.SetupTransactions.psm1'
    Import-Module $script:modulePath -Force -Global
}

function global:Assert-CherrugResidualThrowsLike {
    param(
        [Parameter(Mandatory)][scriptblock] $Action,
        [Parameter(Mandatory)][string] $MessagePattern
    )

    try {
        & $Action
    }
    catch {
        $_.Exception.Message | Should -Match $MessagePattern
        return
    }
    throw 'Expected the action to throw.'
}

function global:New-EmptyCherrugResidualObservation {
    return [pscustomobject][ordered]@{
        UserServicePresent = $false
        KernelServicePresent = $false
        UpperFilterValues = @('VendorFilter')
        DriverPackagePresent = $false
        OwnedRootCertificatePresent = $false
        OwnedPublisherCertificatePresent = $false
        OwnedEventSourcePresent = $false
        AppRootPresent = $false
        CoreRootPresent = $false
        DataRootPresent = $false
        InstallerNonAuthorityPresent = $false
        AiRootPresent = $false
        AiParentPresent = $false
        StartMenuShortcutPresent = $false
        DesktopShortcutPresent = $false
        UninstallEntryPresent = $false
        ContinuationTaskPresent = $false
        RunEntryPresent = $false
        PendingRenamePresent = $false
        ControlPipePresent = $false
        AiPipePresent = $false
        LegacyPipePresent = $false
        CoexistenceBaselineUnchanged = $true
    }
}

Describe 'Cherrug exact residual assessment' -Skip:(-not $IsWindows) {
    It 'reports Completed only when every owned object is absent and coexistence is unchanged' {
        $assessment = Get-CherrugResidualAssessment `
            -Observation (New-EmptyCherrugResidualObservation) `
            -AllowedPendingObjectIds @()

        $assessment.Status | Should -Be 'Completed'
        @($assessment.ResidualObjectIds).Count | Should -Be 0
    }

    It 'lists exact residual IDs and includes upper-filter when CherrugMonitorFilter is present' {
        $observation = New-EmptyCherrugResidualObservation
        $observation.UserServicePresent = $true
        $observation.KernelServicePresent = $true
        $observation.UpperFilterValues = @('VendorA', 'CherrugMonitorFilter', 'VendorB')
        $observation.AppRootPresent = $true
        $observation.ControlPipePresent = $true
        $observation.CoexistenceBaselineUnchanged = $false

        $assessment = Get-CherrugResidualAssessment `
            -Observation $observation `
            -AllowedPendingObjectIds @()

        $assessment.Status | Should -Be 'Failed'
        (@($assessment.ResidualObjectIds) -join '|') |
            Should -Be 'user-service|kernel-service|upper-filter|app-root|control-pipe|coexistence-baseline'
        @($assessment.ResidualObjectIds) -contains 'VendorA' | Should -Be $false
        @($assessment.ResidualObjectIds) -contains 'VendorB' | Should -Be $false
    }

    It 'reports the owned AI namespace parent as an exact residual' {
        $observation = New-EmptyCherrugResidualObservation
        $observation.AiParentPresent = $true

        $assessment = Get-CherrugResidualAssessment `
            -Observation $observation `
            -AllowedPendingObjectIds @()

        $assessment.Status | Should -Be 'Failed'
        (@($assessment.ResidualObjectIds) -join '|') | Should -Be 'ai-parent'
    }

    It 'reports PendingReboot only when every exact residual has authenticated pending authority' {
        $observation = New-EmptyCherrugResidualObservation
        $observation.KernelServicePresent = $true
        $observation.DriverPackagePresent = $true
        $observation.PendingRenamePresent = $true

        $pending = Get-CherrugResidualAssessment `
            -Observation $observation `
            -AllowedPendingObjectIds @(
                'kernel-service', 'driver-package', 'pending-file-rename')
        $failed = Get-CherrugResidualAssessment `
            -Observation $observation `
            -AllowedPendingObjectIds @('kernel-service')

        $pending.Status | Should -Be 'PendingReboot'
        $failed.Status | Should -Be 'Failed'
    }

    It 'rejects stale duplicate unknown and case-confused pending authority IDs' {
        $observation = New-EmptyCherrugResidualObservation
        $observation.KernelServicePresent = $true

        Assert-CherrugResidualThrowsLike -Action {
            Get-CherrugResidualAssessment `
                -Observation $observation `
                -AllowedPendingObjectIds @(
                    'kernel-service', 'kernel-service') | Out-Null
        } -MessagePattern 'duplicate'
        Assert-CherrugResidualThrowsLike -Action {
            Get-CherrugResidualAssessment `
                -Observation $observation `
                -AllowedPendingObjectIds @('Kernel-Service') | Out-Null
        } -MessagePattern 'unknown'
        Assert-CherrugResidualThrowsLike -Action {
            Get-CherrugResidualAssessment `
                -Observation $observation `
                -AllowedPendingObjectIds @('driver-package') | Out-Null
        } -MessagePattern 'not a current residual'
    }

    It 'rejects missing extra or non-boolean observation fields' {
        $missing = New-EmptyCherrugResidualObservation
        $missing.PSObject.Properties.Remove('AppRootPresent')
        $extra = New-EmptyCherrugResidualObservation
        $extra | Add-Member NoteProperty Unexpected $false
        $coerced = New-EmptyCherrugResidualObservation
        $coerced.AppRootPresent = 'false'

        Assert-CherrugResidualThrowsLike -Action {
            Get-CherrugResidualAssessment `
                -Observation $missing `
                -AllowedPendingObjectIds @() | Out-Null
        } `
            -MessagePattern 'exact fields'
        Assert-CherrugResidualThrowsLike -Action {
            Get-CherrugResidualAssessment `
                -Observation $extra `
                -AllowedPendingObjectIds @() | Out-Null
        } `
            -MessagePattern 'exact fields'
        Assert-CherrugResidualThrowsLike -Action {
            Get-CherrugResidualAssessment `
                -Observation $coerced `
                -AllowedPendingObjectIds @() | Out-Null
        } `
            -MessagePattern 'raw Boolean'
    }
}