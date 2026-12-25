[CmdletBinding()]
param(
    [Parameter(Mandatory)][string] $PackageRoot,
    [Parameter(Mandatory)][string] $AppRoot,
    [Parameter(Mandatory)][string] $AuthorizedUserSid,
    [Parameter(Mandatory)][string] $ResultPath,
    [ValidateSet('Fresh', 'Migrate')][string] $Mode = 'Fresh',
    [Parameter(Mandatory)][switch] $AcceptTestCertificate
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot 'CherrugSerialMonitor.InstallHelpers.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Cherrug.Platform.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Cherrug.SetupTransactions.psm1') -Force

$productVersion = '0.1.16'
$filterName = 'CherrugMonitorFilter'
$kernelServiceName = 'CherrugMonitorFilter'
$userServiceName = 'CherrugMonitorService'
$portsClassPath =
    'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4D36E978-E325-11CE-BFC1-08002BE10318}'
$CoreRoot = Join-Path $env:ProgramFiles 'CherrugMonitor'
$DataRoot = Join-Path $env:ProgramData 'CherrugMonitor'
$InstallerRoot = Join-Path $env:ProgramData 'CherrugSerialMonitor\Installer'
$AiStateRoot = $null
$installId = [Guid]::NewGuid().ToString('D').ToLowerInvariant()
$context = [ordered]@{
    RebootRequired = $false
    RootsCreated = @()
    Certificate = $null
    Driver = $null
    UserServiceCreated = $false
    PnpMutationSucceeded = $false
    DriverPackagesBefore = @()
    DriverSourceInfSha256 = $null
    TestSigningChangedByInstaller = $false
    Migration = $null
    MigrationBackupRoot = $null
    AiClient = $null
    ServiceCommandLine = $null
    UpperFiltersBefore = $null
    Shortcut = $null
    StatePath = $null
}

