-- =====================================================================
-- 02_orders_without_items.sql
-- Purpose : Find orders with no rows in order_items, and their status
-- Method  : Anti-join. LEFT JOIN keeps every order; where there is no
--           match, every i. column is NULL. Filter on the JOIN KEY.
-- Related : Data Quality Log DQ-07, DQ-08
-- =====================================================================


-- How many orders have no items?
SELECT COUNT(*) AS orders_without_items
FROM Olist.orders AS o
LEFT JOIN Olist.order_items AS i
  ON o.order_id = i.order_id
WHERE i.order_id IS NULL;

-- Result: 775
-- Cross-check: 99,441 orders - 98,666 orders in order_items = 775


-- What status are they?
-- COUNT(*) is safe: each unmatched order produces exactly one row.
SELECT
  o.order_status,
  COUNT(*) AS total_orders
FROM Olist.orders AS o
LEFT JOIN Olist.order_items AS i
  ON o.order_id = i.order_id
WHERE i.order_id IS NULL
GROUP BY o.order_status
ORDER BY total_orders DESC;

-- Result:
-- order_status   total_orders
-- unavailable             603
-- canceled                164
-- created                   5
-- invoiced                  2
-- shipped                   1
--
-- Finding: 767 of 775 (99%) are unavailable or canceled.
--          8 are anomalies (created/invoiced/shipped with no items) (DQ-08).
-- Decision: exclude from item, product, seller and delivery analysis.
