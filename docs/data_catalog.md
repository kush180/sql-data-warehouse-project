# Data Catalog — SQL Server Data Warehouse

This document describes the datasets, database objects, key attributes, transformations, and relationships in the `DataWareHouse` project.

The catalog follows the project's **Bronze → Silver → Gold** Medallion Architecture.

> **Documentation scope:** This catalog is based on the project README and the SQL object/column names documented there. Exact SQL data types, nullability, complete source-column inventories, and some physical key constraints are not specified in that material. Those details are intentionally marked as requiring confirmation from the corresponding DDL scripts rather than being guessed.

---

## Table of Contents

- [1. Database Overview](#1-database-overview)
- [2. Source Systems](#2-source-systems)
- [3. Bronze Layer](#3-bronze-layer)
- [4. Silver Layer](#4-silver-layer)
- [5. Gold Layer](#5-gold-layer)
- [6. Key Relationships](#6-key-relationships)
- [7. Business Rules and Standardization](#7-business-rules-and-standardization)
- [8. Audit and Operational Metadata](#8-audit-and-operational-metadata)
- [9. Data Quality Checks](#9-data-quality-checks)
- [10. Catalog Maintenance](#10-catalog-maintenance)

---

## 1. Database Overview

| Property | Description |
|---|---|
| Database | `DataWareHouse` |
| Database platform | Microsoft SQL Server |
| Architecture | Medallion Architecture |
| Schemas | `bronze`, `silver`, `gold` |
| Source systems | CRM and ERP |
| Source format | CSV |
| Ingestion | SQL Server `BULK INSERT` |
| Transformation | T-SQL stored procedures |
| Gold model | Star Schema |
| Gold objects | `gold.fact_sales`, `gold.dim_customers`, `gold.dim_products` |

### Layer responsibilities

| Layer | Object type | Purpose | Loading approach |
|---|---|---|---|
| Bronze | Tables | Preserve source data in its raw/staging form. | Full refresh using `TRUNCATE` and `BULK INSERT`. |
| Silver | Tables | Clean, standardize, deduplicate, and enrich data. | Full refresh using `TRUNCATE` and `INSERT`. |
| Gold | Views | Expose integrated business entities for analytics. | Virtual views queried from Silver data. |

---

## 2. Source Systems

The warehouse receives six CSV datasets from two operational source systems.

### CRM

| Source file | Subject area | Target Bronze object | Target Silver object |
|---|---|---|---|
| `cust_info.csv` | Customer profile | `bronze.crm_cust_info` | `silver.crm_cust_info` |
| `prd_info.csv` | Product information | `bronze.crm_prd_info` | `silver.crm_prd_info` |
| `sales_details.csv` | Sales transactions | `bronze.crm_sales_details` | `silver.crm_sales_details` |

### ERP

| Source file | Subject area | Target Bronze object | Target Silver object |
|---|---|---|---|
| `CUST_AZ12.csv` | Customer demographic information | `bronze.erp_cust_az12` | `silver.erp_cust_az12` |
| `LOC_A101.csv` | Customer location information | `bronze.erp_loc_a101` | `silver.erp_loc_a101` |
| `PX_CAT_G1V2.csv` | Product category information | `bronze.erp_px_cat_g1v2` | `silver.erp_px_cat_g1v2` |

---

## 3. Bronze Layer

**Schema:** `bronze`

The Bronze layer stores data ingested from the CRM and ERP CSV files. It is the initial landing layer and is not intended to be the primary source for business reporting.

| Table | Source | Description |
|---|---|---|
| `bronze.crm_cust_info` | CRM — `cust_info.csv` | Raw customer profile records. |
| `bronze.crm_prd_info` | CRM — `prd_info.csv` | Raw product records and product attributes. |
| `bronze.crm_sales_details` | CRM — `sales_details.csv` | Raw sales transaction records. |
| `bronze.erp_cust_az12` | ERP — `CUST_AZ12.csv` | Raw customer demographic records. |
| `bronze.erp_loc_a101` | ERP — `LOC_A101.csv` | Raw customer location records. |
| `bronze.erp_px_cat_g1v2` | ERP — `PX_CAT_G1V2.csv` | Raw product category records. |

### Bronze data handling

- Source records are loaded using `BULK INSERT`.
- The Bronze loader is organized in `bronze.load_bronze`.
- The load process uses a full-refresh approach.
- Source-specific file paths must be configured in the loader procedure.
- Data is retained in a staging form for downstream transformation.

### Bronze column inventory

The README identifies the six Bronze tables and their source files, but does not provide a complete column-by-column DDL inventory for all six tables. Refer to `scripts/bronze/ddl_bronze.sql` for authoritative column names, SQL data types, and nullability.

---

## 4. Silver Layer

**Schema:** `silver`

The Silver layer contains cleaned and standardized versions of the source datasets. Transformations are implemented in `silver.load_silver`.

### 4.1 `silver.crm_cust_info`

**Source:** `bronze.crm_cust_info`  
**Business area:** Customer profile

| Column | Description |
|---|---|
| `cst_id` | Customer identifier. Used to identify and deduplicate customer records. |
| `cst_key` | Customer business key used to align CRM customer data with ERP records. |
| `cst_firstname` | Customer first name; leading and trailing whitespace is removed. |
| `cst_lastname` | Customer last name; leading and trailing whitespace is removed. |
| `cst_marital_status` | Standardized marital status. |
| `cst_gndr` | Standardized customer gender. |
| `cst_create_date` | Customer record creation date; used to select the latest record during deduplication. |

**Transformation rules**

- Rows with `NULL` `cst_id` are excluded.
- Duplicate records are evaluated using `ROW_NUMBER()` partitioned by `cst_id`, ordered by `cst_create_date` descending. The latest record is retained.
- First and last names are trimmed.
- Marital status is mapped: `S` → `Single`, `M` → `Married`, other values → `n/a`.
- Gender is mapped: `F` → `Female`, `M` → `Male`, other values → `n/a`.

### 4.2 `silver.crm_prd_info`

**Source:** `bronze.crm_prd_info`  
**Business area:** Product

| Column | Description |
|---|---|
| `prd_id` | Product identifier. |
| `prd_key` | Cleaned product business key. |
| `cat_id` | Product category identifier derived from the source product key. |
| `prd_nm` | Product name. |
| `prd_cost` | Product cost; null values are replaced with `0`. |
| `prd_line` | Standardized product line. |
| `prd_start_dt` | Product record start date. |
| `prd_end_dt` | Derived product record end date based on the next start date for the same product key. |

**Transformation rules**

- The source `prd_key` is split into a category identifier and product key.
- The first five characters are used for `cat_id`, with `-` replaced by `_`.
- The cleaned product key is derived from the source key starting at character seven.
- Null `prd_cost` values are replaced with `0`.
- Product line codes are standardized:
  - `R` → `Road`
  - `S` → `other sales`
  - `M` → `Mountain`
  - `T` → `Touring`
  - Other values → `n/a`
- `prd_end_dt` is derived using `LEAD(prd_start_dt)` over each product key, subtracting one day from the next start date.

### 4.3 `silver.crm_sales_details`

**Source:** `bronze.crm_sales_details`  
**Business area:** Sales transactions

| Column | Description |
|---|---|
| `sls_order_num` | Sales order number. Confirm the exact source column spelling in the DDL. |
| `sls_prd_key` | Product business key associated with the transaction. |
| `sls_cust_id` | Customer identifier associated with the transaction. |
| `sls_order_dt` | Order date converted from the source integer date representation. |
| `sls_ship_dt` | Shipping date converted from the source integer date representation. |
| `sls_due_dt` | Due date converted from the source integer date representation. |
| `sls_sales` | Sales amount; recalculated when missing, negative, or inconsistent. |
| `sls_quantity` | Quantity sold. |
| `sls_price` | Unit price; derived when missing and converted to an absolute value when negative. |

**Transformation rules**

- Integer dates in `YYYYMMDD` format are converted to SQL `DATE` using `TRY_CONVERT` with style `112`.
- Invalid date lengths and zero date values are converted to `NULL`.
- Missing, negative, or inconsistent sales amounts are recalculated as:

  ```sql
  sls_quantity * ABS(sls_price)
  ```

- Missing prices are derived as:

  ```sql
  sls_sales / NULLIF(sls_quantity, 0)
  ```

- `NULLIF` prevents division by zero.
- Negative prices are converted using `ABS()`.

> Confirm the exact sales column names against `scripts/silver/ddl_silver.sql` before using this section as a formal schema contract. In particular, the order-number field's exact spelling should be taken from the DDL.

### 4.4 `silver.erp_cust_az12`

**Source:** `bronze.erp_cust_az12`  
**Business area:** Customer demographics

| Column | Description |
|---|---|
| `cid` | ERP customer identifier; the `NAS` prefix is removed to align it with the CRM customer key. |
| `bdate` | Customer birthdate; future dates are set to `NULL`. |
| `gen` | Standardized gender. |

**Transformation rules**

- Removes the `NAS` prefix from `cid`.
- Sets `bdate` to `NULL` when it is later than the current date.
- Standardizes gender:
  - `F` or `Female` → `Female`
  - `M` or `Male` → `Male`
  - Other values → `n/a`

### 4.5 `silver.erp_loc_a101`

**Source:** `bronze.erp_loc_a101`  
**Business area:** Customer geography

| Column | Description |
|---|---|
| `cid` | ERP customer identifier; hyphens are removed to align it with the CRM customer key. |
| `cntry` | Standardized country name. |

**Transformation rules**

- Removes hyphens (`-`) from `cid`.
- Standardizes country values:
  - `US` or `USA` → `United States`
  - `DE` → `Germany`
  - `NULL` or blank → `n/a`

### 4.6 `silver.erp_px_cat_g1v2`

**Source:** `bronze.erp_px_cat_g1v2`  
**Business area:** Product categorization

This table contains ERP product category metadata used to enrich product records in the Gold product dimension.

| Attribute | Description |
|---|---|
| Source category attributes | Product category, subcategory, and maintenance metadata used by the Gold product dimension. |
| `dwh_create_date` | Data warehouse audit timestamp added during loading. |

The exact source column names and data types should be taken from `scripts/silver/ddl_silver.sql`.

---

## 5. Gold Layer

**Schema:** `gold`

The Gold layer exposes three analytical views. These views integrate Silver data into a Star Schema.

### 5.1 `gold.fact_sales`

**Object type:** View  
**Business process:** Sales  
**Grain:** One row per sales transaction at the grain represented by the source sales records. Confirm the exact uniqueness rule against the source data.

| Attribute | Role | Description |
|---|---|---|
| `product_key` | Foreign key | Links the sales record to `gold.dim_products`. |
| `customer_key` | Foreign key | Links the sales record to `gold.dim_customers`. |
| `order_number` | Dimension attribute | Sales order identifier. |
| `order_date` | Date attribute | Date the order was placed. |
| `shipping_date` | Date attribute | Date the order was shipped. |
| `due_date` | Date attribute | Due date associated with the order. |
| `sales_amount` | Measure | Sales amount for the transaction. |
| `quantity` | Measure | Quantity sold. |
| `price` | Measure | Price associated with the transaction. |

**Typical analytical use cases**

- Total sales by customer.
- Sales by product and product category.
- Quantity sold by product.
- Sales trends by order date.
- Comparison of order, shipping, and due dates.

### 5.2 `gold.dim_customers`

**Object type:** View  
**Business entity:** Customer

Combines CRM customer profiles with ERP demographic and location information.

| Attribute | Role | Description |
|---|---|---|
| `customer_key` | Surrogate key | Generated using `ROW_NUMBER()`; used by the fact view. |
| `customer_id` | Business identifier | Customer identifier. |
| `customer_number` | Business identifier | Customer number derived from the source customer information. |
| `first_name` | Descriptive attribute | Customer first name. |
| `last_name` | Descriptive attribute | Customer last name. |
| `country` | Geographic attribute | Customer country, enriched from ERP location data. |
| `gender` | Descriptive attribute | Customer gender; CRM value is prioritized, with ERP as fallback. |
| `birthdate` | Descriptive attribute | Customer birthdate from ERP demographic data. |
| `marital_status` | Descriptive attribute | Standardized marital status from CRM. |
| `create_date` | Date attribute | Customer record creation date. |

**Source mapping**

| Gold attribute | Source |
|---|---|
| `customer_key` | Generated in the Gold view using `ROW_NUMBER()` |
| Customer profile attributes | `silver.crm_cust_info` |
| `birthdate` | `silver.erp_cust_az12` |
| ERP gender fallback | `silver.erp_cust_az12` |
| `country` | `silver.erp_loc_a101` |

### 5.3 `gold.dim_products`

**Object type:** View  
**Business entity:** Product

Combines active CRM product records with ERP category metadata.

| Attribute | Role | Description |
|---|---|---|
| `product_key` | Surrogate key | Generated using `ROW_NUMBER()`; used by the fact view. |
| `product_id` | Business identifier | Product identifier. |
| `product_number` | Business identifier | Product number derived from the CRM product key. |
| `product_name` | Descriptive attribute | Product name. |
| `category_id` | Category identifier | Product category identifier. |
| `category` | Descriptive attribute | Product category. |
| `subcategory` | Descriptive attribute | Product subcategory. |
| `maintenance` | Descriptive attribute | Product maintenance metadata. |
| `cost` | Numeric attribute | Product cost. |
| `product_line` | Descriptive attribute | Standardized product line. |
| `start_date` | Date attribute | Product record start date. |

**Source mapping**

| Gold attribute group | Source |
|---|---|
| Product identifiers and descriptive attributes | `silver.crm_prd_info` |
| Category, subcategory, and maintenance metadata | `silver.erp_px_cat_g1v2` |
| Active product filter | `prd_end_dt IS NULL` |

---

## 6. Key Relationships

The Gold Star Schema connects the sales fact view to its customer and product dimensions.

```text
                 gold.dim_customers
                 ------------------
                 customer_key (PK)
                        |
                        | 1
                        |
                        | *
                  gold.fact_sales
                  ----------------
                  customer_key (FK)
                  product_key  (FK)
                        |
                        | *
                        |
                        | 1
                  gold.dim_products
                  -----------------
                  product_key (PK)
```

### Relationship summary

| From | To | Join attributes | Purpose |
|---|---|---|---|
| `gold.fact_sales` | `gold.dim_customers` | `customer_key` | Associates each sales record with a customer. |
| `gold.fact_sales` | `gold.dim_products` | `product_key` | Associates each sales record with a product. |
| `silver.crm_cust_info` | `silver.erp_cust_az12` | Normalized CRM customer key and ERP `cid` | Enriches customer records with demographic information. |
| `silver.crm_cust_info` | `silver.erp_loc_a101` | Normalized CRM customer key and ERP `cid` | Enriches customer records with location information. |
| `silver.crm_prd_info` | `silver.erp_px_cat_g1v2` | Product category identifier | Enriches products with category metadata. |
| `silver.crm_sales_details` | Customer and product data | Customer and product business identifiers | Supplies transaction records for the Gold fact view. |

> The table describes the intended logical relationships. It does not claim that physical foreign-key constraints are enforced on the views.

---

## 7. Business Rules and Standardization

| Data area | Rule |
|---|---|
| Customer deduplication | Retain the latest CRM customer record by `cst_create_date` for each `cst_id`. |
| Customer names | Trim leading and trailing whitespace. |
| Marital status | Map `S` to `Single`, `M` to `Married`, and other values to `n/a`. |
| Gender | Standardize recognized CRM and ERP gender codes to `Female` and `Male`; other values become `n/a`. |
| Product category key | Derive `cat_id` from the first five characters of the CRM product key and replace hyphens with underscores. |
| Product key | Derive the cleaned product key from the source key starting at character seven. |
| Product cost | Replace null CRM product costs with `0`. |
| Product line | Map recognized product line codes to descriptive labels. |
| Product validity | Derive product end dates using the next start date for the same product key. |
| Sales dates | Convert valid `YYYYMMDD` integer values to SQL dates; invalid and zero values become `NULL`. |
| Sales amount | Recalculate missing, negative, or inconsistent values from quantity and absolute price. |
| Sales price | Derive missing prices using sales divided by nonzero quantity; normalize negative prices. |
| ERP customer ID | Remove the `NAS` prefix from demographic customer IDs. |
| ERP location ID | Remove hyphens from location customer IDs. |
| Birthdate | Set future birthdates to `NULL`. |
| Country | Normalize supported country codes and map blank/null values to `n/a`. |
| Active products | Include records with `prd_end_dt IS NULL` in the Gold product dimension. |

---

## 8. Audit and Operational Metadata

| Metadata | Location | Purpose |
|---|---|---|
| `dwh_create_date` | Silver tables, as documented for the ERP category table and Silver loading process | Records when data is created/loaded in the warehouse. |
| Execution duration | Silver loading procedure | Tracks the time taken to process each table. |
| Error handling | Silver loading procedure | Uses `TRY...CATCH` to handle failures. |
| Transaction status | Silver loading procedure | Uses `BEGIN TRANSACTION`, `COMMIT`, and `ROLLBACK` to control the load as a transaction. |

The exact implementation and column coverage of audit metadata should be verified in the Silver DDL and procedure.

---

## 9. Data Quality Checks

The following checks are useful after the Gold views have been created.

```sql
-- Inspect Gold objects
SELECT * FROM gold.fact_sales;
SELECT * FROM gold.dim_customers;
SELECT * FROM gold.dim_products;

-- Identify sales records without a matching product dimension record
SELECT *
FROM gold.fact_sales AS f
WHERE NOT EXISTS (
    SELECT 1
    FROM gold.dim_products AS p
    WHERE p.product_key = f.product_key
);

-- Identify sales records without a matching customer dimension record
SELECT *
FROM gold.fact_sales AS f
WHERE NOT EXISTS (
    SELECT 1
    FROM gold.dim_customers AS c
    WHERE c.customer_key = f.customer_key
);

-- Check for duplicate customer business identifiers
SELECT customer_id
FROM gold.dim_customers
GROUP BY customer_id
HAVING COUNT(*) > 1;

-- Review standardized gender values
SELECT DISTINCT gender
FROM gold.dim_customers;
```

These are validation queries, not a guarantee that the data is free of quality issues. Review returned rows and determine whether any exceptions are expected.

---

## 10. Catalog Maintenance

Update this catalog whenever the warehouse schema or transformation logic changes.

Recommended maintenance checklist:

- [ ] Verify column names against the latest Bronze and Silver DDL scripts.
- [ ] Document SQL data types, lengths, precision, and scale.
- [ ] Document nullability and default values.
- [ ] Identify primary keys, unique constraints, and physical foreign keys where applicable.
- [ ] Confirm the grain of each fact table or view.
- [ ] Record any changes to transformation and standardization rules.
- [ ] Update source-to-target mappings when new source fields are introduced.
- [ ] Update this document when Gold view attributes or relationships change.

### Related project documentation

- `README.md` — project overview, architecture, setup, and execution instructions.
- `scripts/bronze/ddl_bronze.sql` — Bronze table definitions.
- `scripts/silver/ddl_silver.sql` — Silver table definitions.
- `scripts/gold/ddl_gold.sql` — Gold view definitions.
- `scripts/bronze/data_load_bronze_proc.sql` — Bronze ingestion procedure.
- `scripts/silver/data_load_silver_proc.sql` — Silver transformation procedure.
