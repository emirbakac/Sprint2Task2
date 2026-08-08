DROP TYPE IF EXISTS bl_cl.type_dim_employee CASCADE;

CREATE TYPE bl_cl.type_dim_employee AS
(
    source_system   VARCHAR(50),
    source_entity   VARCHAR(100),
    employee_src_id VARCHAR(100),
    employee_name   VARCHAR(255)
);
