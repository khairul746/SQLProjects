# 🏭 SQL Data Warehouse Project

A modern data warehouse built with **PostgreSQL**, following the **Medallion
Architecture** (Bronze → Silver → Gold). It consolidates sales data from two
mock source systems (CRM and ERP) into a clean, query-ready **star schema**,
then layers **Python (pandas, matplotlib, seaborn)** analytics on top to turn
the warehouse into actual business insight.

![Data architecture](images/data_architecture.png)

## 📁 Project Structure

```
sql-data-warehouse-project/
├── README.md
├── requirements.txt
├── data/
│   ├── source_crm/                 # cust_info, prd_info, sales_details
│   └── source_erp/                 # CUST_AZ12, LOC_A101, PX_CAT_G1V2
├── sql/
│   ├── 00_init_database.sql        # creates DB + bronze/silver/gold schemas
│   ├── bronze/
│   │   ├── 01_ddl_bronze.sql       # raw staging tables (as-is from source)
│   │   └── 02_load_bronze.sql      # bronze.load_bronze(base_path) procedure
│   ├── silver/
│   │   ├── 01_ddl_silver.sql       # cleaned/typed tables
│   │   └── 02_load_silver.sql      # silver.load_silver() -- all cleaning logic
│   └── gold/
│       └── 01_ddl_gold.sql         # star schema views (dim + fact)
├── tests/
│   ├── quality_checks_silver.sql
│   └── quality_checks_gold.sql
├── docs/
│   ├── data_catalog.md             # gold layer column reference
│   └── naming_conventions.md
├── notebooks/
│   └── gold_layer_analytics.ipynb  # dimensions check, trend/YoY analysis,
│                                   # proportional analysis, customer segmentation
└── images/                         # architecture diagram + chart exports
```

## 🏗️ Data Architecture: Medallion (Bronze → Silver → Gold)

1. **Bronze** -- raw data loaded as-is from CRM/ERP CSVs, no transformation.
   This is the auditable "source of truth" copy.
2. **Silver** -- cleaned, standardized, deduplicated, and type-corrected.
   This is where all data-quality logic lives (see `sql/silver/02_load_silver.sql`).
3. **Gold** -- business-ready **star schema** (`dim_customers`, `dim_products`,
   `fact_sales`), implemented as views over Silver. This is what you'd
   actually connect a BI tool or notebook to.

## 🗂️ Source Data

| Source | Tables | Rows |
|---|---|---|
| CRM | `cust_info`, `prd_info`, `sales_details` | 18,494 / 398 / 60,398 |
| ERP | `CUST_AZ12`, `LOC_A101`, `PX_CAT_G1V2` | 18,484 / 18,485 / 37 |

Mock AdventureWorks-style retail data: customers, bikes/accessories/clothing
products, and sales order lines.

## 🛠️ How to Reproduce

```bash
# 1. Create the database and schemas (run from the `postgres` DB, not the target one)
psql -U postgres -d postgres -f sql/00_init_database.sql

# 2. Bronze: create tables, then load from the CSVs
psql -U postgres -d data_warehouse -f sql/bronze/01_ddl_bronze.sql
psql -U postgres -d data_warehouse -f sql/bronze/02_load_bronze.sql   # defines the procedure
psql -U postgres -d data_warehouse -c "CALL bronze.load_bronze('/absolute/path/to/this/project/data');"

# 3. Silver: create tables, then run the cleaning/transform ETL
psql -U postgres -d data_warehouse -f sql/silver/01_ddl_silver.sql
psql -U postgres -d data_warehouse -f sql/silver/02_load_silver.sql   # defines the procedure
psql -U postgres -d data_warehouse -c "CALL silver.load_silver();"

# 4. Gold: create the star schema views
psql -U postgres -d data_warehouse -f sql/gold/01_ddl_gold.sql

# 5. Run the quality checks (every query should return 0 rows)
psql -U postgres -d data_warehouse -f tests/quality_checks_silver.sql
psql -U postgres -d data_warehouse -f tests/quality_checks_gold.sql

# 6. (Optional) regenerate the analytics charts
pip install -r requirements.txt
jupyter nbconvert --to notebook --execute --inplace notebooks/gold_layer_analytics.ipynb
```

> **Note on step 2:** `bronze.load_bronze()` uses server-side `COPY`, so the
> PostgreSQL server process needs read access to the `data/` folder's
> *absolute* path. If you're running the server and client on different
> machines, swap those `COPY` calls for psql's client-side `\copy` instead.

## 🧹 Key Data Cleaning Decisions (Bronze → Silver)

