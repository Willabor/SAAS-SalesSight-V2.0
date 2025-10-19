-- =====================================================
-- DIAGNOSE SKU MISMATCH BETWEEN TABLES
-- =====================================================
-- Check if SKUs in item_list match SKUs in sku_financial_data
-- =====================================================

-- Query 1: Check SKUs in item_list for style 8501B
SELECT 'item_list' as source, item_number as sku, style_number, size, attribute as color
FROM item_list
WHERE style_number = '8501B'
ORDER BY item_number
LIMIT 10;

-- Query 2: Check SKUs in sku_financial_data for style 8501B
SELECT 'sku_financial_data' as source, sku, style_number, size, inseam, color
FROM sku_financial_data
WHERE style_number = '8501B'
ORDER BY sku
LIMIT 10;

-- Query 3: Check if SKUs match between tables
SELECT
  il.item_number as item_list_sku,
  sfd.sku as financial_data_sku,
  il.style_number,
  il.size as item_list_size,
  sfd.size as financial_size,
  CASE WHEN sfd.sku IS NULL THEN 'NO MATCH' ELSE 'MATCHED' END as match_status
FROM item_list il
LEFT JOIN sku_financial_data sfd ON il.item_number = sfd.sku
WHERE il.style_number = '8501B'
LIMIT 20;

-- Query 4: Count matches and mismatches
SELECT
  il.style_number,
  COUNT(*) as total_items_in_item_list,
  COUNT(sfd.sku) as matched_with_financial_data,
  COUNT(*) - COUNT(sfd.sku) as unmatched
FROM item_list il
LEFT JOIN sku_financial_data sfd ON il.item_number = sfd.sku
WHERE il.style_number IN ('8501B', 'S8502')
GROUP BY il.style_number;
