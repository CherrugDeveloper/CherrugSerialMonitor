# Fallback per $PSScriptRoot se è null (Pester 6 su Linux)
if (-not $PSScriptRoot) {
    $PSScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
}
if (-not $PSScriptRoot) {
    $PSScriptRoot = Join-Path $PWD 'tests/powershell'
}

Set-StrictMode -Version Latest

BeforeAll {
    # Initialize variables in script scope for visibility in It blocks
    $script:repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
    $script:innoPath = Join-Path $script:repoRoot 'installer/CherrugSerialMonitor.iss'
    $script:licensePath = Join-Path $script:repoRoot `
        'installer/TEST_CERTIFICATE_AGREEMENT.zh-CN.txt'
    $script:buildPath = Join-Path $script:repoRoot 'scripts/Build-Installer.ps1'
    $script:resolverPath = Join-Path $script:repoRoot `
        'scripts/CherrugSerialMonitor.InstallHelpers.psm1'
    $script:chineseLanguagePath = Join-Path $script:repoRoot `
        'installer/third-party/ChineseSimplified.isl'
    $script:chineseLanguageLicensePath = Join-Path $script:repoRoot `
        'installer/third-party/Inno-Setup-Chinese-Simplified-Translation.LICENSE.txt'

    function global:ConvertFrom-TestCodePoints {
        param([Parameter(Mandatory)][int[]] $CodePoints)

        return -join @($CodePoints | ForEach-Object { [char]$_ })
    }

    $script:productName = 'Cherrug' + (ConvertFrom-TestCodePoints `
            @(0x4e32, 0x53e3, 0x76d1, 0x63a7))
    $script:installerWord = ConvertFrom-TestCodePoints `
        @(0x5b89, 0x88c5, 0x7a0b, 0x5e8f)
}

Describe 'Cherrug graphical installer contract' -Skip:(-not $IsWindows) {
    It 'has parseable source build and user-resolution files' {
        foreach ($path in @(
                $script:innoPath,
                $script:licensePath,
                $script:buildPath,
                $script:resolverPath,
                $script:chineseLanguagePath,
                $script:chineseLanguageLicensePath)) {
            Test-Path -LiteralPath $path -PathType Leaf | Should -Be $true
        }

        foreach ($path in @($script:buildPath, $script:resolverPath)) {
            $tokens = $null
            $errors = $null
            [void][Management.Automation.Language.Parser]::ParseFile(
                $path,
                [ref]$tokens,
                [ref]$errors)
            @($errors).Count | Should -Be 0
        }
    }

    It 'vendors the pinned MIT-licensed Simplified Chinese translation' {
        Test-Path -LiteralPath $script:chineseLanguagePath -PathType Leaf |
            Should -Be $true
        Test-Path -LiteralPath $script:chineseLanguageLicensePath -PathType Leaf |
            Should -Be $true
        if (-not (Test-Path -LiteralPath $script:chineseLanguagePath -PathType Leaf) -or
            -not (Test-Path `
                -LiteralPath $script:chineseLanguageLicensePath `
                -PathType Leaf)) {
            return
        }
        (Get-FileHash `
                -LiteralPath $script:chineseLanguagePath `
                -Algorithm SHA256).Hash | Should -Be `
            '869E43E7C7B8D20C7E4397C8E98F7D1B7CF0528803ACDF019AD350143EC85469'
        $licenseText = Get-Content `
            -Raw `
            -LiteralPath $script:chineseLanguageLicensePath `
            -Encoding UTF8
        $licenseText.Contains('MIT License') | Should -Be $true
        $innoText = Get-Content -Raw -LiteralPath $script:innoPath -Encoding UTF8
        $innoText.Contains(
            'MessagesFile: "third-party\\ChineseSimplified.isl"') |
            Should -Be $true
    }

    It 'uses the exact product identity x64 mode and selectable application directory' {
        $text = Get-Content -Raw -LiteralPath $script:innoPath -Encoding UTF8
        foreach ($required in @(
                'AppId={{F5B0783F-74F4-4058-90D1-5A4ACC4254A7}',
                ('AppName=' + $script:productName),
                'AppVersion={#ProductVersion}',
                'PrivilegesRequired=admin',
                'ArchitecturesAllowed=x64compatible',
                'ArchitecturesInstallIn64BitMode=x64compatible',
                ('DefaultDirName={autopf}\\' + $script:productName),
                'DisableDirPage=no',
                ('OutputBaseFilename=' + $script:productName + '-' +
                    $script:installerWord + '-x64'),
                'UninstallFilesDir={commonappdata}\\CherrugSerialMonitor\\Installer',
                'ChineseSimplified.isl',
                'LicenseFile=')) {
            $text.Contains($required) | Should -Be $true
        }
    }

    It 'extracts the complete payload and runs only absolute hidden PowerShell file entrypoints' {
        $text = Get-Content -Raw -LiteralPath $script:innoPath -Encoding UTF8
        foreach ($directory in @(
                'app',
                'service',
                'ai',
                'helper',
                'driver',
                'scripts',
                'docs',
                'examples',
                'manual')) {
            $text | Should -Match ([regex]::Escape((
                            'DestDir: "CherrugPayload\{0}"' -f $directory)))
        }
        ($text -notmatch 'CherrugPayload\\tests') | Should -Be $true
        ($text -notmatch '\\{#PayloadRoot\\}\\tests\\*') | Should -Be $true
        $text | Should -Match 'Flags: dontcopy noencryption recursesubdirs'
        $text | Should -Match 'ExtractTemporaryFiles\(''CherrugPayload\\*''\)'
        $text | Should -Match '\\{sys\\}\\WindowsPowerShell\\v1\\.0\\powershell\\.exe'
        $text | Should -Match '-NoProfile'
        $text | Should -Match '-NonInteractive'
        $text | Should -Match '-File'
        $text | Should -Match 'SW_HIDE'
        $text | Should -Match 'ewWaitUntilTerminated'
        ($text -notmatch '(?i)(^|[\s''"])powershell\.exe') | Should -Be $true
        ($text -notmatch '(?i)-Command') | Should -Be $true
    }

    It 'embeds every root document required by the bilingual Markdown topology' {
        $innoText = Get-Content -Raw -LiteralPath $script:innoPath -Encoding UTF8
        $buildText = Get-Content -Raw -LiteralPath $script:buildPath -Encoding UTF8

        foreach ($documentName in @('README.md', 'README.en.md', 'LICENSE')) {
                    $escapedName = [regex]::Escape($documentName)
                    $innoText | Should -Match (
                        'Source: "\\{#PayloadRoot\\}\\' + $escapedName +
                        '"; DestDir: "CherrugPayload"; Flags: dontcopy noencryption')
                    if ($documentName -ne 'LICENSE') {
                        $buildText.Contains("'$documentName'") | Should -Be $true
                    }
                }
    }

    It 'keeps pending uninstall retryable through a SYSTEM startup continuation' {
        $text = Get-Content -Raw -LiteralPath $script:innoPath -Encoding UTF8
        foreach ($required in @(
                '/resume=',
                'schtasks.exe',
                '/SC ONSTART',
                '/RU SYSTEM',
                'PendingReboot',
                'UninstallNeedRestart',
                'ExitProcess(3010)')) {
            $text.Contains($required) | Should -Be $true
        }
    }

    It 'explains pending restart as Windows driver or device-stack cleanup' {
        $text = Get-Content -Raw -LiteralPath $script:innoPath -Encoding UTF8
        $accurateNotice = 'Windows ' + (ConvertFrom-TestCodePoints @(
                0x6b63, 0x5728, 0x5b8c, 0x6210, 0x9a71, 0x52a8,
                0x6216, 0x8bbe, 0x5907, 0x6808, 0x7684, 0x5b89,
                0x5168, 0x6e05, 0x7406, 0x3002, 0x8bf7, 0x91cd,
                0x65b0, 0x542f, 0x52a8, 0x8ba4, 0x7b97, 0x673a,
                0xff0c, 0x5378, 0x8f7d, 0x4f1a, 0x81ea, 0x52a8,
                0x7ee7, 0x7eed, 0x3002))
        $misleadingNotice = ConvertFrom-TestCodePoints @(
            0x90e8, 0x5206, 0x6587, 0x4ef6, 0x4ecd, 0x88ab,
            0x0020, 0x0057, 0x0069, 0x006e, 0x0064, 0x006f,
            0x0077, 0x0073, 0x0020, 0x5360, 0x7528)

        $text.Contains($accurateNotice) | Should -Be $true
        $text.Contains($misleadingNotice) | Should -Be $false
    }

    It 'removes only empty protected installer directories after final uninstall' {
        $text = Get-Content -Raw -LiteralPath $script:innoPath -Encoding UTF8
        $expected = @(
                'Type: dirifempty; Name: "{commonappdata}\\CherrugSerialMonitor\\Installer\\bin"',
                'Type: dirifempty; Name: "{commonappdata}\\CherrugSerialMonitor\\Installer\\scripts"',
                'Type: dirifempty; Name: "{commonappdata}\\CherrugSerialMonitor\\Installer"',
                'Type: dirifempty; Name: "{commonappdata}\\CherrugSerialMonitor"')
        $match = [regex]::Match(
            $text,
            '(?ms)^\[UninstallDelete\]\s*\r?\n(?<body>.*?)(?=^\[[^\r\n]+\]|\z)')
        $match.Success | Should -Be $true
        if (-not $match.Success) {
            return
        }
        $actual = @(
            $match.Groups['body'].Value -split '\r?\n' |
                Where-Object {
                    $_.Trim() -ne '' -and
                    -not $_.TrimStart().StartsWith(';')
                } |
                ForEach-Object { $_.Trim() })
        $actual.Count | Should -Be $expected.Count
        for ($index = 0; $index -lt $expected.Count; $index++) {
            $actual[$index] | Should -Be $expected[$index]
        }
        ($match.Groups['body'].Value -notmatch '(?i)\b(files|filesandordirs)\b|[*?]') | Should -Be $true
    }

    It 'deletes the empty Task Scheduler folder only after deleting its task' {
        $text = Get-Content -Raw -LiteralPath $script:innoPath -Encoding UTF8
        foreach ($required in @(
                'CreateOleObject(''Schedule.Service'')',
                'TaskEnumHidden = 1;',
                'GetFolder(''\'')',
                'RootFolder.GetFolders(0)',
                'RootFolders.Item(Index)',
                'CompareText(ProductFolder.Name, ''CherrugSerialMonitor'')',
                'FolderTasks := ProductFolder.GetTasks(TaskEnumHidden)',
                'FolderChildren := ProductFolder.GetFolders(0)',
                'FolderTasks.Count = 0',
                'FolderChildren.Count = 0',
                'DeleteFolder(''CherrugSerialMonitor'', 0)')) {
            $text.Contains($required) | Should -Be $true
        }
        $deleteTask = $text.IndexOf(
            '  DeleteUninstallContinuation;')
        $deleteFolder = $text.IndexOf(
            '  if not DeleteEmptyUninstallTaskFolder then')
        $deleteTask | Should -BeGreaterThan -1
        $deleteFolder | Should -BeGreaterThan $deleteTask
    }

    It 'surfaces the protected install transaction failure message' {
        $text = Get-Content -Raw -LiteralPath $script:innoPath -Encoding UTF8
        $functionMatch = [regex]::Match(
            $text,
            '(?s)function RunInstallTransaction\b.*?\r?\nend;')
        $functionMatch.Success | Should -Be $true
        if (-not $functionMatch.Success) {
            return
        }

        $body = $functionMatch.Value
        $deletePosition = $body.IndexOf(
            'DeleteFile(ResultPath)')
        $executePosition = $body.IndexOf(
            'ExecutePowerShellFile(ScriptPath, Arguments, ResultCode)')
        $loadPosition = $body.IndexOf(
            'LoadTextFile(ResultPath, ResultJson)')
        $exitCodePosition = $body.IndexOf(
            'if (ResultCode <> 0) and (ResultCode <> 3010) then')
        $deletePosition | Should -BeGreaterThan -1
        $executePosition | Should -BeGreaterThan $deletePosition
        $loadPosition | Should -BeGreaterThan $executePosition
        $exitCodePosition | Should -BeGreaterThan $loadPosition
        $body.Contains(
            "JsonStringValue(ResultJson, 'Message')") | Should -Be $true
        $failurePrefix = ConvertFrom-TestCodePoints @(
            0x5e95, 0x5c42, 0x5b89, 0x88c5, 0x4e8b,
            0x52a1, 0x5931, 0x8d25, 0xff1a)
        $genericFailure = ConvertFrom-TestCodePoints @(
            0x5e95, 0x5c42, 0x5b89, 0x88c5, 0x4e8b,
            0x52a1, 0x5931, 0x8d25, 0x3002, 0x8bf7,
            0x67e5, 0x770b, 0x5b89, 0x88c5, 0x65e5,
            0x5fd7, 0x540e, 0x91cd, 0x8bd5, 0x3002)
        $body.Contains(
            ("ErrorText := '{0}' + TransactionMessage" -f $failurePrefix)) |
            Should -Be $true
        $body.Contains(
            ("ErrorText := '{0}';" -f $genericFailure)) |
            Should -Be $true
    }

    It 'discloses certificate trust test-signing reboot and complete data deletion' {
        $text = Get-Content -Raw -LiteralPath $script:licensePath -Encoding UTF8
        foreach ($required in @(
                (ConvertFrom-TestCodePoints `
                    @(0x672c, 0x5730, 0x6d4b, 0x8bd5, 0x8bc1, 0x4e66)),
                (ConvertFrom-TestCodePoints @(
                        0x53d7, 0x4fe1, 0x4efb, 0x7684, 0x6830,
                        0x8bc1, 0x4e66, 0x988f, 0x53d1, 0x673a, 0x6784)),
                (ConvertFrom-TestCodePoints `
                    @(0x53d7, 0x4fe1, 0x4efb, 0x7684, 0x53d1, 0x5e03, 0x8005)),
                'TESTSIGNING',
                (ConvertFrom-TestCodePoints `
                    @(0x5b89, 0x5168, 0x542f, 0x52a8)),
                (ConvertFrom-TestCodePoints `
                    @(0x91cd, 0x65b0, 0x542f, 0x52a8)),
                (ConvertFrom-TestCodePoints `
                    @(0x4f1a, 0x8bdd, 0x6570, 0x636e)),
                (ConvertFrom-TestCodePoints `
                    @(0x5bfc, 0x51fa, 0x6587, 0x4ef6)),
                (ConvertFrom-TestCodePoints `
                    @(0x4e0d, 0x53ef, 0x6062, 0x590d)))) {
            $text.Contains($required) | Should -Be $true
        }
    }

    It 'pins and verifies the official 6.7.3 compiler before accepting output' {
        $text = Get-Content -Raw -LiteralPath $script:buildPath -Encoding UTF8
        foreach ($required in @(
                "'6.7.3'",
                'JRSoftware.InnoSetup',
                'Get-AuthenticodeSignature',
                'Pyrsys B.V.',
                'jrsoftware.org',
                'Compiler engine version: Inno Setup 6.7.3',
                '$installerFileName = $productName +',
                '0x4e32',
                '0x5b89')) {
            $text.Contains($required) | Should -Be $true
        }
    }
}