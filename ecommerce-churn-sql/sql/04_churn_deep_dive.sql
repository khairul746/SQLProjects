/* =========================================================================
   04_churn_deep_dive.sql
   Purpose : Multi-factor churn drivers, revenue-at-risk, and a simple
             rule-based risk score, using CTEs and window functions.
   ========================================================================= */

-- 1) Compounded risk: complaint + low satisfaction + short tenure together
WITH flagged AS (
    SELECT
        customer_id,
        churn,
        (complain = 1)                       AS has_complaint,
        (satisfaction_score <= 2)            AS low_satisfaction,
        (tenure <= 3)                        AS new_customer,
        (day_since_last_order >= 10)         AS inactive_recently
    FROM customer_churn_clean
)
SELECT
    has_complaint,
    low_satisfaction,
    new_customer,
    inactive_recently,
    COUNT(*)                                AS customers,
    SUM(churn::int)                         AS churned,
    ROUND(100.0 * SUM(churn::int) / COUNT(*), 2) AS churn_rate_pct
FROM flagged
GROUP BY has_complaint, low_satisfaction, new_customer, inactive_recently
ORDER BY churn_rate_pct DESC
LIMIT 15;

-- 2) Revenue at risk: estimate using cashback_amount as a spend proxy
--    (the dataset has no direct revenue field, so cashback_amount — the
--     reward paid out on orders — is used as a rough proxy for order value)
SELECT
    ROUND(SUM(cashback_amount) FILTER (WHERE churn = 1), 0)  AS cashback_tied_to_churned_customers,
    ROUND(SUM(cashback_amount), 0)                           AS cashback_total,
    ROUND(100.0 * SUM(cashback_amount) FILTER (WHERE churn = 1) / SUM(cashback_amount), 2)
        AS pct_of_cashback_value_at_risk
FROM customer_churn_clean;

-- 3) Rank order categories by churn rate AND customer volume together,
--    to separate "small but risky" segments from "large and risky" ones
SELECT
    prefered_order_cat,
    customers,
    churn_rate_pct,
    RANK() OVER (ORDER BY churn_rate_pct DESC) AS churn_rate_rank,
    RANK() OVER (ORDER BY customers DESC)      AS volume_rank
FROM (
    SELECT
        prefered_order_cat,
        COUNT(*) AS customers,
        ROUND(100.0 * SUM(churn) / COUNT(*), 2) AS churn_rate_pct
    FROM customer_churn_clean
    GROUP BY prefered_order_cat
) t
ORDER BY churn_rate_rank;

-- 4) Simple additive risk score (0-5) built from the strongest churn signals
--    found in step 03/04.1, then bucketed into risk tiers.
WITH scored AS (
    SELECT
        customer_id,
        churn,
        (complain = 1)::int                          AS pt_complaint,
        (satisfaction_score <= 2)::int                AS pt_low_satisfaction,
        (tenure <= 3)::int                             AS pt_new_customer,
        (day_since_last_order >= 10)::int              AS pt_inactive,
        (number_of_device_registered >= 4)::int        AS pt_multi_device
    FROM customer_churn_clean
),
risk AS (
    SELECT
        *,
        (pt_complaint + pt_low_satisfaction + pt_new_customer
            + pt_inactive + pt_multi_device) AS risk_score
    FROM scored
)
SELECT
    risk_score,
    COUNT(*)                                   AS customers,
    SUM(churn)                                 AS churned,
    ROUND(100.0 * SUM(churn) / COUNT(*), 2)    AS churn_rate_pct
FROM risk
GROUP BY risk_score
ORDER BY risk_score;

-- 5) Top 20 highest-risk, currently-active (non-churned) customers
--    — this is the actionable "retention target list" for the business
WITH scored AS (
    SELECT
        customer_id,
        churn,
        tenure,
        satisfaction_score,
        complain,
        day_since_last_order,
        cashback_amount,
        (complain = 1)::int                     AS pt_complaint,
        (satisfaction_score <= 2)::int           AS pt_low_satisfaction,
        (tenure <= 3)::int                        AS pt_new_customer,
        (day_since_last_order >= 10)::int         AS pt_inactive,
        (number_of_device_registered >= 4)::int   AS pt_multi_device
    FROM customer_churn_clean
)
SELECT
    customer_id,
    tenure,
    satisfaction_score,
    complain,
    day_since_last_order,
    cashback_amount,
    (pt_complaint + pt_low_satisfaction + pt_new_customer + pt_inactive + pt_multi_device) AS risk_score
