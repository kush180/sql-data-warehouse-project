
/*
===============================================================================
Database: DataWareHouse
Schema: Gold
Purpose: Data Quality Checks and Validation
===============================================================================

This script performs validation checks on the Gold layer views.

Checks:
    1. Referential integrity between fact and dimension tables.
    2. Duplicate customer records.
    3. Distinct gender values.

Usage:
    Run this script after creating and loading the Gold layer views.

===============================================================================
*/


-- =============================================
-- STEP 1: CHECK FACT-DIMENSION INTEGRITY
-- =============================================

-- Check for unmatched product keys in fact_sales

SELECT *
FROM gold.fact_sales
WHERE product_key NOT IN (
    SELECT product_key
    FROM gold.dim_products
);


-- Check for unmatched customer keys in fact_sales

SELECT *
FROM gold.fact_sales
WHERE customer_key NOT IN (
    SELECT customer_key
    FROM gold.dim_customers
);


-- =============================================
-- STEP 2: CHECK CUSTOMER DIMENSION
-- =============================================

-- Check for duplicate customer IDs

SELECT
    customer_id
FROM gold.dim_customers
GROUP BY customer_id
HAVING COUNT(*) > 1;


-- =============================================
-- STEP 3: CHECK DISTINCT GENDER VALUES
-- =============================================

SELECT DISTINCT
    gender
FROM gold.dim_customers;


-- =============================================
-- END OF VALIDATION
-- =============================================

PRINT 'Gold layer validation checks completed.';
