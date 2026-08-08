-- ============================================================
-- Sprint 2 - Task 2
-- SCD Type 2 validation scenario
--
-- Purpose:
-- Demonstrate propagation of a changed customer attribute from
-- an additional CSV test file through the staging/source layer,
-- BL_3NF and finally BL_DM.
--
-- Test customer:
--   AO-10810 / Anthony O'Donnell
--
-- Changed attribute:
--   customer_name
--
-- Original:
--   Anthony O'Donnell
--
-- Test value:
--   Anthony O'Donnell Updated
--
-- NOTE:
-- The original source CSV was NOT modified.
-- A separate local test copy was created:
--
--   test_data/SRC_CARD_SALES_SCD2_TEST.csv
--
-- The test CSV itself is excluded from Git because of its size.
-- ============================================================


-- ============================================================
-- 1. BEFORE TEST - VERIFY CURRENT BL_3NF VERSION
-- ============================================================

SELECT
    customer_id,
    source_id,
    customer_name,
    start_dt,
    end_dt,
    is_active
FROM bl_3nf.ce_customers_scd
WHERE source_system = 'SALES'
  AND source_entity = 'SRC_SALES'
  AND source_id = 'AO-10810'
ORDER BY start_dt, customer_id;


-- ============================================================
-- 2. TEST DATE SETUP
--
-- The initial warehouse load and the SCD2 test were executed
-- on the same calendar date.
--
-- Since the SCD2 procedure closes an old version using
-- CURRENT_DATE - 1, the initial test version was backdated
-- by one day to simulate a realistic day-to-day source change.
-- ============================================================

-- Test setup used during validation:
--
-- UPDATE bl_3nf.ce_customers_scd
-- SET
--     start_dt = CURRENT_DATE - 1,
--     update_dt = CURRENT_TIMESTAMP
-- WHERE source_system = 'SALES'
--   AND source_entity = 'SRC_SALES'
--   AND source_id = 'AO-10810'
--   AND is_active = 'Y';
--
-- UPDATE bl_dm.dim_customers
-- SET
--     start_dt = CURRENT_DATE - 1,
--     update_dt = CURRENT_TIMESTAMP
-- WHERE source_system = 'SALES'
--   AND source_entity = 'SRC_SALES'
--   AND customer_src_id = 'AO-10810'
--   AND is_active = 'Y';


-- ============================================================
-- 3. TEST CSV
--
-- A copy of SRC_CARD_SALES.csv was created and all CARD rows
-- for AO-10810 were changed from:
--
--   Anthony O'Donnell
--
-- to:
--
--   Anthony O'Donnell Updated
--
-- The original CSV remained unchanged.
-- ============================================================


-- ============================================================
-- 4. FOREIGN TABLE TEST CONNECTION
--
-- During the test, ext_card_sales was temporarily redirected
-- to the additional test CSV.
--
-- After validation, it was restored to the original CSV.
-- ============================================================

-- Test configuration used:
--
-- ALTER FOREIGN TABLE sa_card_sales.ext_card_sales
-- OPTIONS
-- (
--     SET filename
--     '/Users/emirbakac/Desktop/TASKS/Sprint2/Sprint2Task2/test_data/SRC_CARD_SALES_SCD2_TEST.csv'
-- );


-- ============================================================
-- 5. PROPAGATE TEST CHANGE FROM EXT TO SRC
--
-- During the test, only AO-10810 was updated.
-- ============================================================

-- UPDATE sa_card_sales.src_card_sales AS target
-- SET
--     customer_name = TRIM(src.customer_name)
-- FROM sa_card_sales.ext_card_sales AS src
-- WHERE target.payment_id = TRIM(src.payment_id)
--   AND TRIM(src.customer_id) = 'AO-10810'
--   AND target.customer_name
--       IS DISTINCT FROM TRIM(src.customer_name);


-- ============================================================
-- 6. RUN BL_3NF CUSTOMER SCD2 LOAD
-- ============================================================

-- CALL bl_cl.prc_load_ce_customers_scd();


-- ============================================================
-- 7. VERIFY BL_3NF HISTORY
--
-- Expected:
--   old version     -> is_active = N
--   changed version -> is_active = Y
-- ============================================================

SELECT
    customer_id,
    source_id,
    customer_name,
    start_dt,
    end_dt,
    is_active
FROM bl_3nf.ce_customers_scd
WHERE source_system = 'SALES'
  AND source_entity = 'SRC_SALES'
  AND source_id = 'AO-10810'
ORDER BY start_dt, customer_id;


-- ============================================================
-- 8. RUN BL_DM CUSTOMER SCD2 LOAD
-- ============================================================

-- CALL bl_cl.prc_load_dim_customers();


-- ============================================================
-- 9. VERIFY BL_DM HISTORY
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
ORDER BY start_dt, customer_surr_id;


-- ============================================================
-- 10. VERIFY ETL LOGGING
-- ============================================================

SELECT
    log_id,
    log_dt,
    procedure_name,
    rows_affected,
    status,
    message
FROM bl_cl.etl_log
WHERE procedure_name IN
(
    'bl_cl.prc_load_ce_customers_scd',
    'bl_cl.prc_load_dim_customers'
)
ORDER BY log_id DESC
LIMIT 10;


-- ============================================================
-- 11. IDEMPOTENCY CHECK
--
-- A second execution of prc_load_dim_customers produced
-- rows_affected = 0 after the SCD2 change had already been
-- propagated.
-- ============================================================


-- ============================================================
-- 12. RESTORE ORIGINAL FOREIGN TABLE PATH
-- ============================================================

-- ALTER FOREIGN TABLE sa_card_sales.ext_card_sales
-- OPTIONS
-- (
--     SET filename
--     '/Users/emirbakac/Desktop/TASKS/SRC_CARD_SALES.csv'
-- );
