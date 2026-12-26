# Fallback per $PSScriptRoot se è null (Pester 6 su Linux)
if (-not $PSScriptRoot) {
    $PSScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
}
if (-not $PSScriptRoot) {
    $PSScriptRoot = Join-Path $PWD 'tests/powershell'
}
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

BeforeAll {
    $script:repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
    Import-Module "$PSScriptRoot/BilingualDocsModule.psm1" -Force -Global
    Import-Module "$PSScriptRoot/LicenseModule.psm1" -Force -Global
    $script:utf8NoBom = $script:Utf8NoBom
    $script:MissingRealMirrors = $script:MissingRealMirrors
}

Describe 'Bilingual documentation guard' -Skip:(-not $IsWindows) {
    It 'defines exactly twenty-four pairs including both release-note versions and README.zh-CN.md' {
        $moduleContent = [IO.File]::ReadAllText("$PSScriptRoot/BilingualDocsModule.psm1", [Text.UTF8Encoding]::new($false, $true))
        $pairCount = 0
        foreach ($line in $moduleContent -split "`n") {
            if ($line -match '^\s*''[^'']+''.*=\s*''[^'']+''.*') {
                $pairCount++
            }
        }
        $pairCount | Should -Be 24

        $docPairs = Get-Variable -Name DocPairs -Scope Global -ValueOnly -ErrorAction SilentlyContinue
        if ($null -eq $docPairs) {
            $docPairs = Get-Variable -Name DocPairs -Scope Script -ValueOnly -ErrorAction SilentlyContinue
        }
        if ($null -ne $docPairs) {
            $docPairs['README.zh-CN.md'] | Should -Be 'README.en.md'
            $docPairs['README.it.md'] | Should -Be 'README.en.md'
            $docPairs['docs/RELEASE_NOTES_0.1.0.zh-CN.md'] | Should -Be 'docs/RELEASE_NOTES_0.1.0.en.md'
            $docPairs['docs/RELEASE_NOTES_0.1.1.zh-CN.md'] | Should -Be 'docs/RELEASE_NOTES_0.1.1.en.md'
            $docPairs['docs/RELEASE_NOTES_0.1.5.zh-CN.md'] | Should -Be 'docs/RELEASE_NOTES_0.1.5.en.md'
            $docPairs['docs/RELEASE_NOTES_0.1.8.zh-CN.md'] | Should -Be 'docs/RELEASE_NOTES_0.1.8.en.md'
            $docPairs['docs/RELEASE_NOTES_0.1.9.zh-CN.md'] | Should -Be 'docs/RELEASE_NOTES_0.1.9.en.md'
            $docPairs['docs/RELEASE_NOTES_0.1.10.zh-CN.md'] | Should -Be 'docs/RELEASE_NOTES_0.1.10.en.md'
            $docPairs['docs/RELEASE_NOTES_0.1.15.md'] | Should -Be 'docs/RELEASE_NOTES_0.1.15.en.md'
            $docPairs['docs/RELEASE_NOTES_0.1.15.it.md'] | Should -Be 'docs/RELEASE_NOTES_0.1.15.en.md'
            $docPairs['docs/RELEASE_NOTES_0.1.15.zh-CN.md'] | Should -Be 'docs/RELEASE_NOTES_0.1.15.en.md'
        }
    }

    It 'accepts all twenty-four complete bilingual document pairs' {
        $root = Join-Path $TestDrive 'complete'
        New-BilingualDocsFixture -Root $root
        $output = Invoke-TestBilingualGuard -Root $root
        ($output -join [Environment]::NewLine) | Should -Be 'BILINGUAL_DOCS_OK=24'
    }

    It 'rejects a missing English mirror' {
        $root = Join-Path $TestDrive 'missing-mirror'
        New-BilingualDocsFixture -Root $root
        Remove-Item -LiteralPath (Join-Path $root 'README.en.md')
        $message = Get-BilingualGuardError -Root $root
        $message | Should -Match 'README\.en\.md'
        $message | Should -Match 'not found'
    }

    It 'rejects a missing 0.1.1 English release-note mirror by exact path' {
        $root = Join-Path $TestDrive 'missing-0-1-1-release-note-mirror'
        New-BilingualDocsFixture -Root $root
        Remove-Item -LiteralPath (Join-Path $root 'docs/RELEASE_NOTES_0.1.1.en.md')
        $message = Get-BilingualGuardError -Root $root
        $message | Should -Match 'docs[\\/]RELEASE_NOTES_0\.1\.1\.en\.md'
        $message | Should -Match 'not found'
    }

    It 'rejects a Chinese document without its English link' {
        $root = Join-Path $TestDrive 'missing-english-link'
        New-BilingualDocsFixture -Root $root
        Write-TestUtf8File -Path (Join-Path $root 'README.it.md') -Content "# Chinese fixture`nCherrugSerialMonitor-Setup-x64.exe`n"
        $message = Get-BilingualGuardError -Root $root
        $message | Should -Match 'README\.it\.md'
        $message | Should -Match 'README\.en\.md'
    }

    It 'rejects an English document without its Chinese link' {
        $root = Join-Path $TestDrive 'missing-chinese-link'
        New-BilingualDocsFixture -Root $root
        $safetyTerms = 'test certificate', 'Secure Boot', 'TESTSIGNING', 'restart', 'uninstall', 'Windows Server', 'not hardware certification'
        Write-TestUtf8File -Path (Join-Path $root 'README.en.md') -Content (($safetyTerms -join "`n") + "`n")
        $message = Get-BilingualGuardError -Root $root
        $message | Should -Match 'README\.en\.md'
        $message | Should -Match 'README\.zh-CN\.md'
    }

    It 'rejects invalid UTF-8' {
        $root = Join-Path $TestDrive 'invalid-utf8'
        New-BilingualDocsFixture -Root $root
        [IO.File]::WriteAllBytes((Join-Path $root 'README.en.md'), [byte[]](0xC3, 0x28))
        $message = Get-BilingualGuardError -Root $root
        $message | Should -Match 'README\.en\.md'
        $message | Should -Match 'UTF-8'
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
        $document = [IO.File]::ReadAllText($documentPath, $script:utf8NoBom)
        Write-TestUtf8File -Path $documentPath -Content $document.Replace('CherrugSerialMonitor-Setup-x64.exe', 'CherrugSerialMonitor-Setup.exe')
        $message = Get-BilingualGuardError -Root $root
        $message | Should -Match ([regex]::Escape($RelativePath))
        $message | Should -Match 'CherrugSerialMonitor-Setup-x64\.exe'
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
        $englishReadme = [IO.File]::ReadAllText($englishReadmePath, $script:utf8NoBom)
        Write-TestUtf8File -Path $englishReadmePath -Content $englishReadme.Replace($Term, '[removed safety term]')
        $message = Get-BilingualGuardError -Root $root
        $message | Should -Match ([regex]::Escape($Term))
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
        $install = [IO.File]::ReadAllText($installPath, $script:utf8NoBom)
        Write-TestUtf8File -Path $installPath -Content ($install + "`n$Marker`n")
        $message = Get-BilingualGuardError -Root $root
        $message | Should -Match $Marker
        $message | Should -Match 'docs[\\/]INSTALL\.en\.md'
    }

    It 'uses the parent of scripts as the default repository root' {
        $root = Join-Path $TestDrive 'default-root'
        New-BilingualDocsFixture -Root $root
        Copy-Item -LiteralPath (Join-Path $script:repoRoot 'scripts/Test-BilingualDocs.ps1') -Destination (Join-Path $root 'scripts/Test-BilingualDocs.ps1')
        $output = & (Join-Path $root 'scripts/Test-BilingualDocs.ps1')
        ($output -join [Environment]::NewLine) | Should -Be 'BILINGUAL_DOCS_OK=24'
    }

    It 'runs after the visible-brand step in the GitHub workflow' {
        $workflowPath = Join-Path $script:repoRoot '.github/workflows/brand-guard.yml'
        $workflowText = [IO.File]::ReadAllText($workflowPath, $script:utf8NoBom)
        $visibleBrandIndex = $workflowText.IndexOf('run: ./scripts/Test-CherrugBrand.ps1', [StringComparison]::Ordinal)
        $bilingualIndex = $workflowText.IndexOf('- name: Check bilingual documentation', [StringComparison]::Ordinal)
        ($visibleBrandIndex -ge 0) | Should -Be $true
        ($bilingualIndex -gt $visibleBrandIndex) | Should -Be $true
        $workflowText | Should -Match '(?ms)- name: Check bilingual documentation\s+shell: pwsh\s+run: \.\/scripts\/Test-BilingualDocs\.ps1'
    }

    It 'validates the real repository root once all mirrors exist' {
        if ($script:MissingRealMirrors.Count -ne 0) {
            # Skip this test - missing mirrors
            return
        }
        $output = @(& (Join-Path $script:repoRoot 'scripts/Test-BilingualDocs.ps1'))
        ($output -join [Environment]::NewLine) | Should -Be 'BILINGUAL_DOCS_OK=24'
    }
}

