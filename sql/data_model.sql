
-- M1: Tomato Ads analytical data model
-- SQL dialect: SQLite
-- Raw tables expected:
-- orders, restaurants, campaigns, ad_clicks,
-- ad_impressions, sessions, calendar

-- 1. Restaurant dimension
CREATE VIEW IF NOT EXISTS dim_restaurants AS
SELECT
    restaurant_id,
    name AS restaurant_name,
    CASE
        WHEN LOWER(city) IN ('bangalore','bengaluru') THEN 'Bengaluru'
        WHEN LOWER(city) IN ('bombay','mumbai') THEN 'Mumbai'
        WHEN LOWER(city) IN ('calcutta','kolkata') THEN 'Kolkata'
        WHEN LOWER(city) IN ('new delhi','delhi') THEN 'Delhi'
        ELSE city
    END AS city,
    cuisine,
    rating,
    avg_item_price,
    onboarded_at
FROM restaurants;

-- 2. Campaign dimension
CREATE VIEW IF NOT EXISTS dim_campaigns AS
SELECT
    campaign_id,
    restaurant_id,
    start_date,
    end_date,
    cpc_bid_inr,
    daily_budget_inr,
    objective
FROM campaigns;

-- 3. Deduplicated order fact
-- Keep the earliest order timestamp for duplicate order IDs.
CREATE VIEW IF NOT EXISTS fact_orders AS
WITH ranked_orders AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY order_ts
        ) AS row_num
    FROM orders
)
SELECT
    order_id,
    restaurant_id,
    customer_id,
    CASE
        WHEN LOWER(city) IN ('bangalore','bengaluru') THEN 'Bengaluru'
        WHEN LOWER(city) IN ('bombay','mumbai') THEN 'Mumbai'
        WHEN LOWER(city) IN ('calcutta','kolkata') THEN 'Kolkata'
        WHEN LOWER(city) IN ('new delhi','delhi') THEN 'Delhi'
        ELSE city
    END AS city,
    order_ts,
    platform,
    app_version,
    payment_method,
    items_value_inr,
    delivery_fee_inr,
    discount_inr,
    status,
    CASE
        WHEN LOWER(status) = 'delivered'
        THEN COALESCE(items_value_inr,0)
           + COALESCE(delivery_fee_inr,0)
           - COALESCE(discount_inr,0)
        ELSE 0
    END AS delivered_gmv_inr
FROM ranked_orders
WHERE row_num = 1;

-- 4. Advertising click fact
CREATE VIEW IF NOT EXISTS fact_ad_clicks AS
SELECT
    click_id,
    restaurant_id,
    customer_id,
    click_ts,
    campaign_id,
    cost_inr,
    platform
FROM ad_clicks;

-- 5. Daily advertising impression fact
CREATE VIEW IF NOT EXISTS fact_ad_impressions AS
SELECT
    campaign_id,
    date,
    impressions,
    viewable_impressions
FROM ad_impressions;

-- 6. Daily sessions fact
CREATE VIEW IF NOT EXISTS fact_sessions AS
SELECT
    city,
    date,
    platform,
    app_version,
    sessions
FROM sessions;

-- 7. City-date contextual dimension
CREATE VIEW IF NOT EXISTS dim_city_calendar AS
SELECT
    date,
    city,
    rain_mm,
    is_festival,
    festival_name
FROM calendar;
