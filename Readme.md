# Tomato Ads: Is Restaurant Advertising Actually Incremental?

## Project Overview
This project evaluates whether Tomato's Boost restaurant advertising generates additional orders and revenue, rather than simply taking credit for orders that would have happened organically.

The analysis covers six months of data across nine cities.

## Project Objectives
- Evaluate advertising performance.
- Calculate GMV, ad spend, CTR, conversion rate and attributed ROAS.
- Investigate differences between Boost and non-Boost restaurants.
- Assess advertising incrementality.
- Investigate the Week 21 GMV movement.
- Develop recommendations for advertising strategy.

## Repository Contents

- `tomato_m2_15_business_questions.xlsx` – Answers to 15 business questions, metric definitions and data caveats.
- `tomato_m2_queries.sql` – SQL queries used for the business analysis.

## Initial Findings

- Delivered GMV: ₹43.81 crore.
- Advertising spend: ₹77.74 lakh.
- Click-through rate: 2.29%.
- Attributed ROAS: 3.11x.

**Important:** Attributed ROAS is not the same as incremental ROAS. Causal incrementality analysis is required to determine how much revenue advertising actually generated.

## Methodology and Limitations

- Delivered orders are used for GMV calculations.
- Order IDs are deduplicated for analysis.
- Ad clicks are matched to subsequent delivered orders using a 24-hour attribution window.
- Some data-quality issues and assumptions require further validation.
- SQL queries are being reviewed and validated before final submission.

## Tools

- SQL
- Excel
- GitHub

## Project Status

Business question analysis uploaded. Data modelling, incrementality analysis, dashboard development, AI analyst and final executive report remain to be completed.
