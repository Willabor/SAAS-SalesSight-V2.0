-- =====================================================
-- FIX SKU MISMATCH - VERSION 3 - STEP 4
-- =====================================================
-- Step 4: Final verification
-- Run this to verify everything worked correctly
-- =====================================================

-- Verify the fix
SELECT
  'Final Result' as status,
  COUNT(*) as total_in_financial_data,
  COUNT(DISTINCT il.item_number) as matching_in_item_list,
  COUNT(CASE WHEN sfd.avg_selling_price > 0 THEN 1 END) as with_pricing,
  COUNT(CASE WHEN sfd.velocity_30d > 0 THEN 1 END) as with_velocity
FROM sku_financial_data sfd
LEFT JOIN item_list il ON sfd.sku = il.item_number;

-- Show sample for verification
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
