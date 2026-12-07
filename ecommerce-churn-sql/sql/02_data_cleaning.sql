/* =========================================================================
   02_data_cleaning.sql
   Purpose : Handle missing values, standardize categories, and build a
             clean analysis-ready view on top of the raw staging table.
   ========================================================================= */

-- 1) Quick null audit
WITH null_counts AS (
	SELECT
		COUNT(*) FILTER (WHERE churn IS NULL) AS churn,
		COUNT(*) FILTER (WHERE tenure IS NULL) AS tenure,
		COUNT(*) FILTER (WHERE preferred_login_device IS NULL) AS preferred_login_device,
		COUNT(*) FILTER (WHERE city_tier IS NULL) AS city_tier,
		COUNT(*) FILTER (WHERE warehouse_to_home IS NULL) AS warehouse_to_home,
		COUNT(*) FILTER (WHERE preferred_payment_mode IS NULL) AS preferred_payment_mode,
		COUNT(*) FILTER (WHERE gender IS NULL) AS gender,
		COUNT(*) FILTER (WHERE hour_spend_on_app IS NULL) AS hour_spend_on_app,
		COUNT(*) FILTER (WHERE number_of_device_registered IS NULL) AS number_of_device_registered,
		COUNT(*) FILTER (WHERE prefered_order_cat IS NULL) AS prefered_order_cat,
		COUNT(*) FILTER (WHERE satisfaction_score IS NULL) AS satisfaction_score,
		COUNT(*) FILTER (WHERE marital_status IS NULL) AS marital_status,
		COUNT(*) FILTER (WHERE number_of_address IS NULL) AS number_of_address,
		COUNT(*) FILTER (WHERE complain IS NULL) AS complain,
		COUNT(*) FILTER (WHERE order_amount_hike_from_last_year IS NULL) AS order_amount_hike_from_last_year,
		COUNT(*) FILTER (WHERE coupon_used IS NULL) AS coupon_used,
		COUNT(*) FILTER (WHERE order_count IS NULL) AS order_count,
		COUNT(*) FILTER (WHERE day_since_last_order IS NULL) AS day_since_last_order,
		COUNT(*) FILTER (WHERE cashback_amount IS NULL) AS cashback_amount
	FROM customer_churn_raw
)

SELECT 
	'Churn' AS column_name, churn AS null_count 
FROM null_counts
UNION ALL
SELECT 
	'Tenure' AS column_name, tenure AS null_count
FROM null_counts
UNION ALL
SELECT 
	'Preferred Login Device' AS column_name, preferred_login_device AS null_count
FROM null_counts
UNION ALL
SELECT 
	'City Tier' AS column_name, city_tier AS null_count
FROM null_counts
UNION ALL
SELECT 
	'Warehouse to Home, km' AS column_name, warehouse_to_home AS null_count  
FROM null_counts
UNION ALL
SELECT 
	'Preferred Payment Mode' AS column_name, preferred_payment_mode AS null_count 
FROM null_counts
UNION ALL
SELECT 
	'Gender' AS column_name, gender AS null_count
FROM null_counts
UNION ALL
SELECT 
	'Hour Spend on App' AS column_name, hour_spend_on_app AS null_count  
FROM null_counts
UNION ALL
SELECT 
	'Number of Device Registered' AS column_name, number_of_device_registered AS null_count
FROM null_counts
UNION ALL
SELECT 
	'Preferred Order Category' AS column_name, prefered_order_cat AS null_count
FROM null_counts
UNION ALL
SELECT 
	'Satisfaction Score' AS column_name, satisfaction_score AS null_count
FROM null_counts
UNION ALL
SELECT 
	'Marital Status' AS column_name, marital_status AS null_count
FROM null_counts
UNION ALL
SELECT 
	'Number of Address' AS column_name, number_of_address AS null_count
FROM null_counts
UNION ALL
SELECT 
	'Complain' AS column_name, complain AS null_count
FROM null_counts
UNION ALL
SELECT 
	'Order Amount Hike from Last Year' AS column_name, order_amount_hike_from_last_year AS null_count
