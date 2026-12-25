# Tomato Ads – Metric Definitions

## 1. GMV (Gross Merchandise Value)
**Definition:** Total value of delivered orders.

**Formula:**
`GMV = Items Value + Delivery Fee - Discount`

Only delivered orders are included. Cancelled and payment-failed orders are excluded.

## 2. Ad Spend
**Definition:** Total cost incurred from Boost advertising clicks.

**Formula:**
`Ad Spend = SUM(cost_inr)`

## 3. Click-Through Rate (CTR)
**Definition:** Percentage of ad impressions that resulted in clicks.

**Formula:**
`CTR = Total Clicks / Total Impressions × 100`

## 4. Conversion Rate
**Definition:** Percentage of advertising clicks followed by a delivered order.

**Formula:**
`Conversion Rate = Matched Delivered Orders / Total Clicks × 100`

Attribution uses the most recent preceding click for the same customer and restaurant within 24 hours.

## 5. Attributed ROAS
**Definition:** Revenue associated with attributed advertising orders divided by advertising spend.

**Formula:**
`Attributed ROAS = Attributed Revenue / Ad Spend`

This is an attribution metric, not proof of incremental revenue.

## 6. Incremental ROAS
**Definition:** Additional revenue caused by advertising divided by advertising spend.

**Formula:**
`Incremental ROAS = Incremental Revenue / Ad Spend`

Incremental revenue must be estimated using a causal method such as Difference-in-Differences (DiD).

## 7. Average Order Value (AOV)
**Definition:** Average delivered order value.

**Formula:**
`AOV = Delivered GMV / Number of Delivered Orders`

## 8. Data Quality Rules
- Deduplicate orders using order_id.
- Check missing primary keys.
- Check restaurant and campaign relationships.
- Exclude non-delivered orders from GMV.
- Standardize city names.
- Flag clicks occurring before campaign start dates.
- Validate non-negative advertising costs and impression counts.

## 9. Important Analytical Limitations
- Restaurants self-select into Boost advertising.
- Attributed orders may have occurred without advertising.
- The 24-hour attribution window is an analytical assumption.
- Incrementality requires causal analysis and appropriate uncertainty estimates.
