/* =========================================================================
   05_business_recommendations.sql
   Purpose : One consolidated summary query that supports the written
             recommendations in README.md. Intended as the "executive
             summary" query a stakeholder could re-run anytime.
   ========================================================================= */

SELECT
    'Overall churn rate'                                   AS metric,
    ROUND(100.0 * SUM(churn) / COUNT(*), 2)::text || '%'   AS value
FROM customer_churn_clean

UNION ALL

SELECT
    'Churn rate, customers with a complaint',
    ROUND(100.0 * SUM(churn) FILTER (WHERE complain = 1) /
          NULLIF(COUNT(*) FILTER (WHERE complain = 1), 0), 2)::text || '%'
FROM customer_churn_clean

UNION ALL

SELECT
    'Churn rate, tenure <= 3 months',
    ROUND(100.0 * SUM(churn) FILTER (WHERE tenure <= 3) /
          NULLIF(COUNT(*) FILTER (WHERE tenure <= 3), 0), 2)::text || '%'
FROM customer_churn_clean

UNION ALL

SELECT
    'Churn rate, satisfaction score <= 2',
    ROUND(100.0 * SUM(churn) FILTER (WHERE satisfaction_score <= 2) /
          NULLIF(COUNT(*) FILTER (WHERE satisfaction_score <= 2), 0), 2)::text || '%'
FROM customer_churn_clean

UNION ALL

SELECT
    'Highest-churn order category',
    prefered_order_cat || ' (' || rate || '%)'
FROM (
    SELECT prefered_order_cat, ROUND(100.0 * SUM(churn) / COUNT(*), 2) AS rate
    FROM customer_churn_clean GROUP BY prefered_order_cat
    ORDER BY rate DESC LIMIT 1
) t

UNION ALL

SELECT
    'Highest-churn payment mode',
    preferred_payment_mode || ' (' || rate || '%)'
FROM (
    SELECT preferred_payment_mode, ROUND(100.0 * SUM(churn) / COUNT(*), 2) AS rate
    FROM customer_churn_clean GROUP BY preferred_payment_mode
    ORDER BY rate DESC LIMIT 1
) t;

/* -------------------------------------------------------------------------
   Business recommendations supported by the analysis above
   (see README.md "Key Insights" and "Recommendations" sections for the
   full narrative write-up):

   1. First 90 days are the danger zone. Build an onboarding retention
      flow (day 7 / day 30 / day 60 touchpoints) for new customers.
   2. Complaints are one of the strongest churn predictors. Route any
      customer with an open complaint to priority support, and follow up
      within 48h of resolution.
   3. Low satisfaction score (<=2) customers churn far above average —
      trigger a win-back offer automatically when a score of 1-2 is logged.
   4. Risk-score segments (see 04_churn_deep_dive.sql, query 5) give a
      ready-made target list for a retention campaign, ranked by both
      churn risk and cashback value at stake.
   ------------------------------------------------------------------------- */
