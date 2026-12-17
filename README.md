# Olist E-commerce Business Health & Growth Analysis

**Author:** Yash Nama | **Tool:** MySQL 8.0+ | **Dataset:** Brazilian E-Commerce Public Dataset by Olist

## Project overview

This end-to-end SQL project examines a historical e-commerce marketplace through 25 business questions and a bonus monthly customer-cohort analysis. The purpose is to understand not only sales performance but also the health of customer retention, seller activity, delivery reliability and customer satisfaction.

## Dataset and relationships

The [original Olist data](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) describes marketplace orders from 2016 to 2018. It includes nine related CSV files. The figures below are the expected original-file counts, not a claim about any particular MySQL import.

| Table | Source rows | Grain / relationship |
|---|---:|---|
| orders | 99,441 | One row per order; order_id |
| customers | 99,441 | Order-linked customer record; customer_id; use customer_unique_id for repeat buyers |
| order_items | 112,650 | One row per item; (order_id, order_item_id) |
| products | 32,951 | One row per product; product_id |
| sellers | 3,095 | One row per seller; seller_id |
| payments | 103,886 | Payment record; order_id + payment_sequential |
| reviews | 99,224 | Review record; order_id can recur |
| geolocation | 1,000,163 | ZIP-prefix location observations; ZIP prefix is not unique |
| category_translation | 71 | Portuguese-to-English category mapping |

Orders connect to customers and to items, payments and reviews; items connect to products and sellers. The item, payment and review tables can each contain multiple rows per order. Joining them directly can inflate sales. Geolocation is not needed for the state-level queries.

## Analytical workflow

1. Create a database and import the original CSVs.
2. Validate row counts, key uniqueness, missing values, chronological consistency and unmatched records.
3. Define sales using delivered orders and merchandise prices, excluding freight.
4. Analyze monthly trends, customer behavior, category and seller performance.
5. Relate delivery timing to review scores and examine payment methods.
6. Interpret findings and recommend business actions.

## Business questions and SQL files

| Phase | Questions | SQL |
|---|---|---|
| Data validation | 1-9: Status distribution, missing dates, status-specific missing dates, date consistency, monetary validation, order counts, unmatched customers, unmatched items, statuses of orders without items | [Queries](SQL/01_Data_Validation.sql) |
| Sales | 10-14: Overall KPIs, monthly trend, MoM growth, cumulative sales, state-level sales | [Queries](SQL/02_Sales_Analysis.sql) |
| Customers | 15-17: One-time versus repeat customers, repeat purchase rate, purchase intervals; bonus: monthly cohort retention | [Queries](SQL/03_Customer_Analysis.sql) |
| Products and sellers | 18-21: Category performance, category contribution, top sellers, high late-delivery rates | [Queries](SQL/04_Product_Seller_Analysis.sql) |
| Delivery and payments | 22-25: Overall delivery, state performance, review scores by delivery timing, payment contribution | [Queries](SQL/05_Delivery_Payment_Analysis.sql) |

**SQL concepts:** JOINs, GROUP BY, CASE WHEN, HAVING, COUNT DISTINCT, date functions, CTEs, views, LAG, LEAD, RANK and running totals.

## Key findings

| Metric | Value |
|---|---:|
| Total orders | 99,441 |
| Delivered orders | 96,478 |
| Merchandise sales (delivered) | R$13,221,498.11 |
| Average merchandise order value | R$137.04 |
| Unique delivered-purchase customers | 93,358 |
| Repeat buyers (2,801) | 3.00% |
| Orders with valid dates for delivery metrics | 96,470 |
| Average delivery time | 12.50 days |
| On-time delivery | 93.23% |
| Late delivery | 6.77% |

### Insights and recommendations

- Sales declined 14.22% between May and August 2018. Track order volume and average order value together, and investigate changes in customer spending and category mix.
- Sao Paulo (SP) contributed about 38.33% of merchandise sales. Compare sales concentration with regional delivery reliability before making expansion decisions.
- Only 3.00% of purchasing customers made another delivered purchase within the observed period. Investigate repeat-purchase opportunities and test retention initiatives.
- The top three product categories contributed 25.89% of delivered merchandise sales. Track exposure to major categories and sellers.
- Review scores averaged 4.29/5 for on-time orders and 2.27/5 for late orders. Investigate delivery bottlenecks and improve customer communication.
- Credit cards accounted for 78.46% of delivered-order payment value. Track payment reliability and maintain relevant payment options.

See the [business report](Reports/Business_Analysis_Report.pdf) and [selected aggregate results](Results/README.md).

**Evidence note:** The findings and example CSV results were independently recomputed from the original CSV archive using equivalent business filters. The organized SQL statements have been reviewed but not executed against the author's local MySQL instance in this preparation. Compare your MySQL results with the provided reference outputs.

## How to run

1. Install MySQL 8.0+ and download/extract the nine CSVs from [Olist's Kaggle dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce).
2. For a new database only, run [00_Create_Tables.sql](SQL/00_Create_Tables.sql). If the schema already exists, do not recreate or reimport it.
3. In [00_Import_Data.sql](SQL/00_Import_Data.sql), replace `REPLACE_WITH_CSV_FOLDER` with the absolute CSV directory (forward slashes are convenient on Windows). Enable LOCAL INFILE in both the trusted MySQL server and client if required. Run each import separately on empty tables, and check warnings and row counts.
4. Run [01_Data_Validation.sql](SQL/01_Data_Validation.sql). Stop if counts or keys are incorrect; investigate duplicates or incomplete imports before proceeding.
5. For a clean dataset, consider adding unique keys and appropriate join indexes after confirming uniqueness; see [setup notes](SQL/Setup_Notes.md).
6. Run SQL files 02 through 05 in order, executing individual statements. The two reusable views are created within the relevant files. Compare selected aggregates with the reference CSVs.

## Limitations

This is historical data, not a current business forecast. Merchandise sales exclude freight and are not Olist's own revenue or profit. Returns, costs, marketing spend and complete customer lifetimes are unavailable. Repeat behavior is limited to the observed period; missing cohort activity rows do not represent observed zero values. Seller-associated lateness is measured at order level, not proof of seller fault. Review averages are per review record and the delivery-review relationship is observational. Missing or invalid dates should not be invented. A payment record is not necessarily an entire order.

## Source and attribution

Dataset by Olist via Kaggle. The source data card lists the license as CC BY-NC-SA 4.0; raw data is not included. See [dataset source and terms](Dataset/Dataset_Source.md).
