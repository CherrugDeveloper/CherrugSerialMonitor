[CmdletBinding()]
param(
    [Parameter(Mandatory)][string] $InstallId,
    [Parameter(Mandatory)][string] $ResultPath,
    [switch] $Resume
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot 'CherrugSerialMonitor.InstallHelpers.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Cherrug.Platform.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Cherrug.SetupTransactions.psm1') -Force

$filterName = 'CherrugMonitorFilter'
$kernelServiceName = 'CherrugMonitorFilter'
$userServiceName = 'CherrugMonitorService'
$portsClassPath =
    'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4D36E978-E325-11CE-BFC1-08002BE10318}'
$InstallerRoot = Join-Path $env:ProgramData 'CherrugSerialMonitor\Installer'
$statePath = Join-Path $InstallerRoot 'state\install-state.v1.json'
$workPath = Join-Path $InstallerRoot 'state\uninstall-work.v1.json'
$normalizedInstallId = $null
$AppRoot = $null
$CoreRoot = Join-Path $env:ProgramFiles 'CherrugMonitor'
$DataRoot = Join-Path $env:ProgramData 'CherrugMonitor'
$AiStateRoot = $null
$AiStateParent = $null
$authorizedUserSid = $null

function Write-CherrugUninstallResult {
    param(
        [Parameter(Mandatory)][ValidateSet('Completed', 'PendingReboot', 'Failed')]
        [string] $Status,
        [Parameter(Mandatory)][string] $Message,
        [AllowEmptyCollection()][string[]] $ResidualObjectIds = @(),
        [AllowNull()][string] $FailureType
    )

    $result = [pscustomobject][ordered]@{
        SchemaVersion = 1
        Operation = 'Uninstall'
        InstallId = $normalizedInstallId
        Status = $Status
        RebootRequired = $Status -eq 'PendingReboot'
        AppRoot = $AppRoot
        CoreRoot = $CoreRoot
        DataRoot = $DataRoot
        InstallerRoot = $InstallerRoot
        AiStateRoot = $AiStateRoot
        ResidualObjectIds = [string[]]$ResidualObjectIds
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

function ConvertTo-CherrugCanonicalLocalPath {
    param(
        [Parameter(Mandatory)][string] $Path,
        [Parameter(Mandatory)][string] $Role
    )

    if (-not [regex]::IsMatch(
            $Path,
            '^[A-Za-z]:\\',
            [Text.RegularExpressions.RegexOptions]::CultureInvariant) -or
        [string]::Equals(
            $Path.Substring(0, [Math]::Min($Path.Length, 1)),
            '\\',
            [StringComparison]::Ordinal) -or
        [string]::Equals(
            $Path.Substring(0, [Math]::Min($Path.Length, 3)),
            '\\?\',
            [StringComparison]::OrdinalIgnoreCase) -or
        [string]::Equals(
            $Path.Substring(0, [Math]::Min($Path.Length, 3)),
            '\\.\',
            [StringComparison]::OrdinalIgnoreCase) -or
        $Path.Substring(2).Contains(':')) {
        throw "$Role is not an ordinary local path."
    }
    return [IO.Path]::GetFullPath($Path).TrimEnd('\', '/')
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

function Set-CherrugUpperFilters {
    param([AllowEmptyCollection()][string[]] $Values)

    $key = Get-Item -LiteralPath $portsClassPath
    $present = @($key.GetValueNames()) -contains 'UpperFilters'
    if (@($Values).Count -eq 0) {
        if ($present) {
            Remove-ItemProperty -LiteralPath $portsClassPath -Name UpperFilters
        }
        return
    }
    if ($present) {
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

function Stop-CherrugOwnedProcesses {
    param([AllowEmptyCollection()][string[]] $ExpectedImagePaths)

    $canonical = @($ExpectedImagePaths |
            Where-Object { -not [string]::IsNullOrWhiteSpace($_) } |
            ForEach-Object { [IO.Path]::GetFullPath($_) })
    if ($canonical.Count -eq 0) { return }
    foreach ($process in @(Get-CimInstance Win32_Process -ErrorAction Stop)) {
        $image = [string]$process.ExecutablePath
        if ([string]::IsNullOrWhiteSpace($image)) { continue }
        foreach ($expected in $canonical) {
            if ([string]::Equals(
                    [IO.Path]::GetFullPath($image),
                    $expected,
                    [StringComparison]::OrdinalIgnoreCase)) {
                Stop-Process -Id ([int]$process.ProcessId) -Force -ErrorAction Stop
                break
            }
        }
    }
}

function Remove-CherrugOwnedCertificate {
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

function Remove-CherrugProtectedTree {
    param([AllowNull()][string] $Path)

    if ([string]::IsNullOrWhiteSpace($Path) -or
        -not (Test-Path -LiteralPath $Path)) {
        return $true
    }
    [void](Assert-CherrugMonitorNoReparsePoint -Path $Path)
    Assert-CherrugMonitorTrustedDirectory -Path $Path
    try {
        Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction Stop
        return -not (Test-Path -LiteralPath $Path)
    }
    catch [IO.IOException] {
        return $false
    }
}

function ConvertTo-CherrugPathBase64 {
    param([AllowNull()][string] $Path)

    if ([string]::IsNullOrWhiteSpace($Path)) { return '-' }
    return [Convert]::ToBase64String(
        [Text.UTF8Encoding]::new($false, $true).GetBytes($Path))
}

function Write-CherrugProtectedWorkManifest {
    param(
        [Parameter(Mandatory)][string] $HelperPath,
        [Parameter(Mandatory)][string] $OwnershipSha256,
        [AllowNull()][string] $OwnedAppRoot,
        [AllowNull()][string] $OwnedAiRoot
    )

    $output = @(& $HelperPath `
            'prepare-work' `
            '--install-id' $normalizedInstallId `
            '--ownership-sha256' $OwnershipSha256 `
            '--app-root-base64' (ConvertTo-CherrugPathBase64 $OwnedAppRoot) `
            '--ai-root-base64' (ConvertTo-CherrugPathBase64 $OwnedAiRoot))
    $exitCode = [int]$LASTEXITCODE
    if ($exitCode -ne 0 -or $output.Count -ne 1 -or
        $output[0] -isnot [string]) {
        throw "Native uninstall work preparation failed with exit code $exitCode."
    }
    try {
        $bytes = [Convert]::FromBase64String([string]$output[0])
    }
    catch [FormatException] {
        throw 'Native uninstall work preparation returned malformed base64.'
    }
    if ($bytes.Length -lt 3 -or $bytes[$bytes.Length - 1] -ne 10) {
        throw 'Native uninstall work preparation returned invalid framing.'
    }
    [IO.File]::WriteAllBytes($workPath, $bytes)
    Set-CherrugProtectedStateAcl -Path $workPath
}

function Get-CherrugDriverPackageRecord {
    param([AllowNull()][string] $PublishedName)

    if ([string]::IsNullOrWhiteSpace($PublishedName)) { return $null }
    return Get-WindowsDriver -Online -All -ErrorAction Stop |
            Where-Object {
                [string]::Equals(
                    [string]$_.Driver,
                    $PublishedName,
                    [StringComparison]::OrdinalIgnoreCase)
            } |
            Select-Object -First 1
}

function Get-CherrugDriverPackagePresent {
    param([AllowNull()][string] $PublishedName)

    return $null -ne (Get-CherrugDriverPackageRecord `
            -PublishedName $PublishedName)
}

function Get-CherrugResidualObservation {
    param([Parameter(Mandatory)][object] $State)

    $filters = (Get-CherrugUpperFiltersSnapshot).Values
    $thumbprint = [string]$State.Certificate.Thumbprint
    $rootCertificatePresent = [bool]$State.Certificate.RootAdded -and
        $null -ne (Get-ChildItem Cert:\LocalMachine\Root -ErrorAction SilentlyContinue |
            Where-Object Thumbprint -EQ $thumbprint |
            Select-Object -First 1)
    $publisherCertificatePresent = [bool]$State.Certificate.PublisherAdded -and
        $null -ne (Get-ChildItem Cert:\LocalMachine\TrustedPublisher -ErrorAction SilentlyContinue |
            Where-Object Thumbprint -EQ $thumbprint |
            Select-Object -First 1)
    $userServicePresent = $null -ne (
        Get-Service -Name $userServiceName -ErrorAction SilentlyContinue)
    $kernelServicePresent = $null -ne (
        Get-Service -Name $kernelServiceName -ErrorAction SilentlyContinue)
    $shortcutPresent = $false
    if ($null -ne $State.Shortcut -and
        $null -ne $State.Shortcut.PSObject.Properties['ShortcutPath']) {
        $shortcutPresent = Test-Path -LiteralPath ([string]$State.Shortcut.ShortcutPath)
    }
    return [pscustomobject][ordered]@{
        UserServicePresent = $userServicePresent
        KernelServicePresent = $kernelServicePresent
        DriverPackagePresent = Get-CherrugDriverPackagePresent `
            -PublishedName ([string]$State.Driver.PublishedName)
        OwnedRootCertificatePresent = $rootCertificatePresent
        OwnedPublisherCertificatePresent = $publisherCertificatePresent
        OwnedEventSourcePresent = $false
        AppRootPresent = -not [string]::IsNullOrWhiteSpace($AppRoot) -and
            (Test-Path -LiteralPath $AppRoot)
        CoreRootPresent = Test-Path -LiteralPath $CoreRoot
        DataRootPresent = Test-Path -LiteralPath $DataRoot
        InstallerNonAuthorityPresent =
            (Test-Path -LiteralPath (Join-Path $InstallerRoot `
                    'state\migration-backup')) -or
            (Test-Path -LiteralPath (Join-Path $InstallerRoot `
                    'state\migration-attempt.v1.json'))
        AiRootPresent = -not [string]::IsNullOrWhiteSpace($AiStateRoot) -and
            (Test-Path -LiteralPath $AiStateRoot)
        AiParentPresent = -not [string]::IsNullOrWhiteSpace($AiStateParent) -and
            (Test-Path -LiteralPath $AiStateParent)
        StartMenuShortcutPresent = $shortcutPresent
        DesktopShortcutPresent = $false
        UninstallEntryPresent = $false
        ContinuationTaskPresent = $false
        RunEntryPresent = $false
        PendingRenamePresent = $false
        ControlPipePresent = $userServicePresent
        AiPipePresent = $userServicePresent
        LegacyPipePresent = $false
        UpperFilterValues = [string[]]@($filters)
        CoexistenceBaselineUnchanged = $true
    }
}

try {
    if (-not (Test-CherrugMonitorAdministrator)) {
        throw 'Uninstall requires an elevated administrator token.'
    }
    $parsedInstallId = [Guid]::Empty
    if (-not [Guid]::TryParseExact($InstallId, 'D', [ref]$parsedInstallId) -or
        -not [string]::Equals(
            $InstallId,
            $parsedInstallId.ToString('D').ToLowerInvariant(),
            [StringComparison]::Ordinal)) {
        throw 'InstallId must be a canonical lowercase GUID.'
    }
    $normalizedInstallId = $parsedInstallId.ToString('D').ToLowerInvariant()
    if (-not (Test-Path -LiteralPath $statePath -PathType Leaf)) {
        throw 'The protected installation state is missing.'
    }
    [void](Assert-CherrugMonitorNoReparsePoint -Path $InstallerRoot)
    Assert-CherrugMonitorTrustedDirectory -Path $InstallerRoot
    Set-CherrugProtectedStateAcl -Path $InstallerRoot
    Set-CherrugProtectedStateAcl -Path (Join-Path $InstallerRoot 'state')
    $state = Get-Content -Raw -LiteralPath $statePath -Encoding UTF8 |
        ConvertFrom-Json -ErrorAction Stop
    if ($state.SchemaVersion -ne 1 -or
        -not [string]::Equals(
            [string]$state.ProductId,
            'CherrugSerialMonitor',
            [StringComparison]::Ordinal) -or
        -not [string]::Equals(
            [string]$state.InstallId,
            $normalizedInstallId,
            [StringComparison]::Ordinal)) {
        throw 'The protected installation state identity is invalid.'
    }
    $authorizedUserSid = ConvertTo-CherrugMonitorCanonicalProfileUserSid `
        -Sid $state.AuthorizedUserSid

    $AppRoot = ConvertTo-CherrugCanonicalLocalPath `
        -Path ([string]$state.Roots.AppRoot) `
        -Role AppRoot
    $CoreRoot = ConvertTo-CherrugCanonicalLocalPath `
        -Path ([string]$state.Roots.CoreRoot) `
        -Role CoreRoot
    $DataRoot = ConvertTo-CherrugCanonicalLocalPath `
        -Path ([string]$state.Roots.DataRoot) `
        -Role DataRoot
    $stateInstallerRoot = ConvertTo-CherrugCanonicalLocalPath `
        -Path ([string]$state.Roots.InstallerRoot) `
        -Role InstallerRoot
    $AiStateRoot = ConvertTo-CherrugCanonicalLocalPath `
        -Path ([string]$state.Roots.AiStateRoot) `
        -Role AiStateRoot
    $aiStateDirectory = [IO.DirectoryInfo]::new($AiStateRoot)
    if (-not [string]::Equals(
            $aiStateDirectory.Name,
            'AI',
            [StringComparison]::OrdinalIgnoreCase) -or
        $null -eq $aiStateDirectory.Parent -or
        -not [string]::Equals(
            $aiStateDirectory.Parent.Name,
            'CherrugSerialMonitor',
            [StringComparison]::OrdinalIgnoreCase)) {
        throw 'The protected AI state root does not match the product namespace layout.'
    }
    $AiStateParent = $aiStateDirectory.Parent.FullName
    foreach ($pair in @(
            @($CoreRoot, (Join-Path $env:ProgramFiles 'CherrugMonitor')),
            @($DataRoot, (Join-Path $env:ProgramData 'CherrugMonitor')),
            @($stateInstallerRoot, $InstallerRoot))) {
        if (-not [string]::Equals(
                [IO.Path]::GetFullPath([string]$pair[0]).TrimEnd('\'),
                [IO.Path]::GetFullPath([string]$pair[1]).TrimEnd('\'),
                [StringComparison]::OrdinalIgnoreCase)) {
            throw 'A protected fixed root no longer matches its system location.'
        }
    }

    $expectedAiClientImagePath = if (
        [string]::Equals(
            [string]$state.PlatformKind,
            'ServerCore',
            [StringComparison]::Ordinal)) {
        Join-Path $CoreRoot 'ai\Cherrug.SerialMonitor.AI.exe'
    }
    else {
        Join-Path $AppRoot 'ai\Cherrug.SerialMonitor.AI.exe'
    }
    $authorizedClientImagePath = $expectedAiClientImagePath
    if ($null -ne $state.UserService -and
        $null -ne $state.UserService.PSObject.Properties[
            'AuthorizedClientImagePath']) {
        $authorizedClientImagePath = ConvertTo-CherrugCanonicalLocalPath `
            -Path ([string]$state.UserService.AuthorizedClientImagePath) `
            -Role AuthorizedClientImagePath
    }
    if (-not [string]::Equals(
            $authorizedClientImagePath,
            $expectedAiClientImagePath,
            [StringComparison]::OrdinalIgnoreCase)) {
        throw 'The authorized AI client path does not match the protected platform layout.'
    }

    $expectedServiceExecutable = Join-Path $CoreRoot `
        'service\CherrugMonitor.Service.exe'
    if ($null -eq $state.UserService -or
        -not [string]::Equals(
            [string]$state.UserService.Name,
            $userServiceName,
            [StringComparison]::Ordinal) -or
        -not (Test-CherrugMonitorServiceImagePath `
            -ImagePath ([string]$state.UserService.ImagePath) `
            -ExpectedExecutable $expectedServiceExecutable)) {
        throw 'The protected user-service ownership record is invalid.'
    }
    $installedUserService = Get-CimInstance `
        -ClassName Win32_Service `
        -Filter "Name='$userServiceName'" `
        -ErrorAction SilentlyContinue
    if ($null -ne $installedUserService -and
        -not (Test-CherrugMonitorServiceImagePath `
            -ImagePath ([string]$installedUserService.PathName) `
            -ExpectedExecutable $expectedServiceExecutable)) {
        throw 'The installed user service no longer belongs to this installation.'
    }
    $installedKernelService = Get-CimInstance `
        -ClassName Win32_SystemDriver `
        -Filter "Name='$kernelServiceName'" `
        -ErrorAction SilentlyContinue
    $expectedKernelImage = [string]$state.KernelService.ImagePath
    if ($null -ne $installedKernelService -and
        -not (Test-CherrugMonitorServiceImagePath `
            -ImagePath ([string]$installedKernelService.PathName) `
            -ExpectedExecutable $expectedKernelImage)) {
        throw 'The installed kernel service no longer belongs to this installation.'
    }

    $driverPackage = Get-CherrugDriverPackageRecord `
        -PublishedName ([string]$state.Driver.PublishedName)
    if ([bool]$state.Driver.Added -and $null -ne $driverPackage) {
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
                -ExpectedPublishedName ([string]$state.Driver.PublishedName) `
                -ExpectedOriginalFileName ([string]$state.Driver.OriginalFileName) `
                -ExpectedInfSha256 ([string]$state.Driver.InfSha256))) {
            throw 'The installed Driver Store package no longer matches protected ownership state.'
        }
    }

    $stateHash = (Get-FileHash -LiteralPath $statePath -Algorithm SHA256).Hash.ToLowerInvariant()
    $helperPath = Join-Path $InstallerRoot 'bin\Cherrug.UninstallHelper.exe'
    if (-not (Test-Path -LiteralPath $helperPath -PathType Leaf)) {
        throw 'The protected native uninstall helper is missing.'
    }
    $rebootRequired = $false
    $pendingAuthorityIds = [Collections.Generic.HashSet[string]]::new(
        [StringComparer]::Ordinal)

    if (-not $Resume) {
        Stop-CherrugOwnedProcesses -ExpectedImagePaths @(
            (Join-Path $AppRoot 'app\Cherrug.SerialMonitor.exe'),
            $authorizedClientImagePath)

        $service = Get-Service -Name $userServiceName -ErrorAction SilentlyContinue
        if ($null -ne $service -and $service.Status -ne 'Stopped') {
            Stop-Service -Name $userServiceName -Force -ErrorAction Stop
            $service.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(30))
        }

        $filtersBefore = (Get-CherrugUpperFiltersSnapshot).Values
        $filtersAfter = [string[]](Get-CherrugUpperFiltersAfterUninstall `
                -Values $filtersBefore `
                -Entry $filterName)
        Set-CherrugUpperFilters -Values $filtersAfter
        if (-not (Test-CherrugUpperFiltersRemoval `
                -Before $filtersBefore `
                -After (Get-CherrugUpperFiltersSnapshot).Values `
                -Entry $filterName)) {
            throw 'UpperFilters verification failed after exact filter removal.'
        }

        if ($null -ne (Get-Service -Name $userServiceName -ErrorAction SilentlyContinue)) {
            Invoke-CherrugCheckedNativeCommand `
                -FilePath (Join-Path $env:SystemRoot 'System32\sc.exe') `
                -ArgumentList @('delete', $userServiceName) `
                -SuccessExitCodes @(0, 1060, 1072) | Out-Null
        }
        if ([bool]$state.Driver.Added -and $null -ne $driverPackage) {
            $driverResult = Invoke-CherrugCheckedNativeCommand `
                -FilePath (Join-Path $env:SystemRoot 'System32\pnputil.exe') `
                -ArgumentList @(
                    '/delete-driver',
                    [string]$state.Driver.PublishedName,
                    '/uninstall',
                    '/force') `
                -SuccessExitCodes @(0, 3010) `
                -RebootExitCodes @(3010)
            if ($driverResult.Status -eq 'PendingReboot') {
                $rebootRequired = $true
                [void]$pendingAuthorityIds.Add('driver-package')
            }
        }
        if ($null -ne (Get-Service -Name $kernelServiceName -ErrorAction SilentlyContinue)) {
            Invoke-CherrugCheckedNativeCommand `
                -FilePath (Join-Path $env:SystemRoot 'System32\sc.exe') `
                -ArgumentList @('delete', $kernelServiceName) `
                -SuccessExitCodes @(0, 1060, 1072) | Out-Null
        }

        Remove-CherrugOwnedCertificate `
            -StorePath Cert:\LocalMachine\Root `
            -Thumbprint ([string]$state.Certificate.Thumbprint) `
            -Added ([bool]$state.Certificate.RootAdded)
        Remove-CherrugOwnedCertificate `
            -StorePath Cert:\LocalMachine\TrustedPublisher `
            -Thumbprint ([string]$state.Certificate.Thumbprint) `
            -Added ([bool]$state.Certificate.PublisherAdded)

        if ($null -ne $state.PSObject.Properties[
                'TestSigningChangedByInstaller'] -and
            [bool]$state.TestSigningChangedByInstaller) {
            Invoke-CherrugCheckedNativeCommand `
                -FilePath (Join-Path $env:SystemRoot 'System32\bcdedit.exe') `
                -ArgumentList @('/set', 'testsigning', 'off') `
                -SuccessExitCodes @(0) | Out-Null
            $rebootRequired = $true
        }

        if ($null -ne $state.Shortcut) {
            $shortcutPlan = Get-CherrugStartMenuShortcutPlan -InstallRoot $AppRoot
            if (Test-CherrugStartMenuShortcutOwnership `
                    -Record $state.Shortcut `
                    -Plan $shortcutPlan) {
                Remove-CherrugStartMenuShortcut `
                    -Record $state.Shortcut `
                    -Plan $shortcutPlan | Out-Null
            }
        }

        $ownedApp = if (Test-Path -LiteralPath $AppRoot -PathType Container) {
            $AppRoot
        }
        else { $null }
        $ownedAi = if (Test-Path -LiteralPath $AiStateRoot -PathType Container) {
            $AiStateRoot
        }
        else { $null }
        if ($null -ne $ownedApp -or $null -ne $ownedAi) {
            Write-CherrugProtectedWorkManifest `
                -HelperPath $helperPath `
                -OwnershipSha256 $stateHash `
                -OwnedAppRoot $ownedApp `
                -OwnedAiRoot $ownedAi
        }
    }

    if (Test-Path -LiteralPath $workPath -PathType Leaf) {
        $resultDirectory = Join-Path $InstallerRoot 'state\results'
        if (-not (Test-Path -LiteralPath $resultDirectory -PathType Container)) {
            New-Item -ItemType Directory -Path $resultDirectory -Force | Out-Null
        }
        Set-CherrugProtectedStateAcl -Path $resultDirectory
        $helperResultPath = Join-Path $resultDirectory (
            $normalizedInstallId + '.completion.v1.json')
        $helperResult = Invoke-CherrugCheckedNativeCommand `
            -FilePath $helperPath `
            -ArgumentList @(
                'verify-delete',
                '--manifest', $workPath,
                '--install-id', $normalizedInstallId,
                '--result', $helperResultPath) `
            -SuccessExitCodes @(0, 3010) `
            -RebootExitCodes @(3010)
        if ($helperResult.Status -eq 'PendingReboot') {
            $rebootRequired = $true
            [void]$pendingAuthorityIds.Add('app-root')
            [void]$pendingAuthorityIds.Add('ai-root')
        }
    }

    $aiParentCleanup = Invoke-CherrugEmptyDirectoryCleanup `
        -Path $AiStateParent `
        -TrustValidator {
            param($path)
            [void](Assert-CherrugMonitorNoReparsePoint -Path $path)
            Assert-CherrugMonitorTrustedDirectory `
                -Path $path `
                -AdditionalTrustedSids @($authorizedUserSid)
        }
    if ($aiParentCleanup -eq 'PendingReboot') {
        $rebootRequired = $true
        [void]$pendingAuthorityIds.Add('ai-parent')
    }

    if (-not (Remove-CherrugProtectedTree -Path $CoreRoot)) {
        $rebootRequired = $true
        [void]$pendingAuthorityIds.Add('core-root')
    }
    if (-not (Remove-CherrugProtectedTree -Path $DataRoot)) {
        $rebootRequired = $true
        [void]$pendingAuthorityIds.Add('data-root')
    }
    if (-not (Remove-CherrugProtectedTree -Path (Join-Path $InstallerRoot `
                'state\migration-backup'))) {
        $rebootRequired = $true
        [void]$pendingAuthorityIds.Add('installer-non-authority')
    }
    $migrationAttemptPath = Join-Path $InstallerRoot `
        'state\migration-attempt.v1.json'
    if (Test-Path -LiteralPath $migrationAttemptPath -PathType Leaf) {
        Remove-Item -LiteralPath $migrationAttemptPath -Force -ErrorAction Stop
    }

    $observation = Get-CherrugResidualObservation -State $state
    if ($observation.UserServicePresent) {
        [void]$pendingAuthorityIds.Add('user-service')
        [void]$pendingAuthorityIds.Add('control-pipe')
        [void]$pendingAuthorityIds.Add('ai-pipe')
    }
    if ($observation.KernelServicePresent) {
        [void]$pendingAuthorityIds.Add('kernel-service')
    }
    $firstAssessment = Get-CherrugResidualAssessment `
        -Observation $observation `
        -AllowedPendingObjectIds @()
    $currentPendingAuthorityIds = [string[]]@(
        $firstAssessment.ResidualObjectIds | Where-Object {
            $pendingAuthorityIds.Contains([string]$_)
        })
    $assessment = if (
        @($firstAssessment.ResidualObjectIds).Count -eq 0 -and
        $rebootRequired) {
        [pscustomobject][ordered]@{
            Status = 'PendingReboot'
            ResidualObjectIds = [string[]]@()
            PendingObjectIds = [string[]]@()
        }
    }
    else {
        Get-CherrugResidualAssessment `
            -Observation $observation `
            -AllowedPendingObjectIds $currentPendingAuthorityIds
    }

    switch ([string]$assessment.Status) {
        'Completed' {
            Write-CherrugUninstallResult `
                -Status Completed `
                -Message 'Product components and data were removed; setup will remove its final authority files.' `
                -ResidualObjectIds @() `
                -FailureType $null
            exit 0
        }
        'PendingReboot' {
                Write-CherrugUninstallResult `
                    -Status PendingReboot `
                    -Message 'A verified cleanup transition requires restart; cleanup will resume after restart.' `
                -ResidualObjectIds ([string[]]$assessment.ResidualObjectIds) `
                -FailureType $null
            exit 3010
        }
        default {
            throw ('Uninstall residual verification failed: ' +
                ([string[]]$assessment.ResidualObjectIds -join ', '))
        }
    }
}
catch {
    $failure = $_
    try {
        Write-CherrugUninstallResult `
            -Status Failed `
            -Message $failure.Exception.Message `
            -ResidualObjectIds @() `
            -FailureType $failure.Exception.GetType().FullName
    }
    catch {
        Write-Error "Uninstall failed and its result file could not be written: $($_.Exception.Message)"
    }
    Write-Error $failure
    exit 1
}
