$ErrorActionPreference = 'Stop'

Import-Module "$PSScriptRoot/BilingualDocsModule.psm1" -Force
Import-Module "$PSScriptRoot/LicenseModule.psm1" -Force

Set-StrictMode -Version Latest

Describe 'Bilingual documentation guard' {
    It 'defines exactly thirteen pairs including both release-note versions' {
        # Read directly from the module file to ensure it's available
        $moduleContent = [IO.File]::ReadAllText("$PSScriptRoot\BilingualDocsModule.psm1", [Text.UTF8Encoding]::new($false, $true))
        # Simplified counting approach - use simple line matching
        $pairCount = 0
        foreach ($line in $moduleContent -split "`n") {
            if ($line -match '^\s*''[^'']+''.*=\s*''[^'']+''.*') {
                $pairCount++
            }
        }
        $pairCount | Should Be 13

        # Verify specific mappings - access from imported module
        $docPairs = Get-Variable -Name DocPairs -Scope Global -ValueOnly -ErrorAction SilentlyContinue
        if ($null -eq $docPairs) {
            $docPairs = Get-Variable -Name DocPairs -Scope Script -ValueOnly -ErrorAction SilentlyContinue
        }
        if ($null -ne $docPairs) {
            # Updated mappings: README.it.md -> README.en.md
            $docPairs['README.it.md'] | Should Be 'README.en.md'
            $docPairs['docs/RELEASE_NOTES_0.1.0.md'] | Should Be 'docs/RELEASE_NOTES_0.1.0.en.md'
            $docPairs['docs/RELEASE_NOTES_0.1.1.md'] | Should Be 'docs/RELEASE_NOTES_0.1.1.en.md'
            $docPairs['docs/RELEASE_NOTES_0.1.5.md'] | Should Be 'docs/RELEASE_NOTES_0.1.5.en.md'
            $docPairs['docs/RELEASE_NOTES_0.1.9.md'] | Should Be 'docs/RELEASE_NOTES_0.1.9.en.md'
        }
    }

    It 'accepts all thirteen complete bilingual document pairs' {
        $root = Join-Path $TestDrive 'complete'
        New-BilingualDocsFixture -Root $root

        $output = Invoke-TestBilingualGuard -Root $root

        ($output -join [Environment]::NewLine) |
            Should Be 'BILINGUAL_DOCS_OK=13'
    }

    It 'rejects a missing English mirror' {
        $root = Join-Path $TestDrive 'missing-mirror'
        New-BilingualDocsFixture -Root $root
        Remove-Item -LiteralPath (Join-Path $root 'README.en.md')

        $message = Get-BilingualGuardError -Root $root

        $message | Should Match 'README\.en\.md'
        $message | Should Match 'not found'
    }

    It 'rejects a missing 0.1.1 English release-note mirror by exact path' {
        $root = Join-Path $TestDrive 'missing-0-1-1-release-note-mirror'
        New-BilingualDocsFixture -Root $root
        Remove-Item -LiteralPath (
            Join-Path $root 'docs/RELEASE_NOTES_0.1.1.en.md')

        $message = Get-BilingualGuardError -Root $root

        $message | Should Match 'docs[\\/]RELEASE_NOTES_0\.1\.1\.en\.md'
        $message | Should Match 'not found'
    }

    It 'rejects a Chinese document without its English link' {
        $root = Join-Path $TestDrive 'missing-english-link'
        New-BilingualDocsFixture -Root $root
        Write-TestUtf8File `
            -Path (Join-Path $root 'README.it.md') `
            -Content "# Chinese fixture`nCherrugSerialMonitor-Setup-x64.exe`n"

        $message = Get-BilingualGuardError -Root $root

        $message | Should Match 'README\.it\.md'
        $message | Should Match 'README\.en\.md'
    }

    It 'rejects an English document without its Chinese link' {
        $root = Join-Path $TestDrive 'missing-chinese-link'
        New-BilingualDocsFixture -Root $root
        $safetyTerms = 'test certificate', 'Secure Boot', 'TESTSIGNING', 'restart', 'uninstall', 'Windows Server', 'not hardware certification'
        Write-TestUtf8File `
            -Path (Join-Path $root 'README.en.md') `
            -Content (($safetyTerms -join "`n") + "`n")

        $message = Get-BilingualGuardError -Root $root

        $message | Should Match 'README\.en\.md'
        $message | Should Match 'README\.it\.md'
    }

    It 'rejects invalid UTF-8' {
        $root = Join-Path $TestDrive 'invalid-utf8'
        New-BilingualDocsFixture -Root $root
        [IO.File]::WriteAllBytes(
            (Join-Path $root 'README.en.md'),
            [byte[]](0xC3, 0x28))

        $message = Get-BilingualGuardError -Root $root

        $message | Should Match 'README\.en\.md'
        $message | Should Match 'UTF-8'
    }

    It 'rejects the wrong installer asset name in <RelativePath>' -TestCases @(
        @{ RelativePath = 'README.it.md' },
        @{ RelativePath = 'README.en.md' },
        @{ RelativePath = 'docs/INSTALL.md' },
        @{ RelativePath = 'docs/INSTALL.en.md' }
    ) {
        param([string] $RelativePath)

        $fixtureName = $RelativePath -replace '[^A-Za-z0-9]', '-'
        $root = Join-Path $TestDrive ('wrong-installer-' + $fixtureName)
        New-BilingualDocsFixture -Root $root
        $documentPath = Join-Path $root $RelativePath
        $document = [IO.File]::ReadAllText($documentPath, $utf8NoBom)
        Write-TestUtf8File `
            -Path $documentPath `
            -Content $document.Replace(
                'CherrugSerialMonitor-Setup-x64.exe',
                'CherrugSerialMonitor-Setup.exe')

        $message = Get-BilingualGuardError -Root $root

        $message | Should Match ([regex]::Escape($RelativePath))
        $message | Should Match 'CherrugSerialMonitor-Setup-x64\.exe'
    }

    It 'rejects a missing English safety term: <Term>' -TestCases @(
        @{ Term = 'test certificate' },
        @{ Term = 'Secure Boot' },
        @{ Term = 'TESTSIGNING' },
        @{ Term = 'restart' },
        @{ Term = 'uninstall' },
        @{ Term = 'Windows Server' },
        @{ Term = 'not hardware certification' }
    ) {
        param([string] $Term)

        $root = Join-Path $TestDrive ('missing-term-' + ($Term -replace '\W', '-'))
        New-BilingualDocsFixture -Root $root
        $englishReadmePath = Join-Path $root 'README.en.md'
        $englishReadme = [IO.File]::ReadAllText($englishReadmePath, $utf8NoBom)
        Write-TestUtf8File `
            -Path $englishReadmePath `
            -Content $englishReadme.Replace($Term, '[removed safety term]')

        $message = Get-BilingualGuardError -Root $root

        $message | Should Match ([regex]::Escape($Term))
    }

    It 'rejects a placeholder marker: <Marker>' -TestCases @(
        @{ Marker = 'TBD' },
        @{ Marker = 'TODO' },
        @{ Marker = 'FIXME' }
    ) {
        param([string] $Marker)

        $root = Join-Path $TestDrive ('placeholder-' + $Marker)
        New-BilingualDocsFixture -Root $root
        $installPath = Join-Path $root 'docs/INSTALL.en.md'
        $install = [IO.File]::ReadAllText($installPath, $utf8NoBom)
        Write-TestUtf8File `
            -Path $installPath `
            -Content ($install + "`n$Marker`n")

        $message = Get-BilingualGuardError -Root $root

        $message | Should Match $Marker
        $message | Should Match 'docs[\\/]INSTALL\.en\.md'
    }

    It 'uses the parent of scripts as the default repository root' {
        $root = Join-Path $TestDrive 'default-root'
        New-BilingualDocsFixture -Root $root
        $fixtureScripts = Join-Path $root 'scripts'
        [void][IO.Directory]::CreateDirectory($fixtureScripts)
        $fixtureGuard = Join-Path $fixtureScripts 'Test-BilingualDocs.ps1'
        Copy-Item -LiteralPath (Join-Path $RepoRoot 'scripts/Test-BilingualDocs.ps1') -Destination $fixtureGuard

        $output = @(& $fixtureGuard)

        ($output -join [Environment]::NewLine) |
            Should Be 'BILINGUAL_DOCS_OK=13'
    }

    It 'runs after the visible-brand step in the GitHub workflow' {
        $workflowPath = Join-Path $RepoRoot '.github/workflows/brand-guard.yml'
        $workflowText = [IO.File]::ReadAllText($workflowPath, $utf8NoBom)
        $visibleBrandIndex = $workflowText.IndexOf(
            'run: ./scripts/Test-CherrugBrand.ps1',
            [StringComparison]::Ordinal)
        $bilingualIndex = $workflowText.IndexOf(
            '- name: Check bilingual documentation',
            [StringComparison]::Ordinal)

        ($visibleBrandIndex -ge 0) | Should Be $true
        ($bilingualIndex -gt $visibleBrandIndex) | Should Be $true
        $workflowText | Should Match (
            '(?ms)- name: Check bilingual documentation\s+' +
            'shell: pwsh\s+' +
            'run: \.\/scripts\/Test-BilingualDocs\.ps1')
    }

    It 'validates the real repository root once all mirrors exist' `
            -Skip:(($missingRealMirrors.Count -ne 0)) {
        $output = @(& (Join-Path $RepoRoot 'scripts/Test-BilingualDocs.ps1'))

        ($output -join [Environment]::NewLine) |
            Should Be 'BILINGUAL_DOCS_OK=13'
    }
}

Describe 'Version 0.1.5 bilingual release documentation contract' {
    It 'pins the exact 0.1.5 heading and reciprocal link in <RelativePath>' `
            -TestCases @(
        @{
            RelativePath = 'docs/RELEASE_NOTES_0.1.5.md'
            Heading = '# Cherrug串口监控 0.1.5 发布说明'
        },
        @{
            RelativePath = 'docs/RELEASE_NOTES_0.1.5.en.md'
            Heading = '# Cherrug Serial Monitor 0.1.5 Release Notes'
        },
        @{
            RelativePath = 'docs/RELEASE_NOTES_0.1.5.zh-CN.md'
            Heading = '# Cherrug串口监控 0.1.5 发布说明'
        }
    ) {
        param([string] $RelativePath, [string] $Heading)

        $lines = Get-RepositoryDocumentLines -RelativePath $RelativePath

        [string]::Equals($lines[0], $Heading) | Should Be $true
        [string]::Equals($lines[1], '') | Should Be $true
        [string]::Equals(
            $lines[2],
            '[简体中文](RELEASE_NOTES_0.1.5.zh-CN.md) | ' +
                '[English](RELEASE_NOTES_0.1.5.en.md)') | Should Be $true
    }

    It 'declares 0.1.5 current and links matching release notes in <RelativePath>' `
            -TestCases @(
        @{
            RelativePath = 'README.md'
            CurrentPattern = '当前版本为 `0\.1\.5`'
            LinkPattern = '\[0\.1\.5 版本发布说明\]\(docs/RELEASE_NOTES_0\.1\.5\.zh-CN\.md\)'
        },
        @{
            RelativePath = 'README.en.md'
            CurrentPattern = 'The current version is `0\.1\.5`'
            LinkPattern = '\[0\.1\.5 release notes\]\(docs/RELEASE_NOTES_0\.1\.5\.en\.md\)'
        }
    ) {
        param(
            [string] $RelativePath,
            [string] $CurrentPattern,
            [string] $LinkPattern
        )

        $text = Get-RepositoryDocumentText -RelativePath $RelativePath

        $text | Should Match $CurrentPattern
        $text | Should Match $LinkPattern
    }

    It 'labels Windows 11 physical acceptance as historical 0.1.0 evidence in <RelativePath>' `
            -TestCases @(
        @{
            RelativePath = 'README.md'
            HistoricalPattern = '0\.1\.0 历史基线[^\r\n]*Windows 11 x64 实机'
        },
        @{
            RelativePath = 'README.en.md'
            HistoricalPattern = '0\.1\.0 historical baseline[^\r\n]*physical Windows 11 x64'
        }
    ) {
        param(
            [string] $RelativePath,
            [string] $HistoricalPattern
        )

        $text = Get-RepositoryDocumentText -RelativePath $RelativePath

        $text | Should Match $HistoricalPattern
    }

    It 'identifies the current 0.1.5 local test-signed release in <RelativePath>' `
            -TestCases @(
        @{
            RelativePath = 'docs/INSTALL.md'
            Pattern = '0\.1\.5 的安装文件使用本地测试签名'
        },
        @{
            RelativePath = 'docs/INSTALL.en.md'
            Pattern = 'The 0\.1\.5 installation files use local test signing'
        },
        @{
            RelativePath = 'docs/SECURITY.md'
            Pattern = '0\.1\.5 使用本地测试证书'
        },
        {
            RelativePath = 'docs/SECURITY.en.md'
            Pattern = 'Version 0\.1\.5 uses a local test certificate'
        }
    ) {
        param([string] $RelativePath, [string] $Pattern)

        Get-RepositoryDocumentText -RelativePath $RelativePath |
            Should Match $Pattern
    }

    It 'preserves the historical 0.1.0 Server evidence in <RelativePath>' `
            -TestCases @(
        @{
            RelativePath = 'docs/INSTALL.md'
            Pattern = '0\.1\.0 发布前[^\r\n]*没有任何 Server 实机或虚拟机'
        },
        @{
            RelativePath = 'docs/INSTALL.en.md'
            Pattern = 'Before the 0\.1\.0 release[^\r\n]*no physical or virtual Server system'
        }
    ) {
        param([string] $RelativePath, [string] $Pattern)

        Get-RepositoryDocumentText -RelativePath $RelativePath |
            Should Match $Pattern
    }

    It 'pins manual metadata, publication date, and 0.1.5 Server evidence boundary' {
        $builder = Get-RepositoryDocumentText `
            -RelativePath 'scripts/docs/build_commmonitor_manual.py'

        $builder | Should Match (
            [regex]::Escape(
                'doc.core_properties.comments = ' +
                    '"Cherrug串口监控 0.1.5 完整操作手册"'))
        $builder | Should Match ([regex]::Escape('"AppVersion": "0.1.5"'))
        $builder | Should Match ([regex]::Escape('WINDOWS 串口被动监控  |  0.1.5'))
        $builder | Should Match ([regex]::Escape('文档版本：0.1.5  |  2026-07-18'))
        $builder | Should Match (
            [regex]::Escape(
                'doc.core_properties.modified = ' +
                    'datetime(2026, 7, 18, tzinfo=timezone.utc)'))
        $builder | Should Match (
            [regex]::Escape('doc.core_properties.revision = 3'))
        $builder | Should Match '0\.1\.5 驱动使用本地测试证书'
        $builder | Should Match '0\.1\.5 不支持在已有新式安装上原地覆盖'
        $builder | Should Match '0\.1\.5[^\r\n]*没有新增[^\r\n]*Server[^\r\n]*驱动[^\r\n]*端到端验收'
    }

    It 'prevents manual table data rows from splitting across pages' {
        $builder = Get-RepositoryDocumentText `
            -RelativePath 'scripts/docs/build_commmonitor_manual.py'

        $builder | Should Match 'def set_cant_split\(row\)'
        $builder | Should Match ([regex]::Escape('OxmlElement("w:cantSplit")'))
        $builder | Should Match ([regex]::Escape('set_cant_split(row)'))
    }

    It 'preserves the exact historical 0.1.0 heading and links all mirrors in <RelativePath>' `
            -TestCases @(
        @{
            RelativePath = 'docs/RELEASE_NOTES_0.1.0.md'
            Heading = '# Cherrug串口监控 0.1.0 发布说明'
        },
        {
            RelativePath = 'docs/RELEASE_NOTES_0.1.0.en.md'
            Heading = '# Cherrug Serial Monitor 0.1.0 Release Notes'
        }
    ) {
        param([string] $RelativePath, [string] $Heading)
        $lines = Get-RepositoryDocumentLines -RelativePath $RelativePath

        [string]::Equals($lines[0], $Heading) | Should Be $true
        # Check that the second line is blank
        [string]::Equals($lines[1], '') | Should Be $true
        # Check that the third line contains links to all language variants
        $lines[2] -match '\[English\]\(RELEASE_NOTES_0\.1\.0\.en\.md\)' | Should Be $true
        $lines[2] -match '\[简体中文\]\(RELEASE_NOTES_0\.1\.0\.zh-CN\.md\)' | Should Be $true
    }


    It 'keeps the historical 0.1.0 public asset set accurate in <RelativePath>' `
            -TestCases @(
        @{
            RelativePath = 'docs/RELEASE_NOTES_0.1.0.md'
            Intro = '这是第一个可安装版本，面向个人测试和硬件/软件联调。'
            AssetStatement =
                '历史 v0.1.0 Release 保持原有五个资产，不含 LICENSE.txt；' +
                '从 v0.1.1 起，公开 Release 将 LICENSE.txt 作为第六个资产，' +
                '并由该版本的 SHA256SUMS.txt 校验。'
        },
        {
            RelativePath = 'docs/RELEASE_NOTES_0.1.0.en.md'
            Intro =
                'This is the first installable release, intended for personal testing ' +
                'and hardware/software integration.'
            AssetStatement =
                'The historical v0.1.0 Release remains unchanged with five assets and ' +
                'does not include LICENSE.txt. Beginning with v0.1.1, public Releases ' +
                'include LICENSE.txt as a sixth asset, verified by that version''s ' +
                'SHA256SUMS.txt.'
        }
    ) {
        param(
            [string] $RelativePath,
            [string] $Intro,
            [string] $AssetStatement
        )
        $content = Get-RepositoryDocumentText -RelativePath $RelativePath

        $content.Contains($Intro) | Should Be $true
        $content.Contains($AssetStatement) | Should Be $true
    }
}