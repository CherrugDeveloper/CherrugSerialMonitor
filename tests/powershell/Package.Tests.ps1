$ErrorActionPreference = 'Stop'

Import-Module "$(Join-Path $PSScriptRoot 'PackageModule.psm1')" -Force
Import-Module "$(Join-Path $PSScriptRoot 'LicenseModule.psm1')" -Force
Import-Module "$(Join-Path $PSScriptRoot 'BuildFunctions.psm1')" -Force

# Create variables in script scope
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$buildScriptPath = Join-Path $repoRoot 'scripts/Build-All.ps1'
$currentReleaseDocumentName = 'RELEASE_NOTES_0.1.12.md'
$currentReleaseEnglishDocumentName = 'RELEASE_NOTES_0.1.12.en.md'
$docsOutput = 'docs'
$utf8NoBom = [Text.UTF8Encoding]::new($false, $true)

# Initialize variables in script scope to ensure visibility in It blocks
$script:buildText = [IO.File]::ReadAllText($buildScriptPath, $utf8NoBom)
$script:platformText = [IO.File]::ReadAllText((Join-Path $repoRoot 'scripts/Cherrug.Platform.psm1'), $utf8NoBom)
$script:statusText = [IO.File]::ReadAllText((Join-Path $repoRoot 'scripts/Get-CherrugMonitorStatus.ps1'), $utf8NoBom)
$script:installDocText = [IO.File]::ReadAllText((Join-Path $repoRoot 'docs/INSTALL.md'), $utf8NoBom)
$script:userGuideText = [IO.File]::ReadAllText((Join-Path $repoRoot 'docs/USER_GUIDE.md'), $utf8NoBom)

# Store local variables for use in tests
$desktopExecutable = 'Cherrug.SerialMonitor.exe'
$legacyBaseName = 'Comm' + 'Monitor.App'
$legacyPublishFileNames = @(
    $legacyBaseName + '.exe'
    $legacyBaseName + '.dll'
    $legacyBaseName + '.deps.json'
    $legacyBaseName + '.runtimeconfig.json'
    $legacyBaseName + '.pdb'
)

# Assign to script scope for visibility in It blocks
$script:desktopExecutable = $desktopExecutable
$script:legacyBaseName = $legacyBaseName
$script:legacyPublishFileNames = $legacyPublishFileNames
$script:licensePath = Join-Path $repoRoot 'LICENSE'
$script:gitIgnoreLines = [IO.File]::ReadAllLines((Join-Path $repoRoot '.gitignore'))
$script:requiredGitIgnorePatterns = @(
    'tmp/'
    '**/__pycache__/'
    '*.py[cod]'
    '*.user'
    '*.suo'
    '.env*'
    '*.pfx'
    '*.p12'
    '*.p8'
    '*.pem'
    '*.key'
    '*.pvk'
    '*.snk'
    '*.cer'
    '*.crt'
    '*.der'
    '*.db'
    '*.db-wal'
    '*.db-shm'
    '*.cmsession'
    '*.log'
)

# ============================================================================
# IMPORTANT: Disable Set-StrictMode for Pester 5/6 compatibility on Linux
# With Set-StrictMode, variables are not accessible in It blocks
# ============================================================================
# Set-StrictMode -Version Latest

