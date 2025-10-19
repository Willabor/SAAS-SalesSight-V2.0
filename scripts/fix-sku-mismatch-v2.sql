-- =====================================================
-- FIX SKU MISMATCH - VERSION 2
-- =====================================================
-- The sku column has a UNIQUE constraint, so we can't update
-- multiple rows to the same item_number.
-- Instead, we'll DELETE mismatched rows and keep only the best match.
-- =====================================================

-- Step 1: Identify duplicates that would violate the constraint
SELECT
  il.item_number,
  COUNT(*) as duplicate_count,
  STRING_AGG(sfd.sku::text, ', ') as original_skus
FROM item_list il
INNER JOIN sku_financial_data sfd ON (
  sfd.style_number = il.style_number
  AND sfd.size = il.size
  AND sfd.color = CASE
    WHEN il.attribute IS NULL THEN 'Unknown'
    WHEN il.attribute ~ '^Color:' THEN TRIM(SUBSTRING(il.attribute FROM 'Color:\s*(.+)'))
    ELSE TRIM(il.attribute)
  END
)
WHERE sfd.sku != il.item_number
GROUP BY il.item_number
HAVING COUNT(*) > 1;

-- Step 2: DELETE all rows that don't match item_list
-- We'll keep only the rows that already match
DELETE FROM sku_financial_data
WHERE sku NOT IN (
  SELECT item_number
  FROM item_list
);

-- Step 3: Check what's left
SELECT
  'After Delete' as status,
  COUNT(*) as remaining_in_financial_data,
  COUNT(DISTINCT il.item_number) as matching_in_item_list
FROM sku_financial_data sfd
LEFT JOIN item_list il ON sfd.sku = il.item_number;

