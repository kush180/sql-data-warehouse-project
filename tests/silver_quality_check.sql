
/*
===============================================================================
Quality Checks - Silver Layer
===============================================================================
Script Purpose:
    This script performs various quality checks for data consistency, accuracy,
    and standardization across the Silver layer.

    It includes checks for:
    - NULL or duplicate primary keys.
    - Unwanted spaces in string fields.
    - Data standardization and consistency.
    - Invalid date ranges and orders.
    - Data consistency between related fields.
    - Referential integrity between CRM and ERP datasets.

Usage Notes:
    - Run these checks after loading the Silver Layer.
    - Expected results are documented for each check.
    - Investigate and resolve any discrepancies found during validation.

===============================================================================
*/


-- ====================================================================
-- Checking 'silver.crm_cust_info'
-- ====================================================================

-- Check for NULLs or Duplicates in Primary Key
-- Expectation: No Results

SELECT
    cst_id,
    COUNT(*) AS duplicate_count
FROM silver.crm_cust_info
GROUP BY cst_id
HAVING COUNT(*) > 1
    OR cst_id IS NULL;


-- Check for NULL Values in Important Columns
-- Expectation: No Results

SELECT *
FROM silver.crm_cust_info
WHERE cst_key IS NULL
   OR cst_create_date IS NULL;


-- Check for Unwanted Spaces
-- Expectation: No Results

SELECT
    cst_firstname,
    cst_lastname
FROM silver.crm_cust_info
WHERE cst_firstname != TRIM(cst_firstname)
   OR cst_lastname != TRIM(cst_lastname)
   OR cst_key != TRIM(cst_key);


-- Data Standardization & Consistency
-- Expectation: Only Single, Married and n/a

SELECT DISTINCT
    cst_marital_status
FROM silver.crm_cust_info;


SELECT DISTINCT
    cst_gndr
FROM silver.crm_cust_info;


-- Check for NULL or Blank Customer Names
-- Expectation: No Results (if names are mandatory)

SELECT *
FROM silver.crm_cust_info
WHERE cst_firstname IS NULL
   OR cst_lastname IS NULL
   OR TRIM(cst_firstname) = ''
   OR TRIM(cst_lastname) = '';



-- ====================================================================
-- Checking 'silver.crm_prd_info'
-- ====================================================================

-- Check for NULLs or Duplicates in Primary Key
-- Expectation: No Results

SELECT
    prd_id,
    COUNT(*) AS duplicate_count
FROM silver.crm_prd_info
GROUP BY prd_id
HAVING COUNT(*) > 1
    OR prd_id IS NULL;


-- Check for NULL Values in Important Columns
-- Expectation: No Results

SELECT *
FROM silver.crm_prd_info
WHERE cat_id IS NULL
   OR prd_key IS NULL
   OR prd_nm IS NULL
   OR prd_start_dt IS NULL;


-- Check for Unwanted Spaces
-- Expectation: No Results

SELECT
    prd_nm,
    prd_key
FROM silver.crm_prd_info
WHERE prd_nm != TRIM(prd_nm)
   OR prd_key != TRIM(prd_key);


-- Check for NULL or Negative Values in Cost
-- Expectation: No Results

SELECT
    prd_id,
    prd_cost
FROM silver.crm_prd_info
WHERE prd_cost < 0
   OR prd_cost IS NULL;


-- Data Standardization & Consistency
-- Expectation: Road, other sales, Mountain, Touring, n/a

SELECT DISTINCT
    prd_line
FROM silver.crm_prd_info;


-- Check for Invalid Date Orders (Start Date > End Date)
-- Expectation: No Results

SELECT *
FROM silver.crm_prd_info
WHERE prd_end_dt < prd_start_dt;



-- ====================================================================
-- Checking 'silver.crm_sales_details'
-- ====================================================================

-- Check for NULL Values in Important Columns
-- Expectation: No Results (investigate missing dates separately)

SELECT *
FROM silver.crm_sales_details
WHERE sls_ord_num IS NULL
   OR sls_prd_key IS NULL
   OR sls_cust_id IS NULL
   OR sls_sales IS NULL
   OR sls_quantity IS NULL
   OR sls_price IS NULL;


-- Check for Invalid Dates in Bronze Layer
-- Expectation: No Invalid Dates

SELECT
    sls_ord_num,
    sls_order_dt,
    sls_ship_dt,
    sls_due_dt
FROM bronze.crm_sales_details
WHERE
    (sls_order_dt != 0 AND (
        LEN(sls_order_dt) != 8
        OR sls_order_dt > 20500101
        OR sls_order_dt < 19000101
    ))
    OR (sls_ship_dt != 0 AND (
        LEN(sls_ship_dt) != 8
        OR sls_ship_dt > 20500101
        OR sls_ship_dt < 19000101
    ))
    OR (sls_due_dt != 0 AND (
        LEN(sls_due_dt) != 8
        OR sls_due_dt > 20500101
        OR sls_due_dt < 19000101
    ));