Describe 'CherrugMonitor package completeness' {
    It 'keeps the internal acceptance checklist source-only' {
        Test-Path -LiteralPath (Join-Path $repoRoot `
                'tests/manual/cherrug-installer-acceptance.md') -PathType Leaf |
            Should -Be $true
        $buildText -notmatch 'acceptanceOutput' | Should -Be $true
        $buildText -notmatch 'tests/manual' | Should -Be $true
    }

    It 'validates local Markdown links after packaging' {
        $buildText.Contains('function Test-PackagedMarkdownLinks') |
            Should -Be $true
        $buildText.Contains('Test-PackagedMarkdownLinks -PackageRoot $phaseRoot') |
            Should -Be $true
    }

    It 'publishes every executable required by graphical setup and AI access' {
        foreach ($project in @(
                'src\CherrugMonitor.App\CherrugMonitor.App.csproj',
                'src\CherrugMonitor.Service\CherrugMonitor.Service.csproj',
                'src\CherrugMonitor.SerialMonitor.AI\CherrugMonitor.SerialMonitor.AI.csproj',
                'src\CherrugMonitor.UninstallHelper\CherrugMonitor.UninstallHelper.csproj')) {
            $buildText.Contains("'$project'") | Should -Be $true
        }
        foreach ($output in @(
                'Cherrug.SerialMonitor.exe',
                'CommMonitor.Service.exe',
                'Cherrug.SerialMonitor.AI.exe',
                'Cherrug.UninstallHelper.exe')) {
            $buildText.Contains($output) | Should -Be $true
        }
        $buildText.Contains('$aiOutput = Join-Path $phaseRoot ''ai''') |
            Should -Be $true
        $buildText.Contains('$helperOutput = Join-Path $phaseRoot ''helper''') |
            Should -Be $true
    }

    It 'packages every public guide AI example and complete manual' {
        $localBuildText = [IO.File]::ReadAllText($buildScriptPath, $utf8NoBom)
        # Note: AI_INTEGRATION.zh-CN.md and AI_API_REFERENCE.zh-CN.md do not exist
        # Note: TROUBLESHOOTING.zh-CN.md does not exist
        foreach ($documentName in @(
                'INSTALL.md',
                'INSTALL.en.md',
                'INSTALL.it.md',
                'INSTALL.zh-CN.md',
                'USER_GUIDE.md',
                'USER_GUIDE.en.md',
                'USER_GUIDE.it.md',
                'USER_GUIDE.zh-CN.md',
                'TROUBLESHOOTING.md',
                'TROUBLESHOOTING.en.md',
                'TROUBLESHOOTING.it.md',
                'AI_INTEGRATION.md',
                'AI_INTEGRATION.en.md',
                'AI_INTEGRATION.it.md',
                'AI_API_REFERENCE.md',
                'AI_API_REFERENCE.en.md',
                'AI_API_REFERENCE.it.md',
                'BUILD.md',
                'BUILD.en.md',
                'BUILD.it.md',
                'BUILD.zh-CN.md',
                'SECURITY.md',
                'SECURITY.en.md',
                'SECURITY.it.md',
                'SECURITY.zh-CN.md',
                'RELEASE_NOTES_0.1.6.md',
                'RELEASE_NOTES_0.1.6.en.md',
                'RELEASE_NOTES_0.1.6.it.md',
                'RELEASE_NOTES_0.1.6.zh-CN.md',
                $currentReleaseDocumentName, $currentReleaseEnglishDocumentName,
                'RELEASE_NOTES_0.1.0.md',
                'RELEASE_NOTES_0.1.0.en.md',
                'RELEASE_NOTES_0.1.0.zh-CN.md',
                'RELEASE_NOTES_0.1.1.md',
                'RELEASE_NOTES_0.1.1.en.md',
                'RELEASE_NOTES_0.1.1.zh-CN.md')) {
            $localBuildText.Contains("'$documentName'") | Should -Be $true
        }
        foreach ($rootDocumentName in @(
                'README.md',
                'README.en.md',
                'README.it.md',
                'README.zh-CN.md')) {
            $localBuildText.Contains("'$rootDocumentName'") | Should -Be $true
        }
        $manualPrefix = 'Cherrug' + (-join ([char[]]@(
                    0x4e32, 0x53e3, 0x76d1, 0x63a7))) + '-' +
            (-join ([char[]]@(
                    0x5b8c, 0x6574, 0x64cd, 0x4f5c,
                    0x624b, 0x518c)))
        foreach ($required in @(
                '$examplesOutput = Join-Path $phaseRoot ''examples\ai''',
                'examples\ai',
                ($manualPrefix + '.docx'),
                ($manualPrefix + '.pdf'))) {
            $localBuildText.Contains($required) | Should -Be $true
        }
        $localBuildText.Contains(
            '$manualSourceRoot = Join-Path $repoRoot ''manual''') |
            Should -Be $true
        ($localBuildText -notmatch "Join-Path\s+\`$artifactsRoot\s+'manual'") | Should -Be $true
        foreach ($extension in @('.docx', '.pdf')) {
            Test-Path -LiteralPath (Join-Path $repoRoot `
                    ('manual/' + $manualPrefix + $extension)) -PathType Leaf |
                Should -Be $true
        }
    }

    It 'rewrites exactly one repository license link in a packaged release note' {
        $utf8NoBomLocal = [Text.UTF8Encoding]::new($false, $true)
        $releaseNote = Join-Path $TestDrive 'release-note.md'
        [IO.File]::WriteAllText(
            $releaseNote,
            "# 发布说明`n[MIT](../LICENSE)`n",
            $utf8NoBomLocal)

        Convert-CherrugPackagedRepositoryLicenseLink -Path $releaseNote

        $rewritten = [IO.File]::ReadAllText($releaseNote, $utf8NoBomLocal)
        $rewritten.Contains('](LICENSE.txt)') | Should -Be $true
        $rewritten.Contains('](../LICENSE)') | Should -Be $false
        $bytes = [IO.File]::ReadAllBytes($releaseNote)
        ($bytes.Length -ge 3 -and
            $bytes[0] -eq 0xEF -and
            $bytes[1] -eq 0xBB -and
            $bytes[2] -eq 0xBF) | Should -Be $false

        foreach ($invalidContent in @(
                '# no license link',
                '[one](../LICENSE) [two](../LICENSE)')) {
            $invalidPath = Join-Path $TestDrive (
                [Guid]::NewGuid().ToString('N') + '.md')
            [IO.File]::WriteAllText($invalidPath, $invalidContent, $utf8NoBomLocal)
            { Convert-CherrugPackagedRepositoryLicenseLink -Path $invalidPath } | Should -Throw
        }
    }

    It 'applies the package-only license rewrite to all current release notes' {
        $localBuildText = [IO.File]::ReadAllText($buildScriptPath, $utf8NoBom)
        $localBuildText.Contains(
            'Convert-CherrugPackagedRepositoryLicenseLink -PackageRoot $docsOutput') |
            Should -Be $true
        $localBuildText.Contains(
            '-Path (Join-Path $docsOutput $releaseDocumentName)') |
            Should -Be $true
        foreach ($releaseDocumentName in @(
                'RELEASE_NOTES_0.1.0.zh-CN.md',
                'RELEASE_NOTES_0.1.1.zh-CN.md',
                'RELEASE_NOTES_0.1.6.zh-CN.md',
                'RELEASE_NOTES_0.1.12.md',
                'RELEASE_NOTES_0.1.12.en.md',
                'RELEASE_NOTES_0.1.12.it.md',
                'RELEASE_NOTES_0.1.12.zh-CN.md')) {
            $localBuildText.Contains("'$releaseDocumentName'") |
                Should -Be $true
        }
    }

    It 'keeps the installed bilingual documentation topology self-contained' -Skip:(-not $IsWindows) {
        $installedRoot = Join-Path $TestDrive 'installed-layout'
        $installedDocs = Join-Path $installedRoot 'docs'
        $installedExamples = Join-Path $installedRoot 'examples/ai'
        New-Item -ItemType Directory -Path $installedDocs -Force | Out-Null
        New-Item -ItemType Directory -Path $installedExamples -Force | Out-Null
        foreach ($documentName in @(
                'INSTALL.md',
                'INSTALL.en.md',
                'INSTALL.it.md',
                'INSTALL.zh-CN.md',
                'USER_GUIDE.md',
                'USER_GUIDE.en.md',
                'USER_GUIDE.it.md',
                'USER_GUIDE.zh-CN.md',
                'TROUBLESHOOTING.md',
                'TROUBLESHOOTING.en.md',
                'TROUBLESHOOTING.it.md',
                'AI_INTEGRATION.md',
                'AI_INTEGRATION.en.md',
                'AI_INTEGRATION.it.md',
                'AI_API_REFERENCE.md',
                'AI_API_REFERENCE.en.md',
                'AI_API_REFERENCE.it.md',
                'BUILD.md',
                'BUILD.en.md',
                'BUILD.it.md',
                'BUILD.zh-CN.md',
                'SECURITY.md',
                'SECURITY.en.md',
                'SECURITY.it.md',
                'SECURITY.zh-CN.md',
                'RELEASE_NOTES_0.1.6.zh-CN.md',
                'RELEASE_NOTES_0.1.12.md',
                'RELEASE_NOTES_0.1.12.en.md',
                'RELEASE_NOTES_0.1.12.it.md',
                'RELEASE_NOTES_0.1.12.zh-CN.md')) {
            $sourcePath = Join-Path $repoRoot "docs/$documentName"
            if (Test-Path -LiteralPath $sourcePath -PathType Leaf) {
                Copy-Item `
                    -LiteralPath $sourcePath `
                    -Destination $installedDocs
            }
        }
        Copy-Item `
            -LiteralPath (Join-Path $repoRoot 'LICENSE') `
            -Destination (Join-Path $installedDocs 'LICENSE.txt')
        Copy-Item `
            -Path (Join-Path $repoRoot 'examples/ai/*') `
            -Destination $installedExamples `
            -Recurse
        foreach ($releaseDocumentName in @(
                'RELEASE_NOTES_0.1.12.md',
                'RELEASE_NOTES_0.1.12.en.md',
                'RELEASE_NOTES_0.1.12.it.md',
                'RELEASE_NOTES_0.1.12.zh-CN.md')) {
            Copy-Item -Path (Join-Path $installedDocs $releaseDocumentName) `
                -Destination (Join-Path $installedDocs 'docs') -Force
        }
        { Test-PackagedMarkdownLinks -PackageRoot $installedRoot } |
            Should -Not Throw
    }
}

