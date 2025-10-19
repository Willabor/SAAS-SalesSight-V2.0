-- =====================================================
-- FIX SKU MISMATCH BETWEEN TABLES
-- =====================================================
-- The sku_financial_data table has SKUs from sales_transactions,
-- but the ML service queries item_list.item_number.
-- This script updates sku_financial_data to use the correct SKUs.
-- =====================================================

-- Step 1: Check current mismatch (for verification)
SELECT
  'Before Fix' as status,
  COUNT(*) as total_skus_in_financial_data,
  COUNT(DISTINCT il.item_number) as matching_in_item_list,
  COUNT(*) - COUNT(DISTINCT il.item_number) as mismatched
FROM sku_financial_data sfd
LEFT JOIN item_list il ON sfd.sku = il.item_number;

-- Step 2: Update sku_financial_data to use item_list.item_number
-- Match by style_number, size, and color (attribute)
UPDATE sku_financial_data sfd
SET sku = il.item_number
FROM item_list il
WHERE sfd.style_number = il.style_number
  AND sfd.size = il.size
  AND (
    -- Match color from attribute field
    sfd.color = CASE
      WHEN il.attribute IS NULL THEN 'Unknown'
      WHEN il.attribute ~ '^Color:' THEN TRIM(SUBSTRING(il.attribute FROM 'Color:\s*(.+)'))
      ELSE TRIM(il.attribute)
    END
  );

-- Step 3: Verify the fix worked
SELECT
  'After Fix' as status,
  COUNT(*) as total_skus_in_financial_data,
  COUNT(DISTINCT il.item_number) as matching_in_item_list,
  COUNT(*) - COUNT(DISTINCT il.item_number) as still_mismatched
FROM sku_financial_data sfd
LEFT JOIN item_list il ON sfd.sku = il.item_number;

-- Step 4: Sample verification - show some matched SKUs
SELECT
  sfd.sku as financial_sku,
  il.item_number as item_list_sku,
  sfd.style_number,
  sfd.size,
  sfd.color,
  il.attribute,
  CASE WHEN sfd.sku = il.item_number THEN 'MATCHED' ELSE 'MISMATCH' END as status
FROM sku_financial_data sfd
LEFT JOIN item_list il ON sfd.sku = il.item_number
WHERE sfd.style_number IN ('8501B', 'S8502')
LIMIT 20;
