-- =====================================================
-- FIX SKU MISMATCH - VERSION 3 - STEP 2A
-- =====================================================
-- Step 2A: DELETE mismatched rows ONLY
-- Run this first, then run step 2b separately
-- =====================================================

DELETE FROM sku_financial_data
WHERE sku NOT IN (
  SELECT item_number
  FROM item_list
);
