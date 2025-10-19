-- =====================================================
-- FIX UNIT COSTS IN SKU_FINANCIAL_DATA
-- =====================================================
-- The sku_financial_data was populated before vendor_pricing existed.
-- This updates the unit_cost, profit_per_unit, and margin_pct
-- based on the correct vendor pricing.
-- =====================================================

-- Update Argonaut Nations styles with correct unit costs
UPDATE sku_financial_data sfd
SET
  unit_cost = vp.unit_cost,
  profit_per_unit = sfd.avg_selling_price - vp.unit_cost,
  margin_pct = CASE
    WHEN sfd.avg_selling_price > 0 THEN
      ((sfd.avg_selling_price - vp.unit_cost) / sfd.avg_selling_price) * 100
    ELSE 0
  END,
  last_updated = NOW()
FROM vendor_pricing vp
WHERE sfd.vendor_name = vp.vendor_name
  AND sfd.style_number = vp.style_number
  AND sfd.vendor_name = 'Argonaut Nations';

-- Verify the fix worked
SELECT
  style_number,
  COUNT(*) as sku_count,
  AVG(avg_selling_price) as avg_price,
  AVG(unit_cost) as avg_cost,
  AVG(profit_per_unit) as avg_profit,
  AVG(margin_pct) as avg_margin
FROM sku_financial_data
WHERE style_number IN ('8501B', 'S8502', '8102B', 'P9504')
GROUP BY style_number
ORDER BY style_number;
