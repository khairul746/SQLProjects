/* =========================================================================
   03_exploratory_analysis.sql
   Purpose : Baseline metrics and univariate churn breakdowns.
   Run against the `customer_churn_clean` view created in step 02.
   ========================================================================= */

-- 1) Overall churn rate
SELECT
    COUNT(*) AS total_customers,
    SUM(churn) AS churned_customers,
    ROUND(100.0 * SUM(churn) / COUNT(*), 2) AS churn_rate_pct
FROM customer_churn_clean;

-- 2) Churn rate by tenure bucket (is churn concentrated in new customers?)
SELECT
    tenure_bucket,
    COUNT(*) AS customers,
    SUM(churn) AS churned,
    ROUND(100.0 * SUM(churn) / COUNT(*), 2) AS churn_rate_pct
FROM customer_churn_clean
GROUP BY tenure_bucket
ORDER BY churn_rate_pct DESC;

-- 3) Average behavioural metrics: churned vs retained customers
SELECT
    CASE churn WHEN 1 THEN 'Churned' ELSE 'Retained' END AS segment,
    ROUND(AVG(tenure)::numeric, 1) AS avg_tenure_months,
    ROUND(AVG(hour_spend_on_app)::numeric, 1) AS avg_hours_on_app,
    ROUND(AVG(order_count)::numeric, 1) AS avg_order_count,
    ROUND(AVG(day_since_last_order)::numeric, 1)AS avg_days_since_last_order,
    ROUND(AVG(coupon_used)::numeric, 1) AS avg_coupons_used,
    ROUND(AVG(cashback_amount)::numeric, 0) AS avg_cashback_amount,
    ROUND(AVG(satisfaction_score)::numeric, 2) AS avg_satisfaction_score,
	ROUND(AVG(number_of_device_registered)::numeric, 1) AS avg_number_of_device_registered,
	ROUND(AVG(order_amount_hike_from_last_year)::numeric, 1) AS avg_order_amount_hike_from_last_year,
	ROUND(AVG(warehouse_to_home)::numeric, 2) AS avg_warehouse_to_home
FROM customer_churn_clean
GROUP BY churn;

-- 4) Churn rate by preferred order category
SELECT
    prefered_order_cat,
    COUNT(*) AS customers,
    ROUND(100.0 * SUM(churn) / COUNT(*), 2) AS churn_rate_pct
FROM customer_churn_clean
GROUP BY prefered_order_cat
ORDER BY churn_rate_pct DESC;

-- 5) Churn rate by preferred payment mode
SELECT
    preferred_payment_mode,
    COUNT(*) AS customers,
    ROUND(100.0 * SUM(churn) / COUNT(*), 2) AS churn_rate_pct
FROM customer_churn_clean
GROUP BY preferred_payment_mode
ORDER BY churn_rate_pct DESC;

-- 6) Churn rate by login device
SELECT
    preferred_login_device,
    COUNT(*) AS customers,
    ROUND(100.0 * SUM(churn) / COUNT(*), 2) AS churn_rate_pct
FROM customer_churn_clean
GROUP BY preferred_login_device
ORDER BY churn_rate_pct DESC;

-- 7) Churn rate by city tier
SELECT
    city_tier,
    COUNT(*) AS customers,
    ROUND(100.0 * SUM(churn) / COUNT(*), 2) AS churn_rate_pct
FROM customer_churn_clean
GROUP BY city_tier
ORDER BY city_tier;

-- 8) Churn rate by proximity to warehouse
WITH warehouse_proximity AS (
    SELECT
        CASE 
            WHEN warehouse_to_home < 5 THEN 'Very Close (<5 km)'
            WHEN warehouse_to_home >= 5 AND warehouse_to_home < 10 THEN 'Close (5-10 km)'
            WHEN warehouse_to_home >= 10 AND warehouse_to_home < 20 THEN 'Moderate (10-20 km)'
            ELSE 'Far (>20 km)'
        END AS proximity_bucket,
        churn
    FROM customer_churn_clean
)
SELECT
    proximity_bucket,
    COUNT(*) AS customers,
    ROUND(100.0 * SUM(churn) / COUNT(*), 2) AS churn_rate_pct
FROM warehouse_proximity
GROUP BY proximity_bucket
ORDER BY churn_rate_pct DESC;

-- 8) Churn rate by marital status and gender
SELECT
    marital_status,
    gender,
    COUNT(*) AS customers,
    ROUND(100.0 * SUM(churn) / COUNT(*), 2) AS churn_rate_pct
FROM customer_churn_clean
GROUP BY marital_status, gender
ORDER BY churn_rate_pct DESC;

-- 8) Churn rate by satisfaction score
SELECT
    satisfaction_score,
    COUNT(*) AS customers,
    ROUND(100.0 * SUM(churn) / COUNT(*), 2) AS churn_rate_pct
FROM customer_churn_clean
GROUP BY satisfaction_score
ORDER BY satisfaction_score;

-- 10) Impact of complaints on churn
SELECT
    CASE complain 
		WHEN 1 THEN 'Complained' 
		ELSE 'No complaint' 
	END AS complaint_status,
    COUNT(*) AS customers,
    ROUND(100.0 * SUM(churn) / COUNT(*), 2) AS churn_rate_pct
FROM customer_churn_clean
GROUP BY complain
ORDER BY churn_rate_pct DESC;