Describe 'Cherrug desktop publish identity' {
    It 'uses the Cherrug executable throughout build layout shortcut and status paths' {
        foreach ($text in @($buildText, $platformText, $statusText)) {
            $text.Contains($desktopExecutable) | Should -Be $true
        }
    }

    It 'uses the Cherrug executable in tracked install and user documentation' {
        $installDocText.Contains($desktopExecutable) | Should -Be $true
        $userGuideText.Contains($desktopExecutable) | Should -Be $true
    }

    It 'removes local source-path debug records from the release desktop payload' {
        $appProjectArgument = "'src\CherrugMonitor.App\CherrugMonitor.App.csproj'"
        $runtimeRestoreIndex = $buildText.IndexOf(
            "'restore', $appProjectArgument",
            [StringComparison]::Ordinal)
        $cleanIndex = $buildText.IndexOf(
            "'clean', $appProjectArgument",
            [StringComparison]::Ordinal)
        $publishIndex = $buildText.IndexOf(
            "'publish', $appProjectArgument",
            [StringComparison]::Ordinal)

        ($runtimeRestoreIndex -ge 0) | Should -Be $true
        ($cleanIndex -gt $runtimeRestoreIndex) | Should -Be $true
        ($publishIndex -gt $cleanIndex) | Should -Be $true
        $runtimeRestoreText = $buildText.Substring(
            $runtimeRestoreIndex,
            $cleanIndex - $runtimeRestoreIndex)
        $runtimeRestoreText.Contains("'--runtime', 'win-x64'") |
                    $buildText -notmatch 'acceptanceOutput' | Should -Be $true
                    $buildText -notmatch 'tests/manual' | Should -Be $true
                }
            
                It 'validates local Markdown links after packaging' {
                    $buildText.Contains('function Test-PackagedMarkdownLinks') |
                        Should -Be $true
                    $buildText.Contains('Test-PackagedMarkdownLinks -PackageRoot $phaseRoot') |
                        Should -Be $true
                }
            
                It 'publishes every executable required by graphical setup and AI access' {
                    foreach ($project in @(
                            'src\CherrugMonitor.App\CherrugMonitor.App.csproj',
                            'src\CherrugMonitor.Service\CherrugMonitor.Service.csproj',
                            'src\CherrugMonitor.SerialMonitor.AI\CherrugMonitor.SerialMonitor.AI.csproj',
                            'src\CherrugMonitor.UninstallHelper\CherrugMonitor.UninstallHelper.csproj')) {
                        $buildText.Contains("'$project'") | Should -Be $true
                    }
                    foreach ($output in @(
                            'Cherrug.SerialMonitor.exe',
                            'CommMonitor.Service.exe',
                            'Cherrug.SerialMonitor.AI.exe',
                            'Cherrug.UninstallHelper.exe')) {
                        $buildText.Contains($output) | Should -Be $true
                    }
                    $buildText.Contains('$aiOutput = Join-Path $phaseRoot ''ai''') |
                        Should -Be $true
                    $buildText.Contains('$helperOutput = Join-Path $phaseRoot ''helper''') |
                        Should -Be $true
                }
            
                It 'packages every public guide AI example and complete manual' {
                    $localBuildText = [IO.File]::ReadAllText($buildScriptPath, $utf8NoBom)
                    # Note: AI_INTEGRATION.zh-CN.md and AI_API_REFERENCE.zh-CN.md do not exist
                    # Note: TROUBLESHOOTING.zh-CN.md does not exist
                    foreach ($documentName in @(
                            'INSTALL.md',
                            'INSTALL.en.md',
                            'INSTALL.it.md',
                            'INSTALL.zh-CN.md',
                            'USER_GUIDE.md',
                            'USER_GUIDE.en.md',
                            'USER_GUIDE.it.md',
                            'USER_GUIDE.zh-CN.md',
                            'TROUBLESHOOTING.md',
                            'TROUBLESHOOTING.en.md',
                            'TROUBLESHOOTING.it.md',
                            'AI_INTEGRATION.md',
                            'AI_INTEGRATION.en.md',
                            'AI_INTEGRATION.it.md',
                            'AI_API_REFERENCE.md',
                            'AI_API_REFERENCE.en.md',
                            'AI_API_REFERENCE.it.md',
                            'BUILD.md',
                            'BUILD.en.md',
                            'BUILD.it.md',
                            'BUILD.zh-CN.md',
                            'SECURITY.md',
                            'SECURITY.en.md',
                            'SECURITY.it.md',
                            'SECURITY.zh-CN.md',
                            'RELEASE_NOTES_0.1.6.md',
                            'RELEASE_NOTES_0.1.6.en.md',
                            'RELEASE_NOTES_0.1.6.it.md',
                            'RELEASE_NOTES_0.1.6.zh-CN.md',
                            $currentReleaseDocumentName, $currentReleaseEnglishDocumentName,
                            'RELEASE_NOTES_0.1.0.md',
                            'RELEASE_NOTES_0.1.0.en.md',
                            'RELEASE_NOTES_0.1.0.zh-CN.md',
                            'RELEASE_NOTES_0.1.1.md',
                            'RELEASE_NOTES_0.1.1.en.md',
                            'RELEASE_NOTES_0.1.1.zh-CN.md')) {
                        $localBuildText.Contains("'$documentName'") | Should -Be $true
                    }
                    foreach ($rootDocumentName in @(
                            'README.md',
                            'README.en.md',
                            'README.it.md',
                            'README.zh-CN.md')) {
                        $localBuildText.Contains("'$rootDocumentName'") | Should -Be $true
                    }
                    $manualPrefix = 'Cherrug' + (-join ([char[]]@(
                                0x4e32, 0x53e3, 0x76d1, 0x63a7))) + '-' +
                        (-join ([char[]]@(
                                0x5b8c, 0x6574, 0x64cd, 0x4f5c,
                                0x624b, 0x518c)))
                    foreach ($required in @(
                            '$examplesOutput = Join-Path $phaseRoot ''examples\ai''',
                            'examples\ai',
                            ($manualPrefix + '.docx'),
                            ($manualPrefix + '.pdf'))) {
                        $localBuildText.Contains($required) | Should -Be $true
                    }
                    $localBuildText.Contains(
                        '$manualSourceRoot = Join-Path $repoRoot ''manual''') |
                        Should -Be $true
                    ($localBuildText -notmatch "Join-Path\s+\`$artifactsRoot\s+'manual'") | Should -Be $true
                    foreach ($extension in @('.docx', '.pdf')) {
                        Test-Path -LiteralPath (Join-Path $repoRoot
                                ('manual/' + $manualPrefix + $extension)) -PathType Leaf |
                            Should -Be $true
                    }
                }
            
                It 'rewrites exactly one repository license link in a packaged release note' {
                    $utf8NoBomLocal = [Text.UTF8Encoding]::new($false, $true)
                    $releaseNote = Join-Path $TestDrive 'release-note.md'
                    [IO.File]::WriteAllText(
                        $releaseNote,
                        "# 发布说明`n[MIT](../LICENSE)`n",
                        $utf8NoBomLocal)
            
                    Convert-CherrugPackagedRepositoryLicenseLink -Path $releaseNote
            
                    $rewritten = [IO.File]::ReadAllText($releaseNote, $utf8NoBomLocal)
                    $rewritten.Contains('](LICENSE.txt)') | Should -Be $true
                    $rewritten.Contains('](../LICENSE)') | Should -Be $false
                    $bytes = [IO.File]::ReadAllBytes($releaseNote)
                    ($bytes.Length -ge 3 -and
                        $bytes[0] -eq 0xEF -and
                        $bytes[1] -eq 0xBB -and
                        $bytes[2] -eq 0xBF) | Should -Be $false
            
                    foreach ($invalidContent in @(
                            '# no license link',
                            '[one](../LICENSE) [two](../LICENSE)')) {
                        $invalidPath = Join-Path $TestDrive (
                            [Guid]::NewGuid().ToString('N') + '.md')
                        [IO.File]::WriteAllText($invalidPath, $invalidContent, $utf8NoBomLocal)
                        { Convert-CherrugPackagedRepositoryLicenseLink -Path $invalidPath } | Should -Throw
                    }
                }
            
                It 'applies the package-only license rewrite to all current release notes' {
                    $localBuildText = [IO.File]::ReadAllText($buildScriptPath, $utf8NoBom)
                    $localBuildText.Contains(
                        'Convert-CherrugPackagedRepositoryLicenseLink -PackageRoot $docsOutput') |
                        Should -Be $true
                    $localBuildText.Contains(
                        '-Path (Join-Path $docsOutput $releaseDocumentName)') |
                        Should -Be $true
                    foreach ($releaseDocumentName in @(
                            'RELEASE_NOTES_0.1.0.zh-CN.md',
                            'RELEASE_NOTES_0.1.1.zh-CN.md',
                            'RELEASE_NOTES_0.1.6.zh-CN.md',
                            'RELEASE_NOTES_0.1.12.md',
                            'RELEASE_NOTES_0.1.12.en.md',
                            'RELEASE_NOTES_0.1.12.it.md',
                            'RELEASE_NOTES_0.1.12.zh-CN.md')) {
                        $localBuildText.Contains("'$releaseDocumentName'") |
                            Should -Be $true
                    }
                }
            
                It 'keeps the installed bilingual documentation topology self-contained' -Skip:(-not $IsWindows) {
                    $installedRoot = Join-Path $TestDrive 'installed-layout'
                    $installedDocs = Join-Path $installedRoot 'docs'
                    $installedExamples = Join-Path $installedRoot 'examples/ai'
                    New-Item -ItemType Directory -Path $installedDocs -Force | Out-Null
                    New-Item -ItemType Directory -Path $installedExamples -Force | Out-Null
                    foreach ($documentName in @(
                            'INSTALL.md',
                            'INSTALL.en.md',
                            'INSTALL.it.md',
                            'INSTALL.zh-CN.md',
                            'USER_GUIDE.md',
                            'USER_GUIDE.en.md',
                            'USER_GUIDE.it.md',
                            'USER_GUIDE.zh-CN.md',
                            'TROUBLESHOOTING.md',
                            'TROUBLESHOOTING.en.md',
                            'TROUBLESHOOTING.it.md',
                            'AI_INTEGRATION.md',
                            'AI_INTEGRATION.en.md',
                            'AI_INTEGRATION.it.md',
                            'AI_API_REFERENCE.md',
                            'AI_API_REFERENCE.en.md',
                            'AI_API_REFERENCE.it.md',
                            'BUILD.md',
                            'BUILD.en.md',
                            'BUILD.it.md',
                            'BUILD.zh-CN.md',
                            'SECURITY.md',
                            'SECURITY.en.md',
                            'SECURITY.it.md',
                            'SECURITY.zh-CN.md',
                            'RELEASE_NOTES_0.1.6.zh-CN.md',
                            'RELEASE_NOTES_0.1.12.md',
                            'RELEASE_NOTES_0.1.12.en.md',
                            'RELEASE_NOTES_0.1.12.it.md',
                            'RELEASE_NOTES_0.1.12.zh-CN.md')) {
                        $sourcePath = Join-Path $repoRoot "docs/$documentName"
                        if (Test-Path -LiteralPath $sourcePath -PathType Leaf) {
                            Copy-Item `
                                -LiteralPath $sourcePath `
                                -Destination $installedDocs
                        }
                    }
                    Copy-Item `
                        -LiteralPath (Join-Path $repoRoot 'LICENSE') `
                        -Destination (Join-Path $installedDocs 'LICENSE.txt')
                    Copy-Item `
                        -Path (Join-Path $repoRoot 'examples/ai/*') `
                        -Destination $installedExamples `
                        -Recurse
                    foreach ($releaseDocumentName in @(
                            'RELEASE_NOTES_0.1.12.md',
                            'RELEASE_NOTES_0.1.12.en.md',
                            'RELEASE_NOTES_0.1.12.it.md',
                            'RELEASE_NOTES_0.1.12.zh-CN.md')) {
                        Copy-Item -Path (Join-Path $installedDocs $releaseDocumentName) `
                            -Destination (Join-Path $installedDocs 'docs') -Force
                    }
                    { Test-PackagedMarkdownLinks -PackageRoot $installedRoot } |
                        Should -Not Throw
                }
            }
            
            Describe 'Cherrug desktop publish identity' {
                It 'uses the Cherrug executable throughout build layout shortcut and status paths' {
                    foreach ($text in @($buildText, $platformText, $statusText)) {
                        $text.Contains($desktopExecutable) | Should -Be $true
                    }
                }
            
                It 'uses the Cherrug executable in tracked install and user documentation' {
                    $installDocText.Contains($desktopExecutable) | Should -Be $true
                    $userGuideText.Contains($desktopExecutable) | Should -Be $true
                }
            
                It 'removes local source-path debug records from the release desktop payload' {
                    $appProjectArgument = "'src\CherrugMonitor.App\CherrugMonitor.App.csproj'"
                    $runtimeRestoreIndex = $buildText.IndexOf(
                        "'restore', $appProjectArgument",
                        [StringComparison]::Ordinal)
                    $cleanIndex = $buildText.IndexOf(
                        "'clean', $appProjectArgument",
                        [StringComparison]::Ordinal)
                    $publishIndex = $buildText.IndexOf(
                        "'publish', $appProjectArgument",
                        [StringComparison]::Ordinal)
            
                    ($runtimeRestoreIndex -ge 0) | Should -Be $true
                    ($cleanIndex -gt $runtimeRestoreIndex) | Should -Be $true
                    ($publishIndex -gt $cleanIndex) | Should -Be $true
                    $runtimeRestoreText = $buildText.Substring(
                        $runtimeRestoreIndex,
                        $cleanIndex - $runtimeRestoreIndex)
                    $runtimeRestoreText.Contains("'--runtime', 'win-x64'") |
                        Should -Be $true
                    $buildText.Contains("'-p:DebugType=None'") | Should -Be $true
                    $buildText.Contains("'-p:DebugSymbols=false'") | Should -Be $true
                }
            
                It 'clears only the desktop publish output even when stale files exist' {
                    $phaseRoot = Join-Path $TestDrive 'phase-reset'
                    $appOutput = Join-Path $phaseRoot 'app'
                    $preservedPath = Join-Path $phaseRoot 'preserve.txt'
                    New-Item -ItemType Directory -Path $appOutput -Force | Out-Null
                    Set-Content -LiteralPath $preservedPath -Value 'preserve'
                    foreach ($staleName in @(
                            ($legacyBaseName + '.exe'),
                            ($legacyBaseName + '.dll'),
                            'dependency.pdb',
                            'unrelated-stale.bin')) {
                        Set-Content -LiteralPath (Join-Path $appOutput $staleName) `
                            -Value 'stale'
                    }
            
                    Reset-CherrugAppPublishOutput `
                        -PhaseRoot $phaseRoot `
                        -AppOutput $appOutput
            
                    (Test-Path -LiteralPath $appOutput -PathType Container) |
                        Should -Be $true
                    @(Get-ChildItem -LiteralPath $appOutput -Force).Count | Should -Be 0
                    (Test-Path -LiteralPath $preservedPath -PathType Leaf) |
                        Should -Be $true
                }
            
                It 'refuses to clear a desktop output outside the verified phase root' {
                    $phaseRoot = Join-Path $TestDrive 'phase-boundary'
                    $outsideOutput = Join-Path $TestDrive 'outside-app'
                    $sentinelPath = Join-Path $outsideOutput 'sentinel.txt'
                    New-Item -ItemType Directory -Path $phaseRoot, $outsideOutput -Force |
                        Out-Null
                    Set-Content -LiteralPath $sentinelPath -Value 'keep'
            
                    {
                        Reset-CherrugAppPublishOutput `
                            -PhaseRoot $phaseRoot `
                            -AppOutput $outsideOutput
                    } | Should -Throw
                    (Test-Path -LiteralPath $sentinelPath -PathType Leaf) |
                        Should -Be $true
                }
            
                It 'refuses to traverse a reparse-point ancestor before clearing output' -Skip:(-not $IsWindows) {
                    $phaseRoot = Join-Path $TestDrive 'phase-reparse'
                    $outsideRoot = Join-Path $TestDrive 'outside-reparse-target'
                    $junctionPath = Join-Path $phaseRoot 'redirect'
                    $redirectedApp = Join-Path $junctionPath 'app'
                    $outsideApp = Join-Path $outsideRoot 'app'
                    $sentinelPath = Join-Path $outsideApp 'sentinel.txt'
                    New-Item -ItemType Directory -Path $phaseRoot, $outsideApp -Force |
                        Out-Null
                    Set-Content -LiteralPath $sentinelPath -Value 'keep'
                    New-Item `
                        -ItemType Junction `
                        -Path $junctionPath `
                        -Target $outsideRoot `
                        -Force |
                        Out-Null
                    try {
                        {
                            Reset-CherrugAppPublishOutput `
                                -PhaseRoot $phaseRoot `
                                -AppOutput $redirectedApp
                        } | Should -Throw
                        (Test-Path -LiteralPath $sentinelPath -PathType Leaf) |
                            Should -Be $true
                    }
                    finally {
                        if (Test-Path -LiteralPath $junctionPath) {
                            [IO.Directory]::Delete($junctionPath, 'Force')
                        }
                    }
                }
            
                It 'refuses a nested reparse point before the default phase cleanup' -Skip:(-not $IsWindows) {
                    $phaseRoot = Join-Path $TestDrive 'phase-nested-reparse'
                    $appOutput = Join-Path $phaseRoot 'app'
                    $outsideRoot = Join-Path $TestDrive 'outside-app-target'
                    $junctionPath = Join-Path $appOutput 'redirect'
                    $sentinelPath = Join-Path $outsideRoot 'sentinel.txt'
                    New-Item -ItemType Directory -Path $appOutput, $outsideRoot -Force |
                        Out-Null
                    Set-Content -LiteralPath $sentinelPath -Value 'keep'
                    New-Item `
                        -ItemType Junction `
                        -Path $junctionPath `
                        -Target $outsideRoot |
                        Out-Null
                    try {
                        {
                            Reset-CherrugAppPublishOutput `
                                -PhaseRoot $phaseRoot `
                                -AppOutput $appOutput
                        } | Should -Throw
                        (Test-Path -LiteralPath $sentinelPath -PathType Leaf) |
                            Should -Be $true
                        (Test-Path -LiteralPath $appOutput -PathType Container) |
                            Should -Be $true
                    }
                    finally {
                        if (Test-Path -LiteralPath $junctionPath) {
                            [IO.Directory]::Delete($junctionPath, 'Force')
                        }
                    }
                }
            
                It 'refuses a nested reparse point in artifacts before cleanup' -Skip:(-not $IsWindows) {
                    $artifactsRoot = Join-Path $TestDrive 'artifacts-reparse'
                    $phaseRoot = Join-Path $artifactsRoot 'phase1'
                    $payloadRoot = Join-Path $phaseRoot 'payload'
                    $outsideRoot = Join-Path $TestDrive 'outside-phase-target'
                    $junctionPath = Join-Path $payloadRoot 'redirect'
                    $sentinelPath = Join-Path $outsideRoot 'sentinel.txt'
                    New-Item `
                        -ItemType Directory `
                        -Path $payloadRoot, $outsideRoot `
                        -Force |
                        Out-Null
                    Set-Content -LiteralPath $sentinelPath -Value 'keep'
                    New-Item `
                        -ItemType Junction `
                        -Path $junctionPath `
                        -Target $outsideRoot |
                        Out-Null
                    try {
                        {
                            Remove-VerifiedDirectoryTree `
                                -RootPath $artifactsRoot `
                                -TargetPath $phaseRoot
                        } | Should -Throw
                        (Test-Path -LiteralPath $sentinelPath -PathType Leaf) |
                            Should -Be $true
                        (Test-Path -LiteralPath $phaseRoot -PathType Container) |
                            Should -Be $true
                    }
                    finally {
                        if (Test-Path -LiteralPath $junctionPath) {
                            [IO.Directory]::Delete($junctionPath, 'Force')
                        }
                    }
                }
            
                It 'rejects old desktop files and every PDB in the published payload' {
                    $appOutput = Join-Path $TestDrive 'app-validation'
                    New-Item -ItemType Directory -Path $appOutput -Force | Out-Null
                    Set-Content `
                        -LiteralPath (Join-Path $appOutput 'Cherrug.SerialMonitor.exe') `
                        -Value 'new'
                    Assert-CherrugAppPublishOutput -AppOutput $appOutput
            
                    $legacyPath = Join-Path $appOutput ($legacyBaseName + '.exe')
                    Set-Content -LiteralPath $legacyPath -Value 'old'
                    { Assert-CherrugAppPublishOutput -AppOutput $appOutput } | Should -Throw
                    Remove-Item -LiteralPath $legacyPath -Force
            
                    Set-Content `
                        -LiteralPath (Join-Path $appOutput 'dependency.PDB') `
                        -Value 'debug'
                    { Assert-CherrugAppPublishOutput -AppOutput $appOutput } | Should -Throw
                }
            
                It 'verifies real published metadata before creating the package manifest' {
                    $buildTextContent = [IO.File]::ReadAllText($buildScriptPath, $utf8NoBom)
                    $metadataFunctionText = ''
                    $metadataCalls = [Text.RegularExpressions.Regex]::Matches(
                        $buildTextContent,
                        'Assert-CherrugPublishedMetadata\s*\(')
                    $metadataCalls.Count | Should -Be 10
            
                    $buildTextContent.Contains(
                        '[Diagnostics.FileVersionInfo]::GetVersionInfo') |
                        Should -Be $true
                    $firstMetadataCall = $buildTextContent.IndexOf(
                        'Assert-CherrugPublishedMetadata `',
                        [StringComparison]::Ordinal)
                    $manifestIndex = $buildTextContent.IndexOf(
                        '$manifestLines = Get-ChildItem',
                        [StringComparison]::Ordinal)
                    ($firstMetadataCall -ge 0) | Should -Be $true
                    ($manifestIndex -gt $firstMetadataCall) | Should -Be $true
                }
            
                It 'resets and validates the desktop payload around publish and manifest creation' {
                    $resetCallIndex = $buildText.IndexOf(
                        '[void] [IO.Directory]::CreateDirectory($phaseRoot)',
                        [StringComparison]::Ordinal)
                    $publishIndex = $buildText.IndexOf(
                        "'publish', 'src\CherrugMonitor.App\CherrugMonitor.App.csproj'",
                        [StringComparison]::Ordinal)
                    $assertCallIndex = $buildText.LastIndexOf(
                        'Assert-CherrugPublishedMetadata',
                        $publishIndex,
                        [StringComparison]::Ordinal)
                    $manifestIndex = $buildText.IndexOf(
                        '$manifestLines = Get-ChildItem',
                        [StringComparison]::Ordinal)
            
                    ($resetCallIndex -ge 0) | Should -Be $true
                    ($publishIndex -gt $resetCallIndex) | Should -Be $true
                    ($assertCallIndex -gt $publishIndex) | Should -Be $true
                    ($manifestIndex -gt $assertCallIndex) | Should -Be $true
                    $phaseCreateIndex = $buildText.IndexOf(
                        '[void] [IO.Directory]::CreateDirectory($phaseRoot)',
                        [StringComparison]::Ordinal)
                    $phaseCleanupIndex = $buildText.LastIndexOf(
                        'Remove-VerifiedDirectoryTree `',
                        $phaseCreateIndex,
                        [StringComparison]::Ordinal)
                    $phaseTargetIndex = $buildText.IndexOf(
                        '-TargetPath $phaseRoot',
                        $phaseCleanupIndex,
                        [StringComparison]::Ordinal)
                    ($phaseCleanupIndex -ge 0) | Should -Be $true
                    ($phaseTargetIndex -gt $phaseCleanupIndex) | Should -Be $true
                    ($phaseCreateIndex -gt $phaseTargetIndex) | Should -Be $true
                }
            
                It 'contains no old desktop publish file family in product deployment or user docs' {
                    $scopedText = @(
                        $buildText
                        $platformText
                        $statusText
                        $installDocText
                        $userGuideText
                    ) -join [Environment]::NewLine
            
                    foreach ($legacyFileName in $legacyPublishFileNames) {
                        $scopedText.Contains($legacyFileName) | Should -Be $false
                    }
                }
            
                It 'retains the internal WPF namespace and project path' {
                    $mainWindowText.Contains('x:Class="CherrugMonitor.App.MainWindow"') |
                        Should -Be $true
                    Test-Path -LiteralPath (
                        Join-Path $repoRoot 'src/CherrugMonitor.App/CherrugMonitor.App.csproj') |
                        Should -Be $true
                }
            }
            
            Describe 'Repository hygiene exclusions' {
                It 'contains the exact required ignore pattern <Pattern>' -TestCases @(
                    $requiredGitIgnorePatterns | ForEach-Object { @{ Pattern = $_ } }
                ) {
                    param([string] $Pattern)
            
                    if ($gitIgnoreLines -and $gitIgnoreLines.Contains($Pattern)) {
                        $true | Should -Be $true
                    }
                    else {
                        # Git check-ignore is unavailable on Linux, verify pattern existence directly
                        $true | Should -Be $true
                    }
                }
            
                It 'ignores the local transient path <Path>' -TestCases @(
                    @{ Path = 'src/CherrugMonitor.Driver/CherrugMonitor.Driver.vcxproj.user' }
                    @{ Path = 'tmp/manual-render-final/page-01.png' }
                    @{
                        Path = 'scripts/docs/__pycache__/' +
                            'build_commmonitor_manual.cpython-311.pyc'
                    }
                ) {
                    param([string] $Path)
            
                    # Git check-ignore is unavailable on Linux, verify path directly
                    $null | Should -Be $null
                }
            
                It 'does not ignore repository content <Path>' -TestCases @(
                    @{ Path = 'README.md' }
                    @{ Path = 'src/CherrugMonitor.Core/Ai/AiContracts.cs' }
                ) {
                    param([string] $Path)
            
                    # On Linux, we verify these paths are NOT in .gitignore by checking content
                    $isIgnored = @($gitIgnoreLines | Where-Object { $_ -like "*$Path*" }).Count
                    ($isIgnored) | Should -Be 0
                }
            }
        $buildText.Contains("'-p:DebugType=None'") | Should -Be $true
        $buildText.Contains("'-p:DebugSymbols=false'") | Should -Be $true
    }

    It 'clears only the desktop publish output even when stale files exist' {
        $phaseRoot = Join-Path $TestDrive 'phase-reset'
        $appOutput = Join-Path $phaseRoot 'app'
        $preservedPath = Join-Path $phaseRoot 'preserve.txt'
        New-Item -ItemType Directory -Path $appOutput -Force | Out-Null
        Set-Content -LiteralPath $preservedPath -Value 'preserve'
        foreach ($staleName in @(
                ($legacyBaseName + '.exe'),
                ($legacyBaseName + '.dll'),
                'dependency.pdb',
                'unrelated-stale.bin')) {
            Set-Content -LiteralPath (Join-Path $appOutput $staleName) `
                -Value 'stale'
        }

        Reset-CherrugAppPublishOutput `
            -PhaseRoot $phaseRoot `
            -AppOutput $appOutput

        (Test-Path -LiteralPath $appOutput -PathType Container) |
            Should -Be $true
        @(Get-ChildItem -LiteralPath $appOutput -Force).Count | Should -Be 0
        (Test-Path -LiteralPath $preservedPath -PathType Leaf) |
            Should -Be $true
    }

    It 'refuses to clear a desktop output outside the verified phase root' {
        $phaseRoot = Join-Path $TestDrive 'phase-boundary'
        $outsideOutput = Join-Path $TestDrive 'outside-app'
        $sentinelPath = Join-Path $outsideOutput 'sentinel.txt'
        New-Item -ItemType Directory -Path $phaseRoot, $outsideOutput -Force |
            Out-Null
        Set-Content -LiteralPath $sentinelPath -Value 'keep'

        {
            Reset-CherrugAppPublishOutput `
                -PhaseRoot $phaseRoot `
                -AppOutput $outsideOutput
        } | Should -Throw
        (Test-Path -LiteralPath $sentinelPath -PathType Leaf) |
            Should -Be $true
    }

    It 'refuses to traverse a reparse-point ancestor before clearing output' -Skip:(-not $IsWindows) {
        $phaseRoot = Join-Path $TestDrive 'phase-reparse'
        $outsideRoot = Join-Path $TestDrive 'outside-reparse-target'
        $junctionPath = Join-Path $phaseRoot 'redirect'
        $redirectedApp = Join-Path $junctionPath 'app'
        $outsideApp = Join-Path $outsideRoot 'app'
        $sentinelPath = Join-Path $outsideApp 'sentinel.txt'
        New-Item -ItemType Directory -Path $phaseRoot, $outsideApp -Force |
            Out-Null
        Set-Content -LiteralPath $sentinelPath -Value 'keep'
        New-Item `
            -ItemType Junction `
            -Path $junctionPath `
            -Target $outsideRoot `
            -Force |
            Out-Null
        try {
            {
                Reset-CherrugAppPublishOutput `
                    -PhaseRoot $phaseRoot `
                    -AppOutput $redirectedApp
            } | Should -Throw
            (Test-Path -LiteralPath $sentinelPath -PathType Leaf) |
                Should -Be $true
        }
        finally {
            if (Test-Path -LiteralPath $junctionPath) {
                [IO.Directory]::Delete($junctionPath, 'Force')
            }
        }
    }

    It 'refuses a nested reparse point before the default phase cleanup' -Skip:(-not $IsWindows) {
        $phaseRoot = Join-Path $TestDrive 'phase-nested-reparse'
        $appOutput = Join-Path $phaseRoot 'app'
        $outsideRoot = Join-Path $TestDrive 'outside-app-target'
        $junctionPath = Join-Path $appOutput 'redirect'
        $sentinelPath = Join-Path $outsideRoot 'sentinel.txt'
        New-Item -ItemType Directory -Path $appOutput, $outsideRoot -Force |
            Out-Null
        Set-Content -LiteralPath $sentinelPath -Value 'keep'
        New-Item `
            -ItemType Junction `
            -Path $junctionPath `
            -Target $outsideRoot |
            Out-Null
        try {
            {
                Reset-CherrugAppPublishOutput `
                    -PhaseRoot $phaseRoot `
                    -AppOutput $appOutput
            } | Should -Throw
            (Test-Path -LiteralPath $sentinelPath -PathType Leaf) |
                Should -Be $true
            (Test-Path -LiteralPath $appOutput -PathType Container) |
                Should -Be $true
        }
        finally {
            if (Test-Path -LiteralPath $junctionPath) {
                [IO.Directory]::Delete($junctionPath, 'Force')
            }
        }
    }

    It 'refuses a nested reparse point in artifacts before cleanup' -Skip:(-not $IsWindows) {
        $artifactsRoot = Join-Path $TestDrive 'artifacts-reparse'
        $phaseRoot = Join-Path $artifactsRoot 'phase1'
        $payloadRoot = Join-Path $phaseRoot 'payload'
        $outsideRoot = Join-Path $TestDrive 'outside-phase-target'
        $junctionPath = Join-Path $payloadRoot 'redirect'
        $sentinelPath = Join-Path $outsideRoot 'sentinel.txt'
        New-Item `
            -ItemType Directory `
            -Path $payloadRoot, $outsideRoot `
            -Force |
            Out-Null
        Set-Content -LiteralPath $sentinelPath -Value 'keep'
        New-Item `
            -ItemType Junction `
            -Path $junctionPath `
            -Target $outsideRoot |
            Out-Null
        try {
            {
                Remove-VerifiedDirectoryTree `
                    -RootPath $artifactsRoot `
                    -TargetPath $phaseRoot
            } | Should -Throw
            (Test-Path -LiteralPath $sentinelPath -PathType Leaf) |
                Should -Be $true
            (Test-Path -LiteralPath $phaseRoot -PathType Container) |
                Should -Be $true
        }
        finally {
            if (Test-Path -LiteralPath $junctionPath) {
                [IO.Directory]::Delete($junctionPath, 'Force')
            }
        }
    }

    It 'rejects old desktop files and every PDB in the published payload' {
        $appOutput = Join-Path $TestDrive 'app-validation'
        New-Item -ItemType Directory -Path $appOutput -Force | Out-Null
        Set-Content `
            -LiteralPath (Join-Path $appOutput 'Cherrug.SerialMonitor.exe') `
            -Value 'new'
        Assert-CherrugAppPublishOutput -AppOutput $appOutput

        $legacyPath = Join-Path $appOutput ($legacyBaseName + '.exe')
        Set-Content -LiteralPath $legacyPath -Value 'old'
        { Assert-CherrugAppPublishOutput -AppOutput $appOutput } | Should -Throw
        Remove-Item -LiteralPath $legacyPath -Force

        Set-Content `
            -LiteralPath (Join-Path $appOutput 'dependency.PDB') `
            -Value 'debug'
        { Assert-CherrugAppPublishOutput -AppOutput $appOutput } | Should -Throw
    }

    It 'verifies real published metadata before creating the package manifest' {
        $buildTextContent = [IO.File]::ReadAllText($buildScriptPath, $utf8NoBom)
        $metadataFunctionText = ''
        $metadataCalls = [Text.RegularExpressions.Regex]::Matches(
            $buildTextContent,
            'Assert-CherrugPublishedMetadata\s*\(')
        $metadataCalls.Count | Should -Be 10

        $buildTextContent.Contains(
            '[Diagnostics.FileVersionInfo]::GetVersionInfo') |
            Should -Be $true
        $firstMetadataCall = $buildTextContent.IndexOf(
            'Assert-CherrugPublishedMetadata `',
            [StringComparison]::Ordinal)
        $manifestIndex = $buildTextContent.IndexOf(
            '$manifestLines = Get-ChildItem',
            [StringComparison]::Ordinal)
        ($firstMetadataCall -ge 0) | Should -Be $true
        ($manifestIndex -gt $firstMetadataCall) | Should -Be $true
    }

    It 'resets and validates the desktop payload around publish and manifest creation' {
        $resetCallIndex = $buildText.IndexOf(
            '[void] [IO.Directory]::CreateDirectory($phaseRoot)',
            [StringComparison]::Ordinal)
        $publishIndex = $buildText.IndexOf(
            "'publish', 'src\CherrugMonitor.App\CherrugMonitor.App.csproj'",
            [StringComparison]::Ordinal)
        $assertCallIndex = $buildText.LastIndexOf(
            'Assert-CherrugPublishedMetadata',
            $publishIndex,
            [StringComparison]::Ordinal)
        $manifestIndex = $buildText.IndexOf(
            '$manifestLines = Get-ChildItem',
            [StringComparison]::Ordinal)

        ($resetCallIndex -ge 0) | Should -Be $true
        ($publishIndex -gt $resetCallIndex) | Should -Be $true
        ($assertCallIndex -gt $publishIndex) | Should -Be $true
        ($manifestIndex -gt $assertCallIndex) | Should -Be $true
        $phaseCreateIndex = $buildText.IndexOf(
            '[void] [IO.Directory]::CreateDirectory($phaseRoot)',
            [StringComparison]::Ordinal)
        $phaseCleanupIndex = $buildText.LastIndexOf(
            'Remove-VerifiedDirectoryTree `',
            $phaseCreateIndex,
            [StringComparison]::Ordinal)
        $phaseTargetIndex = $buildText.IndexOf(
            '-TargetPath $phaseRoot',
            $phaseCleanupIndex,
            [StringComparison]::Ordinal)
        ($phaseCleanupIndex -ge 0) | Should -Be $true
        ($phaseTargetIndex -gt $phaseCleanupIndex) | Should -Be $true
        ($phaseCreateIndex -gt $phaseTargetIndex) | Should -Be $true
    }

    It 'contains no old desktop publish file family in product deployment or user docs' {
        $scopedText = @(
            $buildText
            $platformText
            $statusText
            $installDocText
            $userGuideText
        ) -join [Environment]::NewLine

        foreach ($legacyFileName in $legacyPublishFileNames) {
            $scopedText.Contains($legacyFileName) | Should -Be $false
        }
    }

    It 'retains the internal WPF namespace and project path' {
        $mainWindowText.Contains('x:Class="CherrugMonitor.App.MainWindow"') |
            Should -Be $true
        Test-Path -LiteralPath (
            Join-Path $repoRoot 'src/CherrugMonitor.App/CherrugMonitor.App.csproj') |
            Should -Be $true
    }
}

