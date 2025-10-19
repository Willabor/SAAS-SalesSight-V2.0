# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Purpose

**SalesSight** - A full-stack retail SAAS application for processing, managing, and analyzing retail inventory and sales data with AI-powered insights. Features include Excel file upload/parsing, inventory management across 8 store locations, sales transaction processing, ML-powered transfer recommendations, product segmentation, profit-based prepack optimization, and comprehensive analytics dashboards.

## Development Commands

### Primary Commands
- **Development (Full Stack)**: `npm run dev` - Starts both Node.js server (port 5000) and Python ML service (port 8000) concurrently
- **Development (Node Only)**: `npm run dev:no-ml` - Starts only the Node.js server without ML service
- **Development (ML Only)**: `npm run dev:ml` - Starts only the Python ML service
- **Build**: `npm run build` - Builds client (Vite) and server (esbuild) for production
- **Production**: `npm start` - Runs production build
- **Type Checking**: `npm run check` - Runs TypeScript compiler

### Database Commands
- **Push Schema**: `npm run db:push` - Pushes Drizzle schema changes to database (⚠️ no migrations folder)
- **Generate Migrations**: `npm run db:generate` - Generates migration files (not actively used)

### ML Commands
- **Install ML Dependencies**: `npm run ml:install` - Installs Python dependencies from requirements.txt
- **Train ML Model**: `npm run ml:train` - Manually trains transfer prediction model

### Windows-Specific Scripts
- **Start Full Stack**: `.\start-local.ps1` - PowerShell script to start both services with correct environment variables
- **Start ML Service**: `.\start-ml-service.ps1` - PowerShell script to start ML service with Replit database connection

## Architecture Overview

This is a **hybrid full-stack application** combining:
- **Frontend**: React 18 + TypeScript (Vite)
- **Backend**: Node.js + Express
- **ML Service**: Python + FastAPI (separate microservice)
- **Database**: PostgreSQL (Neon serverless)

### Multi-Service Architecture

The application runs **two separate servers**:

1. **Node.js Server (Port 5000)**:
   - Express REST API
   - Serves React SPA via Vite (dev) or static files (prod)
   - Handles auth, file uploads, CRUD operations
   - Proxies ML requests to Python service

2. **Python ML Service (Port 8000)**:
   - FastAPI microservice
   - ML models for transfer predictions, product segmentation, prepack optimization
   - Runs independently with hot-reload (`uvicorn --reload`)
   - Shares same PostgreSQL database with Node backend

**Communication Flow**:
```
Browser → Node Server (5000) → ML Service (8000) → Database
         ↓                      ↓
      Database              ML Models
```

### Tech Stack Details

**Frontend:**
- React 18 with TypeScript (via Vite)
- Wouter for routing (lightweight, not React Router)
- TanStack Query (React Query) for server state management
- shadcn/ui component library (48 components, ~15 actively used)
- Tailwind CSS with custom design tokens
- SheetJS (xlsx) for Excel file processing
- Recharts for data visualization
- React Hook Form + Zod validation

**Backend (Node.js):**
- Express.js web framework
- Drizzle ORM with Neon serverless PostgreSQL (WebSocket-based)
- express-session with PostgreSQL session store (connect-pg-simple)
- Replit OAuth authentication (optional, can run in no-auth mode)
- Zod validation (shared with frontend via `shared/schema.ts`)

**ML Service (Python):**
- FastAPI web framework
- TabPFN (Tabular Prior-Fitted Network) for transfer predictions
- scikit-learn for product segmentation
- Pandas for data processing
- psycopg2 for PostgreSQL connection
- Models cached in `ml_cache/models/` directory

### Project Structure

