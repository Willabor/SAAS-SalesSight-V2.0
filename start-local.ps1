# Start SalesSight locally with Replit database connection
Write-Host "Starting SalesSight with Replit Database..." -ForegroundColor Cyan
Write-Host ""

# Set environment variables
$env:DATABASE_URL = "postgresql://neondb_owner:npg_vI7GXg8COxhr@ep-damp-rain-adw6htwj.c-2.us-east-1.aws.neon.tech/neondb?sslmode=require"
$env:AUTH_PROVIDER = "none"
$env:PORT = "5000"
$env:NODE_ENV = "development"

Write-Host "Environment Configuration:" -ForegroundColor Yellow
Write-Host "  DATABASE: Replit Neon PostgreSQL" -ForegroundColor Green
Write-Host "  AUTH: Disabled (no-auth mode)" -ForegroundColor Green
Write-Host "  PORT: 5000" -ForegroundColor Green
Write-Host ""
Write-Host "Starting Node server..." -ForegroundColor Cyan
Write-Host ""

# Start the server
npx tsx server/index.ts
