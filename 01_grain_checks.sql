-- =====================================================================
-- 01_grain_checks.sql
-- Purpose : Confirm what one row represents in each table before joining
-- Method  : Compare total rows with distinct values of the candidate key.
--           Equal = key is unique. Not equal = duplicates to investigate.
-- Related : Data Quality Log DQ-04, DQ-05, DQ-11, DQ-12
-- =====================================================================


-- ---------------------------------------------------------------------
-- orders: one row per order
-- ---------------------------------------------------------------------
SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT order_id) AS distinct_orders
FROM Olist.orders;

-- Result: 99,441 rows | 99,441 distinct orders -> one row per order


-- ---------------------------------------------------------------------
-- customers: one row per ORDER, not per person (DQ-04)
-- ---------------------------------------------------------------------
SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT customer_id) AS distinct_customer_ids,
  COUNT(DISTINCT customer_unique_id) AS distinct_customer_unique_ids
FROM Olist.customers;

-- Result: 99,441 rows | 99,441 customer_ids | 96,096 customer_unique_ids
-- Finding: customer_id is issued per order; customer_unique_id is the person.
--          99,441 - 96,096 = 3,345 extra orders from returning customers
--          (an upper limit on repeat customers, not a count of people).
-- Decision: use customer_unique_id for every customer-level metric.


-- ---------------------------------------------------------------------
-- order_items: one row per UNIT sold (DQ-05)
-- ---------------------------------------------------------------------
SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT order_id) AS distinct_orders,
  COUNT(DISTINCT order_item_id) AS distinct_order_item_ids,
  COUNT(DISTINCT CONCAT(order_id, '-', CAST(order_item_id AS STRING))) AS distinct_order_item_keys
FROM Olist.order_items;

-- Result: 112,650 rows | 98,666 orders | 21 order_item_ids | 112,650 keys
-- Finding: order_id + order_item_id is unique (no duplicates).
--          order_item_id is a sequence within each order (1 to 21),
--          not a product key. No quantity column: 3 units = 3 rows.
--          price and freight_value are per unit; sum rows for order totals.


-- ---------------------------------------------------------------------
-- order_payments: expected one row per payment within an order
-- ---------------------------------------------------------------------
SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT order_id) AS distinct_orders,
  COUNT(DISTINCT CONCAT(order_id, '-', CAST(payment_sequential AS STRING))) AS distinct_payment_keys
FROM Olist.order_payments;

-- Result: 103,886 rows | 99,440 distinct orders | 103,886 keys | 
-- Finding: order_id + payment_sequential is unique (no duplicates).


-- ---------------------------------------------------------------------
-- products and sellers: expected one row per product / seller
-- ---------------------------------------------------------------------
SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT product_id) AS distinct_products
FROM Olist.products;

-- Result: 32,951 rows | 32,951 distinct products  
-- Finding: product_id is issued per product.



SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT seller_id) AS distinct_sellers
FROM Olist.sellers;

-- Result: 3,095 rows | 3,095 distinct sellers
-- Finding: seller_id is issued per seller.

-- ---------------------------------------------------------------------
-- order_reviews: two kinds of duplicate (DQ-11)
-- Test review_id and order_id SEPARATELY against the row count.
-- A combined key (review_id + order_id) is unique even when both kinds
-- of duplicate exist, so it would wrongly report "no duplicates".
--   Type 1: one order with several reviews  -> order_id repeats
--   Type 2: one review covering several orders -> review_id repeats
-- ---------------------------------------------------------------------
SELECT
  COUNT(*) AS total_rows,
  COUNT(review_id) AS non_blank_review_ids,
  COUNT(DISTINCT review_id) AS distinct_review_ids,
  COUNT(DISTINCT order_id) AS distinct_orders
FROM Olist.order_reviews;

-- Result:
-- total_rows  non_blank_review_ids  distinct_review_ids  distinct_orders
--     99,224                99,224               98,410           98,673
--
-- Findings:
--  * No blank review_ids (non_blank_review_ids = total_rows).
--  * Type 1, orders with more than one review:
--      99,224 - 98,673 = 551 extra rows where an order_id repeats.
--      Matters when joining reviews to orders or customer table (Q4):
--      a join would fan out and the order would have two scores.
--  * Type 2, one review covering several orders:
--      99,224 - 98,410 = 814 extra rows where a review_id repeats.
--      Matters when counting reviews or analysing review text (Q5):
--      the same review would be counted more than once.
--  * Both figures are extra ROWS, so the number of orders / reviews
--    involved is lower (an order with 3 reviews adds 2 extra rows).
--  * Orders with no review: 99,441 - 98,673 = 768
--    (assumes every order_id in order_reviews exists in orders).
--
-- Decision:
--  * Type 1: [rule for keeping one review per order e.g. earliest/latest review - to decide]
--  * Type 2: count reviews by distinct review_id; analyse text once
--    per review_id.