```
├── client/                        # Frontend React application
│   ├── src/
│   │   ├── components/
│   │   │   ├── ui/               # shadcn/ui components (48 total)
│   │   │   ├── excel-formatter.tsx
│   │   │   ├── inventory-turnover-dashboard.tsx  # Prepack recommendations UI
│   │   │   └── ...               # Other feature components
│   │   ├── pages/
│   │   │   ├── dashboard.tsx     # Main landing page
│   │   │   ├── item-list.tsx     # Item management
│   │   │   ├── google-marketing.tsx  # ML product segmentation UI
│   │   │   ├── ml-settings-log.tsx   # ML training history
│   │   │   ├── warehouse-analytics.tsx
│   │   │   └── ...               # 7 total pages
│   │   ├── lib/
│   │   │   ├── excel-processor.ts    # Excel parsing & validation
│   │   │   ├── formatters.ts         # Complex Excel formatting (760 lines)
│   │   │   ├── api.ts                # API client
│   │   │   └── excel-export.ts       # Multi-sheet Excel export
│   │   ├── hooks/                # Custom React hooks
│   │   ├── App.tsx               # Root component with routing
│   │   └── main.tsx              # Entry point
│
├── server/                        # Backend Express API
│   ├── index.ts                  # Server entry point
│   ├── routes.ts                 # 30+ REST API endpoints
│   ├── storage.ts                # Database layer (implements IStorage interface)
│   ├── db.ts                     # Drizzle connection (Neon WebSocket driver)
│   ├── replitAuth.ts             # Optional Replit OAuth setup
│   └── vite.ts                   # Vite dev middleware
│
├── ml_service/                    # Python ML microservice (FastAPI)
│   ├── main.py                   # FastAPI entry point (840 lines)
│   ├── config.py                 # ML service configuration
│   ├── models/
│   │   ├── transfer_predictor.py       # TabPFN transfer recommendations
│   │   ├── segmentation_predictor.py   # Product segmentation ML
│   │   ├── prepack_optimizer.py        # Bin packing optimization
│   │   └── profit_based_optimizer.py   # Profit-maximizing prepack solver
│   ├── utils/
│   │   ├── database.py           # PostgreSQL connection
│   │   ├── data_extraction.py    # SQL queries for ML features
│   │   ├── feature_engineering.py
│   │   └── prepack_data.py       # Prepack-specific data queries
│   ├── requirements.txt          # Python dependencies
│   └── ml_cache/models/          # Trained model cache (gitignored)
│
├── shared/
│   └── schema.ts                 # Drizzle schemas + Zod validation (shared types)
│
├── scripts/                       # Database maintenance scripts
│   ├── fix-sku-mismatch-v3-step*.sql   # Multi-step SKU fix scripts
│   ├── populate-financial-data.sql
│   └── diagnose-*.sql            # Diagnostic queries
│
├── docs/                          # Technical documentation
│   ├── PROFIT-CALCULATION-FIX-SUMMARY.md
│   ├── integrations/
│   ├── deployment/
│   └── implementation-status/
│
├── package.json                   # Node.js dependencies & scripts
├── requirements.txt               # Python ML dependencies
├── drizzle.config.ts             # Drizzle ORM configuration
├── vite.config.ts                # Vite build configuration
└── tailwind.config.ts            # Tailwind CSS configuration
```

### Database Architecture

**PostgreSQL via Neon Serverless (WebSocket driver required)**

**Core Tables:**
- `item_list` (22 fields) - Inventory items with quantities across 8 store locations (GM, HM, NM, LM, MM, PM, HQ, Available), pricing, dates, metadata
- `sales_transactions` (9 fields) - Sales records with receipt info, SKU, pricing, store
- `upload_history` (8 fields) - Tracks file uploads with success/failure statistics
- `users` (6 fields) - User accounts with OAuth data (optional, can run without auth)
- `sessions` - PostgreSQL-backed session storage

**Receiving History Tables:**
- `receiving_vouchers` - QuickBooks receiving vouchers (voucher number, date, store, vendor, totals)
- `receiving_lines` - Line items for each voucher (item details, qty, cost)

