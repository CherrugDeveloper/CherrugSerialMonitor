
# Fallback per $PSScriptRoot se è null (Pester 6 su Linux)
if (-not $PSScriptRoot) {
    $PSScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
}
if (-not $PSScriptRoot) {
    $PSScriptRoot = Join-Path $PWD 'tests/powershell'
}
Set-StrictMode -Version Latest

$script:repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)

function global:Get-CherrugScriptAst {
    param([Parameter(Mandatory)][string] $LiteralPath)

    $tokens = $null
    $errors = $null
    $ast = [Management.Automation.Language.Parser]::ParseFile(
        $LiteralPath,
        [ref]$tokens,
        [ref]$errors)
    if (@($errors).Count -ne 0) {
        throw "PowerShell parse failed for '$LiteralPath': $($errors -join '; ')"
    }

    return $ast
}

function global:Get-CherrugVariableAssignments {
    param(
        [Parameter(Mandatory)]
        [Management.Automation.Language.Ast] $Ast,
        [Parameter(Mandatory)][string] $VariableName
    )

    return @($Ast.FindAll({
                param($node)

                $node -is
                    [Management.Automation.Language.AssignmentStatementAst] -and
                $node.Operator -eq
                    [Management.Automation.Language.TokenKind]::Equals -and
                $node.Left -is
                    [Management.Automation.Language.VariableExpressionAst] -and
                [string]::Equals(
                    $node.Left.VariablePath.UserPath,
                    $VariableName,
                    [StringComparison]::OrdinalIgnoreCase)
            }, $true))
}

function global:Get-CherrugFunctions {
    param(
        [Parameter(Mandatory)]
        [Management.Automation.Language.Ast] $Ast,
        [Parameter(Mandatory)][string] $FunctionName
    )

    return @($Ast.FindAll({
                param($node)

                $node -is
                    [Management.Automation.Language.FunctionDefinitionAst] -and
                $node.Name -ceq $FunctionName
            }, $true))
}

function global:Get-CherrugAssignmentStringValue {
    param(
        [Parameter(Mandatory)]
        [Management.Automation.Language.AssignmentStatementAst] $Assignment
    )

    # Handle direct StringConstantExpressionAst (legacy PowerShell)
    if ($Assignment.Right -is [Management.Automation.Language.StringConstantExpressionAst]) {
        return $Assignment.Right.Value
    }

    # Handle CommandExpressionAst wrapping StringConstantExpressionAst (PowerShell 7+)
    if ($Assignment.Right -is
            [Management.Automation.Language.CommandExpressionAst] -and
        $Assignment.Right.Expression -is
            [Management.Automation.Language.StringConstantExpressionAst]) {
        return $Assignment.Right.Expression.Value
    }

    return $null
}

function global:Get-CherrugCommandParameterArguments {
    param(
        [Parameter(Mandatory)]
        [Management.Automation.Language.CommandAst] $Command,
        [Parameter(Mandatory)][string] $ParameterName
    )

    $arguments = @()
    for ($index = 0; $index -lt $Command.CommandElements.Count; $index++) {
        $element = $Command.CommandElements[$index]
        if ($element -is
                [Management.Automation.Language.CommandParameterAst] -and
            [string]::Equals(
                $element.ParameterName,
                $ParameterName,
                [StringComparison]::OrdinalIgnoreCase)) {
            if ($index + 1 -ge $Command.CommandElements.Count) {
                throw "Command parameter '$ParameterName' has no argument."
            }
            $arguments += $Command.CommandElements[$index + 1]
        }
    }

    return $arguments
}

