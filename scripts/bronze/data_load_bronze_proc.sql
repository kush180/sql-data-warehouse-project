
/*
=========================================================
Database: DataWareHouse
Schema: Bronze
Procedure: bronze.load_bronze
Purpose: Load CRM and ERP source data into Bronze Layer
=========================================================

This stored procedure performs the initial data ingestion
from CRM and ERP CSV source files into the Bronze layer
of the Data Warehouse.

Loading Process:
1. Load CRM datasets into their respective Bronze tables.
2. Load ERP datasets into their respective Bronze tables.
3. Track the execution duration of each dataset.
4. Calculate the total execution time.
5. Handle errors using TRY...CATCH.

For each dataset:
- TRUNCATE TABLE removes existing records.
- BULK INSERT loads fresh data from the CSV file.
- GETDATE() captures the start and end times.
- DATEDIFF() calculates the loading duration.

ERROR HANDLING:
- TRY block executes the data loading process.
- CATCH block captures and displays any error message.

WARNING:
TRUNCATE TABLE permanently removes existing records.
If a loading operation fails, previously completed loads
will not automatically be rolled back.

=========================================================
*/

CREATE OR ALTER PROCEDURE bronze.load_bronze AS
BEGIN
    BEGIN TRY

        -- Declare variables for tracking execution time
        DECLARE @StartTime DATETIME;
        DECLARE @EndTime DATETIME;
        DECLARE @BatchStartTime DATETIME;
        DECLARE @BatchEndTime DATETIME;

        PRINT '============================================';
        PRINT '       STARTING BRONZE DATA LOADING';
        PRINT '============================================';

        -- Capture the overall loading start time
        SET @StartTime = GETDATE();


        -- =========================================
        -- LOAD CRM DATASETS
        -- =========================================

        PRINT '--------------------------------------------';
        PRINT 'Loading CRM datasets...';
        PRINT '--------------------------------------------';

        -- -----------------------------------------
        -- Load CRM Customer Information
        -- Target: bronze.crm_cust_info
        -- Source: CRM cust_info.csv
        -- -----------------------------------------

        -- Capture dataset loading start time
        SET @BatchStartTime = GETDATE();

        PRINT 'Loading bronze.crm_cust_info...';

        -- Remove existing records before loading fresh data
        TRUNCATE TABLE bronze.crm_cust_info;

        -- Load customer data from the source CSV file
        -- FIRSTROW = 2 skips the header row
        -- FIELDTERMINATOR = ',' specifies comma-separated values
        -- TABLOCK acquires a table-level lock during bulk loading
        BULK INSERT bronze.crm_cust_info
        FROM 'D:\DA Bootcamp\Projects\SQL DWH\datasets\source_crm\cust_info.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );

        -- Capture dataset loading end time
        SET @BatchEndTime = GETDATE();

        PRINT 'Loaded bronze.crm_cust_info successfully.';
        PRINT 'Duration: ' + CAST(DATEDIFF(SECOND, @BatchStartTime, @BatchEndTime) AS VARCHAR) + ' seconds';


        -- -----------------------------------------
        -- Load CRM Product Information
        -- Target: bronze.crm_prd_info
        -- Source: CRM prd_info.csv
        -- -----------------------------------------

        SET @BatchStartTime = GETDATE();

        PRINT 'Loading bronze.crm_prd_info...';

        TRUNCATE TABLE bronze.crm_prd_info;

        BULK INSERT bronze.crm_prd_info
        FROM 'D:\DA Bootcamp\Projects\SQL DWH\datasets\source_crm\prd_info.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );

        SET @BatchEndTime = GETDATE();

        PRINT 'Loaded bronze.crm_prd_info successfully.';
        PRINT 'Duration: ' + CAST(DATEDIFF(SECOND, @BatchStartTime, @BatchEndTime) AS VARCHAR) + ' seconds';


        -- -----------------------------------------
        -- Load CRM Sales Details
        -- Target: bronze.crm_sales_details
        -- Source: CRM sales_details.csv
        -- -----------------------------------------

        SET @BatchStartTime = GETDATE();

        PRINT 'Loading bronze.crm_sales_details...';

        TRUNCATE TABLE bronze.crm_sales_details;

        BULK INSERT bronze.crm_sales_details
        FROM 'D:\DA Bootcamp\Projects\SQL DWH\datasets\source_crm\sales_details.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );

        SET @BatchEndTime = GETDATE();

        PRINT 'Loaded bronze.crm_sales_details successfully.';
        PRINT 'Duration: ' + CAST(DATEDIFF(SECOND, @BatchStartTime, @BatchEndTime) AS VARCHAR) + ' seconds';

        PRINT 'CRM datasets loaded successfully.';


        -- =========================================
        -- LOAD ERP DATASETS
        -- =========================================

        PRINT '--------------------------------------------';
        PRINT 'Loading ERP datasets...';
        PRINT '--------------------------------------------';

        -- -----------------------------------------
        -- Load ERP Customer Information
        -- Target: bronze.erp_cust_az12
        -- Source: ERP CUST_AZ12.csv
        -- -----------------------------------------

        SET @BatchStartTime = GETDATE();

        PRINT 'Loading bronze.erp_cust_az12...';

        TRUNCATE TABLE bronze.erp_cust_az12;

        BULK INSERT bronze.erp_cust_az12
        FROM 'D:\DA Bootcamp\Projects\SQL DWH\datasets\source_erp\CUST_AZ12.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );

        SET @BatchEndTime = GETDATE();

        PRINT 'Loaded bronze.erp_cust_az12 successfully.';
        PRINT 'Duration: ' + CAST(DATEDIFF(SECOND, @BatchStartTime, @BatchEndTime) AS VARCHAR) + ' seconds';


        -- -----------------------------------------
        -- Load ERP Location Information
        -- Target: bronze.erp_loc_a101
        -- Source: ERP LOC_A101.csv
        -- -----------------------------------------

        SET @BatchStartTime = GETDATE();

        PRINT 'Loading bronze.erp_loc_a101...';

        TRUNCATE TABLE bronze.erp_loc_a101;

        BULK INSERT bronze.erp_loc_a101
        FROM 'D:\DA Bootcamp\Projects\SQL DWH\datasets\source_erp\LOC_A101.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );

        SET @BatchEndTime = GETDATE();

        PRINT 'Loaded bronze.erp_loc_a101 successfully.';
        PRINT 'Duration: ' + CAST(DATEDIFF(SECOND, @BatchStartTime, @BatchEndTime) AS VARCHAR) + ' seconds';


        -- -----------------------------------------
        -- Load ERP Product Category Information
        -- Target: bronze.erp_px_cat_g1v2
        -- Source: ERP PX_CAT_G1V2.csv
        -- -----------------------------------------

        SET @BatchStartTime = GETDATE();

        PRINT 'Loading bronze.erp_px_cat_g1v2...';

        TRUNCATE TABLE bronze.erp_px_cat_g1v2;

        BULK INSERT bronze.erp_px_cat_g1v2
        FROM 'D:\DA Bootcamp\Projects\SQL DWH\datasets\source_erp\PX_CAT_G1V2.csv'
        WITH (
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            TABLOCK
        );

        SET @BatchEndTime = GETDATE();

        PRINT 'Loaded bronze.erp_px_cat_g1v2 successfully.';
        PRINT 'Duration: ' + CAST(DATEDIFF(SECOND, @BatchStartTime, @BatchEndTime) AS VARCHAR) + ' seconds';

        PRINT 'ERP datasets loaded successfully.';


        -- =========================================
        -- CALCULATE TOTAL EXECUTION TIME
        -- =========================================

        SET @EndTime = GETDATE();

        PRINT '============================================';
        PRINT '       BRONZE LOADING COMPLETED';
        PRINT 'Total Duration: '
            + CAST(DATEDIFF(SECOND, @StartTime, @EndTime) AS VARCHAR)
            + ' seconds';
        PRINT '============================================';

    END TRY

    -- =========================================
    -- ERROR HANDLING
    -- =========================================

    BEGIN CATCH

        -- Display the error message if any operation fails
        PRINT '============================================';
        PRINT 'ERROR OCCURRED DURING BRONZE LOADING';
        PRINT ERROR_MESSAGE();
        PRINT '============================================';

    END CATCH

END;
GO


-- Execute the Bronze loading stored procedure
EXEC bronze.load_bronze;
GO