**ML-Related Tables:**
- `sku_financial_data` - Financial metrics per SKU (avg_selling_price, unit_cost, profit_per_unit, margin_pct, velocity metrics, current_inventory, days_of_supply)
- `vendor_pricing` - Historical vendor pricing data
- `sku_profit_analysis` - Profit analysis results
- `ml_settings_log` - ML model training history (model_version, settings_snapshot, training_days, test_accuracy, training_status)
- `prepack_recommendation_log` - Prepack recommendation history
- `vendor_prepack_config` - Prepack box configurations per vendor/style/color
- `warehouse_distribution` - Distribution plans for prepacks

**Vendor Tables:**
- `vendors` - Vendor master data
- `vendor_size_runs` - Size distribution patterns per vendor

**Key Database Patterns:**
- **Schema location**: `shared/schema.ts` (shared between client/server for type consistency)
- **Storage interface**: `server/storage.ts` exports `storage` singleton implementing `IStorage`
- **All database operations** go through the storage layer, never directly via `db`
- **No migrations folder** - using `drizzle-kit push` directly (⚠️ risky for production)
- **Connection**: Neon serverless WebSocket driver (`ws` package required)

### Import Aliases

- `@/` → `client/src/`
- `@shared/` → `shared/`
- `@assets/` → `attached_assets/`

## Key Workflows & Data Flows

### Excel Upload Flow (Item List)
1. User selects Excel file → `client/src/components/excel-formatter.tsx`
2. Client parses with SheetJS → `client/src/lib/excel-processor.ts`
3. Validation with Zod schemas → `shared/schema.ts`
4. API request → `POST /api/upload/item-list` → `server/routes.ts`
5. Storage layer → `server/storage.ts` (createItemList or upsertItemList)
6. Database insertion → `item_list` table via Drizzle ORM
7. Upload history recorded → `upload_history` table with stats
8. Response → Success/failure counts + first 5 errors
9. React Query invalidates cache → UI auto-refreshes

**Upload Modes:**
- `initial` - Inserts new records (fails on duplicates)
- `weekly_update` - Upserts by item_number (updates existing records)

### ML Transfer Prediction Flow
1. User navigates to Transfer Recommendations page
2. Frontend calls → `POST /api/ml/predict-transfers?limit=20`
3. Node server proxies to → ML service at `http://localhost:8000/api/ml/predict-transfers`
4. ML service loads TabPFN model from `ml_cache/models/`
5. Fetches data from PostgreSQL → `utils/data_extraction.py`
6. Runs predictions using trained model
7. Returns ranked transfer recommendations with success probabilities
8. Frontend displays in React table with sortable columns

### ML Product Segmentation Flow (Google Marketing)
1. User toggles "Use AI-Powered Segmentation" on Google Marketing page
2. If ML not trained, user opens Settings dialog and configures:
   - Training data period (30-365 days)
   - Classification thresholds (Best Seller, Core High/Medium/Low, Clearance)
   - Data filters (categories, vendors, stores, price ranges)
   - Feature selection (optional)
3. User clicks "Apply & Retrain Model" → `POST /api/ml/train-segmentation`
4. ML service trains scikit-learn model with custom thresholds
5. Model saved to `ml_cache/models/segmentation_*.pkl`
6. Training logged to `ml_settings_log` table
7. Frontend calls → `POST /api/ml/product-segmentation`
8. ML service returns enriched product segments with Google Marketing data
9. User exports multi-sheet Excel report with Google Shopping feed

### Profit-Based Prepack Optimization Flow
1. User navigates to Prepack Restocking Recommendations page
2. Frontend calls → `POST /api/ml/prepack-batch-recommendations?limit=20`
3. ML service queries styles needing restock from prepack vendors
4. For each style, fetches inventory needs BY COLOR from `sku_financial_data`
5. Fetches vendor prepack configurations from `vendor_prepack_config`
6. Runs profit-based optimization algorithm:
   - Calculates expected revenue using velocity × 90 days
   - Minimizes waste while maximizing net profit
   - Considers holding costs and opportunity costs
   - Generates color-specific recommendations (e.g., "5 boxes Pack A (Black) + 2 boxes Pack A (Olive)")
