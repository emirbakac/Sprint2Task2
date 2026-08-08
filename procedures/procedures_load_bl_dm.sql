CREATE OR REPLACE PROCEDURE bl_cl.prc_load_dim_payment_types()
LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_rows_affected BIGINT := 0;
BEGIN

    INSERT INTO bl_dm.dim_payment_types
    (
        source_system,
        source_entity,
        payment_type_src_id,
        payment_type_name,
        insert_dt,
        update_dt
    )
    SELECT
        src.source_system,
        src.source_entity,
        src.source_id,
        src.payment_type_name,
        CURRENT_TIMESTAMP,
        CURRENT_TIMESTAMP
    FROM bl_3nf.ce_payment_types src
    WHERE src.payment_type_id <> -1

    ON CONFLICT
    (
        source_system,
        source_entity,
        payment_type_src_id
    )
    DO UPDATE
    SET
        payment_type_name = EXCLUDED.payment_type_name,
        update_dt = CURRENT_TIMESTAMP
    WHERE bl_dm.dim_payment_types.payment_type_name
          IS DISTINCT FROM EXCLUDED.payment_type_name;

    GET DIAGNOSTICS v_rows_affected = ROW_COUNT;

    CALL bl_cl.prc_log_etl
    (
        'bl_cl.prc_load_dim_payment_types',
        v_rows_affected,
        'SUCCESS',
        'DIM_PAYMENT_TYPES load completed successfully.'
    );

EXCEPTION
    WHEN OTHERS THEN

        CALL bl_cl.prc_log_etl
        (
            'bl_cl.prc_load_dim_payment_types',
            0,
            'ERROR',
            SQLERRM,
            SQLSTATE
        );

        RAISE;

END;
$procedure$;

CREATE OR REPLACE PROCEDURE bl_cl.prc_load_dim_ship_modes()
LANGUAGE plpgsql
AS $procedure$
DECLARE
    rec_ship_mode RECORD;
    v_row_count BIGINT := 0;
    v_rows_affected BIGINT := 0;
BEGIN

    FOR rec_ship_mode IN
        SELECT
            src.source_system,
            src.source_entity,
            src.source_id,
            src.ship_mode_name
        FROM bl_3nf.ce_ship_modes src
        WHERE src.ship_mode_id <> -1
    LOOP

        INSERT INTO bl_dm.dim_ship_modes
        (
            source_system,
            source_entity,
            ship_mode_src_id,
            ship_mode_name,
            insert_dt,
            update_dt
        )
        VALUES
        (
            rec_ship_mode.source_system,
            rec_ship_mode.source_entity,
            rec_ship_mode.source_id,
            rec_ship_mode.ship_mode_name,
            CURRENT_TIMESTAMP,
            CURRENT_TIMESTAMP
        )

        ON CONFLICT
        (
            source_system,
            source_entity,
            ship_mode_src_id
        )
        DO UPDATE
        SET
            ship_mode_name = EXCLUDED.ship_mode_name,
            update_dt = CURRENT_TIMESTAMP
        WHERE bl_dm.dim_ship_modes.ship_mode_name
              IS DISTINCT FROM EXCLUDED.ship_mode_name;

        GET DIAGNOSTICS v_row_count = ROW_COUNT;

        v_rows_affected := v_rows_affected + v_row_count;

    END LOOP;

    CALL bl_cl.prc_log_etl
    (
        'bl_cl.prc_load_dim_ship_modes',
        v_rows_affected,
        'SUCCESS',
        'DIM_SHIP_MODES load completed successfully.'
    );

EXCEPTION
    WHEN OTHERS THEN

        CALL bl_cl.prc_log_etl
        (
            'bl_cl.prc_load_dim_ship_modes',
            0,
            'ERROR',
            SQLERRM,
            SQLSTATE
        );

        RAISE;

END;
$procedure$;

CREATE OR REPLACE PROCEDURE bl_cl.prc_load_dim_employees()
LANGUAGE plpgsql
AS $procedure$
DECLARE
    rec_employee bl_cl.type_dim_employee;
    v_row_count BIGINT := 0;
    v_rows_affected BIGINT := 0;
BEGIN

    FOR rec_employee IN
        SELECT
            src.source_system,
            src.source_entity,
            src.employee_src_id,
            src.employee_name
        FROM bl_3nf.ce_employees src
        WHERE src.employee_id <> -1
    LOOP

        INSERT INTO bl_dm.dim_employees
        (
            source_system,
            source_entity,
            employee_src_id,
            employee_name,
            insert_dt,
            update_dt
        )
        VALUES
        (
            rec_employee.source_system,
            rec_employee.source_entity,
            rec_employee.employee_src_id,
            rec_employee.employee_name,
            CURRENT_TIMESTAMP,
            CURRENT_TIMESTAMP
        )

        ON CONFLICT
        (
            source_system,
            source_entity,
            employee_src_id
        )
        DO UPDATE
        SET
            employee_name = EXCLUDED.employee_name,
            update_dt = CURRENT_TIMESTAMP
        WHERE bl_dm.dim_employees.employee_name
              IS DISTINCT FROM EXCLUDED.employee_name;

        GET DIAGNOSTICS v_row_count = ROW_COUNT;

        v_rows_affected := v_rows_affected + v_row_count;

    END LOOP;

    CALL bl_cl.prc_log_etl
    (
        'bl_cl.prc_load_dim_employees',
        v_rows_affected,
        'SUCCESS',
        'DIM_EMPLOYEES load completed successfully.'
    );

