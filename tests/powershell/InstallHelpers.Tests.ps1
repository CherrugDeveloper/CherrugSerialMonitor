$ErrorActionPreference = 'Stop'

# Fallback per $PSScriptRoot se è null (Pester 6 su Linux)
if (-not $PSScriptRoot) {
    $PSScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
}
if (-not $PSScriptRoot) {
    $PSScriptRoot = Join-Path $PWD 'tests/powershell'
}
Set-StrictMode -Version Latest

BeforeAll {
    BeforeAll {
        $script:repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
        $script:modulePath = Join-Path $script:repoRoot 'scripts/CherrugSerialMonitor.InstallHelpers.psm1'
        Import-Module $script:modulePath -Force -Global
    }
}

Describe 'CherrugMonitor multi-string filter helpers' -Skip:(-not $IsWindows) {
    It 'appends CherrugMonitorFilter without changing existing order' {
        $actual = @(Add-MultiStringValue `
            -Values @('serenum', 'VendorAudit') `
            -Entry 'CherrugMonitorFilter')

        ($actual -join '|') | Should -Be 'serenum|VendorAudit|CherrugMonitorFilter'
    }

    It 'does not add a case-insensitive duplicate' {
        $actual = @(Add-MultiStringValue `
            -Values @('serenum', 'cherrugmonitorfilter', 'VendorAudit') `
            -Entry 'CherrugMonitorFilter')

        ($actual -join '|') | Should -Be 'serenum|cherrugmonitorfilter|VendorAudit'
    }

    It 'removes only CherrugMonitorFilter and preserves unrelated entries' {
        $actual = @(Remove-MultiStringValue `
            -Values @('serenum', 'CherrugMonitorFilter', 'VendorAudit') `
            -Entry 'CherrugMonitorFilter')

        ($actual -join '|') | Should -Be 'serenum|VendorAudit'
    }
}

