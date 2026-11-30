-- =====================================================================
-- 04_date_range.sql
-- Purpose : Find the full date range and the period with complete data
-- Rule    : Aggregate and sort on real dates; format to text only at the
--           end. Text dates sort alphabetically, not by time.
-- =====================================================================


-- Full range
SELECT
  MIN(order_purchase_timestamp) AS first_purchase,
  MAX(order_purchase_timestamp) AS last_purchase
FROM Olist.orders;

-- Result: 2016-09-04 21:15:19 UTC to 2018-10-17 17:30:18 UTC


-- Orders by month
-- DATE_TRUNC keeps a real date, so the months sort in time order.
SELECT
  DATE_TRUNC(DATE(order_purchase_timestamp), MONTH) AS purchase_month,
  COUNT(*) AS num_orders
FROM Olist.orders
GROUP BY purchase_month
ORDER BY purchase_month;

-- Result:
-- 2016-09     4 | 2016-10   324 | 2016-11  (none) | 2016-12     1
-- 2017-01   800 | 2017-02 1,780 | 2017-03  2,682  | 2017-04 2,404
-- 2017-05 3,700 | 2017-06 3,245 | 2017-07  4,026  | 2017-08 4,331
-- 2017-09 4,285 | 2017-10 4,631 | 2017-11  7,544  | 2017-12 5,673
-- 2018-01 7,269 | 2018-02 6,728 | 2018-03  7,211  | 2018-04 6,939
-- 2018-05 6,873 | 2018-06 6,167 | 2018-07  6,292  | 2018-08 6,512
-- 2018-09    16 | 2018-10     4
--
-- Decision: reliable window = 1 Jan 2017 to 31 Aug 2018 (99,092 orders).
--           2016 and Sep-Oct 2018 are partial periods (349 orders excluded).


-- Share of orders by month, to see what repeat window captures the most customers 
-- WHERE runs before the window functions, so excluded months drop out of
-- both the running total and the grand total.
WITH monthly_orders AS (
  SELECT
    DATE_TRUNC(DATE(order_purchase_timestamp), MONTH) AS purchase_month,
    COUNT(*) AS num_orders
  FROM Olist.orders
  GROUP BY purchase_month
)

SELECT
  purchase_month,
  num_orders,
  ROUND(
    SUM(num_orders) OVER (ORDER BY purchase_month)
      / SUM(num_orders) OVER () * 100,
    1
  ) AS cumulative_pct
FROM monthly_orders
WHERE purchase_month BETWEEN '2017-01-01' AND '2018-08-01'
ORDER BY purchase_month;

-- Key rows:
-- 2017-08  cumulative 23.2%  -> a 365-day window keeps ~23% of the data
-- 2018-02  cumulative 59.6%  -> a 180-day window keeps ~60% of the data
-- Decision: 180-day repeat window for the headline.
