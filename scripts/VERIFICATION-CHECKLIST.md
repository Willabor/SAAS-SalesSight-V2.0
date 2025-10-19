# SKU Mismatch Fix - Verification Checklist

## Step-by-Step Verification

### 1. After Running SQL Scripts

Run this query in Replit database console to verify SKUs are matched:

```sql
-- Should return 0 mismatches
SELECT COUNT(*) as mismatch_count
FROM sku_financial_data sfd
LEFT JOIN item_list il ON sfd.sku = il.item_number
WHERE il.item_number IS NULL;
```

**Expected Result:** `mismatch_count: 0`

---

### 2. Verify Financial Data Exists

Run this query to check that financial data was populated:

```sql
-- Should show SKUs with pricing and velocity data
SELECT
  COUNT(*) as total_skus,
  COUNT(CASE WHEN avg_selling_price > 0 THEN 1 END) as with_pricing,
  COUNT(CASE WHEN velocity_30d > 0 THEN 1 END) as with_velocity,
  COUNT(CASE WHEN unit_cost > 0 THEN 1 END) as with_unit_cost
FROM sku_financial_data;
```

**Expected Result:**
- `total_skus` > 0
- `with_pricing` > 0
- `with_velocity` > 0
- `with_unit_cost` > 0

---

### 3. Test ML Service Locally

From your local machine (Windows), run:

```bash
curl -X POST "http://localhost:8000/api/ml/prepack-batch-recommendations?limit=3" -o test_verification.json
```

Then check the output file:

```bash
cat test_verification.json
```

**Expected Results:**
- `expected_revenue` > 0 (NOT zero)
- `net_profit` should be positive for profitable items
- `profitability_tier` should show variety (EXCELLENT, GOOD, MARGINAL, not all UNPROFITABLE)
- `roi_pct` should be positive values

---

### 4. Visual Sample Check

Run this query to see actual data:

```sql
-- Show sample SKUs with all metrics
SELECT
  sfd.sku,
  il.item_number,
  sfd.style_number,
  sfd.avg_selling_price,
  sfd.unit_cost,
  sfd.profit_per_unit,
  sfd.velocity_30d,
  sfd.current_inventory,
  CASE WHEN sfd.sku = il.item_number THEN '✓ MATCHED' ELSE '✗ MISMATCH' END as status
FROM sku_financial_data sfd
LEFT JOIN item_list il ON sfd.sku = il.item_number
LIMIT 20;
```

**Expected Result:** All rows should show `✓ MATCHED` status

---

### 5. Full ML Service Test

Test the complete prepack recommendations endpoint:

```bash
curl -X POST "http://localhost:8000/api/ml/prepack-batch-recommendations" -o test_full_verification.json
```

Check the results:

```bash
# On Windows PowerShell
Get-Content test_full_verification.json | ConvertFrom-Json | Select-Object -First 3 | ConvertTo-Json -Depth 10
```

**Expected Results:**
- Multiple recommendations returned
- Each has `expected_revenue > 0`
- Variety in profitability tiers
- `recommended_sizes` array populated
- `profit_analysis` object has all fields

---

## Success Criteria

✅ **All checks pass if:**

1. Zero SKU mismatches between tables
2. Financial data has pricing, velocity, and unit costs
3. ML service returns non-zero expected revenue
4. Profitability tiers show variety (not all UNPROFITABLE)
5. Sample data shows all MATCHED status

## Troubleshooting

If any check fails, refer to:
- `docs/PROFIT-CALCULATION-FIX-SUMMARY.md` - Full troubleshooting guide
- `scripts/diagnose-financial-data.sql` - Diagnostic queries
- `scripts/diagnose-sku-mismatch.sql` - SKU matching diagnostics

## Final Test - Excel Export

Once ML service is verified:

1. Go to the web dashboard (http://localhost:5000)
2. Navigate to Prepack Restocking Recommendations
3. Click "Export to Excel"
4. Open the Excel file
5. Check "Financial Summary by Style" sheet
6. Verify Expected Revenue and Net Profit columns have non-zero values

✅ **Complete success:** Excel export shows accurate profit projections!