7. Generates warehouse distribution plan across stores
8. Returns recommendations with profitability tiers (EXCELLENT, GOOD, MARGINAL, UNPROFITABLE)
9. Frontend displays in sortable table with Excel export option

## Critical Data Integrity Pattern: SKU Matching

**IMPORTANT**: The `sku_financial_data` table MUST use `item_list.item_number` as SKU values, NOT `sales_transactions.sku`.

**Why this matters**:
- ML service queries use `item_list.item_number` when fetching inventory data
- If SKUs mismatch, LEFT JOIN returns NULL → all rows filtered out → zero expected revenue → negative profit

**Fix scripts location**: `scripts/fix-sku-mismatch-v3-step*.sql`
- Run these scripts in order to fix SKU mismatches in the database
- Script splits into 4 steps to avoid Replit timeout errors

## ML Model Training

### Manual Training via API
Models are NOT automatically retrained. Training is manual via:
- **Segmentation Model**: Google Marketing page → Settings icon → Configure parameters → "Apply & Retrain Model"
- **Transfer Model**: Not exposed in UI, use `npm run ml:train` or direct API call

### Training Endpoints
- `POST /api/ml/train-segmentation` - Trains product segmentation model
- `POST /api/ml/train` - Trains transfer prediction model (not in UI)

### Model Storage
- Trained models saved to `ml_cache/models/`
- Models loaded on ML service startup
- Training history logged to `ml_settings_log` table
- View training history at `/ml-settings-log` page

## API Endpoints Summary

### Authentication (Optional - can run in no-auth mode)
- `GET /api/login` - Initiate Replit OAuth
- `GET /api/callback` - OAuth callback
- `GET /api/logout` - Logout
- `GET /api/auth/user` - Get current user

### Item List
- `GET /api/item-list` - Paginated items with search
- `POST /api/upload/item-list` - Upload item data
- `DELETE /api/item-list/:id` - Delete single item
- `DELETE /api/item-list` - Clear all items (⚠️ destructive)

### Sales
- `GET /api/sales-transactions` - Get transactions
- `POST /api/upload/sales-transactions` - Upload sales
- `PUT /api/sales-transactions/:id` - Update transaction
- `DELETE /api/sales-transactions/:id` - Delete transaction
- `GET /api/sales-insights` - Analytics

### Receiving
- `GET /api/receiving/vouchers` - Get vouchers
- `POST /api/receiving/upload` - Upload vouchers
- `GET /api/receiving/vouchers/:id` - Get details
- `DELETE /api/receiving/vouchers/:id` - Delete voucher

### Analytics
- `GET /api/stats/item-list` - Item statistics
- `GET /api/stats/sales` - Sales statistics
- `GET /api/inventory/turnover-metrics` - Inventory metrics
- `GET /api/inventory/slow-moving` - Slow-moving stock
- `GET /api/inventory/overstock-understock` - Stock analysis
- `GET /api/inventory/product-segmentation` - Rule-based segmentation
- `GET /api/inventory/ml-product-segmentation` - ML-powered segmentation

### ML Service Endpoints (Port 8000)
- `POST /api/ml/train` - Train transfer model
- `POST /api/ml/predict-transfers` - Get transfer recommendations
- `POST /api/ml/train-segmentation` - Train segmentation model
- `POST /api/ml/product-segmentation` - Get ML product segments
- `POST /api/ml/prepack-recommendations` - Single style prepack optimization
- `POST /api/ml/prepack-batch-recommendations` - Batch prepack recommendations (PRODUCTION ENDPOINT)
- `GET /api/ml/settings-log` - Get training history
- `GET /api/ml/prepack-logs` - Get prepack recommendation history
- `GET /api/ml/model-info` - Get model metadata
- `GET /health` - Health check

## Excel Processing (Most Complex Module)

**File: `client/src/lib/formatters.ts` (760 lines)**

Key functions:
- `formatItemList()` - Deletes top 5 rows + specific columns from "Item Detail" sheet
- `formatSalesFile()` - Processes multiple "Sales Detail" sheets, deletes rows/columns
- `flattenSalesData()` - Parses hierarchical transaction structure (header rows + line items)
- `normalizeHeaders()` - Maps Excel headers to DB field names (handles variations)
- `coerceTypes()` - Type conversion for dates, numbers, strings
- `exportMultipleSheetsToExcel()` - Multi-sheet Excel export with formatting

