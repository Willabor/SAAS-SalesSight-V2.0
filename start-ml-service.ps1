# Start ML Service with Replit Database Connection
Write-Host "Starting ML Service with Replit Database..." -ForegroundColor Cyan
Write-Host ""

# Set environment variable for ML service
$env:DATABASE_URL = "postgresql://neondb_owner:npg_vI7GXg8COxhr@ep-damp-rain-adw6htwj.c-2.us-east-1.aws.neon.tech/neondb?sslmode=require"

Write-Host "Environment Configuration:" -ForegroundColor Yellow
Write-Host "  DATABASE: Replit Neon PostgreSQL" -ForegroundColor Green
Write-Host "  PORT: 8000" -ForegroundColor Green
Write-Host ""
Write-Host "Starting ML service..." -ForegroundColor Cyan
Write-Host ""

# Navigate to ml_service directory and start uvicorn
cd ml_service
python -m uvicorn main:app --host 0.0.0.0 --port 8000 --reload