function Write-CherrugInstallResult {
    param(
        [Parameter(Mandatory)][ValidateSet('Completed', 'PendingReboot', 'Failed')]
        [string] $Status,
        [Parameter(Mandatory)][string] $Message,
        [AllowNull()][string] $FailureType
    )

    $result = [pscustomobject][ordered]@{
        SchemaVersion = 1
        Operation = 'Install'
        InstallId = $installId
        Status = $Status
        RebootRequired = $Status -eq 'PendingReboot'
        ProductVersion = $productVersion
        AppRoot = [IO.Path]::GetFullPath($AppRoot).TrimEnd('\', '/')
        CoreRoot = $CoreRoot
        DataRoot = $DataRoot
        InstallerRoot = $InstallerRoot
        AiStateRoot = $AiStateRoot
        Message = $Message
        FailureType = $FailureType
        TimestampUtc = [DateTimeOffset]::UtcNow.ToString('o')
    }
    $parent = Split-Path -Parent ([IO.Path]::GetFullPath($ResultPath))
    if (-not (Test-Path -LiteralPath $parent -PathType Container)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    $fullResultPath = [IO.Path]::GetFullPath($ResultPath)
    $temporaryResultPath = $fullResultPath + '.tmp-' + [Guid]::NewGuid().ToString('N')
    try {
        [IO.File]::WriteAllText(
            $temporaryResultPath,
            ($result | ConvertTo-Json -Depth 8),
            [Text.UTF8Encoding]::new($false))
        Move-Item `
            -LiteralPath $temporaryResultPath `
            -Destination $fullResultPath `
            -Force
    }
    finally {
        if (Test-Path -LiteralPath $temporaryResultPath -PathType Leaf) {
            Remove-Item -LiteralPath $temporaryResultPath -Force
        }
    }
}

function Set-CherrugProtectedStateAcl {
    param([Parameter(Mandatory)][string] $Path)

    $administrators = [Security.Principal.SecurityIdentifier]::new('S-1-5-32-544')
    $system = [Security.Principal.SecurityIdentifier]::new('S-1-5-18')
    if (Test-Path -LiteralPath $Path -PathType Container) {
        $inheritance = [Security.AccessControl.InheritanceFlags]::ContainerInherit -bor
            [Security.AccessControl.InheritanceFlags]::ObjectInherit
        $acl = [Security.AccessControl.DirectorySecurity]::new()
    }
    elseif (Test-Path -LiteralPath $Path -PathType Leaf) {
        $inheritance = [Security.AccessControl.InheritanceFlags]::None
        $acl = [Security.AccessControl.FileSecurity]::new()
    }
    else {
        throw "Protected state path does not exist: $Path"
    }
    $acl.SetOwner($administrators)
    $acl.SetAccessRuleProtection($true, $false)
    foreach ($identity in @($system, $administrators)) {
        $acl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new(
                $identity,
                [Security.AccessControl.FileSystemRights]::FullControl,
                $inheritance,
                [Security.AccessControl.PropagationFlags]::None,
                [Security.AccessControl.AccessControlType]::Allow))
    }
    Set-Acl -LiteralPath $Path -AclObject $acl
}

function Set-CherrugAuthorizedUserAcl {
    param(
        [Parameter(Mandatory)][string] $Path,
        [Parameter(Mandatory)][string] $Sid
    )

    $administrators = [Security.Principal.SecurityIdentifier]::new('S-1-5-32-544')
    $system = [Security.Principal.SecurityIdentifier]::new('S-1-5-18')
    $user = [Security.Principal.SecurityIdentifier]::new($Sid)
    $inheritance = [Security.AccessControl.InheritanceFlags]::ContainerInherit -bor
        [Security.AccessControl.InheritanceFlags]::ObjectInherit
    $acl = [Security.AccessControl.DirectorySecurity]::new()
    $acl.SetOwner($user)
    $acl.SetAccessRuleProtection($true, $false)
    foreach ($identity in @($system, $administrators, $user)) {
        $acl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new(
                $identity,
                [Security.AccessControl.FileSystemRights]::FullControl,
                $inheritance,
                [Security.AccessControl.PropagationFlags]::None,
                [Security.AccessControl.AccessControlType]::Allow))
    }
    Set-Acl -LiteralPath $Path -AclObject $acl
}

function Remove-CherrugCreatedTree {
    param([AllowNull()][string] $Path)

    if ([string]::IsNullOrWhiteSpace($Path) -or
        -not (Test-Path -LiteralPath $Path)) {
        return
    }
    [void](Assert-CherrugMonitorNoReparsePoint -Path $Path)
    Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction Stop
}

function Copy-CherrugPayloadDirectory {
    param(
        [Parameter(Mandatory)][string] $Source,
        [Parameter(Mandatory)][string] $Destination
    )

    if (-not (Test-Path -LiteralPath $Source -PathType Container)) {
        throw "Required payload directory is missing: $Source"
    }
    New-Item -ItemType Directory -Path $Destination -Force | Out-Null
    foreach ($item in @(Get-ChildItem -LiteralPath $Source -Force)) {
        Copy-Item `
            -LiteralPath $item.FullName `
            -Destination $Destination `
            -Recurse `
            -Force
    }
}

function Get-CherrugUpperFiltersSnapshot {
    $key = Get-Item -LiteralPath $portsClassPath
    $present = @($key.GetValueNames()) -contains 'UpperFilters'
    return [pscustomobject][ordered]@{
        Present = $present
        Values = if ($present) {
            [string[]]@($key.GetValue(
                    'UpperFilters',
                    $null,
                    [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames))
        }
        else {
            [string[]]@()
        }
    }
}

function Set-CherrugUpperFiltersSnapshot {
    param(
        [Parameter(Mandatory)][bool] $Present,
        [AllowEmptyCollection()][string[]] $Values
    )

    $key = Get-Item -LiteralPath $portsClassPath
    $currentlyPresent = @($key.GetValueNames()) -contains 'UpperFilters'
    if (-not $Present) {
        if ($currentlyPresent) {
            Remove-ItemProperty -LiteralPath $portsClassPath -Name UpperFilters
        }
        return
    }
    if ($currentlyPresent) {
        Set-ItemProperty -LiteralPath $portsClassPath -Name UpperFilters -Value $Values
    }
    else {
        New-ItemProperty `
            -LiteralPath $portsClassPath `
            -Name UpperFilters `
            -PropertyType MultiString `
            -Value $Values | Out-Null
    }
}

function Get-CherrugDriverPackagesByInfHash {
    param([Parameter(Mandatory)][string] $InfSha256)

    return @(
        Get-WindowsDriver -Online -All -ErrorAction Stop |
            Where-Object {
                $path = [string]$_.OriginalFileName
                -not [string]::IsNullOrWhiteSpace($path) -and
                (Test-Path -LiteralPath $path -PathType Leaf) -and
                [string]::Equals(
                    (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash,
                    $InfSha256,
                    [StringComparison]::OrdinalIgnoreCase)
            })
}

function Get-CherrugDriverPackageByPublishedName {
    param([Parameter(Mandatory)][string] $PublishedName)

    return Get-WindowsDriver -Online -All -ErrorAction Stop |
        Where-Object {
            [string]::Equals(
                [string]$_.Driver,
                $PublishedName,
                [StringComparison]::OrdinalIgnoreCase)
        } |
        Select-Object -First 1
}

function Stop-CherrugOwnedProcessByImagePath {
    param([Parameter(Mandatory)][string] $ExpectedImagePath)

    $expected = [IO.Path]::GetFullPath($ExpectedImagePath)
    foreach ($process in @(Get-CimInstance Win32_Process -ErrorAction Stop)) {
        $imagePath = [string]$process.ExecutablePath
        if (-not [string]::IsNullOrWhiteSpace($imagePath) -and
            [string]::Equals(
                [IO.Path]::GetFullPath($imagePath),
                $expected,
                [StringComparison]::OrdinalIgnoreCase)) {
            Stop-Process `
                -Id ([int]$process.ProcessId) `
                -Force `
                -ErrorAction Stop
        }
    }
}

function Get-CherrugAuthenticatedMigrationState {
    param([Parameter(Mandatory)][string] $ExpectedCertificateThumbprint)

    $legacyMarkerPath = Join-Path $CoreRoot '.commmonitor-install.json'
    $legacyBackupPath = Join-Path $DataRoot 'install-backup.latest.json'
    if (-not (Test-Path -LiteralPath $legacyMarkerPath -PathType Leaf) -or
        -not (Test-Path -LiteralPath $legacyBackupPath -PathType Leaf)) {
        throw 'Authenticated migration requires the protected manual marker and backup.'
    }
    [void](Assert-CherrugMonitorNoReparsePoint -Path $CoreRoot)
    [void](Assert-CherrugMonitorNoReparsePoint -Path $DataRoot)
    Assert-CherrugMonitorTrustedDirectory -Path $CoreRoot
    Assert-CherrugMonitorTrustedDirectory -Path $DataRoot

    $marker = Get-Content `
        -Raw `
        -LiteralPath $legacyMarkerPath `
        -Encoding UTF8 |
        ConvertFrom-Json -ErrorAction Stop
    $backupHash = (Get-FileHash `
            -LiteralPath $legacyBackupPath `
            -Algorithm SHA256).Hash
    if (-not (Test-CherrugMonitorInstallMarker `
            -Marker $marker `
            -ExpectedInstallPath $CoreRoot `
            -ExpectedBackupPath $legacyBackupPath `
            -ExpectedBackupSha256 $backupHash)) {
        throw 'The protected manual installation marker failed authentication.'
    }
    $backup = ConvertFrom-CherrugMonitorInstallBackupJson `
        -Json (Get-Content `
            -Raw `
            -LiteralPath $legacyBackupPath `
            -Encoding UTF8)
    if ($backup.SchemaVersion -ne 2 -or
        -not [string]::Equals(
            [string]$backup.InstallId,
            [string]$marker.InstallId,
            [StringComparison]::OrdinalIgnoreCase) -or
        -not [string]::Equals(
            [IO.Path]::GetFullPath([string]$backup.InstallPath).TrimEnd('\'),
            [IO.Path]::GetFullPath($CoreRoot).TrimEnd('\'),
            [StringComparison]::OrdinalIgnoreCase) -or
        $backup.DriverPackageAdded -isnot [bool] -or
        -not [bool]$backup.DriverPackageAdded -or
        $backup.UserServiceCreated -isnot [bool] -or
        -not [bool]$backup.UserServiceCreated -or
        $backup.RootCertificateAdded -isnot [bool] -or
        $backup.PublisherCertificateAdded -isnot [bool]) {
        throw 'The protected manual installation backup is incomplete.'
    }
    if (-not [string]::Equals(
            [string]$backup.CertificateThumbprint,
            $ExpectedCertificateThumbprint,
            [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Migration requires the same local signing certificate as the installed driver.'
    }

    $userService = Get-CimInstance `
        -ClassName Win32_Service `
        -Filter "Name='$userServiceName'" `
        -ErrorAction Stop
    $expectedLegacyService = Join-Path $CoreRoot `
        'service\CherrugMonitor.Service.exe'
    if ($null -eq $userService -or
        -not (Test-CherrugMonitorServiceImagePath `
            -ImagePath ([string]$userService.PathName) `
            -ExpectedExecutable $expectedLegacyService) -or
        -not (Test-CherrugMonitorServiceImagePath `
            -ImagePath ([string]$backup.UserServiceImagePath) `
            -ExpectedExecutable $expectedLegacyService)) {
        throw 'The manual user service no longer matches its protected ownership record.'
    }
    $kernelService = Get-CimInstance `
        -ClassName Win32_SystemDriver `
        -Filter "Name='$kernelServiceName'" `
        -ErrorAction Stop
    if ($null -eq $kernelService -or
        -not (Test-CherrugMonitorServiceImagePath `
            -ImagePath ([string]$kernelService.PathName) `
            -ExpectedExecutable ([string]$backup.KernelServiceImagePath))) {
        throw 'The manual kernel service no longer matches its protected ownership record.'
    }

    $driverPackage = Get-CherrugDriverPackageByPublishedName `
        -PublishedName ([string]$backup.DriverPackagePublishedName)
    if ($null -eq $driverPackage) {
        throw 'The protected manual Driver Store package is missing.'
    }
    $currentInfPath = [string]$driverPackage.OriginalFileName
    $currentInfSha256 = if (Test-Path `
            -LiteralPath $currentInfPath `
            -PathType Leaf) {
        (Get-FileHash `
                -LiteralPath $currentInfPath `
                -Algorithm SHA256).Hash
    }
    else { $null }
    if (-not (Test-CherrugMonitorDriverPackageRecord `
            -PublishedName ([string]$driverPackage.Driver) `
            -OriginalFileName $currentInfPath `
            -InfSha256 $currentInfSha256 `
            -ExpectedPublishedName ([string]$backup.DriverPackagePublishedName) `
            -ExpectedOriginalFileName ([string]$backup.DriverPackageOriginalFileName) `
            -ExpectedInfSha256 ([string]$backup.DriverPackageInfSha256))) {
        throw 'The manual Driver Store package no longer matches its protected identity.'
    }

    $matchingFilters = @((Get-CherrugUpperFiltersSnapshot).Values |
            Where-Object {
                [string]::Equals(
                    $_,
                    $filterName,
                    [StringComparison]::OrdinalIgnoreCase)
            })
    if ($matchingFilters.Count -ne 1) {
        throw 'The manual serial filter registration is missing or ambiguous.'
    }
    foreach ($storePath in @(
            'Cert:\LocalMachine\Root',
            'Cert:\LocalMachine\TrustedPublisher')) {
        if ($null -eq (Get-ChildItem -LiteralPath $storePath |
                Where-Object Thumbprint -EQ $ExpectedCertificateThumbprint |
                Select-Object -First 1)) {
            throw "The protected manual signing certificate is missing from $storePath."
        }
    }

    return [pscustomobject][ordered]@{
        Marker = $marker
        MarkerPath = $legacyMarkerPath
        Backup = $backup
        BackupPath = $legacyBackupPath
        UserService = $userService
        KernelService = $kernelService
        DriverPackage = $driverPackage
    }
}

function Remove-CherrugCertificateIfOwned {
    param(
        [Parameter(Mandatory)][string] $StorePath,
        [Parameter(Mandatory)][string] $Thumbprint,
        [Parameter(Mandatory)][bool] $Added
    )

    if (-not $Added) { return }
    Get-ChildItem -LiteralPath $StorePath -ErrorAction SilentlyContinue |
        Where-Object Thumbprint -EQ $Thumbprint |
        Remove-Item -Force -ErrorAction Stop
}

function Get-CherrugTestSigningState {
    $result = Invoke-CherrugCheckedNativeCommand `
        -FilePath (Join-Path $env:SystemRoot 'System32\bcdedit.exe') `
        -ArgumentList @('/enum', '{current}') `
        -SuccessExitCodes @(0)
    return Test-CherrugMonitorTestSigningOutput -Output $result.Output
}

function Get-CherrugSecureBootEnabled {
    try {
        return [bool](Confirm-SecureBootUEFI -ErrorAction Stop)
    }
    catch [PlatformNotSupportedException] {
        return $false
    }
}

function Assert-CherrugSupportedHost {
    $detectedPlatform = Get-CherrugWindowsPlatform
    if (-not [bool]$detectedPlatform.Supported) {
        throw "This Windows build is unsupported ($($detectedPlatform.ReasonCode))."
    }
    return $detectedPlatform
}

try {
    if (-not $AcceptTestCertificate) {
        throw 'Installation agreement acceptance for the local test certificate is required.'
    }
    if (-not (Test-CherrugMonitorAdministrator)) {
        throw 'Installation requires an elevated administrator token.'
    }
    if (-not [Environment]::Is64BitProcess) {
        throw 'Installation requires 64-bit Windows PowerShell.'
    }
    $platform = Assert-CherrugSupportedHost
    $installLayout = Get-CherrugInstallLayout -Platform $platform
    if (Get-CherrugSecureBootEnabled) {
        throw 'Secure Boot is enabled and blocks this local test-signed driver.'
    }

    $resolvedPackageRoot = [IO.Path]::GetFullPath($PackageRoot).TrimEnd('\', '/')
    $resolvedAppRoot = [IO.Path]::GetFullPath($AppRoot).TrimEnd('\', '/')
    Assert-CherrugMonitorTrustedPackageTree -Path $resolvedPackageRoot
    $payloadManifest = Assert-CherrugPayloadManifest `
        -PackageRoot $resolvedPackageRoot
    $helperSource = Join-Path $resolvedPackageRoot 'helper\Cherrug.UninstallHelper.exe'
    if (-not (Test-Path -LiteralPath $helperSource -PathType Leaf)) {
        throw "Required native helper is missing: $helperSource"
    }
    $helperSha256 = (Get-FileHash -LiteralPath $helperSource -Algorithm SHA256).Hash.ToLowerInvariant()
    Initialize-CherrugMonitorWindowsOwnershipProvider `
        -NativeHelperPath $helperSource `
        -ExpectedSha256 $helperSha256 `
        -AuthorizedUserSid $AuthorizedUserSid | Out-Null
    $probeCapability = New-CherrugMonitorWindowsOwnershipProbeCapability
    $authorizedUser = Resolve-CherrugMonitorAuthorizedUser `
        -AuthorizedUserSid $AuthorizedUserSid `
        -OwnershipProbeCapability $probeCapability `
        -AiRelativePath 'CherrugSerialMonitor\AI'
    $AiStateRoot = [string]$authorizedUser.AiRoot

    $rootPlatformKind = switch ([string]$platform.PlatformKind) {
        'ClientDesktop' { 'Desktop' }
        'ServerDesktop' { 'ServerDesktop' }
        'ServerCore' { 'ServerCore' }
        default { throw "Unsupported platform kind '$($platform.PlatformKind)'." }
    }
    $rootComponents = if ($rootPlatformKind -eq 'ServerCore') {
        @('Service', 'Driver', 'AI', 'Headless')
    }
    else {
        @('WPF', 'Service', 'Driver', 'AI', 'StartMenuShortcut')
    }

    $requiredFiles = [string[]]$installLayout.RequiredRelativePaths
    foreach ($relativePath in $requiredFiles) {
        if (-not (Test-Path -LiteralPath (
                    Join-Path $resolvedPackageRoot $relativePath) -PathType Leaf)) {
            throw "Required payload file is missing: $relativePath"
        }
    }

    $certificatePath = Join-Path $resolvedPackageRoot 'driver\CherrugMonitor.LocalTestDriver.cer'
    $certificate = [Security.Cryptography.X509Certificates.X509Certificate2]::new(
        $certificatePath)
    try { $certificateThumbprint = $certificate.Thumbprint }
    finally { $certificate.Dispose() }
    foreach ($signedFile in @(
            (Join-Path $resolvedPackageRoot 'driver\CherrugMonitor.Driver.sys'),
            (Join-Path $resolvedPackageRoot 'driver\CherrugMonitor.Driver.cat'))) {
        $signature = Get-AuthenticodeSignature -LiteralPath $signedFile
        if ($null -eq $signature.SignerCertificate -or
            -not [string]::Equals(
                $signature.SignerCertificate.Thumbprint,
                $certificateThumbprint,
                [StringComparison]::OrdinalIgnoreCase) -or
            $signature.Status -notin @(
                [Management.Automation.SignatureStatus]::Valid,
                [Management.Automation.SignatureStatus]::NotTrusted,
                [Management.Automation.SignatureStatus]::UnknownError)) {
            throw "Driver signature identity is invalid: $signedFile"
        }
    }

    if ($Mode -eq 'Fresh') {
        $roots = Resolve-CherrugMonitorOwnershipRoots `
            -PlatformKind $rootPlatformKind `
            -PlatformBuild ([int]$platform.BuildNumber) `
            -PlatformComponents $rootComponents `
            -AppRoot $resolvedAppRoot `
            -ProgramFilesPath $env:ProgramFiles `
            -ProgramDataPath $env:ProgramData `
            -AuthorizedUserBinding $authorizedUser `
            -InstallMode $Mode
        $CoreRoot = [string]$roots.CoreRoot.CanonicalPath
        $DataRoot = [string]$roots.DataRoot.CanonicalPath
        $InstallerRoot = [string]$roots.InstallerRoot.CanonicalPath
        foreach ($serviceName in @($userServiceName, $kernelServiceName)) {
            if ($null -ne (Get-Service -Name $serviceName -ErrorAction SilentlyContinue)) {
                throw "An existing internal service '$serviceName' must be removed before a fresh install."
            }
        }
    }
    else {
        if ($rootPlatformKind -eq 'ServerCore') {
            throw 'Protected manual migration is available only on a desktop installation.'
        }
        $context.Migration = Get-CherrugAuthenticatedMigrationState `
            -ExpectedCertificateThumbprint $certificateThumbprint
        $migrationProbes = [ordered]@{
            AppRoot = Get-CherrugMonitorValidatedRootProbe `
                -Path $resolvedAppRoot `
                -Role AppRoot `
                -RequireEmpty $true
            CoreRoot = Get-CherrugMonitorValidatedRootProbe `
                -Path $CoreRoot `
                -Role CoreRoot `
                -RequireEmpty $false `
                -RequireProtectedAcl $true
            DataRoot = Get-CherrugMonitorValidatedRootProbe `
                -Path $DataRoot `
                -Role DataRoot `
                -RequireEmpty $false `
                -RequireProtectedAcl $true
            InstallerRoot = Get-CherrugMonitorValidatedRootProbe `
                -Path $InstallerRoot `
                -Role InstallerRoot `
                -RequireEmpty $true
            AiStateRoot = Get-CherrugMonitorValidatedRootProbe `
                -Path $AiStateRoot `
                -Role AiStateRoot `
                -RequireEmpty $true
        }
        Assert-CherrugMonitorDistinctPhysicalRoots `
            -ValidatedRoots $migrationProbes
        if (-not [string]::Equals(
                [string]$migrationProbes.CoreRoot.VolumeSerialNumber,
                [string]$migrationProbes.InstallerRoot.VolumeSerialNumber,
                [StringComparison]::Ordinal)) {
            throw 'Migration requires CoreRoot and InstallerRoot on the same fixed volume.'
        }
        $roots = [pscustomobject][ordered]@{
            AppRoot = [pscustomobject]@{ CanonicalPath = $resolvedAppRoot }
            CoreRoot = [pscustomobject]@{ CanonicalPath = $CoreRoot }
            DataRoot = [pscustomobject]@{ CanonicalPath = $DataRoot }
            InstallerRoot = [pscustomobject]@{ CanonicalPath = $InstallerRoot }
        }
    }

    $aiClientPackagePath = Join-Path $resolvedPackageRoot `
        'ai\Cherrug.SerialMonitor.AI.exe'
    $aiClientPackageSha256 = (Get-FileHash `
            -LiteralPath $aiClientPackagePath `
            -Algorithm SHA256).Hash.ToLowerInvariant()
    $aiClientExecutable = if ($rootPlatformKind -eq 'ServerCore') {
        Join-Path $CoreRoot 'ai\Cherrug.SerialMonitor.AI.exe'
    }
    else {
        Join-Path $resolvedAppRoot 'ai\Cherrug.SerialMonitor.AI.exe'
    }

    $context.UpperFiltersBefore = Get-CherrugUpperFiltersSnapshot
    $steps = [Collections.Generic.List[object]]::new()
    if (-not (Get-CherrugTestSigningState)) {
        $steps.Add([pscustomobject]@{
                Name = 'EnableTestSigning'
                Apply = {
                    $result = Invoke-CherrugCheckedNativeCommand `
                        -FilePath (Join-Path $env:SystemRoot 'System32\bcdedit.exe') `
                        -ArgumentList @('/set', 'testsigning', 'on') `
                        -SuccessExitCodes @(0)
                    $context.RebootRequired = $true
                    $context.TestSigningChangedByInstaller = $true
                    $result
                }
                Rollback = {
                    Invoke-CherrugCheckedNativeCommand `
                        -FilePath (Join-Path $env:SystemRoot 'System32\bcdedit.exe') `
                        -ArgumentList @('/set', 'testsigning', 'off') `
                        -SuccessExitCodes @(0) | Out-Null
                }
            })
    }

    if ($Mode -eq 'Migrate') {
        $migrationBackupRoot = Join-Path $InstallerRoot `
            'state\migration-backup'
        $migrationAttemptPath = Join-Path $InstallerRoot `
            'state\migration-attempt.v1.json'
        $context.MigrationBackupRoot = $migrationBackupRoot
        $steps.Add([pscustomobject]@{
                Name = 'PrepareMigration'
                Apply = {
                    New-Item `
                        -ItemType Directory `
                        -Path $migrationBackupRoot `
                        -Force | Out-Null
                    Set-CherrugProtectedStateAcl -Path $InstallerRoot
                    Write-CherrugMonitorAtomicTextFile `
                        -LiteralPath $migrationAttemptPath `
                        -Value ([pscustomobject][ordered]@{
                                SchemaVersion = 1
                                SourceInstallId = [string]$context.Migration.Marker.InstallId
                                NewInstallId = $installId
                                StartedUtc = [DateTimeOffset]::UtcNow.ToString('o')
                            } | ConvertTo-Json -Depth 4)

                    Stop-CherrugOwnedProcessByImagePath `
                        -ExpectedImagePath (Join-Path $CoreRoot `
                            'app\CherrugMonitor.App.exe')
                    $legacyService = Get-Service `
                        -Name $userServiceName `
                        -ErrorAction Stop
                    if ($legacyService.Status -ne 'Stopped') {
                        Stop-Service `
                            -Name $userServiceName `
                            -Force `
                            -ErrorAction Stop
                        $legacyService.WaitForStatus(
                            'Stopped',
                            [TimeSpan]::FromSeconds(30))
                    }

                    foreach ($name in @('app', 'service', 'driver')) {
                        $source = Join-Path $CoreRoot $name
                        if (Test-Path -LiteralPath $source) {
                            Move-Item `
                                -LiteralPath $source `
                                -Destination (Join-Path $migrationBackupRoot $name) `
                                -Force
                        }
                    }
                    Move-Item `
                        -LiteralPath ([string]$context.Migration.MarkerPath) `
                        -Destination (Join-Path $migrationBackupRoot `
                            '.commmonitor-install.json') `
                        -Force
                    [pscustomobject]@{
                        BackupRoot = $migrationBackupRoot
                    }
                }
                Rollback = {
                    foreach ($name in @('app', 'service', 'driver')) {
                        $destination = Join-Path $CoreRoot $name
                        $source = Join-Path $migrationBackupRoot $name
                        if (Test-Path -LiteralPath $destination) {
                            Remove-CherrugCreatedTree -Path $destination
                        }
                        if (Test-Path -LiteralPath $source) {
                            Move-Item `
                                -LiteralPath $source `
                                -Destination $destination `
                                -Force
                        }
                    }
                    $markerBackup = Join-Path $migrationBackupRoot `
                        '.commmonitor-install.json'
                    if (Test-Path -LiteralPath $markerBackup -PathType Leaf) {
                        Move-Item `
                            -LiteralPath $markerBackup `
                            -Destination ([string]$context.Migration.MarkerPath) `
                            -Force
                    }
                    if (Test-Path -LiteralPath $migrationAttemptPath -PathType Leaf) {
                        Remove-Item -LiteralPath $migrationAttemptPath -Force
                    }
                    foreach ($directory in @(
                            $migrationBackupRoot,
                            (Join-Path $InstallerRoot 'state\results'),
                            (Join-Path $InstallerRoot 'state'),
                            $InstallerRoot)) {
                        if ((Test-Path -LiteralPath $directory -PathType Container) -and
                            @(Get-ChildItem -LiteralPath $directory -Force).Count -eq 0) {
                            Remove-Item -LiteralPath $directory -Force
                        }
                    }
                    Invoke-CherrugCheckedNativeCommand `
                        -FilePath (Join-Path $env:SystemRoot 'System32\sc.exe') `
                        -ArgumentList @(
                            'config', $userServiceName,
                            'binPath=', (ConvertTo-CherrugScNativeBinaryPathArgument `
                                -Value ([string]$context.Migration.UserService.PathName)),
                            'start=', 'auto') `
                        -SuccessExitCodes @(0) | Out-Null
                    Start-Service -Name $userServiceName -ErrorAction Stop
                }
            })
    }

    $steps.Add([pscustomobject]@{
            Name = 'InstallFiles'
            Apply = {
                $activeRoots = @($CoreRoot, $DataRoot, $InstallerRoot, $AiStateRoot)
                if ($rootPlatformKind -ne 'ServerCore') {
                    $activeRoots += $resolvedAppRoot
                }
                foreach ($root in $activeRoots) {
                    if (-not (Test-Path -LiteralPath $root -PathType Container)) {
                        New-Item -ItemType Directory -Path $root -Force | Out-Null
                        $context.RootsCreated += $root
                    }
                }
                if ($rootPlatformKind -ne 'ServerCore') {
                    Copy-CherrugPayloadDirectory `
                        -Source (Join-Path $resolvedPackageRoot 'app') `
                        -Destination (Join-Path $resolvedAppRoot 'app')
                    Copy-CherrugPayloadDirectory `
                        -Source (Join-Path $resolvedPackageRoot 'docs') `
                        -Destination (Join-Path $resolvedAppRoot 'docs')
                    Copy-CherrugPayloadDirectory `
                        -Source (Join-Path $resolvedPackageRoot 'examples') `
                        -Destination (Join-Path $resolvedAppRoot 'examples')
                    Copy-CherrugPayloadDirectory `
                        -Source (Join-Path $resolvedPackageRoot 'manual') `
                        -Destination (Join-Path $resolvedAppRoot 'manual')
                    Copy-CherrugPayloadDirectory `
                        -Source (Join-Path $resolvedPackageRoot 'ai') `
                        -Destination (Join-Path $resolvedAppRoot 'ai')
                    Set-CherrugMonitorRestrictedAcl -Path $resolvedAppRoot
                }
                foreach ($directory in @('service', 'driver')) {
                    $source = Join-Path $resolvedPackageRoot $directory
                    if (Test-Path -LiteralPath $source -PathType Container) {
                        Copy-CherrugPayloadDirectory `
                            -Source $source `
                            -Destination (Join-Path $CoreRoot $directory)
                    }
                }
                if ($rootPlatformKind -eq 'ServerCore') {
                    Copy-CherrugPayloadDirectory `
                        -Source (Join-Path $resolvedPackageRoot 'ai') `
                        -Destination (Join-Path $CoreRoot 'ai')
                    Copy-CherrugPayloadDirectory `
                        -Source (Join-Path $resolvedPackageRoot 'docs') `
                        -Destination (Join-Path $CoreRoot 'docs')
                    Copy-CherrugPayloadDirectory `
                        -Source (Join-Path $resolvedPackageRoot 'examples') `
                        -Destination (Join-Path $CoreRoot 'examples')
                    Copy-CherrugPayloadDirectory `
                        -Source (Join-Path $resolvedPackageRoot 'manual') `
                        -Destination (Join-Path $CoreRoot 'manual')
                }
                New-Item `
                    -ItemType Directory `
                    -Path (Join-Path $CoreRoot 'metadata') `
                    -Force | Out-Null
                Copy-CherrugPayloadDirectory `
                    -Source (Join-Path $resolvedPackageRoot 'helper') `
                    -Destination (Join-Path $InstallerRoot 'bin')
                Copy-CherrugPayloadDirectory `
                    -Source (Join-Path $resolvedPackageRoot 'scripts') `
                    -Destination (Join-Path $InstallerRoot 'scripts')
                foreach ($directory in @(
                        (Join-Path $InstallerRoot 'state'),
                        (Join-Path $InstallerRoot 'state\results'))) {
                    New-Item -ItemType Directory -Path $directory -Force | Out-Null
                }
                Set-CherrugMonitorRestrictedAcl -Path $CoreRoot
                Set-CherrugMonitorRestrictedAcl -Path $DataRoot
                Set-CherrugAuthorizedUserAcl -Path $AiStateRoot -Sid $AuthorizedUserSid
                Set-CherrugProtectedStateAcl -Path $InstallerRoot
                Set-CherrugProtectedStateAcl -Path (Join-Path $InstallerRoot 'state')
                Set-CherrugProtectedStateAcl -Path (Join-Path $InstallerRoot 'state\results')
                $deployedAiSha256 = (Get-FileHash `
                        -LiteralPath $aiClientExecutable `
                        -Algorithm SHA256).Hash.ToLowerInvariant()
                if (-not [string]::Equals(
                        $deployedAiSha256,
                        $aiClientPackageSha256,
                        [StringComparison]::Ordinal)) {
                    throw 'The installed AI client does not match its packaged SHA-256.'
                }
                $context.AiClient = [pscustomobject][ordered]@{
                    AuthorizedClientImagePath = $aiClientExecutable
                    AuthorizedClientSha256 = $deployedAiSha256
                }
                [pscustomobject]@{ Roots = $activeRoots }
            }
            Rollback = {
                foreach ($target in @(
                        (Join-Path $resolvedAppRoot 'app'),
                        (Join-Path $resolvedAppRoot 'docs'),
                        (Join-Path $resolvedAppRoot 'examples'),
                        (Join-Path $resolvedAppRoot 'manual'),
                        (Join-Path $resolvedAppRoot 'ai'),
                        (Join-Path $CoreRoot 'service'),
                        (Join-Path $CoreRoot 'driver'),
                        (Join-Path $CoreRoot 'ai'),
                        (Join-Path $CoreRoot 'docs'),
                        (Join-Path $CoreRoot 'examples'),
                        (Join-Path $CoreRoot 'manual'),
                        (Join-Path $CoreRoot 'metadata'),
                        (Join-Path $InstallerRoot 'bin'),
                        (Join-Path $InstallerRoot 'scripts'))) {
                    Remove-CherrugCreatedTree -Path $target
                }
                foreach ($root in @($context.RootsCreated | Sort-Object Length -Descending)) {
                    Remove-CherrugCreatedTree -Path $root
                }
            }
        })

    $steps.Add([pscustomobject]@{
            Name = 'TrustTestCertificate'
            Apply = {
                $rootPresent = $null -ne (Get-ChildItem Cert:\LocalMachine\Root |
                        Where-Object Thumbprint -EQ $certificateThumbprint |
                        Select-Object -First 1)
                $publisherPresent = $null -ne (
                    Get-ChildItem Cert:\LocalMachine\TrustedPublisher |
                        Where-Object Thumbprint -EQ $certificateThumbprint |
                        Select-Object -First 1)
                if (-not $rootPresent) {
                    Import-Certificate `
                        -FilePath $certificatePath `
                        -CertStoreLocation Cert:\LocalMachine\Root | Out-Null
                }
                if (-not $publisherPresent) {
                    Import-Certificate `
                        -FilePath $certificatePath `
                        -CertStoreLocation Cert:\LocalMachine\TrustedPublisher | Out-Null
                }
                $rootAddedThisAttempt = -not $rootPresent
                $publisherAddedThisAttempt = -not $publisherPresent
                $context.Certificate = [pscustomobject][ordered]@{
                    Thumbprint = $certificateThumbprint
                    RootAdded = if ($Mode -eq 'Migrate') {
                        [bool]$context.Migration.Backup.RootCertificateAdded
                    }
                    else { $rootAddedThisAttempt }
                    PublisherAdded = if ($Mode -eq 'Migrate') {
                        [bool]$context.Migration.Backup.PublisherCertificateAdded
                    }
                    else { $publisherAddedThisAttempt }
                    RootAddedThisAttempt = $rootAddedThisAttempt
                    PublisherAddedThisAttempt = $publisherAddedThisAttempt
                }
                $context.Certificate
            }
            Rollback = {
                if ($null -ne $context.Certificate) {
                    Remove-CherrugCertificateIfOwned `
                        -StorePath Cert:\LocalMachine\Root `
                        -Thumbprint $certificateThumbprint `
                        -Added ([bool]$context.Certificate.RootAddedThisAttempt)
                    Remove-CherrugCertificateIfOwned `
                        -StorePath Cert:\LocalMachine\TrustedPublisher `
                        -Thumbprint $certificateThumbprint `
                        -Added ([bool]$context.Certificate.PublisherAddedThisAttempt)
                }
            }
        })

    if ($Mode -eq 'Migrate') {
        $context.Driver = [pscustomobject][ordered]@{
            PublishedName = [string]$context.Migration.Backup.DriverPackagePublishedName
            OriginalFileName = [string]$context.Migration.Backup.DriverPackageOriginalFileName
            InfSha256 = ([string]$context.Migration.Backup.DriverPackageInfSha256).ToLowerInvariant()
            Added = [bool]$context.Migration.Backup.DriverPackageAdded
        }
    }
    else {
        $sourceInf = Join-Path $CoreRoot 'driver\CherrugMonitor.Driver.inf'
        $sourceInfSha256 = (Get-FileHash -LiteralPath (
                Join-Path $resolvedPackageRoot 'driver\CherrugMonitor.Driver.inf') -Algorithm SHA256).Hash
        $beforeDriverNames = @(Get-CherrugDriverPackagesByInfHash `
                -InfSha256 $sourceInfSha256 | ForEach-Object { [string]$_.Driver })
        $context.DriverPackagesBefore = [string[]]$beforeDriverNames
        $context.DriverSourceInfSha256 = $sourceInfSha256
        $steps.Add([pscustomobject]@{
            Name = 'InstallDriverPackage'
            Apply = {
                $native = Invoke-CherrugCheckedNativeCommand `
                    -FilePath (Join-Path $env:SystemRoot 'System32\pnputil.exe') `
                    -ArgumentList @('/add-driver', $sourceInf, '/install') `
                    -SuccessExitCodes @(0, 3010) `
                    -RebootExitCodes @(3010)
                $context.PnpMutationSucceeded = $true
                if ($native.Status -eq 'PendingReboot') {
                    $context.RebootRequired = $true
                }
                $after = @(Get-CherrugDriverPackagesByInfHash -InfSha256 $sourceInfSha256)
                $new = @($after | Where-Object {
                        $beforeDriverNames -notcontains [string]$_.Driver
                    })
                if ($new.Count -gt 1 -or ($new.Count -eq 0 -and $after.Count -ne 1)) {
                    throw 'The exact installed Driver Store package could not be identified.'
                }
                $package = if ($new.Count -eq 1) { $new[0] } else { $after[0] }
                $context.Driver = [pscustomobject][ordered]@{
                    PublishedName = [string]$package.Driver
                    OriginalFileName = [string]$package.OriginalFileName
                    InfSha256 = $sourceInfSha256.ToLowerInvariant()
                    Added = $new.Count -eq 1
                }
                $context.Driver
            }
            Rollback = {
                if ($null -ne $context.Driver -and [bool]$context.Driver.Added) {
                    Invoke-CherrugCheckedNativeCommand `
                        -FilePath (Join-Path $env:SystemRoot 'System32\pnputil.exe') `
                        -ArgumentList @(
                            '/delete-driver',
                            [string]$context.Driver.PublishedName,
                            '/uninstall',
                            '/force') `
                        -SuccessExitCodes @(0, 3010) `
                        -RebootExitCodes @(3010) | Out-Null
                }
                elseif ($context.PnpMutationSucceeded) {
                    $rollbackCandidates = @(Get-CherrugDriverPackagesByInfHash `
                            -InfSha256 $context.DriverSourceInfSha256 |
                            Where-Object {
                                $context.DriverPackagesBefore -notcontains
                                    [string]$_.Driver
                            })
                    if ($rollbackCandidates.Count -eq 1) {
                        Invoke-CherrugCheckedNativeCommand `
                            -FilePath (Join-Path $env:SystemRoot 'System32\pnputil.exe') `
                            -ArgumentList @(
                                '/delete-driver',
                                [string]$rollbackCandidates[0].Driver,
                                '/uninstall',
                                '/force') `
                            -SuccessExitCodes @(0, 3010) `
                            -RebootExitCodes @(3010) | Out-Null
                    }
                    elseif ($rollbackCandidates.Count -gt 1) {
                        throw 'Rollback found multiple new driver packages and refused ambiguous deletion.'
                    }
                }
            }
            })
    }

    $serviceExecutable = Join-Path $CoreRoot 'service\CherrugMonitor.Service.exe'
    $serviceConfigurationArguments = [string[]]@(
        "--Storage:ManagedRoot=$DataRoot",
        "--Storage:SessionRoot=$(Join-Path $DataRoot 'Sessions')",
        "--Storage:ExportRoot=$(Join-Path $DataRoot 'Exports')",
        "--InstallSecurity:CoreRootMetadataPath=$(Join-Path $CoreRoot 'metadata')",
        "--InstallSecurity:AuthorizedUserSid=$AuthorizedUserSid",
        "--InstallSecurity:AuthorizedClientImagePath=$aiClientExecutable",
        "--InstallSecurity:AuthorizedClientSha256=$aiClientPackageSha256")
    $quotedServiceArguments = $serviceConfigurationArguments |
        ForEach-Object { '"{0}"' -f $_ }
    $serviceCommandLine = ('"{0}" {1}' -f
        $serviceExecutable,
        ($quotedServiceArguments -join ' '))
    $serviceNativeCommandLine = ConvertTo-CherrugScNativeBinaryPathArgument `
        -Value $serviceCommandLine
    $serviceDisplayName = (Get-CherrugProductDisplayName) +
        [char]0x670d + [char]0x52a1
    $steps.Add([pscustomobject]@{
            Name = 'InstallService'
            Apply = {
                if ($Mode -eq 'Migrate') {
                    Invoke-CherrugCheckedNativeCommand `
                        -FilePath (Join-Path $env:SystemRoot 'System32\sc.exe') `
                        -ArgumentList @(
                            'config', $userServiceName,
                            'binPath=', $serviceNativeCommandLine,
                            'start=', 'auto',
                            'obj=', 'LocalSystem',
                            'DisplayName=', $serviceDisplayName) `
                        -SuccessExitCodes @(0) | Out-Null
                }
                else {
                    Invoke-CherrugCheckedNativeCommand `
                        -FilePath (Join-Path $env:SystemRoot 'System32\sc.exe') `
                        -ArgumentList @(
                            'create', $userServiceName,
                            'binPath=', $serviceNativeCommandLine,
                            'start=', 'auto',
                            'obj=', 'LocalSystem',
                            'DisplayName=', $serviceDisplayName) `
                        -SuccessExitCodes @(0) | Out-Null
                }
                Invoke-CherrugCheckedNativeCommand `
                    -FilePath (Join-Path $env:SystemRoot 'System32\sc.exe') `
                    -ArgumentList @(
                        'description', $userServiceName,
                        $serviceDisplayName) `
                    -SuccessExitCodes @(0) | Out-Null
                $context.UserServiceCreated = $true
                $context.ServiceCommandLine = $serviceCommandLine
                if ($Mode -eq 'Migrate') {
                    Start-Service -Name $userServiceName -ErrorAction Stop
                    (Get-Service -Name $userServiceName -ErrorAction Stop).WaitForStatus(
                        'Running',
                        [TimeSpan]::FromSeconds(30))
                }
                [pscustomobject]@{
                    ImagePath = $serviceExecutable
                    CommandLine = $serviceCommandLine
                    AuthorizedClientImagePath = $aiClientExecutable
                    AuthorizedClientSha256 = $aiClientPackageSha256
                }
            }
            Rollback = {
                if ($Mode -eq 'Migrate') {
                    Invoke-CherrugCheckedNativeCommand `
                        -FilePath (Join-Path $env:SystemRoot 'System32\sc.exe') `
                        -ArgumentList @(
                            'config', $userServiceName,
                            'binPath=', (ConvertTo-CherrugScNativeBinaryPathArgument `
                                -Value ([string]$context.Migration.UserService.PathName)),
                            'start=', 'auto') `
                        -SuccessExitCodes @(0) | Out-Null
                }
                elseif ($context.UserServiceCreated) {
                    Invoke-CherrugCheckedNativeCommand `
                        -FilePath (Join-Path $env:SystemRoot 'System32\sc.exe') `
                        -ArgumentList @('delete', $userServiceName) `
                        -SuccessExitCodes @(0, 1060) | Out-Null
                }
            }
        })

    $steps.Add([pscustomobject]@{
            Name = 'InstallUpperFilter'
            Apply = {
                $current = Get-CherrugUpperFiltersSnapshot
                $updated = [string[]](Add-MultiStringValue `
                        -Values $current.Values `
                        -Entry $filterName)
                Set-CherrugUpperFiltersSnapshot -Present $true -Values $updated
                if ($Mode -eq 'Fresh') {
                    $context.RebootRequired = $true
                }
                [pscustomobject]@{ Values = $updated }
            }
            Rollback = {
                Set-CherrugUpperFiltersSnapshot `
                    -Present ([bool]$context.UpperFiltersBefore.Present) `
                    -Values ([string[]]$context.UpperFiltersBefore.Values)
            }
        })

    if ($rootPlatformKind -ne 'ServerCore') {
        $shortcutPlan = Get-CherrugStartMenuShortcutPlan -InstallRoot $resolvedAppRoot
        $steps.Add([pscustomobject]@{
                Name = 'CreateShortcut'
                Apply = {
                    $context.Shortcut = New-CherrugStartMenuShortcut -Plan $shortcutPlan
                    $context.Shortcut
                }
                Rollback = {
                    if ($null -ne $context.Shortcut) {
                        Remove-CherrugStartMenuShortcut `
                            -Record $context.Shortcut `
                            -Plan $shortcutPlan | Out-Null
                    }
                }
            })
    }

    $statePath = Join-Path $InstallerRoot 'state\install-state.v1.json'
    $context.StatePath = $statePath
    $steps.Add([pscustomobject]@{
            Name = 'CommitInstallState'
            Apply = {
                $state = [pscustomobject][ordered]@{
                    SchemaVersion = 1
                    ProductId = 'CherrugSerialMonitor'
                    ProductVersion = $productVersion
                    InstallId = $installId
                    InstalledUtc = [DateTimeOffset]::UtcNow.ToString('o')
                    InstallMode = $Mode
                    MigratedFromInstallId = if ($Mode -eq 'Migrate') {
                        [string]$context.Migration.Marker.InstallId
                    }
                    else { $null }
                    TestSigningChangedByInstaller =
                        [bool]$context.TestSigningChangedByInstaller
                    PlatformKind = $rootPlatformKind
                    AuthorizedUserSid = $AuthorizedUserSid
                    Roots = [pscustomobject][ordered]@{
                        AppRoot = $resolvedAppRoot
                        CoreRoot = $CoreRoot
                        DataRoot = $DataRoot
                        InstallerRoot = $InstallerRoot
                        AiStateRoot = $AiStateRoot
                    }
                    Certificate = $context.Certificate
                    Driver = $context.Driver
                    UserService = [pscustomobject][ordered]@{
                        Name = $userServiceName
                        ImagePath = $serviceExecutable
                        CommandLine = $serviceCommandLine
                        AuthorizedClientImagePath = $aiClientExecutable
                        AuthorizedClientSha256 = $aiClientPackageSha256
                        Created = $context.UserServiceCreated
                    }
                    KernelService = [pscustomobject][ordered]@{
                        Name = $kernelServiceName
                        ImagePath = [string](Get-CimInstance `
                                -ClassName Win32_SystemDriver `
                                -Filter "Name='$kernelServiceName'" `
                                -ErrorAction Stop).PathName
                    }
                    UpperFiltersBefore = $context.UpperFiltersBefore
                    Shortcut = $context.Shortcut
                }
                Write-CherrugMonitorAtomicTextFile `
                    -LiteralPath $statePath `
                    -Value ($state | ConvertTo-Json -Depth 12)
                Set-CherrugProtectedStateAcl -Path $InstallerRoot
                Set-CherrugProtectedStateAcl -Path $statePath
                $state
            }
            Rollback = {
                if (Test-Path -LiteralPath $statePath -PathType Leaf) {
                    Remove-Item -LiteralPath $statePath -Force
                }
            }
        })

    Invoke-CherrugMutationTransaction -Steps $steps.ToArray() | Out-Null
    $status = if ($context.RebootRequired) { 'PendingReboot' } else { 'Completed' }
    Write-CherrugInstallResult `
        -Status $status `
        -Message $(if ($status -eq 'PendingReboot') {
                'Installation completed; restart Windows to activate capture.'
            }
            else {
                'Installation completed.'
            }) `
        -FailureType $null
    if ($status -eq 'PendingReboot') { exit 3010 }
    exit 0
}
catch {
    $failure = $_
    try {
        Write-CherrugInstallResult `
            -Status Failed `
            -Message $failure.Exception.Message `
            -FailureType $failure.Exception.GetType().FullName
    }
    catch {
        Write-Error "Installation failed and its result file could not be written: $($_.Exception.Message)"
    }
    Write-Error $failure
    exit 1
}
