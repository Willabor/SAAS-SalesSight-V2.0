# Profit Calculation Fix - Complete Summary

## Problem Identified

The ML service is returning `expected_revenue: 0` for all prepack recommendations, resulting in negative profits and all items marked as `UNPROFITABLE`.

## Root Cause

**SKU Mismatch Between Tables:**

1. The `sku_financial_data` table was populated with SKUs from `sales_transactions.sku` (e.g., 40591, 40592, 53080, 53084)
2. The ML service queries `item_list.item_number` when fetching inventory data
3. These SKU values **do not match** between tables
4. The query has a filter `WHERE sfd.sku IS NOT NULL` (line 146 in `ml_service/utils/prepack_data.py`)
5. The LEFT JOIN returns NULL when SKUs don't match, causing all rows to be filtered out
6. With no SKUs returned, the revenue calculation gets 0 SKUs → 0 expected revenue → negative profit

## Evidence

### From CSV Data:
- **sku_financial_data.csv** shows SKUs like: 53080, 53084, 53450 (old data)
- **drizzle-data-2025-10-15T20_48_52.858Z.csv** shows SKUs like: 40591, 40592, 40593 (current data in sku_financial_data)
- **item_list** uses different SKU values in the `item_number` field

### Test Results:
```json
{
  "style_number": "8501B",
  "expected_revenue": 0,
  "net_profit": -997.33,
  "roi_pct": -37.10,
  "profitability_tier": "UNPROFITABLE"
}
```

## Solution

### Step 1: Run the SKU Mismatch Fix (Multi-Step Approach)

**Location:** `scripts/fix-sku-mismatch-v3-step*.sql`

The fix has been split into 4 separate scripts to avoid Replit errors and allow step-by-step verification:

**Step 1 - Diagnostic (fix-sku-mismatch-v3-step1.sql):**
- Checks current mismatch between `sku_financial_data.sku` and `item_list.item_number`
- Identifies duplicates that would violate UNIQUE constraint
- Shows which SKUs will be deleted
- **Run this first** to understand the scope of changes

**Step 2A - Delete (fix-sku-mismatch-v3-step2a.sql):**
- Deletes all rows from `sku_financial_data` that don't match `item_list.item_number`
- **Run this only after reviewing Step 1 results**

**Step 2B - Verify Delete (fix-sku-mismatch-v3-step2b.sql):**
- Verifies deletion completed successfully
- Shows count of remaining rows
- **Run this after Step 2A completes**

**Step 3 - Re-Insert (fix-sku-mismatch-v3-step3.sql):**
- Re-inserts SKUs using correct `item_list.item_number` as SKU
- Calculates all financial metrics from sales_transactions and vendor_pricing
- Handles:
  - Size/inseam truncation (20/10 char limits)
  - Date casting for velocity calculations
  - Color parsing from attribute field
- **Run this only after Step 2 completes**

**Step 4 - Verification (fix-sku-mismatch-v3-step4.sql):**
- Verifies all SKUs now match correctly
- Shows sample matched data
- Confirms pricing and velocity data populated
- **Run this to verify the fix worked**

**How to run:**
1. Go to Replit database console
2. Run `fix-sku-mismatch-v3-step1.sql` - Review the results
3. Run `fix-sku-mismatch-v3-step2a.sql` - Execute deletion
4. Run `fix-sku-mismatch-v3-step2b.sql` - Verify deletion count
5. Run `fix-sku-mismatch-v3-step3.sql` - Verify insert count
6. Run `fix-sku-mismatch-v3-step4.sql` - Confirm all SKUs match

**Expected results:**
- Step 1: Shows count of mismatched SKUs
- Step 2A: Completes DELETE operation
- Step 2B: Shows remaining count after deletion (should be 0 or very few)
- Step 3: Shows count of re-inserted SKUs
- Step 4: All rows show `MATCHED` status

### Step 2: Test the ML Service

After running the fix script, test the ML service to verify profit calculations are working:

```bash
curl -X POST "http://localhost:8000/api/ml/prepack-batch-recommendations?limit=3" -o test_output_final.json
```

**Expected results:**
- `expected_revenue` should be > 0 (not zero)
- `net_profit` should be positive for profitable items
- `profitability_tier` should vary (EXCELLENT, GOOD, MARGINAL, not all UNPROFITABLE)
- `roi_pct` should be positive for profitable items

## Code Changes Already Applied

### 1. Revenue Calculation Logic (ml_service/models/profit_based_optimizer.py:154-192)

**Old Logic:**
```python
qty_to_sell = min(received_qty, shortage)
revenue = qty_to_sell * profit_per_unit
```
- Only calculated revenue from filling shortages
- If shortage = 0, revenue = 0

**New Logic:**
```python
if need.velocity > 0:
    expected_sales = min(received_qty, need.velocity * time_horizon_days)
else:
    expected_sales = received_qty * 0.2

revenue = expected_sales * need.profit_per_unit
```
- Calculates revenue based on velocity × 90 days
- Works even when inventory meets target
- Fallback: 20% of received quantity if no velocity data

### 2. Database Connection (start-ml-service.ps1)

ML service now connects to correct Replit Neon database:
```powershell
$env:DATABASE_URL = "postgresql://neondb_owner:npg_vI7GXg8CQxhr@ep-damp-rain-adw0htwj.c-2.us-east-1.aws.neon.tech/neondb?sslmode=require"
```

### 3. Excel Export Enhanced (client/src/components/inventory-turnover-dashboard.tsx)

Added comprehensive profit data to Excel export:
- Expected Revenue per style
- Net Profit projections
- Holding and Opportunity Costs
- Profitability tier breakdowns
- Enhanced PO header with profitability metrics
- Fixed Warehouse Distribution sorting (Style → Store → Size)

## Files Created/Modified

### Created:
1. `scripts/fix-sku-mismatch.sql` - The main fix script
2. `scripts/diagnose-sku-mismatch.sql` - Diagnostic queries
3. `scripts/diagnose-financial-data.sql` - Financial data diagnostics
4. `scripts/fix-unit-costs.sql` - Unit cost corrections
5. `start-ml-service.ps1` - ML service startup with correct DB
6. `docs/PROFIT-CALCULATION-FIX-SUMMARY.md` - This document

### Modified:
1. `ml_service/models/profit_based_optimizer.py` - Revenue calculation logic
2. `client/src/components/inventory-turnover-dashboard.tsx` - Excel export enhancements

## Next Steps

1. ✅ **Run the fix script** in Replit database console
2. ✅ **Test the ML service** to verify profit calculations work
3. ✅ **Verify Excel exports** contain accurate profit data
4. ✅ **Check dashboard UI** shows correct profitability tiers

## Expected Outcome

After running the fix script:
- ✅ ML service returns non-zero expected revenue
- ✅ Profit calculations are accurate
- ✅ Profitability tiers are correctly assigned
- ✅ ROI percentages are realistic
- ✅ Excel exports contain complete financial analysis

## Troubleshooting

If profit calculations still show zero after the fix:

1. **Verify SKUs matched:**
   ```sql
   SELECT COUNT(*) as matched_count
   FROM sku_financial_data sfd
   INNER JOIN item_list il ON sfd.sku = il.item_number;
   ```
   Should return > 0 rows

2. **Check velocity data exists:**
   ```sql
   SELECT COUNT(*) as skus_with_velocity
   FROM sku_financial_data
   WHERE velocity_30d > 0;
   ```
   Should return > 0 rows

3. **Verify ML service is using correct database:**
   Check ML service logs show Replit Neon connection

4. **Test with diagnostic queries:**
   Run queries from `scripts/diagnose-financial-data.sql`

## Contact

If issues persist after running the fix script, check:
- ML service logs for errors
- Database connection credentials
- Query execution results from fix script
