-- =====================================================
-- FIX SKU MISMATCH - VERSION 3 - STEP 2
-- =====================================================
-- Step 2 only: DELETE mismatched rows
-- Run this ONLY after reviewing Step 1 results
-- =====================================================

-- DELETE all rows that don't match item_list
DELETE FROM sku_financial_data
WHERE sku NOT IN (
  SELECT item_number
  FROM item_list
);

-- Check what's left
SELECT
  'After Delete' as status,
  COUNT(*) as remaining_in_financial_data,
  COUNT(DISTINCT il.item_number) as matching_in_item_list
FROM sku_financial_data sfd
LEFT JOIN item_list il ON sfd.sku = il.item_number;
