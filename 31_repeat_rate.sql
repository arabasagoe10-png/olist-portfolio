-- =====================================================================
-- 31_repeat_rate.sql
-- Purpose : Share of eligible customers who make a second purchase
--           within 180 days of their first
-- Answers : Project 1, Q1 (headline)
-- Definitions:
--   customer           = customer_unique_id (DQ-04)
--   completed purchase = status not canceled, unavailable or created
--   first purchase     = customer's earliest completed purchase
--   return             = 2nd completed purchase 1 to 180 days after the 1st
--                        (same-day orders = same shopping trip)
--   eligible           = 1st purchase between 2017-01-01 and
--                        2018-08-31 minus 180 days (2018-03-04)
-- To get the 365-day figure: change repeat_window_days to 365.
-- =====================================================================

WITH settings AS (
  SELECT
    DATE '2017-01-01' AS data_start,
    DATE '2018-08-31' AS data_end,
    180 AS repeat_window_days
),

purchases AS (
  SELECT
    c.customer_unique_id,
    o.order_purchase_timestamp,
    LAG(o.order_purchase_timestamp) OVER (
      PARTITION BY c.customer_unique_id
      ORDER BY o.order_purchase_timestamp
    ) AS prev_purchase_ts,
    ROW_NUMBER() OVER (
      PARTITION BY c.customer_unique_id
      ORDER BY o.order_purchase_timestamp
    ) AS purchase_no
  FROM Olist.orders AS o
  JOIN Olist.customers AS c
    ON o.customer_id = c.customer_id
  -- WHERE runs before window functions, so failed orders never get a
  -- purchase number and can't be anyone's "previous purchase"
  WHERE o.order_status NOT IN ('canceled', 'created', 'unavailable')
),

-- Denominator: customers whose first purchase left a full window
-- before the data ends
eligible_customers AS (
  SELECT COUNT(*) AS eligible_customers
  FROM purchases AS p
  CROSS JOIN settings AS s
  WHERE p.purchase_no = 1
    AND DATE(p.order_purchase_timestamp)
        BETWEEN s.data_start
        AND DATE_SUB(s.data_end, INTERVAL s.repeat_window_days DAY)
),

-- Numerator: the same customers, whose second purchase came
-- 1 to 180 days after the first
repeat_customers AS (
  SELECT COUNT(*) AS repeat_customers
  FROM purchases AS p
  CROSS JOIN settings AS s
  WHERE p.purchase_no = 2
    -- on row 2, prev_purchase_ts is the first purchase date
    AND DATE(p.prev_purchase_ts)
        BETWEEN s.data_start
        AND DATE_SUB(s.data_end, INTERVAL s.repeat_window_days DAY)
    AND TIMESTAMP_DIFF(p.order_purchase_timestamp, p.prev_purchase_ts, DAY)
        BETWEEN 1 AND s.repeat_window_days
)

SELECT
  e.eligible_customers,
  r.repeat_customers,
  ROUND(SAFE_DIVIDE(r.repeat_customers, e.eligible_customers) * 100, 1) AS repeat_rate_pct
FROM repeat_customers AS r
CROSS JOIN eligible_customers AS e;

-- Result:
-- eligible_customers  repeat_customers  repeat_rate_pct
--             57,277             1,087              1.9
--
-- Sanity checks:
--  * repeat_customers (1,087) < customers returning on a later day (1,991)
--  * eligible_customers ~60% of customers, as expected for a 180-day window
