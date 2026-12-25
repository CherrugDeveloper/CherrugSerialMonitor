Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Get repo root relative to this module's location
$script:moduleRepoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)

function Get-RequiredUtf8Content {
    param([Parameter(Mandatory)][string] $Path)

    $exists = Test-Path -LiteralPath $Path -PathType Leaf
    if (-not $exists) {
        return $null
    }

    return [IO.File]::ReadAllText($Path, [Text.UTF8Encoding]::new($false, $true))
}

function Get-ReadmeFrontMatter {
    param([Parameter(Mandatory)][string] $Content)

    $firstSection = [Text.RegularExpressions.Regex]::Match(
        $Content,
        '(?m)^## ')
    if (-not $firstSection.Success) {
        return $Content
    }
    return $Content.Substring(0, $firstSection.Index)
}

function Get-JoinedPathVariableName {
    param(
        [Parameter(Mandatory)]
        [Management.Automation.Language.ScriptBlockAst] $Ast,
        [Parameter(Mandatory)][string] $ParentVariable,
        [Parameter(Mandatory)][string] $ChildPath
    )

    $variableName = $null
    $assignments = @($Ast.FindAll({
                param($node)
                $node -is [Management.Automation.Language.AssignmentStatementAst] -and
                $node.Operator -eq
                    [Management.Automation.Language.TokenKind]::Equals -and
                $node.Left -is
                    [Management.Automation.Language.VariableExpressionAst]
            }, $true))
    foreach ($assignment in $assignments) {
        $commands = @($assignment.Right.FindAll({
                    param($node)
                    $node -is [Management.Automation.Language.CommandAst] -and
                    $node.GetCommandName() -eq 'Join-Path'
                }, $true))
        foreach ($command in $commands) {
            $binding = Get-StaticCommandBinding -Command $command
            $parent = Get-BoundCommandValue `
                -Binding $binding `
                -ParameterName @('Path')
            if ($null -eq $parent) {
                $parent = Get-BoundCommandValue -Binding $binding -Position 0
            }
            $child = Get-BoundCommandValue `
                -Binding $binding `
                -ParameterName @('ChildPath')
            if ($null -eq $child) {
                $child = Get-BoundCommandValue -Binding $binding -Position 1
            }
            $hasParent = $null -ne $parent -and
                (Test-AstReferencesVariable `
                    -Ast $parent `
                    -VariableName $ParentVariable)
            $childValue = if ($child -is
                [Management.Automation.Language.StringConstantExpressionAst]) {
                $child.Value
            }
            else {
                $null
            }
            $hasChild = [string]::Equals(
                $childValue,
                $ChildPath,
                [StringComparison]::OrdinalIgnoreCase)
            if ($hasParent -and $hasChild) {
                $variableName = $assignment.Left.VariablePath.UserPath
                break
            }
        }
        if ($null -ne $variableName) {
            break
        }
    }

    [string]::IsNullOrEmpty($variableName) | Should -Be $false
    if ([string]::IsNullOrEmpty($variableName)) {
        return $null
    }

    return $variableName
}

function Get-PowerShellAst {
    param([Parameter(Mandatory)][string] $Content)

    $tokens = $null
    $parseErrors = $null
    $ast = [Management.Automation.Language.Parser]::ParseInput(
        $Content,
        [ref] $tokens,
        [ref] $parseErrors)
    @($parseErrors).Count | Should -Be 0
    return $ast
}

function Test-AstReferencesVariable {
    param(
        [Parameter(Mandatory)]
        [Management.Automation.Language.Ast] $Ast,
        [Parameter(Mandatory)][string] $VariableName
    )

    return @($Ast.FindAll({
                param($node)
                $node -is [Management.Automation.Language.VariableExpressionAst] -and
                [string]::Equals(
                    $node.VariablePath.UserPath,
                    $VariableName,
                    [StringComparison]::OrdinalIgnoreCase)
            }, $true)).Count -gt 0
}

function Get-StaticCommandBinding {
    param(
        [Parameter(Mandatory)]
        [Management.Automation.Language.CommandAst] $Command
    )

    return [Management.Automation.Language.StaticParameterBinder]::BindCommand(
        $Command,
        $false)
}

function Get-BoundCommandValue {
    param(
        [Parameter(Mandatory)] $Binding,
        [string[]] $ParameterName = @(),
        [int] $Position = -1
    )

    foreach ($name in $ParameterName) {
        foreach ($key in $Binding.BoundParameters.Keys) {
            if ([string]::Equals(
                    [string]$key,
                    $name,
                    [StringComparison]::OrdinalIgnoreCase)) {
                return $Binding.BoundParameters[$key].Value
            }
        }
    }
    if ($Position -ge 0) {
        $positionKey = [string]$Position
        if ($Binding.BoundParameters.ContainsKey($positionKey)) {
            return $Binding.BoundParameters[$positionKey].Value
        }
    }

    return $null
}

