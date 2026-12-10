/* =============================================================================
   quality_checks_silver.sql
   Purpose : Data quality checks for the Silver layer -- null/duplicate
             primary keys, unwanted whitespace, category consistency,
             invalid date ranges, and cross-field consistency.
   Usage   : Run after CALL silver.load_silver(). Every query below is
             expected to return ZERO rows unless noted otherwise.
   ============================================================================= */

-- ====================================================================
-- silver.crm_cust_info
-- ====================================================================
-- Null or duplicate primary key -- expect no rows
SELECT cst_id, COUNT(*)
FROM silver.crm_cust_info
GROUP BY cst_id
HAVING COUNT(*) > 1 OR cst_id IS NULL;

-- Unwanted leading/trailing spaces -- expect no rows
SELECT cst_key FROM silver.crm_cust_info WHERE cst_key != TRIM(cst_key);

-- Category consistency check (eyeball the distinct values -- not a pass/fail)
SELECT DISTINCT cst_marital_status FROM silver.crm_cust_info;

-- ====================================================================
-- silver.crm_prd_info
-- ====================================================================
-- Null or duplicate primary key -- expect no rows
SELECT prd_id, COUNT(*)
FROM silver.crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) > 1 OR prd_id IS NULL;

-- Unwanted spaces -- expect no rows
SELECT prd_nm FROM silver.crm_prd_info WHERE prd_nm != TRIM(prd_nm);

-- Null or negative cost -- expect no rows
SELECT prd_cost FROM silver.crm_prd_info WHERE prd_cost < 0 OR prd_cost IS NULL;

-- Category consistency check
SELECT DISTINCT prd_line FROM silver.crm_prd_info;

-- Invalid date order (start after end) -- expect no rows
SELECT * FROM silver.crm_prd_info WHERE prd_end_dt < prd_start_dt;

-- ====================================================================
-- silver.crm_sales_details
-- ====================================================================
-- Invalid dates in the raw bronze source (sanity check on the conversion
-- logic in 02_load_silver.sql) -- expect no unexpected values
SELECT NULLIF(sls_due_dt, 0) AS sls_due_dt
FROM bronze.crm_sales_details
WHERE sls_due_dt <= 0
   OR LENGTH(sls_due_dt::text) != 8
   OR sls_due_dt > 20500101
   OR sls_due_dt < 19000101;

-- Order date later than ship/due date -- expect no rows
SELECT * FROM silver.crm_sales_details
WHERE sls_order_dt > sls_ship_dt OR sls_order_dt > sls_due_dt;

-- sales != quantity * price, or any of the three negative/null -- expect no rows
SELECT DISTINCT sls_sales, sls_quantity, sls_price
FROM silver.crm_sales_details
WHERE sls_sales != sls_quantity * sls_price
   OR sls_sales IS NULL OR sls_quantity IS NULL OR sls_price IS NULL
   OR sls_sales <= 0 OR sls_quantity <= 0 OR sls_price <= 0
ORDER BY sls_sales, sls_quantity, sls_price;

-- ====================================================================
-- silver.erp_cust_az12
-- ====================================================================
-- Birthdates outside a sane range (too old or in the future)
SELECT DISTINCT bdate
FROM silver.erp_cust_az12
WHERE bdate < '1924-01-01' OR bdate > CURRENT_DATE;

-- Category consistency check
SELECT DISTINCT gen FROM silver.erp_cust_az12;

-- ====================================================================
-- silver.erp_loc_a101
-- ====================================================================
-- Category consistency check
SELECT DISTINCT cntry FROM silver.erp_loc_a101 ORDER BY cntry;

-- ====================================================================
-- silver.erp_px_cat_g1v2
-- ====================================================================
-- Unwanted spaces -- expect no rows
SELECT * FROM silver.erp_px_cat_g1v2
WHERE cat != TRIM(cat) OR subcat != TRIM(subcat) OR maintenance != TRIM(maintenance);

-- Category consistency check
SELECT DISTINCT maintenance FROM silver.erp_px_cat_g1v2;