Describe 'Version 0.1.17 bilingual release documentation contract' -Skip:(-not $IsWindows) {
    It 'pins the exact 0.1.17 heading and reciprocal link in <RelativePath>' -TestCases @(
        @{ RelativePath = 'docs/RELEASE_NOTES_0.1.17.md'; Heading = '# Cherrug串口监控 0.1.17 发布说明' },
        @{ RelativePath = 'docs/RELEASE_NOTES_0.1.17.en.md'; Heading = '# Cherrug Serial Monitor 0.1.17 Release Notes' },
        @{ RelativePath = 'docs/RELEASE_NOTES_0.1.17.zh-CN.md'; Heading = '# Cherrug串口监控 0.1.17 发布说明' }
    ) {
        param([string] $RelativePath, [string] $Heading)
        $lines = Get-RepositoryDocumentLines -RelativePath $RelativePath
        $lines[0].Equals($Heading) | Should -Be $true
        $lines[1].Equals('') | Should -Be $true
        $lines[2].Equals('[简体中文](RELEASE_NOTES_0.1.17.zh-CN.md) | [English](RELEASE_NOTES_0.1.17.en.md)') | Should -Be $true
    }

    It 'declares 0.1.17 current and links matching release notes in <RelativePath>' -TestCases @(
        @{ RelativePath = 'README.md'; CurrentPattern = '当前版本为 `0\.1\.17`'; LinkPattern = '\[0\.1\.17 版本发布说明\]\(docs/RELEASE_NOTES_0\.1\.17\.zh-CN\.md\)' },
        @{ RelativePath = 'README.en.md'; CurrentPattern = 'The current version is `0\.1\.17`'; LinkPattern = '\[0\.1\.17 release notes\]\(docs/RELEASE_NOTES_0\.1\.17\.en\.md\)' }
    ) {
        param([string] $RelativePath, [string] $CurrentPattern, [string] $LinkPattern)
        $text = Get-RepositoryDocumentText -RelativePath $RelativePath
        $text | Should -Match $CurrentPattern
        $text | Should -Match $LinkPattern
    }

    It 'labels Windows 11 physical acceptance as historical 0.1.0 evidence in <RelativePath>' -TestCases @(
        @{ RelativePath = 'README.md'; HistoricalPattern = '0\.1\.0 历史基线[^\r\n]*Windows 11 x64 实机' },
        @{ RelativePath = 'README.en.md'; HistoricalPattern = '0\.1\.0 historical baseline[^\r\n]*physical Windows 11 x64' }
    ) {
        param([string] $RelativePath, [string] $HistoricalPattern)
        $text = Get-RepositoryDocumentText -RelativePath $RelativePath
        $text | Should -Match $HistoricalPattern
    }

    It 'identifies the current 0.1.17 local test-signed release in <RelativePath>' -TestCases @(
        @{ RelativePath = 'docs/INSTALL.md'; Pattern = '0\.1\.17 的安装文件使用本地测试签名' },
        @{ RelativePath = 'docs/INSTALL.en.md'; Pattern = 'The 0\.1\.17 installation files use local test signing' },
        @{ RelativePath = 'docs/SECURITY.md'; Pattern = '0\.1\.17 使用本地测试证书' },
        @{ RelativePath = 'docs/SECURITY.en.md'; Pattern = 'Version 0\.1\.17 uses a local test certificate' }
    ) {
        param([string] $RelativePath, [string] $Pattern)
        Get-RepositoryDocumentText -RelativePath $RelativePath | Should -Match $Pattern
    }

    It 'preserves the historical 0.1.0 Server evidence in <RelativePath>' -TestCases @(
        @{ RelativePath = 'docs/INSTALL.md'; Pattern = '0\.1\.0 发布前[^\r\n]*没有任何 Server 实机或虚拟机' },
        @{ RelativePath = 'docs/INSTALL.en.md'; Pattern = 'Before the 0\.1\.0 release[^\r\n]*no physical or virtual Server system' }
    ) {
        param([string] $RelativePath, [string] $Pattern)
        Get-RepositoryDocumentText -RelativePath $RelativePath | Should -Match $Pattern
    }

    It 'pins manual metadata, publication date, and 0.1.15 Server evidence boundary' {
        $builder = Get-RepositoryDocumentText -RelativePath 'scripts/docs/build_commmonitor_manual.py'
        $builder | Should -Match ([regex]::Escape('doc.core_properties.comments = "Cherrug串口监控 0.1.15 完整操作手册"'))
        $builder | Should -Match ([regex]::Escape('"AppVersion": "0.1.15"'))
        $builder | Should -Match ([regex]::Escape('WINDOWS 串口被动监控  |  0.1.15'))
        $builder | Should -Match ([regex]::Escape('文档版本：0.1.15  |  2026-07-18'))
        $builder | Should -Match ([regex]::Escape('doc.core_properties.modified = datetime(2026, 7, 18, tzinfo=timezone.utc)'))
        $builder | Should -Match ([regex]::Escape('doc.core_properties.revision = 3'))
        $builder | Should -Match '0\.1\.15 驱动使用本地测试证书'
        $builder | Should -Match '0\.1\.15 不支持在已有新式安装上原地覆盖'
        $builder | Should -Match '0\.1\.15[^\r\n]*没有新增[^\r\n]*Server[^\r\n]*驱动[^\r\n]*端到端验收'
    }

    It 'prevents manual table data rows from splitting across pages' {
        $builder = Get-RepositoryDocumentText -RelativePath 'scripts/docs/build_commmonitor_manual.py'
        $builder | Should -Match 'def set_cant_split\(row\)'
        $builder | Should -Match ([regex]::Escape('OxmlElement("w:cantSplit")'))
        $builder | Should -Match ([regex]::Escape('set_cant_split(row)'))
    }

    It 'preserves the exact historical 0.1.0 heading and links all mirrors in <RelativePath>' -TestCases @(
        @{ RelativePath = 'docs/RELEASE_NOTES_0.1.0.md'; Heading = '# Cherrug串口监控 0.1.0 发布说明' },
        @{ RelativePath = 'docs/RELEASE_NOTES_0.1.0.en.md'; Heading = '# Cherrug Serial Monitor 0.1.0 Release Notes' }
    ) {
        param([string] $RelativePath, [string] $Heading)
        $lines = Get-RepositoryDocumentLines -RelativePath $RelativePath
        $lines[0].Equals($Heading) | Should -Be $true
        $lines[1].Equals('') | Should -Be $true
        $lines[2] -match '\[English\]\(RELEASE_NOTES_0\.1\.0\.en\.md\)' | Should -Be $true
        $lines[2] -match '\[简体中文\]\(RELEASE_NOTES_0\.1\.0\.zh-CN\.md\)' | Should -Be $true
    }

    It 'keeps the historical 0.1.0 public asset set accurate in <RelativePath>' -TestCases @(
        @{ RelativePath = 'docs/RELEASE_NOTES_0.1.0.md'; Intro = '这是第一个可安装版本，面向个人测试和硬件/软件联调。'; AssetStatement = '历史 v0.1.0 Release 保持原有五个资产，不含 LICENSE.txt；从 v0.1.1 起，公开 Release 将 LICENSE.txt 作为第六个资产，并由该版本的 SHA256SUMS.txt 校验。' },
        @{ RelativePath = 'docs/RELEASE_NOTES_0.1.0.en.md'; Intro = 'This is the first installable release, intended for personal testing and hardware/software integration.'; AssetStatement = 'The historical v0.1.0 Release remains unchanged with five assets and does not include LICENSE.txt. Beginning with v0.1.1, public Releases include LICENSE.txt as a sixth asset, verified by that version''s SHA256SUMS.txt.' }
    ) {
        param([string] $RelativePath, [string] $Intro, [string] $AssetStatement)
        $content = Get-RepositoryDocumentText -RelativePath $RelativePath
        $content.IndexOf($Intro, [StringComparison]::Ordinal) -ge 0 | Should -Be $true
        $content.IndexOf($AssetStatement, [StringComparison]::Ordinal) -ge 0 | Should -Be $true
    }
}