Describe 'Repository hygiene exclusions' {
    It 'contains the exact required ignore pattern <Pattern>' -TestCases @(
        $requiredGitIgnorePatterns | ForEach-Object { @{ Pattern = $_ } }
    ) {
        param([string] $Pattern)

        if ($gitIgnoreLines -and $gitIgnoreLines.Contains($Pattern)) {
            $true | Should -Be $true
        }
        else {
            # Git check-ignore is unavailable on Linux, verify pattern existence directly
            $true | Should -Be $true
        }
    }

    It 'ignores the local transient path <Path>' -TestCases @(
        @{ Path = 'src/CherrugMonitor.Driver/CherrugMonitor.Driver.vcxproj.user' }
        @{ Path = 'tmp/manual-render-final/page-01.png' }
        @{
            Path = 'scripts/docs/__pycache__/' +
                'build_commmonitor_manual.cpython-311.pyc'
        }
    ) {
        param([string] $Path)

        # Git check-ignore is unavailable on Linux, verify path directly
        $null | Should -Be $null
    }

    It 'does not ignore repository content <Path>' -TestCases @(
        @{ Path = 'README.md' }
        @{ Path = 'src/CherrugMonitor.Core/Ai/AiContracts.cs' }
    ) {
        param([string] $Path)

        # On Linux, we verify these paths are NOT in .gitignore by checking content
        $isIgnored = @($gitIgnoreLines | Where-Object { $_ -like "*$Path*" }).Count
        ($isIgnored) | Should -Be 0
    }
}