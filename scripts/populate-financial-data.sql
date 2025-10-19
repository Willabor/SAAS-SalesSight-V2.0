-- =====================================================
-- POPULATE FINANCIAL DATA TABLES
-- =====================================================
-- Run these SQL statements in order in your Replit database console
-- to populate the profit analysis tables with calculated financial metrics.
--
-- This will enable accurate profit calculations in the ML service.
-- =====================================================

-- =====================================================
-- STEP 1: Insert Vendor Pricing Data
-- =====================================================
-- This sets the unit cost for each style from Argonaut Nations

INSERT INTO vendor_pricing (vendor_name, style_number, unit_cost, effective_date, notes)
VALUES
  ('Argonaut Nations', '8501B', 14.00, '2020-01-01', 'Standard cost for style 8501B'),
  ('Argonaut Nations', 'S8502', 14.00, '2020-01-01', 'Standard cost for style S8502'),
  ('Argonaut Nations', '8102B', 14.00, '2020-01-01', 'Standard cost for style 8102B'),
  ('Argonaut Nations', 'P9504', 15.00, '2020-01-01', 'Standard cost for style P9504')
ON CONFLICT (vendor_name, style_number, effective_date) DO NOTHING;

-- Verify vendor pricing was inserted
SELECT * FROM vendor_pricing ORDER BY style_number;


-- =====================================================
-- STEP 2: Populate SKU Financial Data
-- =====================================================
-- This calculates all financial metrics for each SKU:
-- - Average selling price from sales history
-- - Unit cost from vendor pricing
-- - Profit per unit and margin percentage
-- - Sales velocity (30d, 90d, 365d, all-time)
-- - Current inventory and days of supply

INSERT INTO sku_financial_data (
  sku,
  style_number,
  vendor_name,
  color,
  size,
  inseam,
  avg_selling_price,
  unit_cost,
  profit_per_unit,
  margin_pct,
  velocity_30d,
  velocity_90d,
  velocity_365d,
  velocity_alltime,
  current_inventory,
  days_of_supply,
  last_updated
)
SELECT
  il.item_number as sku,
  il.style_number,
  il.vendor_name,
  LEFT(il.attribute, 50) as color,
  LEFT(CASE
    WHEN il.size LIKE '%X%' THEN TRIM(SPLIT_PART(il.size, 'X', 1))
    ELSE il.size
  END, 20) as size,
  LEFT(CASE
    WHEN il.size LIKE '%X%' THEN TRIM(SPLIT_PART(il.size, 'X', 2))
    ELSE NULL
  END, 10) as inseam,

  -- Calculate average selling price from sales
  COALESCE((
    SELECT AVG(CAST(st.price AS NUMERIC))
    FROM sales_transactions st
    WHERE st.sku = il.item_number
      AND st.price IS NOT NULL
      AND CAST(st.price AS NUMERIC) > 0
  ), 0) as avg_selling_price,

  -- Get unit cost from vendor_pricing (default to 0 if not found)
  COALESCE((
    SELECT vp.unit_cost
    FROM vendor_pricing vp
    WHERE vp.vendor_name = il.vendor_name
      AND vp.style_number = il.style_number
    ORDER BY vp.effective_date DESC
    LIMIT 1
  ), 0) as unit_cost,

  -- Calculate profit per unit (price - cost)
  COALESCE((
    SELECT AVG(CAST(st.price AS NUMERIC))
    FROM sales_transactions st
    WHERE st.sku = il.item_number AND CAST(st.price AS NUMERIC) > 0
  ), 0) - COALESCE((
    SELECT vp.unit_cost
    FROM vendor_pricing vp
    WHERE vp.vendor_name = il.vendor_name AND vp.style_number = il.style_number
    ORDER BY vp.effective_date DESC LIMIT 1
  ), 0) as profit_per_unit,

  -- Calculate margin percentage
  CASE
    WHEN COALESCE((
      SELECT AVG(CAST(st.price AS NUMERIC))
      FROM sales_transactions st
      WHERE st.sku = il.item_number AND CAST(st.price AS NUMERIC) > 0
    ), 0) > 0 THEN
      ((COALESCE((
        SELECT AVG(CAST(st.price AS NUMERIC))
        FROM sales_transactions st
        WHERE st.sku = il.item_number AND CAST(st.price AS NUMERIC) > 0
      ), 0) - COALESCE((
        SELECT vp.unit_cost
        FROM vendor_pricing vp
        WHERE vp.vendor_name = il.vendor_name AND vp.style_number = il.style_number
        ORDER BY vp.effective_date DESC LIMIT 1
      ), 0)) / COALESCE((
        SELECT AVG(CAST(st.price AS NUMERIC))
        FROM sales_transactions st
        WHERE st.sku = il.item_number AND CAST(st.price AS NUMERIC) > 0
      ), 1)) * 100
    ELSE 0
  END as margin_pct,

  -- Velocity 30 days
  COALESCE((
    SELECT COUNT(*)::NUMERIC / 30.0
    FROM sales_transactions st
    WHERE st.sku = il.item_number
      AND st.date >= CURRENT_DATE - INTERVAL '30 days'
  ), 0) as velocity_30d,

  -- Velocity 90 days
  COALESCE((
    SELECT COUNT(*)::NUMERIC / 90.0
    FROM sales_transactions st
    WHERE st.sku = il.item_number
      AND st.date >= CURRENT_DATE - INTERVAL '90 days'
  ), 0) as velocity_90d,

  -- Velocity 365 days
  COALESCE((
    SELECT COUNT(*)::NUMERIC / 365.0
    FROM sales_transactions st
    WHERE st.sku = il.item_number
      AND st.date >= CURRENT_DATE - INTERVAL '365 days'
  ), 0) as velocity_365d,

  -- Velocity all time
  COALESCE((
    SELECT
      CASE
        WHEN (MAX(st.date) - MIN(st.date)) > 0 THEN
          COUNT(*)::NUMERIC / (MAX(st.date) - MIN(st.date))::NUMERIC
        ELSE 0
      END
    FROM sales_transactions st
    WHERE st.sku = il.item_number
  ), 0) as velocity_alltime,

  -- Current inventory (sum across all stores)
  COALESCE(il.gm_qty, 0) + COALESCE(il.hm_qty, 0) +
  COALESCE(il.nm_qty, 0) + COALESCE(il.lm_qty, 0) as current_inventory,

  -- Days of supply (inventory / velocity)
  CASE
    WHEN COALESCE((
      SELECT COUNT(*)::NUMERIC / 30.0
      FROM sales_transactions st
      WHERE st.sku = il.item_number
        AND st.date >= CURRENT_DATE - INTERVAL '30 days'
    ), 0) > 0 THEN
      (COALESCE(il.gm_qty, 0) + COALESCE(il.hm_qty, 0) +
       COALESCE(il.nm_qty, 0) + COALESCE(il.lm_qty, 0))::NUMERIC /
      COALESCE((
        SELECT COUNT(*)::NUMERIC / 30.0
        FROM sales_transactions st
        WHERE st.sku = il.item_number
          AND st.date >= CURRENT_DATE - INTERVAL '30 days'
      ), 1)
    ELSE 999
  END as days_of_supply,

  NOW() as last_updated

