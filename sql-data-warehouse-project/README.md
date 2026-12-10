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
│   └── gold_layer_analytics.ipynb  # sales trend, top products, segments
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

Run from `notebooks/gold_layer_analytics.ipynb`, querying the Gold views directly:

![Top products](images/02_top_products.png)

- **Revenue is heavily concentrated in Bikes** (~$28.3M) vs. Accessories
  (~$0.7M) and Clothing (~$0.34M) -- the warehouse's star schema makes this
  a one-join query instead of a multi-table mess.
- **The United States is the largest customer base** (7,482 customers),
  more than double the next-largest market (Australia, 3,591).
- Quartile-based customer segmentation (`pd.qcut` on total spend) shows a
  clear gap between high-value and low-value customers -- a ready-made
  input for a loyalty or re-engagement campaign.

![Revenue by category](images/03_revenue_by_category.png)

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
