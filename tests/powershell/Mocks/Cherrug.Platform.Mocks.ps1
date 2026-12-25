# Cherrug.Platform.Mocks.ps1
# Modulo di supporto per mocking delle API Windows-specific in Cherrug.Platform.psm1
# Permette l'esecuzione dei test su ambienti non-Windows (Linux/macOS)

Set-StrictMode -Version Latest

# Scriptblock mock per Get-ItemProperty su registry Windows
# Restituisce dati fittizi per simulare la lettura del registro
$Mock_Get-ItemProperty_WindowsRegistry = {
    param(
        [Parameter(Mandatory)][string] $LiteralPath,
        [string[]] $Name
    )

    # Mock di risposta per le chiavi di registro Windows comuni
    switch ($LiteralPath) {
        'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion' {
            return [pscustomobject]@{
                PsProvider         = 'Registry'
                PSDrive            = 'HKLM'
                CurrentBuildNumber = '22631'
                InstallationType   = 'Client'
            }
        }
        'Registry::HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\ProductOptions' {
            return [pscustomobject]@{
                PsProvider = 'Registry'
                PSDrive    = 'SYSTEM'
                ProductType = 'WINNT'
            }
        }
        default {
            return $null
        }
    }
}

# Scriptblock mock per [Environment]::Is64BitOperatingSystem
$Mock_Environment_Is64Bit = {
    return $true
}

# Scriptblock mock per Environment.GetFolderPath
# Restituisce percorsi fittizi Windows
$Mock_Environment_GetFolderPath = {
    param(
        [System.Environment+SpecialFolder] $Folder
    )
    switch ($Folder) {
        [System.Environment+SpecialFolder]::CommonPrograms {
            return 'C:\ProgramData\Microsoft\Windows\Start Menu\Programs'
        }
        [System.Environment+SpecialFolder]::CommonApplicationData {
            return 'C:\ProgramData'
        }
        default {
            return "C:\Users\TestUser\AppData\Roaming"
        }
    }
}

# Funzione per ottenere result mock di piattaforma Windows supportata (Client)
function New-MockWindowsPlatformResult {
    [CmdletBinding()]
    param(
        [string] $BuildNumber = '22631',
        [string] $InstallationType = 'Client',
        [int] $ProductType = 1
    )

    return [pscustomobject][ordered]@{
        Supported = $true
        PlatformKind = 'ClientDesktop'
        DisplayName = 'Windows 11'
        ProductType = $ProductType
        BuildNumber = [int]$BuildNumber
        InstallationType = $InstallationType
        Is64BitOperatingSystem = $true
        Components = @(
            'Driver',
            'Service',
            'AiInterface',
            'Documentation',
            'DesktopApp',
            'StartMenuShortcut'
        )
        ReasonCode = ''
    }
}

# Funzione per ottenere result mock di piattaforma Windows non supportata
function New-MockUnsupportedPlatformResult {
    [CmdletBinding()]
    param(
        [string] $ReasonCode = 'UnsupportedPlatform'
    )

    return [pscustomobject][ordered]@{
        Supported = $false
        PlatformKind = 'Unsupported'
        DisplayName = ''
        ProductType = 0
        BuildNumber = 0
        InstallationType = $null
        Is64BitOperatingSystem = $false
        Components = @()
        ReasonCode = $ReasonCode
    }
}

# Funzione per impostare i mock Pester
# Usa il modulo specificato come contesto (se fornito)
function Set-CherrugPlatformMocks {
    [CmdletBinding()]
    param(
        [string] $ModuleName = 'Cherrug.Platform'
    )

    # Mock di Get-ItemProperty per le operazioni di lettura del registro
    Mock `
        -CommandName Get-ItemProperty `
        -ModuleName $ModuleName `
        -MockWith $Mock_Get-ItemProperty_WindowsRegistry `
        -ParameterFilter {
            $LiteralPath -like 'Registry::*' -and
            $LiteralPath -match '(Windows NT|CurrentControlSet)'
        }

    # Mock per Environment.GetFolderPath
    Mock `
        -CommandName GetFolderPath `
        -ModuleName $ModuleName `
        -MockWith $Mock_Environment_GetFolderPath

    # Mock per il metodo statico [Environment]::Is64BitOperatingSystem
    # Nota: PowerShell non permette di mockare direttamente i membri statici di .NET
    # Quindi dobbiamo usare un approccio diverso
}

# Funzione per impostare mock specifici per Get-CherrugWindowsPlatform
# Questo è necessario perché la funzione usa scriptblock condivisi
function Set-CherrugWindowsPlatformMocks {
    [CmdletBinding()]
    param(
        [scriptblock] $CurrentVersionProbe = {
            Get-ItemProperty `
                -LiteralPath 'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion' `
                -Name CurrentBuildNumber, InstallationType `
                -ErrorAction Stop
        },
        [scriptblock] $ProductOptionsProbe = {
            Get-ItemProperty `
                -LiteralPath 'Registry::HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\ProductOptions' `
                -Name ProductType `
                -ErrorAction Stop
        },
        [scriptblock] $Is64BitProbe = {
            [Environment]::Is64BitOperatingSystem
        }
    )

    # Mock per la piattaforma Windows
    Mock `
        -CommandName Get-CherrugWindowsPlatform `
        -MockWith {
            # Su Linux, simula una piattaforma Windows 11 Client supportata
            # Questo permette ai test di procedere anche in ambienti non-Windows
            return New-MockWindowsPlatformResult `
                -BuildNumber '22631' `
                -InstallationType 'Client' `
                -ProductType 1
        }
}

# Funzione per resettare i mock
function Clear-CherrugPlatformMocks {
    [CmdletBinding()]
    param(
        [string] $ModuleName = 'Cherrug.Platform'
    )

    # Pulisci i mock
    if (Test-Path "script:CherrugPlatformMockState") {
        Remove-Variable -Name CherrugPlatformMockState -Scope Script -Force
    }
}

Export-ModuleMember -Function @(
    'New-MockWindowsPlatformResult',
    'New-MockUnsupportedPlatformResult',
    'Set-CherrugPlatformMocks',
    'Set-CherrugWindowsPlatformMocks',
    'Clear-CherrugPlatformMocks'
) -Variable @(
    'Mock_Get-ItemProperty_WindowsRegistry',
    'Mock_Environment_Is64Bit',
    'Mock_Environment_GetFolderPath'
)