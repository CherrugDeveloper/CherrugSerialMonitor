$ErrorActionPreference = 'Stop'

$moduleRepoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$repoRoot = $moduleRepoRoot
$buildScriptPath = Join-Path $repoRoot 'scripts/Build-All.ps1'
$innoPath = Join-Path $repoRoot 'installer/CherrugSerialMonitor.iss'
$licensePath = Join-Path $repoRoot 'installer/TEST_CERTIFICATE_AGREEMENT.zh-CN.txt'
$buildPath = Join-Path $repoRoot 'scripts/Build-Installer.ps1'
$resolverPath = Join-Path $repoRoot 'scripts/CherrugMonitor.InstallHelpers.psm1'
$chineseLanguagePath = Join-Path $repoRoot 'installer/third-party/ChineseSimplified.isl'
$chineseLanguageLicensePath = Join-Path $repoRoot 'installer/third-party/Inno-Setup-Chinese-Simplified-Translation.LICENSE.txt'
$guardPath = Join-Path $repoRoot 'scripts/Test-BilingualDocs.ps1'
$workflowPath = Join-Path $repoRoot '.github/workflows/brand-guard.yml'
$signingPath = Join-Path $repoRoot 'scripts/Test-SignDriver.ps1'
$driverInfPath = Join-Path $repoRoot 'src/CommMonitor.Driver/CommMonitor.Driver.inx'
$serviceProgramPath = Join-Path $repoRoot 'src/CommMonitor.Service/Program.cs'
$serviceProjectPath = Join-Path $repoRoot 'src/CommMonitor.Service/CommMonitor.Service.csproj'
$coreProjectPath = Join-Path $repoRoot 'src/CommMonitor.Core/CommMonitor.Core.csproj'
$appProjectPath = Join-Path $repoRoot 'src/CommMonitor.App/CommMonitor.App.csproj'
$aiProjectPath = Join-Path $repoRoot 'src/CommMonitor.SerialMonitor.AI/CommMonitor.SerialMonitor.AI.csproj'
$helperProjectPath = Join-Path $repoRoot 'src/CommMonitor.UninstallHelper/CommMonitor.UninstallHelper.csproj'
$publicProductName = 'Cherrug' + (-join @(
            [char]0x4E32,
            [char]0x53E3,
            [char]0x76D1,
            [char]0x63A7))
$serviceProductName = $publicProductName + (-join @(
            [char]0x670D,
            [char]0x52A1))
$serviceDescription = $publicProductName + (-join @(
            [char]0x540E,
            [char]0x53F0,
            [char]0x670D,
            [char]0x52A1))
$coreTitle = $publicProductName + (-join @(
            [char]0x6838,
            [char]0x5FC3,
            [char]0x7EC4,
            [char]0x4EF6))
$aiTitle = $publicProductName + ' AI ' + (-join @(
            [char]0x63A5,
            [char]0x53E3))
$helperTitle = $publicProductName + (-join @(
            [char]0x5378,
            [char]0x8F7D,
            [char]0x7EC4,
            [char]0x4EF6))

function ConvertFrom-TestCodePoints {
    param([Parameter(Mandatory)][int[]] $CodePoints)

    return -join @($CodePoints | ForEach-Object { [char]$_ })
}

function Get-RequiredUtf8Content {
    param([Parameter(Mandatory)][string] $Path)
    $exists = Test-Path -LiteralPath $Path -PathType Leaf
    if (-not $exists) {
        throw "Required UTF-8 document was not found: $Path"
    }
    return [IO.File]::ReadAllText($Path, [Text.UTF8Encoding]::new($false, $true))
}

function Get-RepositoryDocumentText {
    param([Parameter(Mandatory)][string] $RelativePath)

    return [IO.File]::ReadAllText((Join-Path $repoRoot $RelativePath))
}

function Get-RepositoryDocumentLines {
    param([Parameter(Mandatory)][string] $RelativePath)

    $fullPath = Join-Path $repoRoot $RelativePath
    if (-not (Test-Path -LiteralPath $fullPath -PathType Leaf)) {
        throw "Required repository document was not found: $fullPath"
    }
    return @([IO.File]::ReadAllLines($fullPath))
}

function Test-GitIgnored {
    param(
        [Parameter(Mandatory = $true)]
        [string] $RelativePath
    )

    & git -C $repoRoot check-ignore --quiet --no-index -- $RelativePath
    $exitCode = $LASTEXITCODE

    if ($exitCode -eq 0) {
        return $true
    }

    if ($exitCode -eq 1) {
        return $false
    }

    throw "git check-ignore failed for '$RelativePath' with exit code $exitCode."
}

function Get-ForbiddenBrandForTest {
    return 'Comm' + 'Monitor ' + (-join [char[]]@(0x4E32, 0x53E3, 0x76D1, 0x63A7, 0x7CBE, 0x7075))
}

$utf8NoBom = [Text.UTF8Encoding]::new($false, $true)

Export-ModuleMember -Function ConvertFrom-TestCodePoints, Get-RequiredUtf8Content, Get-RepositoryDocumentText, Get-RepositoryDocumentLines, Test-GitIgnored, Get-ForbiddenBrandForTest `
    -Variable repoRoot, buildScriptPath, innoPath, licensePath, buildPath, resolverPath, chineseLanguagePath, chineseLanguageLicensePath, guardPath, workflowPath, signingPath, driverInfPath, serviceProgramPath, serviceProjectPath, coreProjectPath, appProjectPath, aiProjectPath, helperProjectPath, publicProductName, serviceProductName, serviceDescription, coreTitle, aiTitle, helperTitle, utf8NoBom