FROM null_counts
UNION ALL
SELECT 
	'Coupon Used' AS column_name, coupon_used AS null_count
FROM null_counts
UNION ALL
SELECT
	'Order Count' AS column_name, order_count AS null_count
FROM null_counts
UNION ALL
SELECT 
	'Day Since Last Order' AS column_name, day_since_last_order AS null_count
FROM null_counts
UNION ALL
SELECT 
	'Cashback Amount' AS column_name, cashback_amount AS null_count
FROM null_counts;

-- 2) Standardize inconsistent category labels found in the raw data
--    (the raw source mixes synonyms for the same category, e.g.
--     'Phone' vs 'Mobile Phone', 'CC' vs 'Credit Card', 'COD' vs 'Cash on Delivery')
--    and impute missing numeric fields with the column median (computed
--    once in a CTE, then cross-joined -- PERCENTILE_CONT cannot be used
--    as a window function in PostgreSQL).
-- Categorical columns checking
SELECT DISTINCT preferred_login_device FROM customer_churn_raw;
SELECT DISTINCT city_tier FROM customer_churn_raw;
SELECT DISTINCT preferred_payment_mode FROM customer_churn_raw;
SELECT DISTINCT prefered_order_cat FROM customer_churn_raw;

CREATE TABLE IF NOT EXISTS customer_churn_clean AS
WITH medians AS (
    SELECT
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY tenure) AS med_tenure,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY warehouse_to_home) AS med_warehouse_to_home,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY hour_spend_on_app) AS med_hour_spend_on_app,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY order_amount_hike_from_last_year) AS med_order_amount_hike,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY coupon_used) AS med_coupon_used,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY order_count) AS med_order_count,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY day_since_last_order) AS med_day_since_last_order
    FROM customer_churn_raw
)
SELECT
    r.customer_id,
    r.churn,
    COALESCE(r.tenure, m.med_tenure) AS tenure,
    CASE r.preferred_login_device
        WHEN 'Mobile Phone' THEN 'Phone'
        ELSE r.preferred_login_device
    END AS preferred_login_device,
    r.city_tier,
    COALESCE(r.warehouse_to_home, m.med_warehouse_to_home) AS warehouse_to_home,
    CASE r.preferred_payment_mode
        WHEN 'CC' THEN 'Credit Card'
        WHEN 'COD' THEN 'Cash on Delivery'
        ELSE r.preferred_payment_mode
    END AS preferred_payment_mode,
    r.gender,
    COALESCE(r.hour_spend_on_app, m.med_hour_spend_on_app) AS hour_spend_on_app,
    r.number_of_device_registered,
    CASE r.prefered_order_cat
        WHEN 'Mobile' THEN 'Mobile Phone'
        ELSE r.prefered_order_cat
    END AS prefered_order_cat,
    r.satisfaction_score,
    r.marital_status,
    r.number_of_address,
    r.complain,
    COALESCE(r.order_amount_hike_from_last_year, m.med_order_amount_hike) AS order_amount_hike_from_last_year,
    COALESCE(r.coupon_used, m.med_coupon_used) AS coupon_used,
    COALESCE(r.order_count, m.med_order_count) AS order_count,
    COALESCE(r.day_since_last_order, m.med_day_since_last_order) AS day_since_last_order,
    r.cashback_amount,
    CASE
        WHEN COALESCE(r.tenure, m.med_tenure) <= 3  THEN '0-3 months (new)'
        WHEN COALESCE(r.tenure, m.med_tenure) <= 12 THEN '4-12 months'
        WHEN COALESCE(r.tenure, m.med_tenure) <= 24 THEN '13-24 months'
        ELSE '25+ months'
    END AS tenure_bucket
FROM customer_churn_raw r
CROSS JOIN medians m;

-- 3) Duplicate check on the natural key (should return 0 rows)
SELECT customer_id, COUNT(*)
FROM customer_churn_raw
GROUP BY customer_id
HAVING COUNT(*) > 1;