-- Check for Invalid Date Orders (Order Date > Shipping/Due Dates)
-- Expectation: No Results

SELECT *
FROM silver.crm_sales_details
WHERE sls_order_dt > sls_ship_dt
   OR sls_order_dt > sls_due_dt;


-- Check Data Consistency: Sales = Quantity * Price
-- Expectation: No Results (investigate discrepancies)

SELECT DISTINCT
    sls_sales,
    sls_quantity,
    sls_price
FROM silver.crm_sales_details
WHERE sls_sales != sls_quantity * sls_price
   OR sls_sales IS NULL
   OR sls_quantity IS NULL
   OR sls_price IS NULL
   OR sls_sales <= 0
   OR sls_quantity <= 0
   OR sls_price <= 0
ORDER BY
    sls_sales,
    sls_quantity,
    sls_price;



-- ====================================================================
-- Checking 'silver.erp_cust_az12'
-- ====================================================================

-- Check for NULLs or Duplicates in Customer ID
-- Expectation: No Results

SELECT
    cid,
    COUNT(*) AS duplicate_count
FROM silver.erp_cust_az12
GROUP BY cid
HAVING COUNT(*) > 1
    OR cid IS NULL;


-- Check for NULL Values in Important Columns
-- Expectation: No Results for Customer ID

SELECT *
FROM silver.erp_cust_az12
WHERE cid IS NULL;


-- Check for Unwanted NAS Prefixes
-- Expectation: No Results

SELECT *
FROM silver.erp_cust_az12
WHERE cid LIKE 'NAS%';


-- Identify Out-of-Range Birth Dates

SELECT DISTINCT
    bdate
FROM silver.erp_cust_az12
WHERE bdate > GETDATE();


-- Data Standardization & Consistency
-- Expectation: Female, Male, n/a

SELECT DISTINCT
    gen
FROM silver.erp_cust_az12;



-- ====================================================================
-- Checking 'silver.erp_loc_a101'
-- ====================================================================

-- Check for NULLs or Duplicates in Customer ID
-- Expectation: No Results

SELECT
    cid,
    COUNT(*) AS duplicate_count
FROM silver.erp_loc_a101
GROUP BY cid
HAVING COUNT(*) > 1
    OR cid IS NULL;


-- Check for Unwanted Hyphens in Customer ID
-- Expectation: No Results

SELECT *
FROM silver.erp_loc_a101
WHERE cid LIKE '%-%';


-- Check for NULL or Blank Country Values
-- Expectation: No Results (investigate unknown countries)

SELECT *
FROM silver.erp_loc_a101
WHERE cntry IS NULL
   OR TRIM(cntry) = '';


-- Data Standardization & Consistency
-- Review available country values

SELECT DISTINCT
    cntry
FROM silver.erp_loc_a101
ORDER BY cntry;



-- ====================================================================
-- Checking 'silver.erp_px_cat_g1v2'
-- ====================================================================

-- Check for NULLs or Duplicates in Category ID
-- Expectation: No Results

SELECT
    id,
    COUNT(*) AS duplicate_count
FROM silver.erp_px_cat_g1v2
GROUP BY id
HAVING COUNT(*) > 1
    OR id IS NULL;


-- Check for Unwanted Spaces
-- Expectation: No Results

SELECT *
FROM silver.erp_px_cat_g1v2
WHERE cat != TRIM(cat)
   OR subcat != TRIM(subcat)
   OR maintenance != TRIM(maintenance);


-- Data Standardization & Consistency
-- Review maintenance values

SELECT DISTINCT
    maintenance
FROM silver.erp_px_cat_g1v2;



-- ====================================================================
-- REFERENTIAL INTEGRITY CHECKS
-- ====================================================================

-- Check 1: Sales records without matching customers
-- Expectation: No Results (investigate unmatched records)

SELECT
    s.sls_cust_id
FROM silver.crm_sales_details s
LEFT JOIN silver.crm_cust_info c
    ON s.sls_cust_id = c.cst_id
WHERE c.cst_id IS NULL;


-- Check 2: Sales records without matching products
-- Expectation: No Results (investigate unmatched records)

SELECT
    s.sls_prd_key
FROM silver.crm_sales_details s
LEFT JOIN silver.crm_prd_info p
    ON s.sls_prd_key = p.prd_key
WHERE p.prd_key IS NULL;


PRINT '================================================';
PRINT 'SILVER LAYER QUALITY CHECKS COMPLETED';
PRINT '================================================';
