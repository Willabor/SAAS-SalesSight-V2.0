-- =====================================================
-- FIX SKU MISMATCH - VERSION 3 - STEP 2B
-- =====================================================
-- Step 2B: Verify deletion completed successfully
-- Run this AFTER step 2a completes
-- =====================================================

SELECT
  'After Delete' as status,
  COUNT(*) as remaining_in_financial_data,
  COUNT(DISTINCT il.item_number) as matching_in_item_list
FROM sku_financial_data sfd
LEFT JOIN item_list il ON sfd.sku = il.item_number;