| Issue found in source | Fix applied |
|---|---|
| Duplicate customer records (same `cst_id`, multiple rows) | Kept only the most recent row per customer via `ROW_NUMBER() OVER (PARTITION BY cst_id ORDER BY cst_create_date DESC)` |
| Marital status / gender stored as single-letter codes (`S`, `M`, `F`) | Standardized to readable values (`Single`, `Married`, `Female`, ...), unknowns mapped to `'n/a'` |
| Product keys embed a category code (`CO-RF-FR-R92B-58`) | Split into `cat_id` + the real `prd_key` so products can join to the ERP category table |
| Product validity periods had no explicit end date | Derived `prd_end_dt` as one day before the next version's start date, using `LEAD()` |
| Sales dates stored as raw `YYYYMMDD` integers, some invalid (`0`, wrong length) | Converted to real `DATE`s, invalid values set to `NULL` |
| `sales_amount` sometimes missing or inconsistent with `quantity × price` | Recalculated from `quantity × ABS(price)` whenever the stored value didn't add up |
| ERP customer IDs carried a stray `'NAS'` prefix; location IDs carried hyphens | Stripped so both sources join cleanly to the CRM customer key |
| Country codes inconsistent (`DE`, `US`, `USA`, blank) | Standardized to full country names, blanks mapped to `'n/a'` |

## ⭐ Gold Layer: Star Schema

| View | Role | Grain |
|---|---|---|
| `gold.dim_customers` | Dimension | One row per customer, enriched with ERP demographics + location |
| `gold.dim_products` | Dimension | One row per *current* product version (historical versions excluded) |
| `gold.fact_sales` | Fact | One row per sales order line |

Full column reference: [`docs/data_catalog.md`](docs/data_catalog.md).
Naming rules: [`docs/naming_conventions.md`](docs/naming_conventions.md).

## 📊 Analytics on Top of the Warehouse

Run from `notebooks/gold_layer_analytics.ipynb`, querying the Gold views directly.
The notebook is organized in five sections:

**1. Dimensions Check** -- sanity-checks the dimension views themselves: 295
current products across 4 categories / 36 subcategories, 18,484 customers
across 7 countries. One gap worth knowing: 7 "Pedal" products
(`category_id = 'CO_PE'`) have no match in the ERP category reference
table, so they come back with a blank `category`/`subcategory` -- harmless
for most queries, but worth a note if a report ever breaks revenue down
*by category*, since these products would silently fall outside every
named category.

**2. Trend Analysis** -- `MIN`/`MAX(order_date)` shows the data spans
2010-12-29 to 2014-01-28, so the annual and monthly trend queries restrict
to the three *complete* calendar years (2011-2013) rather than including
the partial 2010 and 2014 slivers, which would otherwise look like a
"crash" at both ends of the chart for reasons that have nothing to do with
the business.

![Annual trend](images/01_annual_trend_all_metrics.png)

Even restricted to complete years, the growth is real: from 2012 to 2013,
orders grew ~6.5x, unique customers ~5.4x, and quantity sold ~15.5x --
but sales revenue grew only ~2.8x. **Volume growth significantly outpaced
revenue growth**, and the monthly view pins the inflection point to around
January 2013 rather than a gradual ramp-up.

![Monthly trend](images/02_monthly_trend_all_metrics.png)

**3. Performance Analysis** -- a year-over-year breakdown by category
(built with `LAG()` and a per-category average via window functions) shows
2013 was a breakout year across the board: Accessories and Clothing have
no recorded sales before 2012 and grew sharply into 2013, while Bikes dipped
slightly in 2012 before growing well above its own 3-year average in 2013.

**4. Proportional Analysis** -- revenue concentration and geographic spread:

![Top products](images/03_top_products.png)

- **Revenue is heavily concentrated in Bikes** (~$28.3M) vs. Accessories
  (~$0.7M) and Clothing (~$0.34M) -- the warehouse's star schema makes this
  a one-join query instead of a multi-table mess.
- **The United States is the largest customer base** (7,482 customers),
  more than double the next-largest market (Australia, 3,591).

![Revenue by category](images/04_revenue_by_category.png)

**5. Data Segmentation** -- quartile-based customer segmentation (`pd.qcut`
on total spend) shows a stark gap between value tiers: High-value customers
average ~$4,802 spend across ~2.2 orders, vs. ~$26 across ~1 order for
Low-value customers -- roughly a **180x difference** -- a ready-made input
for a loyalty or re-engagement campaign.

## 🧰 Tools Used

- **PostgreSQL 16** -- schemas, DDL, PL/pgSQL load procedures, window functions
- **Python** -- pandas, SQLAlchemy, matplotlib, seaborn
- **Jupyter Notebook** -- analytics layer on top of the Gold views

---
*This project is a PostgreSQL port and extension of
[DataWithBaraa's sql-data-warehouse-project](https://github.com/DataWithBaraa/sql-data-warehouse-project)
(MIT licensed, explicitly designed as a reusable portfolio template). The
original is written for SQL Server; every script here has been rewritten
for PostgreSQL (schemas, `COPY` instead of `BULK INSERT`, PL/pgSQL
procedures instead of T-SQL stored procedures, etc.), and a Python
analytics layer was added on top of the Gold star schema.*