-- Step 4: Now re-insert the missing SKUs with correct item_numbers
-- This uses the sales and inventory data to calculate financial metrics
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
  CASE
    WHEN il.attribute IS NULL THEN 'Unknown'
    WHEN il.attribute ~ '^Color:' THEN TRIM(SUBSTRING(il.attribute FROM 'Color:\s*(.+)'))
    ELSE TRIM(il.attribute)
  END as color,
  LEFT(TRIM(SPLIT_PART(il.size, 'X', 1)), 20) as size,
  CASE
    WHEN il.size LIKE '%X%' THEN LEFT(TRIM(SPLIT_PART(il.size, 'X', 2)), 10)
    ELSE NULL
  END as inseam,

  -- Calculate avg selling price from sales_transactions
  COALESCE(
    (SELECT AVG(CAST(price AS NUMERIC))
     FROM sales_transactions st
     WHERE st.sku = il.item_number
       AND st.price IS NOT NULL
       AND CAST(st.price AS NUMERIC) > 0),
    0
  ) as avg_selling_price,

  -- Get unit cost from vendor_pricing
  COALESCE(vp.unit_cost, 0) as unit_cost,

  -- Calculate profit per unit
  COALESCE(
    (SELECT AVG(CAST(price AS NUMERIC))
     FROM sales_transactions st
     WHERE st.sku = il.item_number
       AND st.price IS NOT NULL
       AND CAST(st.price AS NUMERIC) > 0),
    0
  ) - COALESCE(vp.unit_cost, 0) as profit_per_unit,

  -- Calculate margin percentage
  CASE
    WHEN COALESCE(
      (SELECT AVG(CAST(price AS NUMERIC))
       FROM sales_transactions st
       WHERE st.sku = il.item_number
         AND st.price IS NOT NULL
         AND CAST(st.price AS NUMERIC) > 0),
      0
    ) > 0 THEN
      ((COALESCE(
        (SELECT AVG(CAST(price AS NUMERIC))
         FROM sales_transactions st
         WHERE st.sku = il.item_number
           AND st.price IS NOT NULL
           AND CAST(st.price AS NUMERIC) > 0),
        0
      ) - COALESCE(vp.unit_cost, 0)) / COALESCE(
        (SELECT AVG(CAST(price AS NUMERIC))
         FROM sales_transactions st
         WHERE st.sku = il.item_number
           AND st.price IS NOT NULL
           AND CAST(st.price AS NUMERIC) > 0),
        0
      )) * 100
    ELSE 0
  END as margin_pct,

  -- Velocity calculations
  COALESCE(
    (SELECT COUNT(*)::numeric / 30.0
     FROM sales_transactions st
     WHERE st.sku = il.item_number
       AND st.date >= CURRENT_DATE - INTERVAL '30 days'),
    0
  ) as velocity_30d,

  COALESCE(
    (SELECT COUNT(*)::numeric / 90.0
     FROM sales_transactions st
     WHERE st.sku = il.item_number
       AND st.date >= CURRENT_DATE - INTERVAL '90 days'),
    0
  ) as velocity_90d,

  COALESCE(
    (SELECT COUNT(*)::numeric / 365.0
     FROM sales_transactions st
     WHERE st.sku = il.item_number
       AND st.date >= CURRENT_DATE - INTERVAL '365 days'),
    0
  ) as velocity_365d,

  COALESCE(
    (SELECT COUNT(*)::numeric / NULLIF(EXTRACT(epoch FROM (MAX(date)::timestamp - MIN(date)::timestamp)) / 86400, 0)
     FROM sales_transactions st
     WHERE st.sku = il.item_number),
    0
  ) as velocity_alltime,

  -- Current inventory
  COALESCE(il.gm_qty, 0) + COALESCE(il.hm_qty, 0) +
  COALESCE(il.nm_qty, 0) + COALESCE(il.lm_qty, 0) as current_inventory,

  -- Days of supply
  CASE
    WHEN COALESCE(
      (SELECT COUNT(*)::numeric / 90.0
       FROM sales_transactions st
       WHERE st.sku = il.item_number
         AND st.date >= CURRENT_DATE - INTERVAL '90 days'),
      0
    ) > 0 THEN
      (COALESCE(il.gm_qty, 0) + COALESCE(il.hm_qty, 0) +
       COALESCE(il.nm_qty, 0) + COALESCE(il.lm_qty, 0))::numeric /
      COALESCE(
        (SELECT COUNT(*)::numeric / 90.0
         FROM sales_transactions st
         WHERE st.sku = il.item_number
           AND st.date >= CURRENT_DATE - INTERVAL '90 days'),
        0
      )
    ELSE 999
  END as days_of_supply,

  NOW() as last_updated

FROM item_list il
LEFT JOIN vendor_pricing vp ON (
  vp.vendor_name = il.vendor_name
  AND vp.style_number = il.style_number
  AND vp.effective_date = (
    SELECT MAX(effective_date)
    FROM vendor_pricing vp2
    WHERE vp2.vendor_name = il.vendor_name
      AND vp2.style_number = il.style_number
  )
)
WHERE il.item_number NOT IN (
  SELECT sku FROM sku_financial_data
)
AND il.style_number IS NOT NULL;

-- Step 5: Verify the fix
SELECT
  'Final Result' as status,
  COUNT(*) as total_in_financial_data,
  COUNT(DISTINCT il.item_number) as matching_in_item_list,
  COUNT(CASE WHEN sfd.avg_selling_price > 0 THEN 1 END) as with_pricing,
  COUNT(CASE WHEN sfd.velocity_30d > 0 THEN 1 END) as with_velocity
FROM sku_financial_data sfd
LEFT JOIN item_list il ON sfd.sku = il.item_number;

-- Step 6: Show sample for verification
SELECT
  sfd.sku,
  il.item_number,
  sfd.style_number,
  sfd.size,
  sfd.color,
  sfd.avg_selling_price,
  sfd.unit_cost,
  sfd.velocity_30d,
  CASE WHEN sfd.sku = il.item_number THEN 'MATCHED' ELSE 'MISMATCH' END as status
FROM sku_financial_data sfd
LEFT JOIN item_list il ON sfd.sku = il.item_number
WHERE sfd.style_number IN ('8501B', 'S8502')
LIMIT 20;
