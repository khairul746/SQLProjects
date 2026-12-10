/* =============================================================================
   02_load_bronze.sql
   Purpose : Load the Bronze layer tables from the raw source CSV files
             (Source -> Bronze). Truncates each table, then bulk-loads it
             via server-side COPY.

   Parameters:
       base_path -- absolute path to the project's `data/` folder AS SEEN
                    BY THE POSTGRES SERVER PROCESS (not necessarily the
                    machine you run psql from). For a local install this
                    is usually the same machine, e.g.
                    '/home/youruser/sql-data-warehouse-project/data'.

   Usage:
       CALL bronze.load_bronze('/home/claude/sql-data-warehouse-project/data');

   Note: COPY (unlike \copy) runs on the server and requires the postgres
   OS user to have read access to the CSV files. If that's inconvenient,
   swap the COPY calls below for the equivalent psql \copy meta-command
   run from a shell script instead -- \copy reads the files client-side.
   ============================================================================= */

CREATE OR REPLACE PROCEDURE bronze.load_bronze(base_path TEXT)
LANGUAGE plpgsql
AS $$
DECLARE
    start_time      TIMESTAMP;
    end_time        TIMESTAMP;
    batch_start     TIMESTAMP;
    batch_end       TIMESTAMP;
BEGIN
    batch_start := clock_timestamp();
    RAISE NOTICE '================================================';
    RAISE NOTICE 'Loading Bronze Layer';
    RAISE NOTICE '================================================';

    BEGIN
        RAISE NOTICE '------------------------------------------------';
        RAISE NOTICE 'Loading CRM Tables';
        RAISE NOTICE '------------------------------------------------';

        start_time := clock_timestamp();
        RAISE NOTICE '>> Truncating Table: bronze.crm_cust_info';
        TRUNCATE TABLE bronze.crm_cust_info;
        RAISE NOTICE '>> Inserting Data Into: bronze.crm_cust_info';
        EXECUTE format(
            'COPY bronze.crm_cust_info FROM %L WITH (FORMAT csv, HEADER true)',
            base_path || '/source_crm/cust_info.csv'
        );
        end_time := clock_timestamp();
        RAISE NOTICE '>> Load Duration: % seconds', ROUND(EXTRACT(EPOCH FROM (end_time - start_time))::numeric, 2);

        start_time := clock_timestamp();
        RAISE NOTICE '>> Truncating Table: bronze.crm_prd_info';
        TRUNCATE TABLE bronze.crm_prd_info;
        RAISE NOTICE '>> Inserting Data Into: bronze.crm_prd_info';
        EXECUTE format(
            'COPY bronze.crm_prd_info FROM %L WITH (FORMAT csv, HEADER true)',
            base_path || '/source_crm/prd_info.csv'
        );
        end_time := clock_timestamp();
        RAISE NOTICE '>> Load Duration: % seconds', ROUND(EXTRACT(EPOCH FROM (end_time - start_time))::numeric, 2);

        start_time := clock_timestamp();
        RAISE NOTICE '>> Truncating Table: bronze.crm_sales_details';
        TRUNCATE TABLE bronze.crm_sales_details;
        RAISE NOTICE '>> Inserting Data Into: bronze.crm_sales_details';
        EXECUTE format(
            'COPY bronze.crm_sales_details FROM %L WITH (FORMAT csv, HEADER true)',
            base_path || '/source_crm/sales_details.csv'
        );
        end_time := clock_timestamp();
        RAISE NOTICE '>> Load Duration: % seconds', ROUND(EXTRACT(EPOCH FROM (end_time - start_time))::numeric, 2);

        RAISE NOTICE '------------------------------------------------';
        RAISE NOTICE 'Loading ERP Tables';
        RAISE NOTICE '------------------------------------------------';

        start_time := clock_timestamp();
        RAISE NOTICE '>> Truncating Table: bronze.erp_loc_a101';
        TRUNCATE TABLE bronze.erp_loc_a101;
        RAISE NOTICE '>> Inserting Data Into: bronze.erp_loc_a101';
        EXECUTE format(
            'COPY bronze.erp_loc_a101 FROM %L WITH (FORMAT csv, HEADER true)',
            base_path || '/source_erp/LOC_A101.csv'
        );
        end_time := clock_timestamp();
        RAISE NOTICE '>> Load Duration: % seconds', ROUND(EXTRACT(EPOCH FROM (end_time - start_time))::numeric, 2);

        start_time := clock_timestamp();
        RAISE NOTICE '>> Truncating Table: bronze.erp_cust_az12';
        TRUNCATE TABLE bronze.erp_cust_az12;
        RAISE NOTICE '>> Inserting Data Into: bronze.erp_cust_az12';
        EXECUTE format(
            'COPY bronze.erp_cust_az12 FROM %L WITH (FORMAT csv, HEADER true)',
            base_path || '/source_erp/CUST_AZ12.csv'
        );
        end_time := clock_timestamp();
        RAISE NOTICE '>> Load Duration: % seconds', ROUND(EXTRACT(EPOCH FROM (end_time - start_time))::numeric, 2);

        start_time := clock_timestamp();
        RAISE NOTICE '>> Truncating Table: bronze.erp_px_cat_g1v2';
        TRUNCATE TABLE bronze.erp_px_cat_g1v2;
        RAISE NOTICE '>> Inserting Data Into: bronze.erp_px_cat_g1v2';
        EXECUTE format(
            'COPY bronze.erp_px_cat_g1v2 FROM %L WITH (FORMAT csv, HEADER true)',
            base_path || '/source_erp/PX_CAT_G1V2.csv'
        );
        end_time := clock_timestamp();
        RAISE NOTICE '>> Load Duration: % seconds', ROUND(EXTRACT(EPOCH FROM (end_time - start_time))::numeric, 2);

        batch_end := clock_timestamp();
        RAISE NOTICE '==========================================';
        RAISE NOTICE 'Loading Bronze Layer is Completed';
        RAISE NOTICE '   - Total Load Duration: % seconds', ROUND(EXTRACT(EPOCH FROM (batch_end - batch_start))::numeric, 2);
        RAISE NOTICE '==========================================';

    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE '==========================================';
        RAISE NOTICE 'ERROR OCCURRED DURING LOADING BRONZE LAYER';
        RAISE NOTICE 'Error Message: %', SQLERRM;
        RAISE NOTICE 'Error State: %', SQLSTATE;
        RAISE NOTICE '==========================================';
    END;
END;
$$;