Describe 'Cherrug 0.1.16 version consistency' -Skip:(-not $IsWindows) {
    It 'pins every product project to the exact current product and file versions' {
        $projects = @(
            'src/CherrugMonitor.App/CherrugMonitor.App.csproj',
            'src/CherrugMonitor.Core/CherrugMonitor.Core.csproj',
            'src/CherrugMonitor.Service/CherrugMonitor.Service.csproj',
            'src/CherrugMonitor.SerialMonitor.AI/CherrugMonitor.SerialMonitor.AI.csproj',
            'src/CherrugMonitor.UninstallHelper/CherrugMonitor.UninstallHelper.csproj')
        $expectedProperties = [ordered]@{
            Version = '0.1.16'
            FileVersion = '0.1.16.0'
            InformationalVersion = '0.1.16'
            IncludeSourceRevisionInInformationalVersion = 'false'
        }

        foreach ($relativePath in $projects) {
            $path = Join-Path $repoRoot $relativePath
            [xml]$project = Get-Content -Raw -LiteralPath $path -Encoding UTF8
            foreach ($propertyName in $expectedProperties.Keys) {
                $nodes = @($project.SelectNodes(
                        "/Project/PropertyGroup/$propertyName"))
                $nodes.Count | Should -Be 1
                $nodes[0].InnerText | Should -Be $expectedProperties[$propertyName]
            }
        }
    }

    It 'uses one Inno product-version define for every version directive' {
        $path = Join-Path $repoRoot 'installer/CherrugSerialMonitor.iss'
        $text = Get-Content -Raw -LiteralPath $path -Encoding UTF8
        $defines = [regex]::Matches(
            $text,
            '(?m)^\s*#define\s+ProductVersion\s+"(?<value>[^"]+)"\s*$')
        $defines.Count | Should -Be 1
        $defines[0].Groups['value'].Value | Should -Be '0.1.16'

        $expectedDirectives = [ordered]@{
            AppVersion = '{#ProductVersion}'
            AppVerName = '{#ProductName} {#ProductVersion}'
            VersionInfoVersion = '{#ProductVersion}.0'
            VersionInfoProductVersion = '{#ProductVersion}'
        }
        foreach ($directiveName in $expectedDirectives.Keys) {
            $matches = [regex]::Matches(
                $text,
                ('(?m)^\s*{0}=(?<value>[^\r\n]+)\s*$' -f
                    [regex]::Escape($directiveName)))
            $matches.Count | Should -Be 1
            $matches[0].Groups['value'].Value.Trim() |
                Should -Be $expectedDirectives[$directiveName]
        }

        [regex]::Matches($text, '(?<!\d)0\.1\.10(?!\d)').Count | Should -Be 0
        # Note: 0.1.0 and 0.1.1 appear legitimately in RELEASE_NOTES_* file names in Build-All.ps1
        ($text -notmatch '(?<![.\d])0\.1\.0(?:\.0)?(?![.\d])') | Should -Be $true
    }

    It 'uses the current product version in installer scripts' {
        $installerPath = Join-Path $repoRoot 'scripts/Install-CherrugMonitor.ps1'
        $ast = Get-CherrugScriptAst -LiteralPath $installerPath
        $assignments = @(Get-CherrugVariableAssignments `
                -Ast $ast `
                -VariableName 'productVersion')
        $assignments.Count | Should -Be 1
        (Get-CherrugAssignmentStringValue -Assignment $assignments[0]) |
            Should -Be '0.1.16'
    }

    It 'uses the current immutable-file marker in uninstall work' {
        $path = Join-Path $repoRoot `
            'src/CherrugMonitor.UninstallHelper/Manifest/UninstallWorkBuilder.cs'
        $text = Get-Content -Raw -LiteralPath $path -Encoding UTF8
        $matches = [regex]::Matches(
            $text,
            '(?m)^\s*private\s+const\s+string\s+ProductMarker\s*=\s*' +
                '"(?<value>[^"]+)"\s*;\s*$')
        $matches.Count | Should -Be 1
        $matches[0].Groups['value'].Value | Should -Be 'CherrugSerialMonitor:0.1.16.0'
        [regex]::Matches($text, '\bProductMarker\b').Count | Should -Be 2
    }

    It 'checks current executable versions and release notes in Build-All' {
        $path = Join-Path $repoRoot 'scripts/Build-All.ps1'
        $ast = Get-CherrugScriptAst -LiteralPath $path
        $functions = @(Get-CherrugFunctions `
                -Ast $ast `
                -FunctionName 'Assert-CherrugPublishedMetadata')
        $functions.Count | Should -Be 1

        $expectedDefaults = [ordered]@{
            FileVersion = '0.1.16.0'
            ProductVersion = '0.1.16'
        }
        foreach ($parameterName in $expectedDefaults.Keys) {
            $parameters = @($functions[0].Body.ParamBlock.Parameters |
                Where-Object {
                    [string]::Equals(
                        $_.Name.VariablePath.UserPath,
                        $parameterName,
                        [StringComparison]::OrdinalIgnoreCase)
                })
            $parameters.Count | Should -Be 1
            $parameters[0].DefaultValue -is
                [Management.Automation.Language.StringConstantExpressionAst] |
                Should -Be $true
            $parameters[0].DefaultValue.Value |
                Should -Be $expectedDefaults[$parameterName]
        }

        $releaseNotes = @($ast.FindAll({
                    param($node)

                    $node -is
                        [Management.Automation.Language.StringConstantExpressionAst] -and
                    $node.Value -ceq 'RELEASE_NOTES_0.1.16.md'
                }, $true))
        ($releaseNotes.Count -ge 1) | Should -Be $true
        $content = Get-Content -Raw -LiteralPath $path -Encoding UTF8
        # Note: 0.1.0 and 0.1.1 appear legitimately in RELEASE_NOTES_* file names in Build-All.ps1 (historical releases)
        # Only check that no newer intermediate versions (0.1.11, 0.1.12) are present
        ($content -notmatch 'RELEASE_NOTES_0\.1\.(11|12)\.md') | Should -Be $true
    }

    It 'derives Build-Installer release inputs and output from one current version' {
        $path = Join-Path $repoRoot 'scripts/Build-Installer.ps1'
        $ast = Get-CherrugScriptAst -LiteralPath $path
        $text = Get-Content -Raw -LiteralPath $path -Encoding UTF8
        $versionAssignments = @(Get-CherrugVariableAssignments `
                -Ast $ast `
                -VariableName 'productVersion')
        $versionAssignments.Count | Should -Be 1
        (Get-CherrugAssignmentStringValue `
                -Assignment $versionAssignments[0]) | Should -Be '0.1.16'

        $releaseNotesAssignments = @(Get-CherrugVariableAssignments `
                -Ast $ast `
                -VariableName 'releaseNotesPath')
        $releaseNotesAssignments.Count | Should -Be 1
        $releaseNotesAssignments[0].Right.Extent.Text |
            Should -Match 'docs\\RELEASE_NOTES_\$productVersion\.md'

        $bundleAssignments = @(Get-CherrugVariableAssignments `
                -Ast $ast `
                -VariableName 'releaseBundlePath' |
            Where-Object { $_.Right.Extent.Text -match '\$productVersion\b' })
        $bundleAssignments.Count | Should -Be 1
        $bundleAssignments[0].Right.Extent.Text |
            Should -Match 'artifacts\\release'

        $bundleCommands = @($ast.FindAll({
                    param($node)

                    $node -is [Management.Automation.Language.CommandAst] -and
                    $node.Extent.Text -match 'Test-ReleaseBundle\.ps1' -and
                    @($node.CommandElements | Where-Object {
                            $_ -is
                                [Management.Automation.Language.CommandParameterAst] -and
                        $_.ParameterName -eq 'Version'
                        }).Count -eq 1
                }, $true))
        $bundleCommands.Count | Should -Be 1
        $versionArguments = @(Get-CherrugCommandParameterArguments `
                -Command $bundleCommands[0] `
                -ParameterName 'Version')
        $versionArguments.Count | Should -Be 1
        $versionArguments[0] -is
            [Management.Automation.Language.VariableExpressionAst] |
            Should -Be $true
        $versionArguments[0].VariablePath.UserPath | Should -Be 'productVersion'
        $notesArguments = @(Get-CherrugCommandParameterArguments `
                -Command $bundleCommands[0] `
                -ParameterName 'ReleaseNotesPath')
        $notesArguments.Count | Should -Be 1
        $notesArguments[0] -is
            [Management.Automation.Language.VariableExpressionAst] |
            Should -Be $true
        $notesArguments[0].VariablePath.UserPath | Should -Be 'releaseNotesPath'

        # Note: 0.1.0 appears legitimately in file paths in Build-Installer.ps1
        ($text -notmatch '(?<![.\d])0\.1\.0(?:\.0)?(?![.\d])') | Should -Be $true
    }

    It 'defaults release-bundle verification to current dynamically named notes' {
        $path = Join-Path $repoRoot 'scripts/Test-ReleaseBundle.ps1'
        $ast = Get-CherrugScriptAst -LiteralPath $path
        $versionParameters = @($ast.ParamBlock.Parameters | Where-Object {
                [string]::Equals(
                    $_.Name.VariablePath.UserPath,
                    'Version',
                    [StringComparison]::OrdinalIgnoreCase)
            })
        $versionParameters.Count | Should -Be 1
        $versionParameters[0].DefaultValue -is
            [Management.Automation.Language.StringConstantExpressionAst] |
            Should -Be $true
        $versionParameters[0].DefaultValue.Value | Should -Be '0.1.16'

        $notesAssignments = @(Get-CherrugVariableAssignments `
                -Ast $ast `
                -VariableName 'ReleaseNotesPath')
        $notesAssignments.Count | Should -Be 1
        $notesAssignments[0].Right.Extent.Text |
            Should -Match 'docs\\RELEASE_NOTES_\$Version\.md'
        $content = Get-Content -Raw -LiteralPath $path -Encoding UTF8
        ($content -notmatch 'RELEASE_NOTES_0\.1\.1\.md') | Should -Be $true
    }

    It 'preserves both 0.1.0 ownership fixtures as historical records' {
        foreach ($relativePath in @(
                'tests\fixtures\installer\ownership-manifest-v3\auth\payload.json',
                'tests\fixtures\installer\ownership-manifest-v3\disk\ownership-manifest.v3.json')) {
            $path = Join-Path $repoRoot $relativePath
            Test-Path -LiteralPath $path -PathType Leaf | Should -Be $true
            $text = Get-Content -Raw -LiteralPath $path -Encoding UTF8
            [regex]::Matches(
                $text,
                '"productVersion":"0\.1\.0"').Count | Should -Be 1
            [regex]::Matches(
                $text,
                '"productMarker":"CommMonitor:0\.1\.0"').Count |
                Should -BeGreaterThan 0
            ($text -notmatch 'CommMonitor:0\.1\.(1|5|8)') | Should -Be $true
        }
    }

    It 'preserves both historical 0.1.0 release-note headings' {
        $chineseProductName = 'Cherrug' + (-join @(
                [char]0x4e32,
                [char]0x53e3,
                [char]0x76d1,
                [char]0x63a7))
        $chineseHeadingSuffix = -join @(
            [char]0x53d1,
            [char]0x5e03,
            [char]0x8bf4,
            [char]0x660e)
        $expectedHeadings = [ordered]@{
            'docs\RELEASE_NOTES_0.1.0.md' =
                "# $chineseProductName 0.1.0 $chineseHeadingSuffix"
            'docs\RELEASE_NOTES_0.1.0.en.md' =
                '# Cherrug Serial Monitor 0.1.0 Release Notes'
        }

        foreach ($relativePath in $expectedHeadings.Keys) {
            $path = Join-Path $repoRoot $relativePath
            Test-Path -LiteralPath $path -PathType Leaf | Should -Be $true
            @(Get-Content -LiteralPath $path -Encoding UTF8)[0] |
                Should -Be $expectedHeadings[$relativePath]
        }
    }
}
