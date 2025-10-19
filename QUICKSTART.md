# Quick Start Guide - Local Development

## 🚀 Start the Server (Choose One Method)

### Method 1: PowerShell Script (Recommended)
```powershell
.\start-local.ps1
```

### Method 2: Command Prompt
```cmd
start-local.cmd
```

### Method 3: Manual PowerShell
```powershell
$env:DATABASE_URL="postgresql://neondb_owner:npg_v17GXg8CQxhr@ep-damp-rain-adw0htwj.c-2.us-east-1.aws.neon.tech/neondb?sslmode=require"
$env:AUTH_PROVIDER="none"
$env:PORT="5000"
$env:NODE_ENV="development"
npx tsx server/index.ts
```

---

## ✅ Verify It's Working

Open a new terminal and test:

```bash
# Test Node server
curl http://localhost:5000/api/health

# Test auth (should return dev user)
curl http://localhost:5000/api/auth/user

# Test database (get item count)
curl http://localhost:5000/api/stats/item-list
```

---

## 🔬 Test the Profit Optimizer

### 1. Start ML Service (in a separate terminal)

```bash
cd ml_service
python -m uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

Test ML service:
```bash
curl http://localhost:8000/health
```

### 2. Get Prepack Recommendations

```bash
curl -X POST http://localhost:5000/api/prepack/batch-recommendations \
  -H "Content-Type: application/json" \
  -d '{"filters":{},"target_days_supply":90}'
```

This will:
- Query real Replit database data
- Run profit optimization
- Return recommendations with ROI analysis

---

## 🐛 Troubleshooting

### "Cannot find module 'express'"
Run: `npm install`

### "DATABASE_URL must be set"
Make sure you're using one of the startup scripts above

### "ENOTSUP: operation not supported on socket 0.0.0.0:5000"
The server is trying to bind to 0.0.0.0 which doesn't work on Windows.

**Quick fix**: Edit `server/index.ts` line 66:
```typescript
// Change from:
host: "0.0.0.0",

// To:
host: "localhost",
```

### Port 5000 Already in Use
```bash
# Windows - find and kill process on port 5000
netstat -ano | findstr :5000
taskkill /PID <PID> /F
```

---

## 📂 What You're Connected To

- **Database**: Replit's Neon PostgreSQL (LIVE DATA)
- **Tables**: 27 tables with real production data
- **SKUs**: 7,583 SKUs with financial data
- **Auth**: Disabled for local development

⚠️ **IMPORTANT**: Don't run `npm run db:push` - it will modify production!

---

## 🎯 Ready to Work!

Now you can:
1. ✅ Analyze the optimizer code
2. ✅ Test with real data
3. ✅ Make changes locally
4. ✅ Debug issues

**Optimizer Files**:
- Active: `ml_service/models/profit_based_optimizer.py`
- Old: `ml_service/models/prepack_optimizer.py`

What would you like to analyze first?
