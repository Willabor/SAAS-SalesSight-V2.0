-- =====================================================
-- DIAGNOSTIC QUERIES FOR FINANCIAL DATA
-- =====================================================
-- Run these queries in Replit to understand why profit
-- calculations are still showing $0 expected revenue
-- =====================================================

-- Query 1: Check if sku_financial_data has any rows
SELECT COUNT(*) as total_skus FROM sku_financial_data;

-- Query 2: Check how many SKUs have pricing data
SELECT
  COUNT(*) as total_skus,
  COUNT(CASE WHEN avg_selling_price > 0 THEN 1 END) as skus_with_price,
  COUNT(CASE WHEN unit_cost > 0 THEN 1 END) as skus_with_cost,
  COUNT(CASE WHEN profit_per_unit > 0 THEN 1 END) as skus_with_profit,
  COUNT(CASE WHEN velocity_30d > 0 THEN 1 END) as skus_with_sales
FROM sku_financial_data;

-- Query 3: Sample some SKUs from sku_financial_data for style 8501B
SELECT
  sku,
  style_number,
  color,
  size,
  inseam,
  avg_selling_price,
  unit_cost,
  profit_per_unit,
  margin_pct,
  velocity_30d,
  current_inventory
FROM sku_financial_data
WHERE style_number = '8501B'
ORDER BY sku
LIMIT 10;

-- Query 4: Check sales_transactions table - do we have sales data?
SELECT COUNT(*) as total_sales FROM sales_transactions;

-- Query 5: Check sales for 8501B specifically
SELECT COUNT(*) as sales_count_8501B
FROM sales_transactions
WHERE sku IN (
  SELECT item_number
  FROM item_list
  WHERE style_number = '8501B'
);

-- Query 6: Check vendor_pricing table
SELECT * FROM vendor_pricing ORDER BY style_number;

-- Query 7: Check sample sales prices for 8501B
SELECT
  st.sku,
  COUNT(*) as transaction_count,
  AVG(CAST(st.price AS NUMERIC)) as avg_price,
  MIN(CAST(st.price AS NUMERIC)) as min_price,
  MAX(CAST(st.price AS NUMERIC)) as max_price
FROM sales_transactions st
INNER JOIN item_list il ON st.sku = il.item_number
WHERE il.style_number = '8501B'
  AND st.price IS NOT NULL
  AND CAST(st.price AS NUMERIC) > 0
GROUP BY st.sku
ORDER BY transaction_count DESC
LIMIT 10;

-- Query 8: Check if SKUs match between item_list and sku_financial_data
SELECT
  il.style_number,
  COUNT(DISTINCT il.item_number) as skus_in_item_list,
  COUNT(DISTINCT sfd.sku) as skus_in_financial_data,
  COUNT(DISTINCT CASE WHEN sfd.avg_selling_price > 0 THEN sfd.sku END) as skus_with_price
FROM item_list il
LEFT JOIN sku_financial_data sfd ON il.item_number = sfd.sku
WHERE il.style_number IN ('8501B', 'S8502', '8102B', 'P9504')
GROUP BY il.style_number
ORDER BY il.style_number;

-- =====================================================
-- WHAT TO LOOK FOR:
-- =====================================================
-- 1. If Query 1 returns 0 rows → sku_financial_data is empty (Step 2 SQL didn't run)
-- 2. If Query 2 shows skus_with_price = 0 → No sales history exists
-- 3. If Query 4 returns 0 → sales_transactions table is empty (need to upload sales data!)
-- 4. If Query 8 shows SKUs in item_list but not in financial_data → JOIN issue
-- =====================================================
