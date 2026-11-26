-- =====================================================================
-- 00_load_checks.sql
-- Purpose : Confirm every Olist table loaded completely into BigQuery
-- Grain   : One output row per table
-- Related : Data Quality Log DQ-01 to DQ-03
-- Notes   : Dataset name is case-sensitive: Olist (DQ-01)
--           order_reviews loaded with "Allow quoted newlines" and an
--           explicit schema (DQ-02)
-- =====================================================================

SELECT 'orders' AS table_name, COUNT(*) AS row_count FROM Olist.orders
UNION ALL SELECT 'customers', COUNT(*) FROM Olist.customers
UNION ALL SELECT 'order_items', COUNT(*) FROM Olist.order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM Olist.order_payments
UNION ALL SELECT 'order_reviews', COUNT(*) FROM Olist.order_reviews
UNION ALL SELECT 'products', COUNT(*) FROM Olist.products
UNION ALL SELECT 'sellers', COUNT(*) FROM Olist.sellers
UNION ALL SELECT 'category_translation', COUNT(*) FROM Olist.category_translation
ORDER BY table_name;

-- Result (all match the published dataset):
-- table_name            row_count
-- category_translation         71
-- customers                99,441
-- order_items             112,650
-- order_payments          103,886
-- order_reviews            99,224
-- orders                   99,441
-- products                 32,951
-- sellers                   3,095
