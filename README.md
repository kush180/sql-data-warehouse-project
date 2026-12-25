# SQL Server Data Warehouse & ETL Pipeline

An end-to-end **SQL Server data warehouse** built with **T-SQL** and the **Medallion Architecture**. The project ingests raw CRM and ERP CSV files, transforms and standardizes the data through stored procedures, and exposes an analytics-ready **Star Schema** through the Gold layer.

The pipeline is organized into three layers:

- **Bronze** — raw source data loaded from CSV files.
- **Silver** — cleaned, standardized, deduplicated, and enriched data.
- **Gold** — business-facing fact and dimension views for analytics.

---

## Table of Contents

- [Project Highlights](#project-highlights)
- [Architecture](#architecture)
- [Data Sources and Lineage](#data-sources-and-lineage)
- [Gold Layer Data Model](#gold-layer-data-model)
- [ETL and Data Quality](#etl-and-data-quality)
- [Repository Structure](#repository-structure)
- [Getting Started](#getting-started)
- [Running the Pipeline](#running-the-pipeline)
- [Validation](#validation)
- [Technology Stack](#technology-stack)
- [Notes and Limitations](#notes-and-limitations)

---

## Project Highlights

- Implements a three-layer **Medallion Architecture** in Microsoft SQL Server.
- Loads six source datasets from CRM and ERP systems using `BULK INSERT`.
- Uses stored procedures to organize Bronze and Silver layer loading.
- Applies data-cleaning rules for nulls, duplicates, inconsistent values, dates, and identifiers.
- Uses SQL transactions and `TRY...CATCH` error handling in the Silver loading process.
- Adds data warehouse audit metadata to transformed records.
- Builds a **Star Schema** with one sales fact view and two dimension views.
- Includes architecture, lineage, source relationship, and dimensional model diagrams.

---

## Architecture

The warehouse is implemented in the `DataWareHouse` database. Each layer has its own schema and responsibility.

![Medallion Architecture](docs/data_architecture.png)

| Layer | Schema | Storage | Load approach | Responsibility |
|---|---|---|---|---|
| **Bronze** | `bronze` | Tables | Full refresh using `TRUNCATE` and `BULK INSERT` | Stores source data with minimal transformation. |
| **Silver** | `silver` | Tables | Full refresh using `TRUNCATE` and `INSERT` | Cleans, standardizes, deduplicates, and enriches source data. |
| **Gold** | `gold` | Views | Query-time transformation | Presents integrated data in a business-friendly Star Schema. |

### End-to-end data flow

![Data Flow](docs/data_flow.png)

---

## Data Sources and Lineage

The project combines data from two source systems. Each system contributes three CSV files.

![Source System Overview](docs/high_level_overview.png)

| Source system | File | Subject area |
|---|---|---|
| CRM | `cust_info.csv` | Customer profile information |
| CRM | `prd_info.csv` | Product information |
| CRM | `sales_details.csv` | Sales transactions |
| ERP | `CUST_AZ12.csv` | Customer demographic information |
| ERP | `LOC_A101.csv` | Customer location information |
| ERP | `PX_CAT_G1V2.csv` | Product category information |

The six files are first loaded into the Bronze layer. Their corresponding Silver tables hold the transformed data used by the Gold views.

---

## Gold Layer Data Model

The Gold layer contains three views designed for reporting, BI tools, and analytical SQL queries.

![Gold Layer Star Schema](docs/star_schema.png)

### `gold.fact_sales` — Fact view

Contains sales transactions and links each transaction to the customer and product dimensions.

- **Dimension keys:** `product_key`, `customer_key`
- **Transaction attributes:** `order_number`, `order_date`, `shipping_date`, `due_date`
- **Measures:** `sales_amount`, `quantity`, `price`

### `gold.dim_customers` — Customer dimension

Combines CRM customer profile data with ERP demographic and location information.

- **Primary key:** `customer_key`, generated using `ROW_NUMBER()`
- **Attributes:** `customer_id`, `customer_number`, `first_name`, `last_name`, `country`, `gender`, `birthdate`, `marital_status`, `create_date`
- **Integration rule:** CRM gender is prioritized, with ERP gender used as a fallback.

### `gold.dim_products` — Product dimension

Combines active CRM product records with ERP product category metadata.

- **Primary key:** `product_key`, generated using `ROW_NUMBER()`
- **Attributes:** `product_id`, `product_number`, `product_name`, `category_id`, `category`, `subcategory`, `maintenance`, `cost`, `product_line`, `start_date`
- **Product filter:** Includes current product records where `prd_end_dt IS NULL`.

---

## ETL and Data Quality

The Bronze and Silver loading processes are organized into stored procedures. The Silver transformation procedure uses an explicit SQL transaction with `TRY...CATCH` error handling and records per-table execution timing.

### CRM transformations

| Silver table | Transformation rules |
|---|---|
| `silver.crm_cust_info` | Removes rows with a null customer ID; removes duplicate customer records by retaining the latest `cst_create_date`; trims first and last names; maps marital status (`S` → `Single`, `M` → `Married`) and gender (`F` → `Female`, `M` → `Male`), with other values mapped to `n/a`. |
| `silver.crm_prd_info` | Splits the product key into category and product identifiers; replaces null product costs with `0`; standardizes product line codes; derives product end dates with `LEAD()` based on the next product start date. |
| `silver.crm_sales_details` | Converts `YYYYMMDD` integer values to SQL `DATE`; handles invalid or zero date values as `NULL`; recalculates missing, negative, or inconsistent sales amounts; derives missing prices while protecting against division by zero. |

### ERP transformations

| Silver table | Transformation rules |
|---|---|
| `silver.erp_cust_az12` | Removes the `NAS` prefix from customer IDs to align them with CRM keys; sets future birthdates to `NULL`; standardizes gender values. |
| `silver.erp_loc_a101` | Removes hyphens from customer IDs to align them with CRM keys; standardizes country values such as `US`/`USA` to `United States` and `DE` to `Germany`; maps null or blank country values to `n/a`. |
| `silver.erp_px_cat_g1v2` | Loads product category data from Bronze and adds the `dwh_create_date` audit timestamp. |

---

## Repository Structure

```text
.
├── datasets/
│   ├── source_crm/
│   │   ├── cust_info.csv
│   │   ├── prd_info.csv
│   │   └── sales_details.csv
│   └── source_erp/
│       ├── CUST_AZ12.csv
│       ├── LOC_A101.csv
│       └── PX_CAT_G1V2.csv
├── docs/
│   ├── data_architecture.png
│   ├── data_flow.png
│   ├── high_level_overview.png
│   └── star_schema.png
├── scripts/
│   ├── init_database.sql
│   ├── bronze/
│   │   ├── ddl_bronze.sql
│   │   └── data_load_bronze_proc.sql
│   ├── silver/
│   │   ├── ddl_silver.sql
│   │   └── data_load_silver_proc.sql
│   └── gold/
│       └── ddl_gold.sql
└── README.md
```

---

## Getting Started

### Prerequisites

- **Microsoft SQL Server** — Express, Developer, or Standard Edition.
- **SQL Server Management Studio (SSMS)** or **Azure Data Studio**.
- Access to the project CSV files.
- Permission for the SQL Server service to read the CSV files used by `BULK INSERT`.

### 1. Clone the repository

```bash
git clone <repository-url>
cd <repository-folder>
```

Replace the placeholders with your repository URL and folder name.

### 2. Initialize the database

Open and execute:

```text
scripts/init_database.sql
```

This creates the `DataWareHouse` database and the `bronze`, `silver`, and `gold` schemas.

> **Warning:** The initialization script drops the `DataWareHouse` database if it already exists. Back up any data you need before running it.

### 3. Create the Bronze tables and load source data

1. Execute `scripts/bronze/ddl_bronze.sql`.
2. Open `scripts/bronze/data_load_bronze_proc.sql`.
3. Update the file paths in each `BULK INSERT` statement to the actual locations of the six CSV files on your machine.
4. Execute the procedure script to create the loader.
5. Run the loader:

```sql
EXEC bronze.load_bronze;
```

### 4. Create the Silver tables and run transformations

1. Execute `scripts/silver/ddl_silver.sql`.
2. Execute `scripts/silver/data_load_silver_proc.sql` to create the Silver loading procedure.
3. Run the procedure:

```sql
EXEC silver.load_silver;
```

### 5. Create the Gold views

Execute:

```text
scripts/gold/ddl_gold.sql
```

This creates:

- `gold.dim_customers`
- `gold.dim_products`
- `gold.fact_sales`

### Execution order at a glance

| Order | Script / command | Result |
|---:|---|---|
| 1 | `scripts/init_database.sql` | Database and schemas created |
| 2 | `scripts/bronze/ddl_bronze.sql` | Bronze tables created |
| 3 | `scripts/bronze/data_load_bronze_proc.sql` | Bronze loader created |
| 4 | `EXEC bronze.load_bronze;` | CRM and ERP CSV data loaded |
| 5 | `scripts/silver/ddl_silver.sql` | Silver tables created |
| 6 | `scripts/silver/data_load_silver_proc.sql` | Silver loader created |
| 7 | `EXEC silver.load_silver;` | Data cleansed and transformed |
| 8 | `scripts/gold/ddl_gold.sql` | Gold analytical views created |

---

## Validation

After creating the Gold views, run basic checks to inspect the output and verify key relationships.

```sql
-- Inspect the fact and dimension views
SELECT * FROM gold.fact_sales;
SELECT * FROM gold.dim_customers;
SELECT * FROM gold.dim_products;

-- Check for fact rows whose product key has no matching dimension row
SELECT *
FROM gold.fact_sales
WHERE product_key NOT IN (
    SELECT product_key
    FROM gold.dim_products
);

-- Check for fact rows whose customer key has no matching dimension row
SELECT *
FROM gold.fact_sales
WHERE customer_key NOT IN (
    SELECT customer_key
    FROM gold.dim_customers
);

-- Check whether customer IDs are duplicated in the customer dimension
SELECT customer_id
FROM gold.dim_customers
GROUP BY customer_id
HAVING COUNT(*) > 1;

-- Review the gender values in the customer dimension
SELECT DISTINCT gender
FROM gold.dim_customers;
```

For nullable keys, consider using `NOT EXISTS` instead of `NOT IN` when adapting these checks, since `NULL` values can affect `NOT IN` results.

---

## Technology Stack

| Area | Tools and concepts |
|---|---|
| Database | Microsoft SQL Server |
| Query language | T-SQL |
| Data ingestion | `BULK INSERT`, CSV files |
| ETL | Stored procedures, `INSERT`, `TRUNCATE` |
| Error handling | Transactions, `TRY...CATCH`, `ROLLBACK` |
| Data transformation | `CASE`, `TRIM`, `ROW_NUMBER()`, `LEAD()`, `TRY_CONVERT()` |
| Data architecture | Medallion Architecture |
| Data modeling | Dimensional modeling, Star Schema |

---

## Notes and Limitations

- The Bronze and Silver layers use full-refresh loading rather than incremental loading.
- Gold objects are views, so their results are computed when queried rather than stored as separately materialized tables.
- The paths used in `BULK INSERT` are machine-specific and must be updated before running the Bronze loader.
- The initialization script is destructive if a database named `DataWareHouse` already exists.
- The project provides a SQL-based warehouse foundation; BI dashboards and downstream reporting can be built on top of the Gold views.
