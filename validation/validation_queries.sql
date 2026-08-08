-- ============================================================
-- Sprint 2 - Task 2
-- BL_DM final validation queries
-- ============================================================

\pset pager off

-- ============================================================
-- 1. DIMENSION ROW COUNTS
-- ============================================================

SELECT 'dim_customers' AS table_name, COUNT(*) AS row_count
FROM bl_dm.dim_customers

UNION ALL
SELECT 'dim_products', COUNT(*)
FROM bl_dm.dim_products

UNION ALL
SELECT 'dim_employees', COUNT(*)
FROM bl_dm.dim_employees

UNION ALL
SELECT 'dim_ship_modes', COUNT(*)
FROM bl_dm.dim_ship_modes

UNION ALL
SELECT 'dim_payment_types', COUNT(*)
FROM bl_dm.dim_payment_types

UNION ALL
SELECT 'dim_dates', COUNT(*)
FROM bl_dm.dim_dates
ORDER BY table_name;


-- ============================================================
-- 2. UNKNOWN (-1) RECORD VALIDATION
-- Expected: exactly 1 row for every dimension.
-- ============================================================

SELECT 'dim_customers' AS table_name, COUNT(*) AS unknown_rows
FROM bl_dm.dim_customers
WHERE customer_surr_id = -1

UNION ALL
SELECT 'dim_products', COUNT(*)
FROM bl_dm.dim_products
WHERE product_surr_id = -1

UNION ALL
SELECT 'dim_employees', COUNT(*)
FROM bl_dm.dim_employees
WHERE employee_surr_id = -1

UNION ALL
SELECT 'dim_ship_modes', COUNT(*)
FROM bl_dm.dim_ship_modes
WHERE ship_mode_surr_id = -1

UNION ALL
SELECT 'dim_payment_types', COUNT(*)
FROM bl_dm.dim_payment_types
WHERE payment_type_surr_id = -1

UNION ALL
SELECT 'dim_dates', COUNT(*)
FROM bl_dm.dim_dates
WHERE date_surr_id = -1;


-- ============================================================
-- 3. DIM_PRODUCTS BUSINESS KEY DUPLICATES
-- Expected: 0 rows.
-- ============================================================

SELECT
    source_system,
    source_entity,
    product_src_id,
    COUNT(*) AS duplicate_count
FROM bl_dm.dim_products
GROUP BY
    source_system,
    source_entity,
    product_src_id
HAVING COUNT(*) > 1;


-- ============================================================
-- 4. DIM_EMPLOYEES BUSINESS KEY DUPLICATES
-- Expected: 0 rows.
-- ============================================================

SELECT
    source_system,
    source_entity,
    employee_src_id,
    COUNT(*) AS duplicate_count
FROM bl_dm.dim_employees
GROUP BY
    source_system,
    source_entity,
    employee_src_id
HAVING COUNT(*) > 1;


-- ============================================================
-- 5. DIM_SHIP_MODES BUSINESS KEY DUPLICATES
-- Expected: 0 rows.
-- ============================================================

SELECT
    source_system,
    source_entity,
    ship_mode_src_id,
    COUNT(*) AS duplicate_count
FROM bl_dm.dim_ship_modes
GROUP BY
    source_system,
    source_entity,
    ship_mode_src_id
HAVING COUNT(*) > 1;


-- ============================================================
-- 6. DIM_PAYMENT_TYPES BUSINESS KEY DUPLICATES
-- Expected: 0 rows.
-- ============================================================

SELECT
    source_system,
    source_entity,
    payment_type_src_id,
    COUNT(*) AS duplicate_count
FROM bl_dm.dim_payment_types
GROUP BY
    source_system,
    source_entity,
    payment_type_src_id
HAVING COUNT(*) > 1;


-- ============================================================
-- 7. DIM_CUSTOMERS VERSION KEY DUPLICATES
-- Expected: 0 rows.
-- Different SCD2 versions are allowed, but the same
-- business key + start date must remain unique.
-- ============================================================