EXCEPTION
    WHEN OTHERS THEN

        CALL bl_cl.prc_log_etl
        (
            'bl_cl.prc_load_dim_employees',
            0,
            'ERROR',
            SQLERRM,
            SQLSTATE
        );

        RAISE;

END;
$procedure$;

CREATE OR REPLACE PROCEDURE bl_cl.prc_load_dim_products()
LANGUAGE plpgsql
AS $procedure$
DECLARE
    cur_products CURSOR FOR
        SELECT
            p.source_system,
            p.source_entity,
            p.product_src_id,
            p.product_name,
            sc.product_subcategory_name,
            c.product_category_name
        FROM bl_3nf.ce_products p
        JOIN bl_3nf.ce_product_subcategories sc
          ON p.product_subcategory_id = sc.product_subcategory_id
        JOIN bl_3nf.ce_product_categories c
          ON sc.product_category_id = c.product_category_id
        WHERE p.product_id <> -1;

    rec_product RECORD;
    v_row_count BIGINT := 0;
    v_rows_affected BIGINT := 0;
BEGIN

    OPEN cur_products;

    LOOP

        FETCH cur_products INTO rec_product;

        EXIT WHEN NOT FOUND;

        INSERT INTO bl_dm.dim_products
        (
            source_system,
            source_entity,
            product_src_id,
            product_name,
            product_subcategory_name,
            product_category_name,
            insert_dt,
            update_dt
        )
        VALUES
        (
            rec_product.source_system,
            rec_product.source_entity,
            rec_product.product_src_id,
            rec_product.product_name,
            rec_product.product_subcategory_name,
            rec_product.product_category_name,
            CURRENT_TIMESTAMP,
            CURRENT_TIMESTAMP
        )

        ON CONFLICT
        (
            source_system,
            source_entity,
            product_src_id
        )
        DO UPDATE
        SET
            product_name = EXCLUDED.product_name,
            product_subcategory_name = EXCLUDED.product_subcategory_name,
            product_category_name = EXCLUDED.product_category_name,
            update_dt = CURRENT_TIMESTAMP
        WHERE
            bl_dm.dim_products.product_name
                IS DISTINCT FROM EXCLUDED.product_name
            OR
            bl_dm.dim_products.product_subcategory_name
                IS DISTINCT FROM EXCLUDED.product_subcategory_name
            OR
            bl_dm.dim_products.product_category_name
                IS DISTINCT FROM EXCLUDED.product_category_name;

        GET DIAGNOSTICS v_row_count = ROW_COUNT;

        v_rows_affected := v_rows_affected + v_row_count;

    END LOOP;

    CLOSE cur_products;

    CALL bl_cl.prc_log_etl
    (
        'bl_cl.prc_load_dim_products',
        v_rows_affected,
        'SUCCESS',
        'DIM_PRODUCTS load completed successfully.'
    );

EXCEPTION
    WHEN OTHERS THEN

        IF cur_products%ISOPEN THEN
            CLOSE cur_products;
        END IF;

        CALL bl_cl.prc_log_etl
        (
            'bl_cl.prc_load_dim_products',
            0,
            'ERROR',
            SQLERRM,
            SQLSTATE
        );

        RAISE;

END;
$procedure$;

CREATE OR REPLACE PROCEDURE bl_cl.prc_load_dim_dates()
LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_sql TEXT;
    v_rows_affected BIGINT := 0;