Describe 'CherrugMonitor backup serialization' -Skip:(-not $IsWindows) {
    It 'round-trips the exact original UpperFilters order and duplicates' {
        $original = @('serenum', 'VendorAudit', 'serenum')
        $backup = New-CherrugMonitorInstallBackup `
            -UpperFiltersPresent $true `
            -UpperFilters $original `
            -KernelServiceState 'Running' `
            -UserServiceState 'Stopped' `
            -DriverTarget 'C:\Windows\System32\drivers\old.sys' `
            -InstallPath 'C:\Program Files\CherrugMonitor'

        $restored = ConvertFrom-CherrugMonitorInstallBackupJson `
            (ConvertTo-CherrugMonitorInstallBackupJson $backup)

        $restored.UpperFiltersPresent | Should -Be $true
        $restored.UpperFiltersWasNull | Should -Be $false
        (@($restored.UpperFilters) -join '|') | Should -Be ($original -join '|')
        $restored.KernelServiceState | Should -Be 'Running'
        $restored.DriverTarget | Should -Be 'C:\Windows\System32\drivers\old.sys'
    }

    It 'distinguishes a missing registry value from a present empty value' {
        $missing = New-CherrugMonitorInstallBackup `
            -UpperFiltersPresent $false `
            -UpperFilters $null
        $presentEmpty = New-CherrugMonitorInstallBackup `
            -UpperFiltersPresent $true `
            -UpperFilters @()

        $missingRoundTrip = ConvertFrom-CherrugMonitorInstallBackupJson `
            (ConvertTo-CherrugMonitorInstallBackupJson $missing)
        $emptyRoundTrip = ConvertFrom-CherrugMonitorInstallBackupJson `
            (ConvertTo-CherrugMonitorInstallBackupJson $presentEmpty)

        $missingRoundTrip.UpperFiltersPresent | Should -Be $false
        $missingRoundTrip.UpperFiltersWasNull | Should -Be $true
        $emptyRoundTrip.UpperFiltersPresent | Should -Be $true
        $emptyRoundTrip.UpperFiltersWasNull | Should -Be $false
        @($emptyRoundTrip.UpperFilters).Count | Should -Be 0
    }
}

Describe 'CherrugMonitor administrator guard' -Skip:(-not $IsWindows) {
    It 'stops before invoking any write when elevation is missing' {
        $script:writeCount = 0

        {
            Invoke-CherrugMonitorAdminGuardedAction `
                -AdministratorProbe { $false } `
                -WriteAction { $script:writeCount++ }
        } | Should -Throw

        $script:writeCount | Should -Be 0
    }

    It 'invokes the write exactly once after the administrator check succeeds' {
        $script:writeCount = 0

        Invoke-CherrugMonitorAdminGuardedAction `
            -AdministratorProbe { $true } `
            -WriteAction { $script:writeCount++ }

        $script:writeCount | Should -Be 1
    }
}

Describe 'CherrugMonitor install path safety' -Skip:(-not $IsWindows) {
    It 'accepts only the exact Program Files CherrugMonitor directory' {
        $programFiles = 'C:\Program Files'

        $actual = Resolve-CherrugMonitorInstallRoot `
            -InstallRoot 'C:\Program Files\CherrugMonitor\' `
            -ProgramFilesPath $programFiles

        $actual | Should -Be 'C:\Program Files\CherrugMonitor'
        {
            Resolve-CherrugMonitorInstallRoot `
                -InstallRoot 'D:\CherrugMonitor' `
                -ProgramFilesPath $programFiles
        } | Should -Throw
        {
            Resolve-CherrugMonitorInstallRoot `
                -InstallRoot 'C:\Program Files\Vendor\CherrugMonitor' `
                -ProgramFilesPath $programFiles
        } | Should -Throw
    }

    It 'recognizes reparse-point attributes as unsafe' {
        (Test-CherrugMonitorReparseAttributes `
            -Attributes ([IO.FileAttributes]::Directory)) | Should -Be $false
        (Test-CherrugMonitorReparseAttributes `
            -Attributes ([IO.FileAttributes]::Directory -bor `
                [IO.FileAttributes]::ReparsePoint)) | Should -Be $true
    }

    It 'rejects untrusted owners and writable access rules' {
        $readOnlyUsers = @([pscustomobject]@{
                IdentitySid = 'S-1-5-32-545'
                AccessControlType = 'Allow'
                FileSystemRights = [Security.AccessControl.FileSystemRights]::ReadAndExecute
            })
        $writableUsers = @([pscustomobject]@{
                IdentitySid = 'S-1-5-32-545'
                AccessControlType = 'Allow'
                FileSystemRights = [Security.AccessControl.FileSystemRights]::Modify
            })
        $writableCurrentUser = @([pscustomobject]@{
                IdentitySid = 'S-1-5-21-1-2-3-1001'
                AccessControlType = 'Allow'
                FileSystemRights = [Security.AccessControl.FileSystemRights]::Modify
            })

        (Test-CherrugMonitorAclTrusted `
            -OwnerSid 'S-1-5-32-544' `
            -AccessRules $readOnlyUsers) | Should -Be $true
        (Test-CherrugMonitorAclTrusted `
            -OwnerSid 'S-1-5-32-545' `
            -AccessRules $readOnlyUsers) | Should -Be $false
        (Test-CherrugMonitorAclTrusted `
            -OwnerSid 'S-1-5-18' `
            -AccessRules $writableUsers) | Should -Be $false
        (Test-CherrugMonitorAclTrusted `
            -OwnerSid 'S-1-5-21-1-2-3-1001' `
            -AccessRules $writableCurrentUser `
            -AdditionalTrustedSids @('S-1-5-21-1-2-3-1001')) | Should -Be $true
    }

    It 'trusts the exact authorized profile user for its writable namespace parent' {
        $path = Join-Path $TestDrive 'authorized-user-parent'
        New-Item -ItemType Directory -Path $path -Force | Out-Null
        $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
        try {
            $sid = $identity.User
            $acl = [Security.AccessControl.DirectorySecurity]::new()
            $acl.SetOwner($sid)
            $acl.SetAccessRuleProtection($true, $false)
            $acl.AddAccessRule(
                [Security.AccessControl.FileSystemAccessRule]::new(
                    $sid,
                    [Security.AccessControl.FileSystemRights]::FullControl,
                    [Security.AccessControl.InheritanceFlags]::ContainerInherit -bor
                        [Security.AccessControl.InheritanceFlags]::ObjectInherit,
                    [Security.AccessControl.PropagationFlags]::None,
                    [Security.AccessControl.AccessControlType]::Allow))
            Set-Acl -LiteralPath $path -AclObject $acl

            { Assert-CherrugMonitorTrustedDirectory -Path $path } |
                Should -Throw
            {
                Assert-CherrugMonitorTrustedDirectory `
                    -Path $path `
                    -AdditionalTrustedSids @($sid.Value)
            } | Should -Not Throw
        }
        finally {
            $identity.Dispose()
        }
    }

    It 'uses CreateNew and atomic replacement for protected JSON files' {
        $moduleText = Get-Content -Raw -LiteralPath $script:modulePath

        $moduleText.Contains('[IO.FileMode]::CreateNew') | Should -Be $true
        $moduleText.Contains('[IO.File]::Replace') | Should -Be $true
        $moduleText.Contains('Assert-CherrugMonitorTrustedDirectory') | Should -Be $true
    }

    It 'atomically replaces an existing protected text file on Windows PowerShell 5.1' {
        InModuleScope CherrugSerialMonitor.InstallHelpers {
            Mock Assert-CherrugMonitorTrustedDirectory {}
            $testRoot = Join-Path $TestDrive 'atomic-replace'
            [void][IO.Directory]::CreateDirectory($testRoot)
            $targetPath = Join-Path $testRoot 'state.json'

            Write-CherrugMonitorAtomicTextFile -LiteralPath $targetPath -Value 'first'
            Write-CherrugMonitorAtomicTextFile -LiteralPath $targetPath -Value 'second'

            [IO.File]::ReadAllText($targetPath) | Should -Be 'second'
            $remainingItems = @(Get-ChildItem -LiteralPath $testRoot -Force)
            $remainingItems.Count | Should -Be 1
            $remainingItems[0].FullName | Should -Be $targetPath
        }
    }

    It 'checks existing ancestors before inspecting the target tree' {
        $moduleText = Get-Content -Raw -LiteralPath $script:modulePath

        $moduleText.Contains('$ancestorPath') | Should -Be $true
        $moduleText.Contains('[IO.Path]::GetPathRoot') | Should -Be $true
    }

    It 'detects any file changed after a package manifest is captured' {
        $sourceRoot = Join-Path $TestDrive 'package'
        $serviceRoot = Join-Path $sourceRoot 'service'
        New-Item -ItemType Directory -Path $serviceRoot | Out-Null
        $serviceFile = Join-Path $serviceRoot 'CherrugMonitor.Service.exe'
        Set-Content -LiteralPath $serviceFile -Value 'trusted' -Encoding ASCII

        $before = Get-CherrugMonitorFileManifest -Root $sourceRoot
        Set-Content -LiteralPath $serviceFile -Value 'changed' -Encoding ASCII
        $after = Get-CherrugMonitorFileManifest -Root $sourceRoot

        (Test-CherrugMonitorFileManifestMatch `
            -Expected $before `
            -Actual $before) | Should -Be $true
        (Test-CherrugMonitorFileManifestMatch `
            -Expected $before `
            -Actual $after) | Should -Be $false
    }
}

Describe 'CherrugMonitor exact uninstall identity' -Skip:(-not $IsWindows) {
    It 'round-trips the exact published name path hashes and service image paths' {
        $backup = New-CherrugMonitorInstallBackup `
            -UpperFiltersPresent $false `
            -UpperFilters $null `
            -DriverPackagePublishedName 'oem42.inf' `
            -DriverPackageOriginalFileName 'C:\Windows\System32\DriverStore\FileRepository\cmon\CherrugMonitor.Driver.inf' `
            -DriverPackageInfSha256 ('A' * 64) `
            -KernelServiceImagePath '\SystemRoot\System32\DriverStore\FileRepository\cmon\CherrugMonitor.Driver.sys' `
            -UserServiceImagePath '"C:\Program Files\CherrugMonitor\service\CherrugMonitor.Service.exe"'

        $restored = ConvertFrom-CherrugMonitorInstallBackupJson `
            (ConvertTo-CherrugMonitorInstallBackupJson $backup)

        $restored.DriverPackagePublishedName | Should -Be 'oem42.inf'
        $restored.DriverPackageOriginalFileName | Should -Be `
            'C:\Windows\System32\DriverStore\FileRepository\cmon\CherrugMonitor.Driver.inf'
        $restored.DriverPackageInfSha256 | Should -Be ('A' * 64)
        $restored.KernelServiceImagePath | Should -Be `
            '\SystemRoot\System32\DriverStore\FileRepository\cmon\CherrugMonitor.Driver.sys'
        $restored.UserServiceImagePath | Should -Be `
            '"C:\Program Files\CherrugMonitor\service\CherrugMonitor.Service.exe"'
    }

    It 'requires every backed-up driver package field to match exactly' {
        (Test-CherrugMonitorDriverPackageRecord `
            -PublishedName 'oem42.inf' `
            -OriginalFileName 'C:\Store\CherrugMonitor.Driver.inf' `
            -InfSha256 ('A' * 64) `
            -ExpectedPublishedName 'OEM42.INF' `
            -ExpectedOriginalFileName 'c:\store\cherrugmonitor.driver.inf' `
            -ExpectedInfSha256 ('a' * 64)) | Should -Be $true

        (Test-CherrugMonitorDriverPackageRecord `
            -PublishedName 'oem43.inf' `
            -OriginalFileName 'C:\Store\CherrugMonitor.Driver.inf' `
            -InfSha256 ('A' * 64) `
            -ExpectedPublishedName 'oem42.inf' `
            -ExpectedOriginalFileName 'C:\Store\CherrugMonitor.Driver.inf' `
            -ExpectedInfSha256 ('A' * 64)) | Should -Be $false
    }

    It 'compares service executable paths without substring matches' {
        (Test-CherrugMonitorServiceImagePath `
            -ImagePath '"C:\Program Files\CherrugMonitor\service\CherrugMonitor.Service.exe" --service' `
            -ExpectedExecutable 'C:\Program Files\CherrugMonitor\service\CherrugMonitor.Service.exe') |
            Should -Be $true
        (Test-CherrugMonitorServiceImagePath `
            -ImagePath '"C:\Program Files\CherrugMonitor\service\CherrugMonitor.Service.exe.evil"' `
            -ExpectedExecutable 'C:\Program Files\CherrugMonitor\service\CherrugMonitor.Service.exe') |
            Should -Be $false

        $driverTail =
            'System32\DriverStore\FileRepository\cmon\CherrugMonitor.Driver.sys'
        (Test-CherrugMonitorServiceImagePath `
            -ImagePath (Join-Path $env:SystemRoot $driverTail) `
            -ExpectedExecutable ('\SystemRoot\' + $driverTail)) |
            Should -Be $true
        (Test-CherrugMonitorServiceImagePath `
            -ImagePath (Join-Path $env:SystemRoot $driverTail) `
            -ExpectedExecutable ('\SystemRootEvil\' + $driverTail)) |
            Should -Be $false
    }

    It 'selects only exact packages whose published names were absent before install' {
        $packages = @(
            [pscustomobject]@{ Driver = 'oem10.inf' },
            [pscustomobject]@{ Driver = 'oem11.inf' },
            [pscustomobject]@{ Driver = 'oem12.inf' }
        )

        $actual = @(Get-CherrugMonitorNewDriverPackageCandidates `
            -DriverPackages $packages `
            -PublishedNamesBefore @('OEM10.INF', 'oem12.inf'))

        $actual.Count | Should -Be 1
        $actual[0].Driver | Should -Be 'oem11.inf'
        @(Get-CherrugMonitorNewDriverPackageCandidates `
            -DriverPackages @($packages[0]) `
            -PublishedNamesBefore @('oem10.inf')).Count | Should -Be 0
        @(Get-CherrugMonitorNewDriverPackageCandidates `
            -DriverPackages $packages `
            -PublishedNamesBefore @()).Count | Should -Be 3
    }
}

Describe 'CherrugMonitor install marker' -Skip:(-not $IsWindows) {
    It 'validates the product path and protected backup identity' {
        $marker = New-CherrugMonitorInstallMarker `
            -InstallPath 'C:\Program Files\CherrugMonitor' `
            -BackupPath 'C:\ProgramData\CherrugMonitor\install-backup.latest.json' `
            -BackupSha256 ('B' * 64) `
            -InstallId '11111111-1111-1111-1111-111111111111'

        (Test-CherrugMonitorInstallMarker `
            -Marker $marker `
            -ExpectedInstallPath 'c:\program files\cherrugmonitor' `
            -ExpectedBackupPath 'c:\programdata\cherrugmonitor\install-backup.latest.json' `
            -ExpectedBackupSha256 ('b' * 64)) | Should -Be $true

        $marker.Product = 'NotCherrugMonitor'
        (Test-CherrugMonitorInstallMarker `
            -Marker $marker `
            -ExpectedInstallPath 'C:\Program Files\CherrugMonitor' `
            -ExpectedBackupPath 'C:\ProgramData\CherrugMonitor\install-backup.latest.json' `
            -ExpectedBackupSha256 ('B' * 64)) | Should -Be $false
    }
}

Describe 'CherrugMonitor native exit handling' -Skip:(-not $IsWindows) {
    It 'treats PnPUtil success and reboot-required as success' {
        (Test-CherrugMonitorNativeExitCode -ExitCode 0 -SuccessExitCodes @(0, 3010)) |
            Should -Be $true
        (Test-CherrugMonitorNativeExitCode -ExitCode 3010 -SuccessExitCodes @(0, 3010)) |
            Should -Be $true
        (Test-CherrugMonitorNativeExitCode -ExitCode 1 -SuccessExitCodes @(0, 3010)) |
            Should -Be $false
    }

    It 'recognizes English and localized Chinese test-signing enabled values' {
        (Test-CherrugMonitorTestSigningOutput -Output "testsigning Yes") |
            Should -Be $true
        $localizedYes = [char]0x662F
        (Test-CherrugMonitorTestSigningOutput `
            -Output ("testsigning {0}" -f $localizedYes)) | Should -Be $true
        (Test-CherrugMonitorTestSigningOutput -Output "testsigning No") |
            Should -Be $false
    }
}