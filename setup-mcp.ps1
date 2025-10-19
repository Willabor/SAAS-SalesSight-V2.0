# Setup MCP File Management for Claude Code
# This script creates the configuration file for Claude Code MCP servers

$configDir = "C:\Users\wail_\AppData\Roaming\Claude"
$configFile = Join-Path $configDir "claude_desktop_config.json"
$projectPath = "C:\Claude Projects\2025-10-15_SAAS_SaleSight\SAAS-SalesSight"

# Create directory if it doesn't exist
Write-Host "Checking Claude configuration directory..." -ForegroundColor Cyan
if (-not (Test-Path $configDir)) {
    New-Item -ItemType Directory -Path $configDir -Force | Out-Null
    Write-Host "✓ Created directory: $configDir" -ForegroundColor Green
} else {
    Write-Host "✓ Directory exists: $configDir" -ForegroundColor Green
}

# Backup existing config if it exists
if (Test-Path $configFile) {
    $backupFile = "$configFile.backup"
    Copy-Item $configFile $backupFile -Force
    Write-Host "✓ Backed up existing config to: $backupFile" -ForegroundColor Yellow
}

# Create the MCP configuration
$config = @{
    mcpServers = @{
        filesystem = @{
            command = "npx"
            args = @(
                "-y",
                "@modelcontextprotocol/server-filesystem",
                $projectPath
            )
        }
    }
}

# Convert to JSON and save
$jsonConfig = $config | ConvertTo-Json -Depth 10
$jsonConfig | Out-File -FilePath $configFile -Encoding UTF8 -Force

Write-Host ""
Write-Host "✓ MCP configuration created successfully!" -ForegroundColor Green
Write-Host ""
Write-Host "Configuration file location:" -ForegroundColor Cyan
Write-Host "  $configFile" -ForegroundColor White
Write-Host ""
Write-Host "Project directory granted access:" -ForegroundColor Cyan
Write-Host "  $projectPath" -ForegroundColor White
Write-Host ""
Write-Host "Configuration content:" -ForegroundColor Cyan
Get-Content $configFile | Write-Host -ForegroundColor White
Write-Host ""
Write-Host "NEXT STEPS:" -ForegroundColor Yellow
Write-Host "1. Close Claude Code completely (exit the application)" -ForegroundColor White
Write-Host "2. Restart Claude Code" -ForegroundColor White
Write-Host "3. Run the /mcp command to verify the server is loaded" -ForegroundColor White
Write-Host ""
