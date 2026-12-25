
/*
=========================================================
Database: DataWareHouse
Schema: Silver
Procedure: silver.load_silver
Purpose: Clean and load data from Bronze Layer into Silver Layer
=========================================================

This stored procedure performs data cleaning, transformation,
and loading from the Bronze layer into the Silver layer
of the Data Warehouse.

Loading Process:
1. Load CRM datasets into their respective Silver tables.
2. Load ERP datasets into their respective Silver tables.
3. Apply data cleaning and standardization.
4. Remove duplicate customer records.
5. Track the execution duration of each dataset.
6. Calculate the total execution time.
7. Handle errors using TRY...CATCH.

For each dataset:
- TRUNCATE TABLE removes existing records.
- INSERT INTO loads cleaned and transformed data.
- GETDATE() captures the start and end times.
- DATEDIFF() calculates the loading duration.

ERROR HANDLING:
- TRY block executes the data loading process.
- CATCH block captures and displays any error message.
- TRANSACTION ensures that all changes are rolled back
  if any loading operation fails.

=========================================================
*/

CREATE OR ALTER PROCEDURE silver.load_silver AS
BEGIN
    BEGIN TRY

        -- Declare variables for tracking execution time
        DECLARE @StartTime DATETIME;
        DECLARE @EndTime DATETIME;
        DECLARE @BatchStartTime DATETIME;
        DECLARE @BatchEndTime DATETIME;

        PRINT '============================================';
        PRINT '       STARTING SILVER DATA LOADING';
        PRINT '============================================';

        -- Capture the overall loading start time
        SET @StartTime = GETDATE();

        -- Begin transaction for the entire Silver loading process
        BEGIN TRANSACTION;


        -- =========================================
        -- LOAD CRM DATASETS
        -- =========================================

        PRINT '--------------------------------------------';
        PRINT 'Loading CRM datasets...';
        PRINT '--------------------------------------------';


        -- -----------------------------------------
        -- Load CRM Customer Information
        -- Target: silver.crm_cust_info
        -- Source: bronze.crm_cust_info
        -- -----------------------------------------

        SET @BatchStartTime = GETDATE();

        PRINT 'Loading silver.crm_cust_info...';

        -- Remove existing records
        TRUNCATE TABLE silver.crm_cust_info;

        -- Clean and transform customer information
        -- Remove NULL customer IDs
        -- Identify and remove duplicate customer records
        -- Retain the latest record for each customer
        -- Remove leading and trailing spaces
        -- Standardize marital status and gender

        INSERT INTO silver.crm_cust_info (
            cst_id,
            cst_key,
            cst_firstname,
            cst_lastname,
            cst_marital_status,
            cst_gndr,
            cst_create_date
        )
        SELECT
            cst_id,
            cst_key,
            TRIM(cst_firstname) AS cst_firstname,
            TRIM(cst_lastname) AS cst_lastname,

            CASE
                WHEN cst_marital_status = 'S' THEN 'Single'
                WHEN cst_marital_status = 'M' THEN 'Married'
                ELSE 'n/a'
            END AS cst_marital_status,

            CASE
                WHEN cst_gndr = 'F' THEN 'Female'
                WHEN cst_gndr = 'M' THEN 'Male'
                ELSE 'n/a'
            END AS cst_gndr,

            cst_create_date

        FROM (
            SELECT
                *,
                ROW_NUMBER() OVER (
                    PARTITION BY cst_id
                    ORDER BY cst_create_date DESC
                ) AS flg
            FROM bronze.crm_cust_info
            WHERE cst_id IS NOT NULL
        ) t
        WHERE flg = 1;

        SET @BatchEndTime = GETDATE();

        PRINT 'Loaded silver.crm_cust_info successfully.';
        PRINT 'Duration: '
            + CAST(DATEDIFF(SECOND, @BatchStartTime, @BatchEndTime) AS VARCHAR)
            + ' seconds';


        -- -----------------------------------------
        -- Load CRM Product Information
        -- Target: silver.crm_prd_info
        -- Source: bronze.crm_prd_info
        -- -----------------------------------------

        SET @BatchStartTime = GETDATE();

        PRINT 'Loading silver.crm_prd_info...';

        TRUNCATE TABLE silver.crm_prd_info;

        -- Extract category and product keys
        -- Replace NULL product costs with 0
        -- Standardize product line values
        -- Calculate product end dates using LEAD()

        INSERT INTO silver.crm_prd_info (
            prd_id,
            cat_id,
            prd_key,
            prd_nm,
            prd_cost,
            prd_line,
            prd_start_dt,
            prd_end_dt
        )
        SELECT
            prd_id,
            REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') AS cat_id,
            SUBSTRING(prd_key, 7, LEN(prd_key)) AS prd_key,
            prd_nm,
            COALESCE(prd_cost, 0) AS prd_cost,

            CASE
                WHEN prd_line = 'R' THEN 'Road'
                WHEN prd_line = 'S' THEN 'other sales'
                WHEN prd_line = 'M' THEN 'Mountain'
                WHEN prd_line = 'T' THEN 'Touring'
                ELSE 'n/a'
            END AS prd_line,

            prd_start_dt,

            DATEADD(
                DAY,
                -1,
                LEAD(prd_start_dt) OVER (
                    PARTITION BY prd_key
                    ORDER BY prd_start_dt
                )
            ) AS prd_end_dt

        FROM bronze.crm_prd_info;

        SET @BatchEndTime = GETDATE();

        PRINT 'Loaded silver.crm_prd_info successfully.';
        PRINT 'Duration: '
            + CAST(DATEDIFF(SECOND, @BatchStartTime, @BatchEndTime) AS VARCHAR)
            + ' seconds';


        -- -----------------------------------------
        -- Load CRM Sales Details
        -- Target: silver.crm_sales_details
        -- Source: bronze.crm_sales_details
        -- -----------------------------------------

        SET @BatchStartTime = GETDATE();

        PRINT 'Loading silver.crm_sales_details...';

        TRUNCATE TABLE silver.crm_sales_details;

        -- Validate and convert date values
        -- Correct invalid sales and price values
        -- Prevent division by zero using NULLIF()

        INSERT INTO silver.crm_sales_details (
            sls_ord_num,
            sls_prd_key,
            sls_cust_id,
            sls_order_dt,
            sls_ship_dt,
            sls_due_dt,
            sls_sales,
            sls_quantity,
            sls_price
        )
        SELECT
            sls_ord_num,
            sls_prd_key,
            sls_cust_id,

            CASE
                WHEN sls_order_dt = 0
                     OR LEN(sls_order_dt) != 8
                THEN NULL
                ELSE TRY_CONVERT(
                    DATE,
                    CAST(sls_order_dt AS VARCHAR(8)),
                    112
                )
            END AS sls_order_dt,

            TRY_CONVERT(
                DATE,
                CAST(sls_ship_dt AS VARCHAR(8)),
                112
            ) AS sls_ship_dt,

            TRY_CONVERT(
                DATE,
                CAST(sls_due_dt AS VARCHAR(8)),
                112
            ) AS sls_due_dt,

            CASE
                WHEN sls_sales IS NULL
                     OR sls_sales <= 0
                     OR sls_sales != sls_quantity * sls_price
                THEN sls_quantity * ABS(sls_price)
                ELSE sls_sales
            END AS sls_sales,

            sls_quantity,

            CASE
                WHEN sls_price IS NULL
                    THEN sls_sales / NULLIF(sls_quantity, 0)
                WHEN sls_price <= 0
                    THEN ABS(sls_price)
                ELSE sls_price
            END AS sls_price

        FROM bronze.crm_sales_details;

        SET @BatchEndTime = GETDATE();

        PRINT 'Loaded silver.crm_sales_details successfully.';
        PRINT 'Duration: '
            + CAST(DATEDIFF(SECOND, @BatchStartTime, @BatchEndTime) AS VARCHAR)
            + ' seconds';

        PRINT 'CRM datasets loaded successfully.';


        -- =========================================
        -- LOAD ERP DATASETS
        -- =========================================

        PRINT '--------------------------------------------';
        PRINT 'Loading ERP datasets...';
        PRINT '--------------------------------------------';


        -- -----------------------------------------
        -- Load ERP Customer Information
        -- Target: silver.erp_cust_az12
        -- Source: bronze.erp_cust_az12
        -- -----------------------------------------

        SET @BatchStartTime = GETDATE();

        PRINT 'Loading silver.erp_cust_az12...';

        TRUNCATE TABLE silver.erp_cust_az12;

        -- Remove NAS prefix from customer IDs
        -- Replace future birth dates with NULL
        -- Standardize gender values

        INSERT INTO silver.erp_cust_az12 (
            cid,
            bdate,
            gen
        )
        SELECT
            CASE
                WHEN cid LIKE 'NAS%'
                    THEN SUBSTRING(cid, 4, LEN(cid))
                ELSE cid
            END AS cid,

            CASE
                WHEN bdate > GETDATE() THEN NULL
                ELSE bdate
            END AS bdate,

            CASE
                WHEN TRIM(gen) IN ('F', 'Female') THEN 'Female'
                WHEN TRIM(gen) IN ('M', 'Male') THEN 'Male'
                ELSE 'n/a'
            END AS gen

        FROM bronze.erp_cust_az12;

        SET @BatchEndTime = GETDATE();

        PRINT 'Loaded silver.erp_cust_az12 successfully.';
        PRINT 'Duration: '
            + CAST(DATEDIFF(SECOND, @BatchStartTime, @BatchEndTime) AS VARCHAR)
            + ' seconds';


        -- -----------------------------------------
        -- Load ERP Product Category Information
        -- Target: silver.erp_px_cat_g1v2
        -- Source: bronze.erp_px_cat_g1v2
        -- -----------------------------------------

        SET @BatchStartTime = GETDATE();

        PRINT 'Loading silver.erp_px_cat_g1v2...';

        TRUNCATE TABLE silver.erp_px_cat_g1v2;

        -- Copy product category information
        -- No additional transformations required

        INSERT INTO silver.erp_px_cat_g1v2 (
            id,
            cat,
            subcat,
            maintenance
        )
        SELECT
            id,
            cat,
            subcat,
            maintenance
        FROM bronze.erp_px_cat_g1v2;

        SET @BatchEndTime = GETDATE();

        PRINT 'Loaded silver.erp_px_cat_g1v2 successfully.';
        PRINT 'Duration: '
            + CAST(DATEDIFF(SECOND, @BatchStartTime, @BatchEndTime) AS VARCHAR)
            + ' seconds';


        -- -----------------------------------------
        -- Load ERP Location Information
        -- Target: silver.erp_loc_a101
        -- Source: bronze.erp_loc_a101
        -- -----------------------------------------

        SET @BatchStartTime = GETDATE();

        PRINT 'Loading silver.erp_loc_a101...';

        TRUNCATE TABLE silver.erp_loc_a101;

        -- Remove hyphens from customer IDs
        -- Standardize country names

        INSERT INTO silver.erp_loc_a101 (
            cid,
            cntry
        )
        SELECT
            REPLACE(cid, '-', '') AS cid,

            CASE
                WHEN TRIM(cntry) IN ('US', 'USA')
                    THEN 'United States'
                WHEN TRIM(cntry) = 'DE'
                    THEN 'Germany'
                WHEN cntry IS NULL OR TRIM(cntry) = ''
                    THEN 'n/a'
                ELSE cntry
            END AS cntry

        FROM bronze.erp_loc_a101;

        SET @BatchEndTime = GETDATE();

        PRINT 'Loaded silver.erp_loc_a101 successfully.';
        PRINT 'Duration: '
            + CAST(DATEDIFF(SECOND, @BatchStartTime, @BatchEndTime) AS VARCHAR)
            + ' seconds';

        PRINT 'ERP datasets loaded successfully.';


        -- =========================================
        -- COMMIT TRANSACTION
        -- =========================================

        COMMIT TRANSACTION;

        -- Capture overall loading end time
        SET @EndTime = GETDATE();

        PRINT '============================================';
        PRINT '       SILVER LOADING COMPLETED';
        PRINT 'Total Duration: '
            + CAST(DATEDIFF(SECOND, @StartTime, @EndTime) AS VARCHAR)
            + ' seconds';
        PRINT '============================================';

    END TRY


    -- =========================================
    -- ERROR HANDLING
    -- =========================================

    BEGIN CATCH

        -- Rollback all changes if an error occurs
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        PRINT '============================================';
        PRINT 'ERROR OCCURRED DURING SILVER LOADING';
        PRINT 'Error Number: ' + CAST(ERROR_NUMBER() AS VARCHAR);
        PRINT 'Error Message: ' + ERROR_MESSAGE();
        PRINT 'Error Line: ' + CAST(ERROR_LINE() AS VARCHAR);
        PRINT '============================================';

        -- Return the error to the calling application
        THROW;

    END CATCH

END;
GO


-- Execute the Silver loading stored procedure
EXEC silver.load_silver;
GO
