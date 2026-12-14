# Data Catalog -- Gold Layer

The Gold layer is the business-facing representation of the warehouse: a
star schema of one fact table and two dimensions, built as views on top
of Silver. This is what you'd actually query for reporting.

## gold.dim_customers

Customer master data, enriched with demographic and geographic attributes
sourced from both CRM and ERP.

| Column | Type | Description |
|---|---|---|
| `customer_key` | INTEGER | Surrogate key (warehouse-generated, not from any source system) |
| `customer_id` | INTEGER | Natural key from the CRM system |
| `customer_number` | VARCHAR | Alphanumeric customer code (e.g. `AW00011000`) |
| `first_name` | VARCHAR | Customer's first name |
| `last_name` | VARCHAR | Customer's last name |
| `country` | VARCHAR | Country of residence (from ERP location data) |
| `marital_status` | VARCHAR | `Single` / `Married` / `n/a` |
| `gender` | VARCHAR | `Male` / `Female` / `n/a` -- CRM is authoritative, ERP fills gaps |
| `birthdate` | DATE | From ERP demographic data |
| `create_date` | DATE | Date the customer record was created in the CRM |

## gold.dim_products

Current product catalog (historical/discontinued product versions are
excluded -- see `prd_end_dt IS NULL` filter in `sql/gold/01_ddl_gold.sql`).

| Column | Type | Description |
|---|---|---|
| `product_key` | INTEGER | Surrogate key |
| `product_id` | INTEGER | Natural key from the CRM system |
| `product_number` | VARCHAR | Structured alphanumeric product code |
| `product_name` | VARCHAR | Descriptive product name |
| `category_id` | VARCHAR | Links to the ERP category reference table |
| `category` | VARCHAR | High-level category (e.g. Bikes, Components). **Known gap:** 7 "Pedal" products carry `category_id = 'CO_PE'`, which has no match in the ERP reference table, so `category`/`subcategory` come back blank (`NULL`) for these rows |
| `subcategory` | VARCHAR | More specific classification (see gap note above) |
| `maintenance` | VARCHAR | Whether the product requires maintenance (`Yes`/`No`) |
| `cost` | INTEGER | Unit cost |
| `product_line` | VARCHAR | `Mountain` / `Road` / `Other Sales` / `Touring` / `n/a` |
| `start_date` | DATE | Date this product version became active |

## gold.fact_sales

One row per sales order line. Links to both dimensions via their
surrogate keys.

| Column | Type | Description |
|---|---|---|
| `order_number` | VARCHAR | Sales order identifier |
| `product_key` | INTEGER | FK -> `gold.dim_products.product_key` |
| `customer_key` | INTEGER | FK -> `gold.dim_customers.customer_key` |
| `order_date` | DATE | Date the order was placed |
| `shipping_date` | DATE | Date the order shipped |
| `due_date` | DATE | Date the order was due |
| `sales_amount` | INTEGER | Total line revenue (recalculated in Silver if the source value was missing/inconsistent) |
| `quantity` | INTEGER | Units sold |
| `price` | INTEGER | Unit price |

---
See `docs/naming_conventions.md` for the rules these names follow, and
`sql/gold/01_ddl_gold.sql` for the view definitions themselves.