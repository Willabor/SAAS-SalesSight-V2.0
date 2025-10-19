-- =====================================================
-- FIX SKU MISMATCH - VERSION 3 - STEP 1
-- =====================================================
-- Step 1 only: Check current state before making changes
-- =====================================================

-- Check 1: Count duplicates that would violate the constraint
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

-- Check 2: Count total mismatches
SELECT
  'Before Delete' as status,
  COUNT(*) as remaining_in_financial_data,
  COUNT(DISTINCT il.item_number) as matching_in_item_list
FROM sku_financial_data sfd
LEFT JOIN item_list il ON sfd.sku = il.item_number;

-- Check 3: Identify which SKUs will be deleted
SELECT COUNT(*) as skus_to_delete
FROM sku_financial_data
WHERE sku NOT IN (
  SELECT item_number
  FROM item_list
);

-- Check 4: Sample of SKUs that will be deleted
SELECT sku, style_number, size, color
FROM sku_financial_data
WHERE sku NOT IN (
  SELECT item_number
  FROM item_list
)
LIMIT 10;
