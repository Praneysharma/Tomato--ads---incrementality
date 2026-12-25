
-- M1: Data quality tests
-- Each query should return zero rows for a passing test.

-- Test 1: Duplicate order IDs in the modeled fact
SELECT order_id, COUNT(*) AS row_count
FROM fact_orders
GROUP BY order_id
HAVING COUNT(*) > 1;

-- Test 2: Missing order IDs
SELECT *
FROM fact_orders
WHERE order_id IS NULL;

-- Test 3: Missing restaurant IDs in orders
SELECT *
FROM fact_orders
WHERE restaurant_id IS NULL;

-- Test 4: Orders referencing unknown restaurants
SELECT o.restaurant_id
FROM fact_orders o
LEFT JOIN dim_restaurants r
    ON o.restaurant_id = r.restaurant_id
WHERE r.restaurant_id IS NULL;

-- Test 5: Clicks referencing unknown campaigns
SELECT c.campaign_id
FROM fact_ad_clicks c
LEFT JOIN dim_campaigns p
    ON c.campaign_id = p.campaign_id
WHERE p.campaign_id IS NULL;

-- Test 6: Invalid impression counts
SELECT *
FROM fact_ad_impressions
WHERE impressions < 0
   OR viewable_impressions < 0
   OR viewable_impressions > impressions;

-- Test 7: Invalid order statuses
SELECT DISTINCT status
FROM fact_orders
WHERE LOWER(status) NOT IN (
    'delivered',
    'cancelled',
    'payment_failed'
);

-- Test 8: Negative advertising costs
SELECT *
FROM fact_ad_clicks
WHERE cost_inr < 0;
