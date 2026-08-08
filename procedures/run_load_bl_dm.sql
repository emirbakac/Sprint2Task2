-- ============================================================
-- Sprint 2 - Task 2
-- BL_DM dimensional layer load runner
-- ============================================================

\set ON_ERROR_STOP on

CALL bl_cl.prc_load_dim_payment_types();
CALL bl_cl.prc_load_dim_ship_modes();
CALL bl_cl.prc_load_dim_employees();
CALL bl_cl.prc_load_dim_products();
CALL bl_cl.prc_load_dim_dates();
CALL bl_cl.prc_load_dim_customers();
