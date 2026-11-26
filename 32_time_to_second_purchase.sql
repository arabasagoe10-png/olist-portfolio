-- =====================================================================
-- 32_time_to_second_purchase.sql
-- Purpose : How long returning customers take to make a second purchase
-- Answers : Project 1, Q1 (timing); also used to set the repeat window
-- Grain   : One output row per gap band
-- Note    : Covers all customers with 2+ completed purchases, not only
--           those eligible for the repeat rate.
-- =====================================================================

WITH purchases AS (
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
  WHERE o.order_status NOT IN ('canceled', 'created', 'unavailable')
),

-- A window result can't be filtered in the SELECT that creates it,
-- so purchase 2 is selected here, in the next CTE
second_purchases AS (
  SELECT
    TIMESTAMP_DIFF(order_purchase_timestamp, prev_purchase_ts, DAY) AS days_to_second
  FROM purchases
  WHERE purchase_no = 2
),

-- CASE WHEN checks conditions top to bottom; first true wins.
-- Number prefixes keep the bands in order when sorted as text.
gap_bands AS (
  SELECT
    CASE
      WHEN days_to_second = 0 THEN '1. Same day'
      WHEN days_to_second <= 7 THEN '2. 1-7 days'
      WHEN days_to_second <= 28 THEN '3. 8-28 days'
      WHEN days_to_second <= 91 THEN '4. 29-91 days'
      WHEN days_to_second <= 182 THEN '5. 92-182 days'
      WHEN days_to_second <= 365 THEN '6. 183-365 days'
      ELSE '7. Over 365 days'
    END AS gap_band,
    COUNT(*) AS num_customers
  FROM second_purchases
  GROUP BY gap_band
)

-- Same-day band excluded in WHERE, which runs before the window
-- functions, so it drops out of both the running and the grand total
SELECT
  gap_band,
  num_customers,
  ROUND(
    SUM(num_customers) OVER (ORDER BY gap_band)
      / SUM(num_customers) OVER () * 100,
    1
  ) AS cumulative_pct
FROM gap_bands
WHERE gap_band <> '1. Same day'
ORDER BY gap_band;

-- Result (same-day band = 896 customers, excluded):
-- gap_band           num_customers  cumulative_pct
-- 2. 1-7 days                  192             9.6
-- 3. 8-28 days                 368            28.1
-- 4. 29-91 days                528            54.6
-- 5. 92-182 days               422            75.8
-- 6. 183-365 days              396            95.7
-- 7. Over 365 days              85           100.0
--
-- Customers with 2+ completed purchases: 2,887 (below the 3,345 ceiling)
-- Of these, 896 (31% of repeat customers) placed the 2nd order the same day.
