/* =========================================================================
   01_schema_and_load.sql
   Project : E-Commerce Customer Churn Analysis
   Purpose : Create the raw staging table and load the source CSV.
   Engine  : PostgreSQL 13+
   ========================================================================= */

CREATE TABLE IF NOT EXISTS customer_churn_raw (
    customer_id                    INTEGER PRIMARY KEY,
    churn                           SMALLINT,               -- 1 = churned, 0 = retained
    tenure                          NUMERIC,                -- months as a customer
    preferred_login_device          VARCHAR(30),
    city_tier                       SMALLINT,               -- 1 = tier 1 city ... 3 = tier 3 city
    warehouse_to_home               NUMERIC,                -- distance, km
    preferred_payment_mode          VARCHAR(30),
    gender                          VARCHAR(10),
    hour_spend_on_app               NUMERIC,
    number_of_device_registered     SMALLINT,
    prefered_order_cat              VARCHAR(30),
    satisfaction_score              SMALLINT,               -- 1 (low) - 5 (high)
    marital_status                  VARCHAR(20),
    number_of_address                SMALLINT,
    complain                        SMALLINT,               -- 1 = complaint raised in last month
    order_amount_hike_from_last_year NUMERIC,               -- % increase in order value YoY
    coupon_used                     NUMERIC,
    order_count                     NUMERIC,
    day_since_last_order            NUMERIC,
    cashback_amount                 NUMERIC
);

-- Load the raw CSV (run psql from the project root, or adjust the path below)
\COPY customer_churn_raw FROM 'data/raw/ecommerce_churn.csv' WITH (FORMAT csv, HEADER true);

-- Sanity check
SELECT COUNT(*) AS rows_loaded FROM customer_churn_raw;
