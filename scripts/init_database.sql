-- =========================================================
-- STEP 1: Switch to the master database
-- =========================================================

USE master;
GO

-- WARNING:
-- Dropping a database permanently deletes all its tables,
-- views, stored procedures, and data.
-- Make sure you do not need the existing database before proceeding.

-- =========================================================
-- STEP 2: Check whether the DataWareHouse database exists
-- =========================================================

IF EXISTS (SELECT 1 FROM sys.databases WHERE name = 'DataWareHouse')
BEGIN 
    -- Drop the existing database to create a fresh one
    DROP DATABASE DataWareHouse;
END;
GO

-- =========================================================
-- STEP 3: Create a new DataWareHouse database
-- =========================================================

CREATE DATABASE DataWareHouse;
GO

-- =========================================================
-- STEP 4: Switch to the newly created database
-- =========================================================

USE DataWareHouse;
GO

-- =========================================================
-- STEP 5: Create schemas for the Medallion Architecture
-- =========================================================

-- Bronze Layer: Stores raw data directly from source systems
CREATE SCHEMA bronze;
GO

-- Silver Layer: Stores cleaned, validated, and transformed data
CREATE SCHEMA silver;
GO

-- Gold Layer: Stores business-ready data for reporting and analytics
CREATE SCHEMA gold;
GO

-- =========================================================
-- DATABASE INITIALIZATION COMPLETED
-- =========================================================