BEGIN

    v_sql := $sql$
        INSERT INTO bl_dm.dim_dates
        (
            date_surr_id,
            full_date,
            day_of_month,
            day_of_week_number,
            day_of_week_name,
            day_of_year,
            week_of_year,
            month_number,
            month_name,
            quarter_number,
            quarter_name,
            year_number,
            is_weekend
        )
        SELECT
            TO_CHAR(d.full_date, 'YYYYMMDD')::INTEGER,
            d.full_date,
            EXTRACT(DAY FROM d.full_date)::SMALLINT,
            EXTRACT(ISODOW FROM d.full_date)::SMALLINT,
            TRIM(TO_CHAR(d.full_date, 'Day')),
            EXTRACT(DOY FROM d.full_date)::SMALLINT,
            EXTRACT(WEEK FROM d.full_date)::SMALLINT,
            EXTRACT(MONTH FROM d.full_date)::SMALLINT,
            TRIM(TO_CHAR(d.full_date, 'Month')),
            EXTRACT(QUARTER FROM d.full_date)::SMALLINT,
            ('Q' || EXTRACT(QUARTER FROM d.full_date)::INTEGER)::VARCHAR(2),
            EXTRACT(YEAR FROM d.full_date)::SMALLINT,
            CASE
                WHEN EXTRACT(ISODOW FROM d.full_date) IN (6, 7)
                THEN 'Y'
                ELSE 'N'
            END
        FROM
        (
            SELECT generate_series(
                DATE '2020-01-01',
                DATE '2030-12-31',
                INTERVAL '1 day'
            )::DATE AS full_date
        ) d

        ON CONFLICT (full_date)
        DO NOTHING
    $sql$;

    EXECUTE v_sql;

    GET DIAGNOSTICS v_rows_affected = ROW_COUNT;

    CALL bl_cl.prc_log_etl
    (
        'bl_cl.prc_load_dim_dates',
        v_rows_affected,
        'SUCCESS',
        'DIM_DATES load completed successfully.'
    );

EXCEPTION
    WHEN OTHERS THEN

        CALL bl_cl.prc_log_etl
        (
            'bl_cl.prc_load_dim_dates',
            0,
            'ERROR',
            SQLERRM,
            SQLSTATE
        );

        RAISE;

END;
$procedure$;

CREATE OR REPLACE PROCEDURE bl_cl.prc_load_dim_customers()
LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_rows_affected BIGINT := 0;
BEGIN

    INSERT INTO bl_dm.dim_customers
    (
        source_system,
        source_entity,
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
        is_active,
        insert_dt,
        update_dt
    )
    SELECT
        c.source_system,
        c.source_entity,
        c.source_id,
        c.customer_name,
        sg.customer_segment_name,
        co.country_name,
        r.region_name,
        st.state_name,
        ci.city_name,
        a.postal_code,
        c.start_dt,
        c.end_dt,
        c.is_active,
        CURRENT_TIMESTAMP,
        CURRENT_TIMESTAMP
    FROM bl_3nf.ce_customers_scd c

    JOIN bl_3nf.ce_customer_segments sg
      ON c.customer_segment_id = sg.customer_segment_id

    JOIN bl_3nf.ce_addresses a
      ON c.address_id = a.address_id

    JOIN bl_3nf.ce_cities ci
      ON a.city_id = ci.city_id

    JOIN bl_3nf.ce_states st
      ON ci.state_id = st.state_id

    JOIN bl_3nf.ce_regions r
      ON st.region_id = r.region_id

    JOIN bl_3nf.ce_countries co
      ON r.country_id = co.country_id

    WHERE c.customer_id <> -1

    ON CONFLICT
    (
        source_system,
        source_entity,
        customer_src_id,
        start_dt
    )
    DO UPDATE
    SET
        customer_name = EXCLUDED.customer_name,
        customer_segment_name = EXCLUDED.customer_segment_name,
        country_name = EXCLUDED.country_name,
        region_name = EXCLUDED.region_name,
        state_name = EXCLUDED.state_name,
        city_name = EXCLUDED.city_name,
        postal_code = EXCLUDED.postal_code,
        end_dt = EXCLUDED.end_dt,
        is_active = EXCLUDED.is_active,
        update_dt = CURRENT_TIMESTAMP
    WHERE
        bl_dm.dim_customers.customer_name
            IS DISTINCT FROM EXCLUDED.customer_name

        OR bl_dm.dim_customers.customer_segment_name
            IS DISTINCT FROM EXCLUDED.customer_segment_name

        OR bl_dm.dim_customers.country_name
            IS DISTINCT FROM EXCLUDED.country_name

        OR bl_dm.dim_customers.region_name
            IS DISTINCT FROM EXCLUDED.region_name

        OR bl_dm.dim_customers.state_name
            IS DISTINCT FROM EXCLUDED.state_name

        OR bl_dm.dim_customers.city_name
            IS DISTINCT FROM EXCLUDED.city_name

        OR bl_dm.dim_customers.postal_code
            IS DISTINCT FROM EXCLUDED.postal_code

        OR bl_dm.dim_customers.end_dt
            IS DISTINCT FROM EXCLUDED.end_dt

        OR bl_dm.dim_customers.is_active
            IS DISTINCT FROM EXCLUDED.is_active;

    GET DIAGNOSTICS v_rows_affected = ROW_COUNT;

    CALL bl_cl.prc_log_etl
    (
        'bl_cl.prc_load_dim_customers',
        v_rows_affected,
        'SUCCESS',
        'DIM_CUSTOMERS SCD2 load completed successfully.'
    );

EXCEPTION
    WHEN OTHERS THEN

        CALL bl_cl.prc_log_etl
        (
            'bl_cl.prc_load_dim_customers',
            0,
            'ERROR',
            SQLERRM,
            SQLSTATE
        );

        RAISE;

END;
$procedure$;
