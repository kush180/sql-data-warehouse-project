
/*
===============================================================================
Database: DataWareHouse
Schema: Gold
Purpose: Create Dimension and Fact Views
===============================================================================

This script creates the Gold layer views using data from the Silver layer.

Views:
    1. gold.dim_customers
    2. gold.dim_products
    3. gold.fact_sales

Process:
    1. Check if existing views are present.
    2. Drop existing views if present.
    3. Create customer and product dimension views.
    4. Create sales fact view.
    5. Verify the created views.

===============================================================================
*/


-- =============================================
-- STEP 1: DROP EXISTING VIEWS
-- =============================================

PRINT '--------------------------------------------';
PRINT 'Checking and dropping existing Gold views...';
PRINT '--------------------------------------------';

-- Drop fact view first 

IF OBJECT_ID('gold.fact_sales', 'V') IS NOT NULL
    DROP VIEW gold.fact_sales;
GO

IF OBJECT_ID('gold.dim_customers', 'V') IS NOT NULL
    DROP VIEW gold.dim_customers;
GO

IF OBJECT_ID('gold.dim_products', 'V') IS NOT NULL
    DROP VIEW gold.dim_products;
GO


-- =============================================
-- STEP 2: CREATE CUSTOMER DIMENSION VIEW
-- =============================================

PRINT 'Creating gold.dim_customers...';
GO

CREATE VIEW gold.dim_customers AS
SELECT
    ROW_NUMBER() OVER (ORDER BY ci.cst_id) AS customer_key,
    ci.cst_id AS customer_id,
    ci.cst_key AS customer_number,
    ci.cst_firstname AS first_name,
    ci.cst_lastname AS last_name,
    cl.cntry AS country,

    CASE
        WHEN ci.cst_gndr != 'n/a' THEN ci.cst_gndr
        ELSE COALESCE(cb.gen, 'n/a')
    END AS gender,

    cb.bdate AS birthdate,
    ci.cst_marital_status AS marital_status,
    ci.cst_create_date AS create_date

FROM silver.crm_cust_info AS ci

LEFT JOIN silver.erp_cust_az12 AS cb
    ON ci.cst_key = cb.cid

LEFT JOIN silver.erp_loc_a101 AS cl
    ON ci.cst_key = cl.cid;
GO

PRINT 'gold.dim_customers created successfully.';
GO


-- =============================================
-- STEP 3: CREATE PRODUCT DIMENSION VIEW
-- =============================================

PRINT 'Creating gold.dim_products...';
GO

CREATE VIEW gold.dim_products AS
SELECT
    ROW_NUMBER() OVER (
        ORDER BY pri.prd_start_dt, pri.prd_key
    ) AS product_key,

    pri.prd_id AS product_id,
    pri.prd_key AS product_number,
    pri.prd_nm AS product_name,
    pri.cat_id AS category_id,
    pd.cat AS category,
    pd.subcat AS subcategory,
    pd.maintenance,
    pri.prd_cost AS cost,
    pri.prd_line AS product_line,
    pri.prd_start_dt AS start_date

FROM silver.crm_prd_info AS pri

LEFT JOIN silver.erp_px_cat_g1v2 AS pd
    ON pri.cat_id = pd.id

WHERE pri.prd_end_dt IS NULL;
GO

PRINT 'gold.dim_products created successfully.';
GO


-- =============================================
-- STEP 4: CREATE SALES FACT VIEW
-- =============================================

PRINT 'Creating gold.fact_sales...';
GO

CREATE VIEW gold.fact_sales AS
SELECT
    sd.sls_ord_num AS order_number,
    pr.product_key,
    cs.customer_key,
    sd.sls_order_dt AS order_date,
    sd.sls_ship_dt AS shipping_date,
    sd.sls_due_dt AS due_date,
    sd.sls_sales AS sales_amount,
    sd.sls_quantity AS quantity,
    sd.sls_price AS price

FROM silver.crm_sales_details AS sd

LEFT JOIN gold.dim_products AS pr
    ON sd.sls_prd_key = pr.product_number

LEFT JOIN gold.dim_customers AS cs
    ON sd.sls_cust_id = cs.customer_id;
GO

PRINT 'gold.fact_sales created successfully.';
GO


-- =============================================
-- STEP 5: COMPLETION MESSAGE
-- =============================================

PRINT '============================================';
PRINT 'GOLD LAYER VIEWS CREATED SUCCESSFULLY!';
PRINT '============================================';
