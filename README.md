# Sprint 2 - Task 2: BL_DM Dimension Loading

## Overview

This project implements ETL logic for loading dimensional data from the
`BL_3NF` layer into the `BL_DM` star-schema layer in PostgreSQL.

The solution extends the ETL framework created in Sprint 2 Task 1 and uses
PL/pgSQL procedures, centralized logging, UPSERT logic, cursors, composite
types, dynamic SQL, repeatable loads, and SCD Type 2 processing.

## Data Flow

```text
Source CSV
    |
    v
External / Source Layer
    |
    v
BL_3NF
    |
    v
BL_CL Procedures
    |
    v
BL_DM Dimensions
```

## Implemented Dimension Procedures

The following procedures were created in the `BL_CL` schema:

- `bl_cl.prc_load_dim_payment_types`
- `bl_cl.prc_load_dim_ship_modes`
- `bl_cl.prc_load_dim_employees`
- `bl_cl.prc_load_dim_products`
- `bl_cl.prc_load_dim_dates`
- `bl_cl.prc_load_dim_customers`

Each procedure loads one dimension and writes execution information to the
centralized `bl_cl.etl_log` table through `bl_cl.prc_log_etl`.

## Assignment Requirements Implemented

### UPSERT

UPSERT logic is used for repeatable dimensional loading. Existing rows are
updated only when tracked attributes actually change.

This prevents unnecessary updates and allows repeated execution to produce
`rows_affected = 0` when source data has not changed.

### Cursor FOR Loop

`prc_load_dim_ship_modes` demonstrates a PL/pgSQL cursor-style `FOR` loop.

### Composite Type

A custom PostgreSQL composite type is defined as:

`bl_cl.type_dim_employee`

It is used by `prc_load_dim_employees`.

### Cursor Variable

`prc_load_dim_products` uses an explicit cursor with:

`OPEN`, `FETCH`, and `CLOSE`.

The procedure joins normalized product, subcategory, and category tables from
`BL_3NF` and loads the flattened `DIM_PRODUCTS` dimension.

### Dynamic SQL

`prc_load_dim_dates` uses dynamic SQL through `EXECUTE`.

The date dimension is generated for the range 2020-01-01 through 2030-12-31.
Existing dates are ignored through conflict handling, making the procedure
repeatable.

### SCD Type 2

`prc_load_dim_customers` propagates SCD Type 2 customer history from
`bl_3nf.ce_customers_scd` into `bl_dm.dim_customers`.

Customer data is flattened from the following normalized BL_3NF structure:

```text
CE_CUSTOMERS_SCD
    |
    +-- CE_CUSTOMER_SEGMENTS
    |
    +-- CE_ADDRESSES
            |
            +-- CE_CITIES
                    |
                    +-- CE_STATES
                            |
                            +-- CE_REGIONS
                                    |
                                    +-- CE_COUNTRIES
```

The SCD2 version key is:

```text
source_system
+ source_entity
+ customer_src_id
+ start_dt
```

## SCD2 Validation Scenario

Customer `AO-10810` (`Anthony O'Donnell`) was used for the SCD Type 2 test.

The original source value was:

```text
Anthony O'Donnell
```

An additional test CSV was created where the customer name was changed to:

```text
Anthony O'Donnell Updated
```

The original source CSV was not modified.

The changed data was propagated through the pipeline and produced the following
history in both BL_3NF and BL_DM:

```text
Anthony O'Donnell
2026-08-07 -> 2026-08-07
is_active = N

Anthony O'Donnell Updated
2026-08-08 -> 9999-12-31
is_active = Y
```

The SCD2 change execution affected two BL_DM rows:

- one existing historical version was updated;
- one new current version was inserted.

A subsequent execution affected `0` rows, confirming repeatability.

Because the initial warehouse load and the SCD2 validation were executed on the
same calendar day, the initial version of the selected test customer was
backdated by one day. This simulated a realistic day-to-day SCD2 change and
prevented an invalid date interval when the previous version was closed with
`CURRENT_DATE - 1`.

## Final BL_DM Row Counts

After validation:

| Dimension | Row Count |
|---|---:|
| DIM_CUSTOMERS | 795 |
| DIM_DATES | 4019 |
| DIM_EMPLOYEES | 6 |
| DIM_PAYMENT_TYPES | 3 |
| DIM_PRODUCTS | 1896 |
| DIM_SHIP_MODES | 5 |

The additional customer row represents the new historical SCD2 version created
during the validation scenario.

## Data Quality Validation

Final validation confirmed:

- exactly one `-1` unknown record exists in every dimension;
- no duplicate SCD1 business keys exist;
- no duplicate customer SCD2 version keys exist;
- no customer has more than one active SCD2 version;
- no customer has an invalid `end_dt < start_dt` range;
- active customer versions use the open-ended `9999-12-31` date;
- no duplicate dates exist in `DIM_DATES`;
- no BL_DM ETL error logs were produced.

## Repeatability

After the dimensional layer had been fully loaded, the complete runner was
executed again.

All six dimension procedures completed successfully with:

```text
rows_affected = 0
```

This confirms that the dimensional loading process is idempotent for unchanged
source data.

## Project Structure

```text
Sprint2Task2/
|
|-- functions/
|   `-- functions_bl_cl.sql
|
|-- procedures/
|   |-- procedures_load_bl_dm.sql
|   `-- run_load_bl_dm.sql
|
|-- validation/
|   |-- validation_queries.sql
|   `-- scd2_test.sql
|
|-- docs/
|
|-- test_data/
|
|-- .gitignore
`-- README.md
```

The large local SCD2 test CSV is excluded from Git through `.gitignore`.

## Execution

Create or replace the required BL_CL objects:

```bash
psql -X -v ON_ERROR_STOP=1 \
-d sprint2 \
-f functions/functions_bl_cl.sql

psql -X -v ON_ERROR_STOP=1 \
-d sprint2 \
-f procedures/procedures_load_bl_dm.sql
```

Run all BL_DM dimension loads:

```bash
psql -X -v ON_ERROR_STOP=1 \
-d sprint2 \
-f procedures/run_load_bl_dm.sql
```

Run final validation:

```bash
psql -X -v ON_ERROR_STOP=1 \
-d sprint2 \
-f validation/validation_queries.sql
```

## Logging

All dimensional ETL procedures use the centralized logging procedure:

`bl_cl.prc_log_etl`

Execution information is stored in:

`bl_cl.etl_log`

The log includes the procedure name, execution timestamp, number of affected
rows, status, message, and SQL error code when applicable.
