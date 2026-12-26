# M2 SQL execution validation

**Status: 15 of 15 queries executed successfully** against the original `tomato_ads_v1` CSV dataset using SQLite.

## Execution results

| Q | Result | Check |
|---|---|---|
| 1 | Delivered GMV: ₹438,146,397 (₹43.81 crore) | Matches answer sheet |
| 2 | Boost advertisers: 411 | Matches |
| 3 | Overall CTR: 2.2937% (2.29%) | Matches |
| 4 | Clicks matched to delivered orders: 5.2368% (5.24%) | Matches |
| 5 | Ad spend: ₹7,774,394.02 (₹77.74 lakh) | Matches |
| 6 | Attributed ROAS: 3.1099x (3.11x) | Matches; not incremental ROAS |
| 7 | Highest-CTR city: Ahmedabad, 3.3280% (3.33%) | Matches |
| 8 | Highest click-to-order cuisine: Pizza, 5.9557% (5.96%) | Matches |
| 9 | Post-launch AOV: Boost ₹570.85; non-Boost ₹571.28; difference −₹0.43 | Matches; descriptive, not causal |
| 10 | Kolkata lowest-GMV week: ISO week 35, ₹1,495,020; down ₹391,147 vs prior week | Matches |
| 11 | Cancelled 3.9486% (3.95%); payment_failed 1.5888% (1.59%) | Matches |
| 12 | Highest-spending restaurant: RCHE093, ₹40,783.67 | Matches |
| 13 | Top 10% advertiser spend share: 19.2562% (19.26%) | Matches |
| 14 | Week 20 GMV ₹16,531,390; Week 21 ₹16,402,861; change −0.7775% (−0.78%) | Matches |
| 15 | Distinct attributed customers: 34,483 | Matches |

## Data and SQL handling

- Source files loaded: orders, ad_clicks, ad_impressions, campaigns, restaurants, sessions, calendar.
- Raw orders: 813,135 rows; 811,935 distinct order IDs; 1,200 duplicate extra rows.
- Deduplication rule: retain earliest `order_ts` per `order_id`. Conflicting duplicate groups remain a source-data caveat.
- 400 order rows have blank customer IDs; they are excluded from click attribution, but remain in GMV and order-status totals.
- 368 clicks predate their campaign start; retained and flagged rather than silently removed.
- City aliases are canonicalized for city reporting.
- Attribution: latest preceding click for same nonblank customer and restaurant within 24 hours, for delivered orders only.
- CTR uses all recorded clicks divided by all recorded impressions.
- ISO-week calculations were executed and matched the Week 20/21 and Kolkata Week 35 answers.

## Corrections applied

1. Q3 was changed to independently total all clicks and all impressions. This avoids dropping clicks from campaigns without a matching impression row and avoids multiplying counts across daily impression rows.
2. Blank customer IDs are normalized to NULL before attribution so they cannot be treated as valid customer identifiers.

## Interpretation limits

- Boost advertiser is a proxy: at least one recorded click.
- Attributed ROAS is attribution-based and must not be described as incremental or causal ROAS.
- Boost vs non-Boost AOV is descriptive because restaurants self-select into advertising.
- Duplicate-order resolution follows the documented earliest-timestamp rule; conflicting records should be investigated at source if operationally possible.

**Validation outcome:** All 15 M2 outputs match the committed M2 answer sheet at the displayed precision. The SQL is execution-validated against this dataset and SQLite environment.