SELECT
    source_system,
    source_entity,
    customer_src_id,
    start_dt,
    COUNT(*) AS duplicate_count
FROM bl_dm.dim_customers
GROUP BY
    source_system,
    source_entity,
    customer_src_id,
    start_dt
HAVING COUNT(*) > 1;


-- ============================================================
-- 8. MULTIPLE ACTIVE CUSTOMER VERSIONS
-- Expected: 0 rows.
-- ============================================================

SELECT
    source_system,
    source_entity,
    customer_src_id,
    COUNT(*) AS active_versions
FROM bl_dm.dim_customers
WHERE is_active = 'Y'
  AND customer_surr_id <> -1
GROUP BY
    source_system,
    source_entity,
    customer_src_id
HAVING COUNT(*) > 1;


-- ============================================================
-- 9. INVALID SCD2 DATE RANGES
-- Expected: 0 rows.
-- ============================================================

SELECT
    customer_surr_id,
    customer_src_id,
    customer_name,
    start_dt,
    end_dt,
    is_active
FROM bl_dm.dim_customers
WHERE end_dt < start_dt;


-- ============================================================
-- 10. ACTIVE CUSTOMER OPEN-END VALIDATION
-- Expected: 0 rows.
-- ============================================================

SELECT
    customer_surr_id,
    customer_src_id,
    customer_name,
    start_dt,
    end_dt,
    is_active
FROM bl_dm.dim_customers
WHERE customer_surr_id <> -1
  AND is_active = 'Y'
  AND end_dt <> DATE '9999-12-31';


-- ============================================================
-- 11. INACTIVE CUSTOMER OPEN-END VALIDATION
-- Expected: 0 rows.
-- ============================================================

SELECT
    customer_surr_id,
    customer_src_id,
    customer_name,
    start_dt,
    end_dt,
    is_active
FROM bl_dm.dim_customers
WHERE customer_surr_id <> -1
  AND is_active = 'N'
  AND end_dt = DATE '9999-12-31';


-- ============================================================
-- 12. DATE DIMENSION DUPLICATES
-- Expected: 0 rows.
-- ============================================================

SELECT
    full_date,
    COUNT(*) AS duplicate_count
FROM bl_dm.dim_dates
GROUP BY full_date
HAVING COUNT(*) > 1;


-- ============================================================
-- 13. SCD2 TEST CUSTOMER HISTORY
-- Expected after the documented SCD2 test:
-- one inactive historical version and one active current version.
-- ============================================================

SELECT
    customer_surr_id,
    customer_src_id,
    customer_name,
    customer_segment_name,
    country_name,
    region_name,
    state_name,
    city_name,
    postal_code,
    start_dt,
    end_dt,
    is_active
FROM bl_dm.dim_customers
WHERE source_system = 'SALES'
  AND source_entity = 'SRC_SALES'
  AND customer_src_id = 'AO-10810'
ORDER BY
    start_dt,
    customer_surr_id;


-- ============================================================
-- 14. LATEST BL_DM ETL LOGS
-- ============================================================

SELECT
    log_id,
    log_dt,
    procedure_name,
    rows_affected,
    status,
    message,
    error_code
FROM bl_cl.etl_log
WHERE procedure_name LIKE 'bl_cl.prc_load_dim_%'
ORDER BY log_id DESC
LIMIT 20;


-- ============================================================
-- 15. BL_DM ERROR LOGS
-- Expected for successful final execution: 0 rows.
-- ============================================================

SELECT
    log_id,
    log_dt,
    procedure_name,
    rows_affected,
    status,
    message,
    error_code
FROM bl_cl.etl_log
WHERE procedure_name LIKE 'bl_cl.prc_load_dim_%'
  AND status = 'ERROR'
ORDER BY log_id DESC;
