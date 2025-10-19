# Local Development Setup - Connected to Replit Database

## ✅ Setup Complete!

You can now work locally in Cursor while using your existing Replit (Neon) database with all the real data!

---

## What Was Set Up

### 1. Environment Configuration

**Main Application** (`.env`):
- ✅ Connected to Replit's Neon PostgreSQL database
- ✅ Auth disabled (`AUTH_PROVIDER=none`) for local development
- ✅ Port 5000 for Node server

**ML Service** (`ml_service/.env`):
- ✅ Connected to same Replit database
- ✅ Port 8000 for ML service

### 2. Project Index Files (Cursor-like)

Created two index files for quick code navigation:
- ✅ `.claude-index.json` - Project structure, data flows, tech stack
- ✅ `.claude-symbols.md` - Function/class index with line numbers

### 3. Dependencies

- ✅ npm packages installed (528 packages)

### 4. Startup Scripts

- ✅ `start-local.cmd` - Windows batch script to start server with env vars

---

## How to Start the Server

### Option 1: Use the Batch Script (Recommended for Windows)

```cmd
start-local.cmd
```

This will:
- Set all environment variables
- Start the Node server on port 5000
- Connect to Replit database

### Option 2: Manual Start in PowerShell

```powershell
$env:DATABASE_URL="postgresql://neondb_owner:npg_v17GXg8CQxhr@ep-damp-rain-adw0htwj.c-2.us-east-1.aws.neon.tech/neondb?sslmode=require"
$env:AUTH_PROVIDER="none"
$env:PORT="5000"
$env:NODE_ENV="development"

npx tsx server/index.ts
```

### Option 3: Start with ML Service

In two separate terminals:

**Terminal 1 - Node Server:**
```cmd
start-local.cmd
```

**Terminal 2 - ML Service:**
```cmd
cd ml_service
python -m uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

---

## Testing the Setup

Once the server is running, test these endpoints:

### Node Server Health Check
```bash
curl http://localhost:5000/api/health
```

Expected response:
```json
{"status":"ok","message":"Server is running"}
```

### Auth User (no-auth mode)
```bash
curl http://localhost:5000/api/auth/user
```

Expected: Returns a dev user in no-auth mode

### ML Service Health (if running)
```bash
curl http://localhost:8000/health
```

---

## Important Notes

### ⚠️ Database Connection
- You're connected to the **LIVE Replit/Neon database**
- All data is REAL production/staging data
- **DO NOT run migrations** (`npm run db:push`) - this could break production
- Be careful with DELETE operations

### ⚠️ Windows Compatibility Issue
The server code binds to `0.0.0.0` with `reusePort: true` (line 64-67 in `server/index.ts`).

This works on Linux/Replit but can cause issues on Windows. If you encounter binding errors, you may need to:
1. Change `host: "0.0.0.0"` to `host: "127.0.0.1"` or `host: "localhost"`
2. Remove `reusePort: true` option

**Current workaround**: Use the provided `start-local.cmd` script

### Auth Disabled
- `AUTH_PROVIDER=none` means authentication is bypassed
- All API endpoints are accessible without login
- Useful for local testing
- **DO NOT deploy with this setting!**

---

## Next Steps: Analyzing the Optimizer

Now that the environment is set up, you want to analyze the **optimizer file** that handles restocking.

### Which Optimizer?

Based on my project scan, you have **two optimizers**:

1. **`ml_service/models/prepack_optimizer.py`** (579 lines)
   - Bin packing optimizer
   - Coverage-based approach
   - Method: `optimize_color_aware()`

2. **`ml_service/models/profit_based_optimizer.py`** (673 lines) ⭐ **Phase 2 - NEWER**
   - **Profit maximization optimizer**
   - Calculates: net_profit, ROI, profitability_tier
   - Methods:
     - `calculate_net_profit()`
     - `calculate_expected_revenue()`
     - `calculate_holding_cost()`
     - `calculate_opportunity_cost()`
     - `optimize_color_aware()`

### Which One Are You Using?

According to `ml_service/main.py` (line 792), the **profit_based_optimizer** is currently active:
```python
profit_optimizer: ProfitBasedPrepackOptimizer = ProfitBasedPrepackOptimizer()
```

And the `/api/ml/prepack-batch-recommendations` endpoint uses:
```python
profit_optimizer.optimize_color_aware()
```

### To Test the Optimizer Locally

1. **Start both services** (Node + ML)
2. **Make a request** to the optimizer endpoint:

```bash
curl -X POST http://localhost:5000/api/prepack/batch-recommendations \
  -H "Content-Type: application/json" \
  -d '{
    "filters": {},
    "target_days_supply": 90
  }'
```

This will:
- Query your Replit database for styles needing restock
- For each style, fetch SKU financial data
- Run the profit optimizer
- Return recommendations with profit analysis

---

## Files Reference

| Purpose | File |
|---------|------|
| **Environment Config** | `.env`, `ml_service/.env` |
| **Startup Script** | `start-local.cmd` |
| **Project Index** | `.claude-index.json`, `.claude-symbols.md` |
| **Profit Optimizer** | `ml_service/models/profit_based_optimizer.py` |
| **Old Optimizer** | `ml_service/models/prepack_optimizer.py` |
| **ML Service API** | `ml_service/main.py` |
| **Node API** | `server/routes.ts` |
| **Database Layer** | `server/storage.ts` |

---

## Ready to Work!

You're all set to:
1. ✅ Work in Cursor locally
2. ✅ Use real Replit database data
3. ✅ Test the profit optimizer
4. ✅ Make changes and test immediately

**What would you like to analyze or modify in the optimizer?**

Common tasks:
- Review profit calculation formulas
- Adjust holding cost rates
- Modify optimization logic
- Test with specific styles/SKUs
- Debug edge cases
- Improve performance
