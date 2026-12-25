# TestEnvironment.psm1
$script:repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$script:modulePath = Join-Path $script:repoRoot 'scripts/Cherrug.Platform.psm1'
$script:signingPath = Join-Path $script:repoRoot 'scripts/signer.ps1'
$script:driverInfPath = Join-Path $script:repoRoot 'installer/CherrugSerialMonitor.iss'
$script:serviceProgramPath = Join-Path $script:repoRoot 'src/CherrugMonitor.Service/Program.cs'
$script:serviceProjectPath = Join-Path $script:repoRoot 'src/CherrugMonitor.Service/CherrugMonitor.Service.csproj'
$script:coreProjectPath = Join-Path $script:repoRoot 'src/CherrugMonitor.Core/CherrugMonitor.Core.csproj'
$script:appProjectPath = Join-Path $script:repoRoot 'src/CherrugMonitor.App/CherrugMonitor.App.csproj'
$script:aiProjectPath = Join-Path $script:repoRoot 'src/CherrugMonitor.SerialMonitor.AI/CherrugMonitor.SerialMonitor.AI.csproj'
$script:helperProjectPath = Join-Path $script:repoRoot 'src/CherrugMonitor.UninstallHelper/CherrugMonitor.UninstallHelper.csproj'
$script:utf8NoBom = [Text.UTF8Encoding]::new($false, $true)

Export-ModuleMember -Variable repoRoot, modulePath, signingPath, driverInfPath, serviceProgramPath, serviceProjectPath, coreProjectPath, appProjectPath, aiProjectPath, helperProjectPath, utf8NoBom
