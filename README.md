# SQL files

Run the files in number order in BigQuery to rebuild every result. Each file starts with a header (purpose, grain, related data quality log entries) and ends with its result pasted as comments.

| File | What it does |
| --- | --- |
| `00_load_checks.sql` | Row counts for all 8 tables after loading |
| `01_grain_checks.sql` | What one row means in each table is |
| `02_orders_without_items.sql` | Orders with no items, and their status |
| `03_order_status_checks.sql` | Statuses and milestone dates; defines a completed purchase |
| `04_date_range.sql` | Full date range and the reliable window (Jan 2017 – Aug 2018) |
| `31_repeat_rate.sql` | Project 1 Q1: 6-month repeat rate (1.9%) |
| `32_time_to_second_purchase.sql` | Project 1 Q1: time from first to second purchase |

Numbering: `00–09` data checks · `10–29` shared data model · `30–39` Project 1 · `40–49` Project 2.

Data: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), loaded into a BigQuery dataset named `Olist`.
