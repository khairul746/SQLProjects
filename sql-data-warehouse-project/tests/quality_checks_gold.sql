/* =============================================================================
   quality_checks_gold.sql
   Purpose : Validate the Gold layer star schema -- surrogate key uniqueness
             in each dimension, and referential integrity between the fact
             table and its dimensions.
   Usage   : Run after sql/gold/01_ddl_gold.sql. Every query below is
             expected to return ZERO rows.
   ============================================================================= */

-- ====================================================================
-- gold.dim_customers: surrogate key must be unique
-- ====================================================================
SELECT customer_key, COUNT(*)
FROM gold.dim_customers
GROUP BY customer_key
HAVING COUNT(*) > 1;

-- ====================================================================
-- gold.dim_products: surrogate key must be unique
-- ====================================================================
SELECT product_key, COUNT(*)
FROM gold.dim_products
GROUP BY product_key
HAVING COUNT(*) > 1;

-- ====================================================================
-- gold.fact_sales: every fact row must join to a valid customer AND
-- a valid product (checks the LEFT JOINs in 01_ddl_gold.sql didn't
-- silently drop matches)
-- ====================================================================
SELECT f.*
FROM gold.fact_sales f
LEFT JOIN gold.dim_customers c ON f.customer_key = c.customer_key
LEFT JOIN gold.dim_products  p ON f.product_key  = p.product_key
WHERE c.customer_key IS NULL OR p.product_key IS NULL;
