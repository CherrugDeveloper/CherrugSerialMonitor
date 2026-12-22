# Test regex pattern for markdown links - debug
$content = "# Chinese fixture`n[English](README.en.md)"

# Test different patterns
Write-Host "Testing different patterns..."
Write-Host ""

# Pattern 1: Simple
$p1 = '\]\([^)]+\)'  # Match ](...) 
Write-Host "Pattern 1: $p1"
Write-Host "IsMatch: $(([regex]::IsMatch($content, $p1)))"
Write-Host ""

# Pattern 2: With escaped target
$target = "README.en.md"
$escapedTarget = [regex]::Escape($target)
$p2 = '\]\(' + $escapedTarget + '\)'  # ](README.en.md)
Write-Host "Pattern 2: $p2"
Write-Host "IsMatch: $(([regex]::IsMatch($content, $p2)))"
Write-Host ""

# Pattern 3: With word boundary before
$p3 = '\[.*?\]\(' + $escapedTarget + '\)'  # [...](README.en.md)
Write-Host "Pattern 3: $p3"
Write-Host "IsMatch: $(([regex]::IsMatch($content, $p3)))"
Write-Host ""

# Pattern 4: What the current script uses (with backslashes)
$p4 = '\]\\(\\s*<?(?:\\./)?' + $escapedTarget + '(?:#[^>\s)]*)?>?(?:\s+"[^"]*")?\\s*\)'
Write-Host "Pattern 4 (current): $p4"
Write-Host "IsMatch: $(([regex]::IsMatch($content, $p4)))"
Write-Host ""

# Pattern 5: Fixed - single backslash
$p5 = '\]\(\\s*<?(?:\\./)?' + $escapedTarget + '(?:#[^>\s)]*)?>?(?:\s+"[^"]*")?\s*\)'
Write-Host "Pattern 5 (fixed): $p5"
Write-Host "IsMatch: $(([regex]::IsMatch($content, $p5)))"
Write-Host ""

# Pattern 6: Correct version
$p6 = '\]\(\\s*<?(?:\\./)?' + $escapedTarget + '(?:#[^>\s)]*)?>?(?:\s+"[^"]*")?\s*\)'
Write-Host "Pattern 6: $p6"
Write-Host "IsMatch: $(([regex]::IsMatch($content, $p6)))"
Write-Host ""

# The actual pattern needed - simpler
$p7 = '\]\(' + $escapedTarget + '\)'
Write-Host "Pattern 7 (simple 1): $p7"
Write-Host "IsMatch: $(([regex]::IsMatch($content, $p7)))"
Write-Host ""

# Check if the content has the pattern we're looking for
Write-Host "Checking content directly..."
Write-Host "Has ] with paren: $([regex]::IsMatch($content, '\]\('))"
Write-Host "Has target in parens: $([regex]::IsMatch($content, '\]\(' + $escapedTarget + '\)\)'))"