FROM item_list il
WHERE il.style_number IS NOT NULL
  AND il.item_number IS NOT NULL
  AND (
    -- Has inventory OR has recent sales
    (COALESCE(il.gm_qty, 0) + COALESCE(il.hm_qty, 0) +
     COALESCE(il.nm_qty, 0) + COALESCE(il.lm_qty, 0)) > 0
    OR EXISTS (
      SELECT 1 FROM sales_transactions st
      WHERE st.sku = il.item_number
        AND st.date >= CURRENT_DATE - INTERVAL '90 days'
    )
  )
ON CONFLICT (sku) DO UPDATE SET
  avg_selling_price = EXCLUDED.avg_selling_price,
  unit_cost = EXCLUDED.unit_cost,
  profit_per_unit = EXCLUDED.profit_per_unit,
  margin_pct = EXCLUDED.margin_pct,
  velocity_30d = EXCLUDED.velocity_30d,
  velocity_90d = EXCLUDED.velocity_90d,
  velocity_365d = EXCLUDED.velocity_365d,
  velocity_alltime = EXCLUDED.velocity_alltime,
  current_inventory = EXCLUDED.current_inventory,
  days_of_supply = EXCLUDED.days_of_supply,
  last_updated = NOW();


-- =====================================================
-- STEP 3: Verify the Data Was Populated
-- =====================================================

-- Check total count
SELECT COUNT(*) as total_skus FROM sku_financial_data;

-- Check how many SKUs have pricing and cost data
SELECT
  COUNT(*) as total_skus,
  COUNT(CASE WHEN avg_selling_price > 0 THEN 1 END) as skus_with_price,
  COUNT(CASE WHEN unit_cost > 0 THEN 1 END) as skus_with_cost,
  COUNT(CASE WHEN velocity_30d > 0 THEN 1 END) as skus_with_sales,
  AVG(CASE WHEN margin_pct > 0 THEN margin_pct END) as avg_margin_pct
FROM sku_financial_data;

-- Check sample data for 8501B (should show pricing, costs, and profit data)
SELECT
  sku,
  style_number,
  color,
  size,
  avg_selling_price,
  unit_cost,
  profit_per_unit,
  margin_pct,
  velocity_30d,
  current_inventory,
  days_of_supply
FROM sku_financial_data
WHERE style_number = '8501B'
ORDER BY sku
LIMIT 10;

-- Check sample data for S8502 (shorts)
SELECT
  sku,
  style_number,
  color,
  size,
  avg_selling_price,
  unit_cost,
  profit_per_unit,
  margin_pct,
  velocity_30d,
  current_inventory,
  days_of_supply
FROM sku_financial_data
WHERE style_number = 'S8502'
ORDER BY sku
LIMIT 10;

-- =====================================================
-- EXPECTED RESULTS
-- =====================================================
-- After running these statements, you should see:
-- 1. vendor_pricing table with 4 rows (one for each style)
-- 2. sku_financial_data table populated with SKUs that have:
--    - avg_selling_price > 0 (from sales history)
--    - unit_cost = 14.00 or 15.00 (from vendor_pricing)
--    - profit_per_unit calculated (price - cost)
--    - margin_pct calculated
--    - velocity metrics based on sales history
--
-- Once populated, the ML service will be able to calculate
-- accurate profit projections instead of returning $0 revenue!
-- =====================================================
