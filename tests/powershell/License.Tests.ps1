# Fallback PSScriptRoot
if (-not $PSScriptRoot) {
    $PSScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
}
if (-not $PSScriptRoot) {
    $PSScriptRoot = Join-Path $PWD 'tests/powershell'
}

Import-Module (Join-Path $PSScriptRoot 'LicenseModule.psm1') -Force -Global
Set-StrictMode -Version Latest

BeforeAll {
    $script:root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
    $script:licensePath = Join-Path $script:root 'LICENSE'
    $script:manualBuilderPath = Join-Path $script:root 'scripts/docs/build_commmonitor_manual.py'
    $script:buildAllPath = Join-Path $script:root 'scripts/Build-All.ps1'
    $script:buildInstallerPath = Join-Path $script:root 'scripts/Build-Installer.ps1'
    $script:chineseReadmePath = Join-Path $script:root 'README.md'
    $script:englishReadmePath = Join-Path $script:root 'README.en.md'
    $script:installerDisclosurePath = Join-Path $script:root 'installer/TEST_CERTIFICATE_AGREEMENT.zh-CN.txt'
    $script:docsOutput = Join-Path $script:root 'docs'
}

Describe 'MIT license distribution contract' -Skip:(!$IsWindows) {
    It 'provides the standard MIT license and attribution at repository root' {
        $license = Get-RequiredUtf8Content -Path $script:licensePath
        if ($null -eq $license) {
            return
        }

        foreach ($requiredText in @(
                'MIT License',
                'Copyright (c) 2026 qingningmneg',
                'to use, copy, modify, merge, publish, distribute, sublicense, and/or sell',
                'The above copyright notice and this permission notice shall be included')) {
            $license.Contains($requiredText) | Should -Be $true
        }
    }

    It 'embeds the canonical MIT terms in the standalone manual' {
        $builder = Get-RequiredUtf8Content -Path $script:manualBuilderPath
        if ($null -eq $builder) { return }
        foreach ($requiredText in @(
                'LICENSE_PATH = ROOT / "LICENSE"',
                '开源与署名',
                '允许商业使用和盈利',
                'Copyright (c) 2026 qingningmneg',
                '附录：MIT License',
                'license_text = LICENSE_PATH.read_text(encoding="utf-8")',
                'The above copyright notice and this permission notice shall be included')) {
            $builder.Contains($requiredText) | Should -Be $true
        }
    }

    It 'reads the root license as UTF-8 while building the package' {
        $buildAll = Get-RequiredUtf8Content -Path $script:buildAllPath
        if ($null -eq $buildAll) {
            return
        }

        $ast = Get-PowerShellAst -Content $buildAll
        $sourceVariable = Get-JoinedPathVariableName `
            -Ast $ast `
            -ParentVariable 'repoRoot' `
            -ChildPath 'LICENSE'
        if ([string]::IsNullOrEmpty($sourceVariable)) {
            return
        }

        $readCommands = @($ast.FindAll({
                    param($node)
                    $node -is [Management.Automation.Language.CommandAst] -and
                    $node.GetCommandName() -eq 'Get-Content'
                }, $true) | Where-Object {
                Test-GetContentLicenseRead `
                    -Command $_ `
                    -SourceVariable $sourceVariable
            })

        ($readCommands.Count -gt 0) | Should -Be $true
    }

    It 'targets LICENSE.txt in the package documentation directory' {
        $buildAll = Get-RequiredUtf8Content -Path $script:buildAllPath
        if ($null -eq $buildAll) {
            return
        }

        $ast = Get-PowerShellAst -Content $buildAll
        $sourceVariable = Get-JoinedPathVariableName `
            -Ast $ast `
            -ParentVariable 'repoRoot' `
            -ChildPath 'LICENSE'
        $targetVariable = Get-JoinedPathVariableName `
            -Ast $ast `
            -ParentVariable 'docsOutput' `
            -ChildPath 'LICENSE.txt'

        if ([string]::IsNullOrEmpty($sourceVariable) -or
            [string]::IsNullOrEmpty($targetVariable)) {
            return
        }

        (Test-LicenseTransfer `
                -Ast $ast `
                -SourceVariable $sourceVariable `
                -TargetVariable $targetVariable) | Should -Be $true
    }

    It 'copies the canonical license to the package root for Markdown links' {
        $buildAll = Get-RequiredUtf8Content -Path $script:buildAllPath
        if ($null -eq $buildAll) {
            return
        }

        $ast = Get-PowerShellAst -Content $buildAll
        $sourceVariable = Get-JoinedPathVariableName `
            -Ast $ast `
            -ParentVariable 'repoRoot' `
            -ChildPath 'LICENSE'
        $targetVariable = Get-JoinedPathVariableName `
            -Ast $ast `
            -ParentVariable 'phaseRoot' `
            -ChildPath 'LICENSE'
        if ([string]::IsNullOrEmpty($sourceVariable) -or
            [string]::IsNullOrEmpty($targetVariable)) {
            return
        }

        (Test-LicenseTransfer `
                -Ast $ast `
                -SourceVariable $sourceVariable `
                -TargetVariable $targetVariable) | Should -Be $true
    }

    It 'requires the package-root license output' {
        $buildAll = Get-RequiredUtf8Content -Path $script:buildAllPath
        if ($null -eq $buildAll) {
            return
        }

        $ast = Get-PowerShellAst -Content $buildAll
        $targetVariable = Get-JoinedPathVariableName `
            -Ast $ast `
            -ParentVariable 'phaseRoot' `
            -ChildPath 'LICENSE'
        if ([string]::IsNullOrEmpty($targetVariable)) {
            return
        }

        (Test-RequiredPackageOutputReference `
                -Ast $ast `
                -TargetVariable $targetVariable) | Should -Be $true
    }

    It 'requires the packaged license output' {
        $buildAll = Get-RequiredUtf8Content -Path $script:buildAllPath
        if ($null -eq $buildAll) {
            return
        }

        $ast = Get-PowerShellAst -Content $buildAll
        $targetVariable = Get-JoinedPathVariableName `
            -Ast $ast `
            -ParentVariable 'docsOutput' `
            -ChildPath 'LICENSE.txt'
        if ([string]::IsNullOrEmpty($targetVariable)) {
            return
        }

        $requiredOutputAssignments = @($ast.FindAll({
                    param($node)
                    $node -is [Management.Automation.Language.AssignmentStatementAst] -and
                    $node.Left -is [Management.Automation.Language.VariableExpressionAst] -and
                    $node.Left.VariablePath.UserPath -eq 'requiredPackageOutputs' -and
                    $node.Operator -in @(
                        [Management.Automation.Language.TokenKind]::Equals,
                        [Management.Automation.Language.TokenKind]::PlusEquals)
                }, $true))

        $targetIsRequired = @($requiredOutputAssignments | Where-Object {
                Test-AstReferencesVariable `
                    -Ast $_.Right `
                    -VariableName $targetVariable
            }).Count -gt 0
        $targetIsRequired | Should -Be $true
    }

    It 'copies the third-party source record into the package documentation tree' {
        $buildAll = Get-RequiredUtf8Content -Path $script:buildAllPath
        if ($null -eq $buildAll) {
            return
        }

        $ast = Get-PowerShellAst -Content $buildAll
        $sourceVariable = Get-JoinedPathVariableName `
            -Ast $ast `
            -ParentVariable 'repoRoot' `
            -ChildPath 'installer/third-party/SOURCE.md'
        $targetVariable = Get-JoinedPathVariableName `
            -Ast $ast `
            -ParentVariable 'docsOutput' `
            -ChildPath 'third-party/SOURCE.md'
        if ([string]::IsNullOrEmpty($sourceVariable) -or
            [string]::IsNullOrEmpty($targetVariable)) {
            return
        }

        (Test-LicenseTransfer `
                -Ast $ast `
                -SourceVariable $sourceVariable `
                -TargetVariable $targetVariable) | Should -Be $true
    }

    It 'copies the third-party translation license into the package documentation tree' {
        $buildAll = Get-RequiredUtf8Content -Path $script:buildAllPath
        if ($null -eq $buildAll) {
            return
        }

        $ast = Get-PowerShellAst -Content $buildAll
        $sourceVariable = Get-JoinedPathVariableName `
            -Ast $ast `
            -ParentVariable 'repoRoot' `
            -ChildPath 'installer/third-party/Inno-Setup-Chinese-Simplified-Translation.LICENSE.txt'
        $targetVariable = Get-JoinedPathVariableName `
            -Ast $ast `
            -ParentVariable 'docsOutput' `
            -ChildPath 'third-party/Inno-Setup-Chinese-Simplified-Translation.LICENSE.txt'
        if ([string]::IsNullOrEmpty($sourceVariable) -or
            [string]::IsNullOrEmpty($targetVariable)) {
            return
        }

        (Test-LicenseTransfer `
                -Ast $ast `
                -SourceVariable $sourceVariable `
                -TargetVariable $targetVariable) | Should -Be $true
    }

    It 'requires the packaged third-party source record output' {
        $buildAll = Get-RequiredUtf8Content -Path $script:buildAllPath
        if ($null -eq $buildAll) {
            return
        }

        $ast = Get-PowerShellAst -Content $buildAll
        $targetVariable = Get-JoinedPathVariableName `
            -Ast $ast `
            -ParentVariable 'docsOutput' `
            -ChildPath 'third-party/SOURCE.md'
        if ([string]::IsNullOrEmpty($targetVariable)) {
            return
        }

        (Test-RequiredPackageOutputReference `
                -Ast $ast `
                -TargetVariable $targetVariable) | Should -Be $true
    }

    It 'requires the packaged third-party translation license output' {
        $buildAll = Get-RequiredUtf8Content -Path $script:buildAllPath
        if ($null -eq $buildAll) {
            return
        }

        $ast = Get-PowerShellAst -Content $buildAll
        $targetVariable = Get-JoinedPathVariableName `
            -Ast $ast `
            -ParentVariable 'docsOutput' `
            -ChildPath 'third-party/Inno-Setup-Chinese-Simplified-Translation.LICENSE.txt'
        if ([string]::IsNullOrEmpty($targetVariable)) {
            return
        }

        (Test-RequiredPackageOutputReference `
                -Ast $ast `
                -TargetVariable $targetVariable) | Should -Be $true
    }

    It 'requires the project license in the installer payload' {
        $buildInstaller = Get-RequiredUtf8Content -Path $script:buildInstallerPath
        if ($null -eq $buildInstaller) {
            return
        }

        $ast = Get-PowerShellAst -Content $buildInstaller
        (Test-VariableAssignmentContainsExactString `
                -Ast $ast `
                -VariableName 'requiredPayload' `
                -ExpectedValue 'docs/LICENSE.txt') | Should -Be $true
    }

    It 'requires the package-root project license in the installer payload' {
        $buildInstaller = Get-RequiredUtf8Content -Path $script:buildInstallerPath
        if ($null -eq $buildInstaller) {
            return
        }

        $ast = Get-PowerShellAst -Content $buildInstaller
        (Test-VariableAssignmentContainsExactString `
                -Ast $ast `
                -VariableName 'requiredPayload' `
                -ExpectedValue 'LICENSE') | Should -Be $true
    }

    It 'requires the third-party source record in the installer payload' {
        $buildInstaller = Get-RequiredUtf8Content -Path $script:buildInstallerPath
        if ($null -eq $buildInstaller) {
            return
        }

        $ast = Get-PowerShellAst -Content $buildInstaller
        (Test-VariableAssignmentContainsExactString `
                -Ast $ast `
                -VariableName 'requiredPayload' `
                -ExpectedValue 'docs/third-party/SOURCE.md') | Should -Be $true
    }

    It 'requires the third-party translation license in the installer payload' {
        $buildInstaller = Get-RequiredUtf8Content -Path $script:buildInstallerPath
        if ($null -eq $buildInstaller) {
            return
        }

        $ast = Get-PowerShellAst -Content $buildInstaller
        (Test-VariableAssignmentContainsExactString `
                -Ast $ast `
                -VariableName 'requiredPayload' `
                -ExpectedValue 'docs/third-party/Inno-Setup-Chinese-Simplified-Translation.LICENSE.txt') |
            Should -Be $true
    }

    It 'states the MIT commercial-use terms in the Chinese README' {
        $readme = Get-RequiredUtf8Content -Path $script:chineseReadmePath
        if ($null -eq $readme) {
            return
        }

        foreach ($requiredText in @(
                'MIT',
                '商业使用',
                'Copyright (c) 2026 qingningmneg',
                'MIT 许可声明')) {
            $readme.Contains($requiredText) | Should -Be $true
        }
    }

    It 'states the MIT commercial-use terms in the English README' {
        $readme = Get-RequiredUtf8Content -Path $script:englishReadmePath
        if ($null -eq $readme) {
            return
        }

        foreach ($requiredText in @(
                'MIT',
                'commercial use',
                'Copyright (c) 2026 qingningmneg',
                'MIT permission notice')) {
            $readme.Contains($requiredText) | Should -Be $true
        }
    }

    It 'keeps searchable MIT serial-monitor terms in the Chinese README front matter' {
        $readme = Get-RequiredUtf8Content -Path $script:chineseReadmePath
        if ($null -eq $readme) {
            return
        }
        $frontMatter = Get-ReadmeFrontMatter -Content $readme

        foreach ($requiredText in @(
                'MIT',
                '商业使用',
                'Windows x64',
                'Windows Server 2019/2022/2025 x64',
                '串口监控',
                'COM 端口监控',
                'COM 端口抓包',
                '串口嗅探',
                '串口通信分析',
                'CLI',
                'MCP',
                'AI 辅助软硬件调试',
                'Copyright (c) 2026 qingningmneg',
                'MIT 许可声明')) {
            $frontMatter.Contains($requiredText) | Should -Be $true
        }
        foreach ($forbiddenText in @(
                '个人使用免费',
                '仅限个人使用',
                '非商业')) {
            $readme.Contains($forbiddenText) | Should -Be $false
        }
    }

    It 'keeps searchable MIT serial-monitor terms in the English README front matter' {
        $readme = Get-RequiredUtf8Content -Path $script:englishReadmePath
        if ($null -eq $readme) {
            return
        }
        $frontMatter = Get-ReadmeFrontMatter -Content $readme

        foreach ($requiredText in @(
                'MIT-licensed',
                'open-source',
                'commercial use',
                'Windows x64',
                'Windows Server 2019/2022/2025 x64',
                'serial-port monitor',
                'COM-port monitor',
                'serial sniffer',
                'COM-port capture',
                'serial traffic analysis',
                'CLI',
                'MCP',
                'AI-assisted hardware/software debugging',
                'Copyright (c) 2026 qingningmneg',
                'MIT permission notice')) {
            $frontMatter.Contains($requiredText) | Should -Be $true
        }
        foreach ($forbiddenText in @(
                'free for personal use',
                'personal use only',
                'noncommercial')) {
            $readme.ToLowerInvariant().Contains($forbiddenText) |
                Should -Be $false
        }
    }

    It 'states the MIT attribution terms in the installer disclosure' {
        $disclosure = Get-RequiredUtf8Content -Path $script:installerDisclosurePath
        if ($null -eq $disclosure) {
            return
        }

        foreach ($requiredText in @(
                'MIT',
                'Copyright (c) 2026 qingningmneg',
                '保留版权声明和本许可声明')) {
            $disclosure.Contains($requiredText) | Should -Be $true
        }
    }
}