**Hardcoded Values (⚠️ fragile):**
- "Item Detail" sheet name
- "Sales Detail" sheet name pattern
- Specific column indices to delete
- Row deletion counts (5 rows from top)

## Important Patterns & Conventions

### Database Operations
- Always use the storage layer (`server/storage.ts`), never query directly via `db`
- Storage interface is singleton pattern: import `storage` from `server/storage.ts`
- All queries use Drizzle ORM (parameterized, SQL injection safe)

### State Management
- React Query handles ALL server state - never use local state for server data
- Invalidate queries after mutations to trigger refetch
- Use optimistic updates sparingly (data integrity priority)

### Validation
- Zod schemas in `shared/schema.ts` are single source of truth
- Same schemas used for both client-side and server-side validation
- Use `insertItemListSchema` for POST, `selectItemListSchema` for GET

### Excel Processing
- Happens client-side before upload (reduces server load but limits file size)
- Large files (>50MB) may cause browser memory issues
- Batch processing: 100 records per batch (hardcoded in `client/src/lib/api.ts`)

### Error Handling
- Collect errors during batch processing, return summary to user
- First 100 errors stored in `upload_history`, first 5 returned to client
- Use `zod-validation-error` for human-readable error messages

### Component Architecture
- Feature components use shadcn/ui primitives (don't create custom primitives)
- Page components in `client/src/pages/` handle routing
- Complex components (>500 lines) should be refactored into smaller modules

## Development Workflow

### In Development Mode (`npm run dev`):
1. Concurrently starts both Node server (5000) and Python ML service (8000)
2. Vite middleware provides HMR for React app
3. API routes under `/api/*` handled by Express
4. ML routes under `/api/ml/*` proxied to Python service
5. All other routes serve the React SPA
6. Auto-reload enabled for both services

### In Production Mode (`npm start`):
1. Serves pre-built static files from `dist/public`
2. Express handles API routes
3. Single Node server process (ML service runs separately)
4. No HMR, static asset serving

### Windows Development
Use PowerShell scripts for easier environment variable management:
- `.\start-local.ps1` - Starts both services with correct DATABASE_URL
- `.\start-ml-service.ps1` - Starts only ML service with Replit database

## Known Issues & Technical Debt

### Critical
- ❌ **No test coverage** - Zero test files
- ❌ **No database migrations** - Using `drizzle-kit push` directly (dangerous for production)
- ❌ **Hardcoded Excel formats** - Sheet names and column indices in formatters.ts
- ⚠️ **SKU mismatch risk** - Must maintain SKU consistency between tables (see scripts/)
- ⚠️ **No API rate limiting** - Vulnerable to abuse
- ⚠️ **Client-side Excel processing** - Large files cause browser memory issues

### Important
- ⚠️ **No error boundaries** - React app has no error boundary components
- ⚠️ **No structured logging** - Using console.log only
- ⚠️ **ML models not versioned** - No model registry or versioning system
- ⚠️ **No monitoring** - No error tracking (Sentry) or performance monitoring

### Nice to Have
- 🔹 **Unused UI components** - 48 components loaded, only ~15 used (bundle size impact)
- 🔹 **No API versioning** - Should use `/api/v1/...`
- 🔹 **No Docker** - No containerization setup
- 🔹 **Type safety gaps** - Some `any` types in Excel processing code
- 🔹 **Large files in repo** - 6.3MB Excel file committed twice

## File References by Line Number

When referencing specific code locations, use this format: `file_path:line_number`

Examples:
- Revenue calculation logic: `ml_service/models/profit_based_optimizer.py:154-192`
- Excel export function: `client/src/components/inventory-turnover-dashboard.tsx:1045-1061`
- ML training UI: `client/src/pages/google-marketing.tsx:325-363`