function Test-BoundCommandParameter {
    param(
        [Parameter(Mandatory)] $Binding,
        [Parameter(Mandatory)][string] $ParameterName
    )

    return @($Binding.BoundParameters.Keys | Where-Object {
            [string]::Equals(
                [string]$_,
                $ParameterName,
                [StringComparison]::OrdinalIgnoreCase)
        }).Count -gt 0
}

function Test-GetContentLicenseRead {
    param(
        [Parameter(Mandatory)]
        [Management.Automation.Language.CommandAst] $Command,
        [Parameter(Mandatory)][string] $SourceVariable
    )

    $binding = Get-StaticCommandBinding -Command $Command
    $path = Get-BoundCommandValue `
        -Binding $binding `
        -ParameterName @('LiteralPath', 'Path')
    if ($null -eq $path) {
        $path = Get-BoundCommandValue -Binding $binding -Position 0
    }
    $encoding = Get-BoundCommandValue `
        -Binding $binding `
        -ParameterName @('Encoding')
    $encodingText = if ($null -eq $encoding) {
        $null
    }
    elseif ($encoding -is
        [Management.Automation.Language.StringConstantExpressionAst]) {
        $encoding.Value
    }
    else {
        $encoding.Extent.Text.Trim('"', "'")
    }

    return $null -ne $path -and
        (Test-AstReferencesVariable -Ast $path `
            -VariableName $SourceVariable) -and
        (Test-BoundCommandParameter -Binding $binding -ParameterName 'Raw') -and
        [string]::Equals(
            $encodingText,
            'UTF8',
            [StringComparison]::OrdinalIgnoreCase)
}

function Test-LicenseTransfer {
    param(
        [Parameter(Mandatory)]
        [Management.Automation.Language.ScriptBlockAst] $Ast,
        [Parameter(Mandatory)][string] $SourceVariable,
        [Parameter(Mandatory)][string] $TargetVariable
    )

    $copyCommands = @($Ast.FindAll({
                param($node)
                $node -is [Management.Automation.Language.CommandAst] -and
                $node.GetCommandName() -eq 'Copy-Item'
            }, $true))
    foreach ($command in $copyCommands) {
        $binding = Get-StaticCommandBinding -Command $command
        $source = Get-BoundCommandValue `
            -Binding $binding `
            -ParameterName @('LiteralPath', 'Path')
        $sourceWasNamed = $null -ne $source
        if (-not $sourceWasNamed) {
            $source = Get-BoundCommandValue -Binding $binding -Position 0
        }
        $target = Get-BoundCommandValue `
            -Binding $binding `
            -ParameterName @('Destination')
        if ($null -eq $target) {
            $targetPosition = if ($sourceWasNamed) { 0 } else { 1 }
            $target = Get-BoundCommandValue `
                -Binding $binding `
                -Position $targetPosition
        }
        if ($null -ne $source -and $null -ne $target -and
            (Test-AstReferencesVariable -Ast $source `
                -VariableName $SourceVariable) -and
            (Test-AstReferencesVariable -Ast $target `
                -VariableName $TargetVariable)) {
            return $true
        }
    }

    $copyInvocations = @($Ast.FindAll({
                param($node)
                $node -is [Management.Automation.Language.InvokeMemberExpressionAst] -and
                $node.Member.Extent.Text -eq 'Copy' -and
                $node.Expression -is
                    [Management.Automation.Language.TypeExpressionAst] -and
                $node.Expression.TypeName.FullName -match '^(System\.)?IO\.File$'
            }, $true))
    foreach ($invocation in $copyInvocations) {
        if ($invocation.Arguments.Count -ge 2 -and
            (Test-AstReferencesVariable -Ast $invocation.Arguments[0] `
                -VariableName $SourceVariable) -and
            (Test-AstReferencesVariable -Ast $invocation.Arguments[1] `
                -VariableName $TargetVariable)) {
            return $true
        }
    }

    $licenseContentVariables = @($Ast.FindAll({
                param($node)
                $node -is [Management.Automation.Language.AssignmentStatementAst] -and
                $node.Operator -eq
                    [Management.Automation.Language.TokenKind]::Equals -and
                $node.Left -is
                    [Management.Automation.Language.VariableExpressionAst]
            }, $true) | Where-Object {
                @($_.Right.FindAll({
                            param($node)
                            $node -is [Management.Automation.Language.CommandAst] -and
                            $node.GetCommandName() -eq 'Get-Content'
                        }, $true) | Where-Object {
                        Test-GetContentLicenseRead `
                            -Command $_ `
                            -SourceVariable $SourceVariable
                    }).Count -gt 0
            } | ForEach-Object { $_.Left.VariablePath.UserPath })
    if ($licenseContentVariables.Count -eq 0) {
        return $false
    }

    $setContentCommands = @($Ast.FindAll({
                param($node)
                $node -is [Management.Automation.Language.CommandAst] -and
                $node.GetCommandName() -eq 'Set-Content'
            }, $true))
    foreach ($command in $setContentCommands) {
        $binding = Get-StaticCommandBinding -Command $command
        $target = Get-BoundCommandValue `
            -Binding $binding `
            -ParameterName @('LiteralPath', 'Path')
        $targetWasNamed = $null -ne $target
        if (-not $targetWasNamed) {
            $target = Get-BoundCommandValue -Binding $binding -Position 0
        }
        $value = Get-BoundCommandValue `
            -Binding $binding `
            -ParameterName @('Value')
        if ($null -eq $value) {
            $valuePosition = if ($targetWasNamed) { 0 } else { 1 }
            $value = Get-BoundCommandValue `
                -Binding $binding `
                -Position $valuePosition
        }
        if ($null -eq $target -or $null -eq $value -or
            -not (Test-AstReferencesVariable -Ast $target `
                -VariableName $TargetVariable)) {
            continue
        }
        foreach ($contentVariable in $licenseContentVariables) {
            if (Test-AstReferencesVariable -Ast $value `
                    -VariableName $contentVariable) {
                return $true
            }
        }
    }

    return $false
}

function Test-RequiredPackageOutputReference {
    param(
        [Parameter(Mandatory)]
        [Management.Automation.Language.ScriptBlockAst] $Ast,
        [Parameter(Mandatory)][string] $TargetVariable
    )

    $requiredOutputAssignments = @($Ast.FindAll({
                param($node)
                $node -is [Management.Automation.Language.AssignmentStatementAst] -and
                $node.Left -is [Management.Automation.Language.VariableExpressionAst] -and
                $node.Left.VariablePath.UserPath -eq 'requiredPackageOutputs' -and
                $node.Operator -in @(
                    [Management.Automation.Language.TokenKind]::Equals,
                    [Management.Automation.Language.TokenKind]::PlusEquals)
            }, $true))

    return @($requiredOutputAssignments | Where-Object {
            Test-AstReferencesVariable `
                -Ast $_.Right `
                -VariableName $TargetVariable
        }).Count -gt 0
}

function Test-VariableAssignmentContainsExactString {
    param(
        [Parameter(Mandatory)]
        [Management.Automation.Language.ScriptBlockAst] $Ast,
        [Parameter(Mandatory)][string] $VariableName,
        [Parameter(Mandatory)][string] $ExpectedValue
    )

    $assignments = @($Ast.FindAll({
                param($node)
                $node -is [Management.Automation.Language.AssignmentStatementAst] -and
                $node.Left -is [Management.Automation.Language.VariableExpressionAst] -and
                [string]::Equals(
                    $node.Left.VariablePath.UserPath,
                    $VariableName,
                    [StringComparison]::OrdinalIgnoreCase) -and
                $node.Operator -in @(
                    [Management.Automation.Language.TokenKind]::Equals,
                    [Management.Automation.Language.TokenKind]::PlusEquals)
            }, $true))
    foreach ($assignment in $assignments) {
        $stringValues = @($assignment.Right.FindAll({
                        param($node)
                        $node -is
                            [Management.Automation.Language.StringConstantExpressionAst]
                    }, $true) | ForEach-Object Value)
        if (@($stringValues | Where-Object {
                    [string]::Equals(
                        $_,
                        $ExpectedValue,
                        [StringComparison]::Ordinal)
                }).Count -gt 0) {
            return $true
        }
    }

    return $false
}

# Exported path for external tests that need repo root
$RepoRoot = $moduleRepoRoot
$LicensePath = Join-Path $moduleRepoRoot 'LICENSE'
$ManualBuilderPath = Join-Path $moduleRepoRoot 'scripts/docs/build_commmonitor_manual.py'
$BuildAllPath = Join-Path $moduleRepoRoot 'scripts/Build-All.ps1'
$BuildInstallerPath = Join-Path $moduleRepoRoot 'scripts/Build-Installer.ps1'
$ChineseReadmePath = Join-Path $moduleRepoRoot 'README.md'
$EnglishReadmePath = Join-Path $moduleRepoRoot 'README.en.md'
$InstallerDisclosurePath = Join-Path $moduleRepoRoot 'installer/TEST_CERTIFICATE_AGREEMENT.zh-CN.txt'

function Get-ForbiddenBrandForTest {
    return 'Comm' + 'Monitor ' + (-join [char[]]@(0x4E32, 0x53E3, 0x76D1, 0x63A7, 0x7CBE, 0x7075))
}

Export-ModuleMember -Function Get-RequiredUtf8Content, Get-ReadmeFrontMatter, Get-JoinedPathVariableName, Get-PowerShellAst, Test-AstReferencesVariable, Get-StaticCommandBinding, Get-BoundCommandValue, Test-BoundCommandParameter, Test-GetContentLicenseRead, Test-LicenseTransfer, Test-RequiredPackageOutputReference, Test-VariableAssignmentContainsExactString, Get-ForbiddenBrandForTest -Variable RepoRoot, LicensePath, ManualBuilderPath, BuildAllPath, BuildInstallerPath, ChineseReadmePath, EnglishReadmePath, InstallerDisclosurePath