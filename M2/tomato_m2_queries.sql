-- Tomato Ads M2: 15 business questions (SQLite 3)
-- Required source tables: orders, ad_clicks, ad_impressions, campaigns, restaurants.
-- Run this script after importing the CSVs into SQLite with the table names above.
-- Definitions:
--   Delivered GMV = items_value_inr + delivery_fee_inr - discount_inr, delivered only.
--   Deduplicate order_id by earliest order_ts. Conflicting duplicate groups require source review.
--   Attribution = latest preceding click for same non-null customer + restaurant within 24 hours.
--   Boost advertiser proxy = restaurant with at least one recorded click.
--   ISO week calculation below is valid for SQLite versions without %V support.

DROP VIEW IF EXISTS clean_orders;
CREATE VIEW clean_orders AS
WITH ranked AS (
  SELECT *,
         ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_ts) AS rn
  FROM orders
)
SELECT order_id, restaurant_id, customer_id,
       CASE city
         WHEN 'Bangalore' THEN 'Bengaluru'
         WHEN 'Bombay' THEN 'Mumbai'
         WHEN 'Calcutta' THEN 'Kolkata'
         WHEN 'New Delhi' THEN 'Delhi'
         ELSE city
       END AS city,
       order_ts, status,
       COALESCE(items_value_inr,0) + COALESCE(delivery_fee_inr,0)
         - COALESCE(discount_inr,0) AS order_value_inr
FROM ranked
WHERE rn = 1;

DROP VIEW IF EXISTS attributed_orders;
CREATE VIEW attributed_orders AS
WITH candidates AS (
  SELECT o.order_id, o.customer_id, o.restaurant_id, o.order_ts,
         o.order_value_inr, c.click_id, c.click_ts,
         ROW_NUMBER() OVER (
           PARTITION BY o.order_id ORDER BY c.click_ts DESC
         ) AS rn
  FROM clean_orders o
  JOIN ad_clicks c
    ON c.customer_id = o.customer_id
   AND c.restaurant_id = o.restaurant_id
   AND c.click_ts <= o.order_ts
   AND c.click_ts >= datetime(o.order_ts, '-24 hours')
  WHERE o.status = 'delivered'
    AND o.customer_id IS NOT NULL
)
SELECT order_id, customer_id, restaurant_id, order_ts,
       order_value_inr, click_id, click_ts
FROM candidates
WHERE rn = 1;

-- Q1. Total delivered GMV for the six-month period.
SELECT SUM(order_value_inr) AS delivered_gmv_inr
FROM clean_orders
WHERE status = 'delivered';

-- Q2. Number of restaurants with recorded Boost activity (at least one click).
SELECT COUNT(DISTINCT restaurant_id) AS boost_advertisers
FROM ad_clicks;

-- Q3. Overall CTR. Aggregate clicks and impressions to campaign grain first
-- to avoid multiplying clicks by the number of daily impression rows.
WITH clicks AS (
  SELECT campaign_id, COUNT(*) AS click_count
  FROM ad_clicks GROUP BY campaign_id
),
impressions AS (
  SELECT campaign_id, SUM(impressions) AS impression_count
  FROM ad_impressions GROUP BY campaign_id
)
SELECT 1.0 * SUM(COALESCE(c.click_count,0)) / NULLIF(SUM(i.impression_count),0) AS ctr
FROM impressions i
LEFT JOIN clicks c USING (campaign_id);

-- Q4. Share of all recorded clicks that received a delivered-order match.
SELECT 1.0 * COUNT(DISTINCT click_id) /
       (SELECT COUNT(*) FROM ad_clicks) AS click_to_delivered_order_share
FROM attributed_orders;

-- Q5. Total recorded ad spend.
SELECT SUM(cost_inr) AS ad_spend_inr
FROM ad_clicks;

-- Q6. Attributed ROAS (not incremental/causal ROAS).
SELECT 1.0 * SUM(order_value_inr) /
       (SELECT SUM(cost_inr) FROM ad_clicks) AS attributed_roas
FROM attributed_orders;

-- Q7. City with the highest CTR, using restaurant city for both measures.
WITH city_clicks AS (
  SELECT CASE r.city
           WHEN 'Bangalore' THEN 'Bengaluru'
           WHEN 'Bombay' THEN 'Mumbai'
           WHEN 'Calcutta' THEN 'Kolkata'
           WHEN 'New Delhi' THEN 'Delhi'
           ELSE r.city
         END AS city,
         COUNT(*) AS clicks
  FROM ad_clicks c
  JOIN restaurants r USING (restaurant_id)
  GROUP BY 1
),
city_impressions AS (
  SELECT CASE r.city
           WHEN 'Bangalore' THEN 'Bengaluru'
           WHEN 'Bombay' THEN 'Mumbai'
           WHEN 'Calcutta' THEN 'Kolkata'
           WHEN 'New Delhi' THEN 'Delhi'
           ELSE r.city
         END AS city,
         SUM(i.impressions) AS impressions
  FROM ad_impressions i
  JOIN campaigns ca USING (campaign_id)
  JOIN restaurants r USING (restaurant_id)
  GROUP BY 1
)
SELECT c.city, 1.0 * c.clicks / NULLIF(i.impressions,0) AS ctr
FROM city_clicks c
JOIN city_impressions i USING (city)
ORDER BY ctr DESC
LIMIT 1;

