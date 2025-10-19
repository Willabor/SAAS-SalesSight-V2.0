@echo off
set DATABASE_URL=postgresql://neondb_owner:npg_v17GXg8CQxhr@ep-damp-rain-adw0htwj.c-2.us-east-1.aws.neon.tech/neondb?sslmode=require
set AUTH_PROVIDER=none
set PORT=5000
set NODE_ENV=development

echo Starting server with Replit database connection...
echo Database: %DATABASE_URL%
echo Auth: %AUTH_PROVIDER%
echo Port: %PORT%
echo.

npx tsx server/index.ts
