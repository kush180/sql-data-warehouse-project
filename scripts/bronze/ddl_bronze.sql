
/*
=========================================================
Database: DataWareHouse
Schema: Bronze
Purpose: Create Bronze Layer Tables
=========================================================

This script creates the tables required for the Bronze
layer of the Data Warehouse.

The Bronze layer stores raw data ingested from source
systems (CRM and ERP) with minimal transformation.

For each table:
1. Check if the table already exists.
2. Drop the existing table if it exists.
3. Create a fresh table with the required columns
   and data types.

WARNING:
Dropping existing tables permanently deletes their data.
Execute this script only when a fresh table structure
or complete reset is required.

=========================================================
*/

-- =======================================================
-- CRM TABLES
-- Source System: CRM
-- =======================================================

-- -------------------------------------------------------
-- Table: bronze.crm_cust_info
-- Purpose: Stores raw customer information from CRM.
-- Contains customer IDs, keys, names, marital status,
-- gender, and account creation dates.
-- -------------------------------------------------------

IF OBJECT_ID('bronze.crm_cust_info','U') IS NOT NULL 
BEGIN
    DROP TABLE bronze.crm_cust_info;
END;

CREATE TABLE bronze.crm_cust_info (
    cst_id INT,
    cst_key VARCHAR(50),
    cst_firstname VARCHAR(50),
    cst_lastname VARCHAR(50),
    cst_marital_status VARCHAR(50),
    cst_gndr VARCHAR(50),
    cst_create_date DATE
);


-- -------------------------------------------------------
-- Table: bronze.crm_prd_info
-- Purpose: Stores raw product information from CRM.
-- Contains product IDs, keys, names, costs, product lines,
-- and product validity dates.
-- -------------------------------------------------------

IF OBJECT_ID('bronze.crm_prd_info','U') IS NOT NULL 
BEGIN
    DROP TABLE bronze.crm_prd_info;
END;

CREATE TABLE bronze.crm_prd_info (
    prd_id INT,
    prd_key VARCHAR(50),
    prd_nm VARCHAR(50),
    prd_cost INT,
    prd_line VARCHAR(50),
    prd_start_dt DATE,
    prd_end_dt DATE
);


-- -------------------------------------------------------
-- Table: bronze.crm_sales_details
-- Purpose: Stores raw sales transaction details from CRM.
-- Contains order numbers, product and customer references,
-- order/ship/due dates, sales amounts, quantities, and prices.
-- -------------------------------------------------------

IF OBJECT_ID('bronze.crm_sales_details','U') IS NOT NULL 
BEGIN
    DROP TABLE bronze.crm_sales_details;
END;

CREATE TABLE bronze.crm_sales_details (
    sls_ord_num VARCHAR(50),
    sls_prd_key VARCHAR(50),
    sls_cust_id INT,
    sls_order_dt INT,
    sls_ship_dt INT,
    sls_due_dt INT,
    sls_sales INT,
    sls_quantity INT,
    sls_price INT
);


-- =======================================================
-- ERP TABLES
-- Source System: ERP
-- =======================================================

-- -------------------------------------------------------
-- Table: bronze.erp_cust_az12
-- Purpose: Stores additional customer information from ERP.
-- Contains customer IDs, birth dates, and gender details.
-- -------------------------------------------------------

IF OBJECT_ID('bronze.erp_cust_az12','U') IS NOT NULL 
BEGIN
    DROP TABLE bronze.erp_cust_az12;
END;

CREATE TABLE bronze.erp_cust_az12 (
    cid VARCHAR(50),
    bdate DATE,
    gen VARCHAR(50)
);


-- -------------------------------------------------------
-- Table: bronze.erp_loc_a101
-- Purpose: Stores customer location information from ERP.
-- Contains customer IDs and their associated countries.
-- -------------------------------------------------------

IF OBJECT_ID('bronze.erp_loc_a101','U') IS NOT NULL 
BEGIN
    DROP TABLE bronze.erp_loc_a101;
END;

CREATE TABLE bronze.erp_loc_a101 (
    cid VARCHAR(50),
    cntry VARCHAR(50)
);


-- -------------------------------------------------------
-- Table: bronze.erp_px_cat_g1v2
-- Purpose: Stores product category information from ERP.
-- Contains product category IDs, categories, subcategories,
-- and maintenance-related information.
-- -------------------------------------------------------

IF OBJECT_ID('bronze.erp_px_cat_g1v2','U') IS NOT NULL 
BEGIN
    DROP TABLE bronze.erp_px_cat_g1v2;
END;

CREATE TABLE bronze.erp_px_cat_g1v2 (
    id VARCHAR(50),
    cat VARCHAR(50),
    subcat VARCHAR(50),
    maintenance VARCHAR(50)
);


-- =======================================================
-- BRONZE LAYER TABLE CREATION COMPLETED
-- =======================================================