-- Q8. Cuisine with the highest 24-hour click-to-delivered-order conversion.
SELECT r.cuisine,
       1.0 * COUNT(DISTINCT a.click_id) /
       NULLIF(COUNT(DISTINCT c.click_id),0) AS click_to_order_conversion
FROM ad_clicks c
JOIN restaurants r USING (restaurant_id)
LEFT JOIN attributed_orders a ON a.click_id = c.click_id
GROUP BY r.cuisine
ORDER BY click_to_order_conversion DESC
LIMIT 1;

-- Q9. Post-city-launch AOV for Boost advertisers vs non-advertisers.
-- Descriptive only: restaurants self-select into Boost.
WITH restaurant_group AS (
  SELECT r.restaurant_id,
         CASE WHEN EXISTS (
           SELECT 1 FROM ad_clicks c
           WHERE c.restaurant_id = r.restaurant_id
         ) THEN 1 ELSE 0 END AS boost_flag,
         CASE WHEN r.city IN ('Bengaluru','Bangalore','Hyderabad','Pune','Chennai')
              THEN '2026-06-01' ELSE '2026-07-27' END AS launch_date
  FROM restaurants r
)
SELECT g.boost_flag,
       AVG(o.order_value_inr) AS average_order_value_inr,
       COUNT(*) AS delivered_orders
FROM clean_orders o
JOIN restaurant_group g USING (restaurant_id)
WHERE o.status = 'delivered'
  AND date(o.order_ts) >= g.launch_date
GROUP BY g.boost_flag
ORDER BY g.boost_flag DESC;

-- Helper: ISO week number for 2026 dates in this dataset.
-- Move each date back to Monday of its Monday-Sunday week; %W + 1 gives ISO week number.
-- Q10. Kolkata's lowest delivered-GMV ISO week and preceding-week comparison.
WITH weekly AS (
  SELECT CAST(strftime('%W', date(order_ts, '-' || ((CAST(strftime('%w', order_ts) AS INTEGER) + 6) % 7) || ' days')) AS INTEGER) + 1 AS iso_week,
         SUM(order_value_inr) AS gmv_inr
  FROM clean_orders
  WHERE status = 'delivered'
    AND city IN ('Kolkata','Calcutta')
  GROUP BY 1
),
ranked AS (
  SELECT iso_week, gmv_inr,
         LAG(gmv_inr) OVER (ORDER BY iso_week) AS previous_week_gmv
  FROM weekly
)
SELECT iso_week, gmv_inr,
       previous_week_gmv,
       gmv_inr - previous_week_gmv AS change_vs_previous_week_inr
FROM ranked
ORDER BY gmv_inr ASC
LIMIT 1;

-- Q11. Share of each order status among deduplicated order attempts.
SELECT status,
       1.0 * COUNT(*) / (SELECT COUNT(*) FROM clean_orders) AS status_share,
       COUNT(*) AS order_count
FROM clean_orders
GROUP BY status
ORDER BY order_count DESC;

-- Q12. Restaurant with the highest recorded ad spend.
SELECT restaurant_id, SUM(cost_inr) AS spend_inr
FROM ad_clicks
GROUP BY restaurant_id
ORDER BY spend_inr DESC
LIMIT 1;

-- Q13. Share of total spend contributed by the top 10% of advertisers.
-- Integer ceiling without relying on SQLite CEIL() support.
WITH spend_by_restaurant AS (
  SELECT restaurant_id, SUM(cost_inr) AS spend_inr
  FROM ad_clicks
  GROUP BY restaurant_id
),
ranked AS (
  SELECT restaurant_id, spend_inr,
         ROW_NUMBER() OVER (ORDER BY spend_inr DESC) AS rn,
         COUNT(*) OVER () AS n
  FROM spend_by_restaurant
)
SELECT 1.0 * SUM(CASE WHEN rn <= (n + 9) / 10 THEN spend_inr ELSE 0 END)
       / NULLIF(SUM(spend_inr),0) AS top_10_percent_spend_share
FROM ranked;

-- Q14. India delivered GMV in ISO Week 20 vs ISO Week 21 of 2026.
WITH weekly AS (
  SELECT CAST(strftime('%W', date(order_ts, '-' || ((CAST(strftime('%w', order_ts) AS INTEGER) + 6) % 7) || ' days')) AS INTEGER) + 1 AS iso_week,
         SUM(order_value_inr) AS gmv_inr
  FROM clean_orders
  WHERE status = 'delivered'
  GROUP BY 1
)
SELECT
  MAX(CASE WHEN iso_week = 20 THEN gmv_inr END) AS week20_gmv_inr,
  MAX(CASE WHEN iso_week = 21 THEN gmv_inr END) AS week21_gmv_inr,
  100.0 * (
    MAX(CASE WHEN iso_week = 21 THEN gmv_inr END) -
    MAX(CASE WHEN iso_week = 20 THEN gmv_inr END)
  ) / NULLIF(MAX(CASE WHEN iso_week = 20 THEN gmv_inr END),0) AS pct_change
FROM weekly;

-- Q15. Distinct customers with a delivered order matched to a prior click.
SELECT COUNT(DISTINCT customer_id) AS distinct_attributed_customers
FROM attributed_orders;
