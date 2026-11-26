-- =====================================================================
-- 03_order_status_checks.sql
-- Purpose : Understand order statuses and how far each order got,
--           to define what counts as a completed purchase
-- Grain   : One output row per order_status
-- Related : Project 1 Q1 definitions
-- =====================================================================


-- ---------------------------------------------------------------------
-- Orders by status
-- Note: query orders on its own. Joining to order_items first causes
-- join fan-out (one row per unit, not per order).
-- ---------------------------------------------------------------------
SELECT
  order_status,
  COUNT(*) AS total_orders
FROM Olist.orders
GROUP BY order_status
ORDER BY total_orders DESC;

-- Result (sums to 99,441):
-- delivered 96,478 | shipped 1,107 | canceled 625 | unavailable 609
-- invoiced 314 | processing 301 | created 5 | approved 2


-- ---------------------------------------------------------------------
-- Which milestone dates are filled in, by status?
-- COUNT(column) counts non-blank values only.
-- ---------------------------------------------------------------------
SELECT
  order_status,
  COUNT(*) AS total_orders,
  COUNT(order_purchase_timestamp) AS purchased,
  COUNT(order_approved_at) AS payment_approved,
  COUNT(order_delivered_carrier_date) AS handed_to_carrier,
  COUNT(order_delivered_customer_date) AS delivered_to_customer
FROM Olist.orders
GROUP BY order_status
ORDER BY total_orders DESC;

-- Result:
-- status        total  purchased  approved  carrier  customer
-- delivered    96,478     96,478    96,464   96,476    96,470
-- shipped       1,107      1,107     1,107    1,107         0
-- canceled        625        625       484       75         6
-- unavailable     609        609       609        0         0
-- invoiced        314        314       314        0         0
-- processing      301        301       301        0         0
-- created           5          5         0        0         0
-- approved          2          2         2        0         0
--
-- Findings:
--  * Every order has a purchase timestamp.
--  * order_approved_at = payment approval. All unavailable orders were
--    paid for, so approval does not mean the customer got a product.
--  * Shipped orders all reached the carrier; none delivered yet.
--  * 75 canceled orders reached the carrier and 6 reached the customer.
--  * 14 delivered orders have no approval date (anomaly, logged).
--
-- Decision (completed purchase): order_status NOT IN
--   ('canceled', 'unavailable', 'created')
