
/*
=========================================================
Database: DataWareHouse
Schema: Silver
Purpose: Create Silver Layer Tables
=========================================================

This script creates the tables required for the Silver
layer of the Data Warehouse.

The Silver layer stores cleaned, validated, and
transformed data received from the Bronze layer.

For each table:
1. Check if the table already exists.
2. Drop the existing table if it exists.
3. Create a fresh table with the required columns
   and data types.
4. Add a dwh_create_date column to track when each
   record is inserted into the table.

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
-- Table: silver.crm_cust_info
-- Purpose: Stores cleaned and transformed customer
-- information from the CRM source system.
-- -------------------------------------------------------

IF OBJECT_ID('silver.crm_cust_info','U') IS NOT NULL
BEGIN
    DROP TABLE silver.crm_cust_info;
END;

CREATE TABLE silver.crm_cust_info (
    cst_id INT,
    cst_key VARCHAR(50),
    cst_firstname VARCHAR(50),
    cst_lastname VARCHAR(50),
    cst_marital_status VARCHAR(50),
    cst_gndr VARCHAR(50),
    cst_create_date DATE,
    dwh_create_date DATETIME DEFAULT GETDATE()
);


-- -------------------------------------------------------
-- Table: silver.crm_prd_info
-- Purpose: Stores cleaned and transformed product
-- information from the CRM source system.
-- -------------------------------------------------------

/*
===============================================================================
    Create Silver Table: silver.crm_prd_info
===============================================================================
*/

-- Drop the existing table if it already exists.
IF OBJECT_ID('silver.crm_prd_info', 'U') IS NOT NULL
BEGIN
    DROP TABLE silver.crm_prd_info;
END;
GO

-- Create the Silver product information table.
CREATE TABLE silver.crm_prd_info (
    prd_id INT,
    cat_id VARCHAR(50),
    prd_key VARCHAR(50),
    prd_nm VARCHAR(50),
    prd_cost INT,
    prd_line VARCHAR(50),
    prd_start_dt DATE,
    prd_end_dt DATE,
    dwh_create_date DATETIME DEFAULT GETDATE()
);
GO


-- -------------------------------------------------------
-- Table: silver.crm_sales_details
-- Purpose: Stores cleaned and transformed sales
-- transaction details from the CRM source system.
-- -------------------------------------------------------

IF OBJECT_ID('silver.crm_sales_details','U') IS NOT NULL
BEGIN
    DROP TABLE silver.crm_sales_details;
END;

CREATE TABLE silver.crm_sales_details (
    sls_ord_num VARCHAR(50),
    sls_prd_key VARCHAR(50),
    sls_cust_id INT,
    sls_order_dt DATE,
    sls_ship_dt DATE,
    sls_due_dt DATE,
    sls_sales INT,
    sls_quantity INT,
    sls_price INT,
    dwh_create_date DATETIME DEFAULT GETDATE()
);


-- =======================================================
-- ERP TABLES
-- Source System: ERP
-- =======================================================

-- -------------------------------------------------------
-- Table: silver.erp_cust_az12
-- Purpose: Stores cleaned and transformed customer
-- information received from the ERP source system.
-- -------------------------------------------------------

IF OBJECT_ID('silver.erp_cust_az12','U') IS NOT NULL
BEGIN
    DROP TABLE silver.erp_cust_az12;
END;

CREATE TABLE silver.erp_cust_az12 (
    cid VARCHAR(50),
    bdate DATE,
    gen VARCHAR(50),
    dwh_create_date DATETIME DEFAULT GETDATE()
);


-- -------------------------------------------------------
-- Table: silver.erp_loc_a101
-- Purpose: Stores cleaned and transformed customer
-- location information received from the ERP system.
-- -------------------------------------------------------

IF OBJECT_ID('silver.erp_loc_a101','U') IS NOT NULL
BEGIN
    DROP TABLE silver.erp_loc_a101;
END;

CREATE TABLE silver.erp_loc_a101 (
    cid VARCHAR(50),
    cntry VARCHAR(50),
    dwh_create_date DATETIME DEFAULT GETDATE()
);


-- -------------------------------------------------------
-- Table: silver.erp_px_cat_g1v2
-- Purpose: Stores cleaned and transformed product
-- category information received from the ERP system.
-- -------------------------------------------------------

IF OBJECT_ID('silver.erp_px_cat_g1v2','U') IS NOT NULL
BEGIN
    DROP TABLE silver.erp_px_cat_g1v2;
END;

CREATE TABLE silver.erp_px_cat_g1v2 (
    id VARCHAR(50),
    cat VARCHAR(50),
    subcat VARCHAR(50),
    maintenance VARCHAR(50),
    dwh_create_date DATETIME DEFAULT GETDATE()
);


-- =======================================================
-- SILVER LAYER TABLE CREATION COMPLETED
-- =======================================================