FROM scored
WHERE churn = 0
ORDER BY risk_score DESC, cashback_amount DESC
LIMIT 20;

-- =========================================================================
-- Queries 6-9 below were contributed during manual review of the risk
-- segments above. They dig into two open questions: (a) does early-tenure
-- churn still happen WITHOUT a complaint, and (b) does satisfaction_score
-- actually explain the churn gap between categories/tenure groups, or is
-- it flat while churn swings wildly (i.e. a weak segmentation variable
-- despite having a real univariate effect -- see query 9).
-- =========================================================================

-- 6) Complaint vs no-complaint churn rate, split by tenure bucket.
--    Confirms the "leaky bucket" isn't just about complaints: even
--    customers who never complained still churn heavily in month 0-3.
SELECT
    tenure_bucket,
    COUNT(*) FILTER (WHERE complain = 1)                       AS complain_customers,
    ROUND(100.0 * COUNT(*) FILTER (WHERE complain = 1 AND churn = 1)
        / NULLIF(COUNT(*) FILTER (WHERE complain = 1), 0), 2)  AS complain_churn_pct,
    COUNT(*) FILTER (WHERE complain = 0)                       AS no_complain_customers,
    ROUND(100.0 * COUNT(*) FILTER (WHERE complain = 0 AND churn = 1)
        / NULLIF(COUNT(*) FILTER (WHERE complain = 0), 0), 2)  AS no_complain_churn_pct
FROM customer_churn_clean
GROUP BY tenure_bucket
ORDER BY MIN(CASE tenure_bucket
    WHEN '0-3 months (new)' THEN 1
    WHEN '4-12 months'      THEN 2
    WHEN '13-24 months'     THEN 3
    ELSE 4
END);

-- 7) Churn rate by product category x tenure bucket.
--    Shows the "Mobile Phone has the highest churn" finding needs a
--    caveat: WITHIN the 0-3 month segment, Fashion and Grocery churn
--    even higher than Mobile Phone -- Mobile Phone's overall lead comes
--    from its large volume of new customers, not a uniquely bad rate
--    at every tenure stage.
SELECT
    prefered_order_cat,
    tenure_bucket,
    COUNT(*)                                       AS customers,
    SUM(churn)                                     AS churned,
    ROUND(100.0 * SUM(churn) / NULLIF(COUNT(*), 0), 2) AS churn_rate_pct
FROM customer_churn_clean
GROUP BY prefered_order_cat, tenure_bucket
ORDER BY prefered_order_cat, churn_rate_pct DESC;

-- 8) Same cross-tab as (7), with average satisfaction_score alongside
--    churn rate -- set up to directly compare the two columns.
SELECT
    prefered_order_cat,
    tenure_bucket,
    COUNT(*)                                        AS customers,
    ROUND(AVG(satisfaction_score)::numeric, 2)      AS avg_satisfaction_score,
    ROUND(100.0 * SUM(churn) / NULLIF(COUNT(*), 0), 2) AS churn_rate_pct
FROM customer_churn_clean
GROUP BY prefered_order_cat, tenure_bucket
ORDER BY prefered_order_cat, MIN(CASE tenure_bucket
    WHEN '0-3 months (new)' THEN 1
    WHEN '4-12 months'      THEN 2
    WHEN '13-24 months'     THEN 3
    ELSE 4
END);

-- 9) Satisfaction score profile: churn rate alongside tenure, order
--    count, cashback, and complaint rate for each score.
--    Read together with query 8: satisfaction_score DOES separate churn
--    on its own (11.51% at score 1 vs 23.83% at score 5), but query 8
--    shows it stays roughly flat across category/tenure groups whose
--    churn rate swings from ~3% to ~55% -- so it is a real but WEAK
--    segmentation variable once tenure and category are already known.
SELECT
    satisfaction_score,
    COUNT(*)                                            AS customers,
    SUM(churn)                                          AS churned,
    ROUND(100.0 * SUM(churn) / NULLIF(COUNT(*), 0), 2)  AS churn_rate_pct,
    ROUND(AVG(tenure)::numeric, 2)                      AS avg_tenure,
    ROUND(AVG(order_count)::numeric, 2)                 AS avg_order_count,
    ROUND(AVG(cashback_amount)::numeric, 2)             AS avg_cashback,
    ROUND(100.0 * AVG(complain::numeric), 2)            AS complain_rate_pct
FROM customer_churn_clean
GROUP BY satisfaction_score
ORDER BY satisfaction_score;
