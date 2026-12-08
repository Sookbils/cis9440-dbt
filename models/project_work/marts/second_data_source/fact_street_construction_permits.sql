-- Fact table for NYC Street Construction Permits
-- Grain: one row per unique permit number

WITH stg_permits AS (

    SELECT *
    FROM {{ ref('stg_nyc_street_construction_permits') }}

),

dim_dates AS (

    SELECT *
    FROM {{ ref('dim_date') }}

),

dim_locations AS (

    SELECT *
    FROM {{ ref('dim_location') }}

),

dim_permittees AS (

    SELECT *
    FROM {{ ref('dim_permittee') }}

),

dim_permit_types AS (

    SELECT *
    FROM {{ ref('dim_permit_type') }}

),

dim_permit_statuses AS (

    SELECT *
    FROM {{ ref('dim_permit_status') }}

),
-- Connect each construction permit to its location dimension
permits_with_location AS (

    SELECT
        p.*,
        COALESCE(l.location_key, '-1') AS location_key

    FROM stg_permits p

    LEFT JOIN dim_locations l
        ON p.on_street_name = l.street_name

),
-- Connect each permit to its issue, start, and end dates
permits_with_dates AS (

    SELECT
        p.*,

        COALESCE(di.date_key, '-1') AS issued_date_key,
        COALESCE(ds.date_key, '-1') AS work_start_date_key,
        COALESCE(de.date_key, '-1') AS work_end_date_key

    FROM permits_with_location p

    LEFT JOIN dim_dates di
        ON CAST(p.permit_issue_date AS DATE) = di.full_date

    LEFT JOIN dim_dates ds
        ON CAST(p.work_start_date AS DATE) = ds.full_date

    LEFT JOIN dim_dates de
        ON CAST(p.work_end_date AS DATE) = de.full_date

),
-- Connect each permit to its permittee dimension
permits_with_permittee AS (

    SELECT
        p.*,
        pt.permittee_id_key

    FROM permits_with_dates p

    LEFT JOIN dim_permittees pt
        ON TRIM(p.permittee_name) = pt.permittee_full_name

),
-- Connect each permit to its permit type dimension
permits_with_type AS (

    SELECT
        p.*,
        pt.permit_type_id_key

    FROM permits_with_permittee p

    LEFT JOIN dim_permit_types pt
        ON p.application_type IS NOT DISTINCT FROM pt.application_type
       AND p.permit_type IS NOT DISTINCT FROM pt.permit_type
       AND p.permit_series IS NOT DISTINCT FROM pt.permit_series

),
-- Connect each permit to its permit status dimension
permits_with_status AS (

    SELECT
        p.*,
        ps.permit_status_key

    FROM permits_with_type p

    LEFT JOIN dim_permit_statuses ps
        ON p.permit_status = ps.permit_status

),
-- Create the final Street Construction Permits fact table
final_fact AS (

    SELECT
        {{ dbt_utils.generate_surrogate_key([
            'permit_id'
        ]) }} AS permit_fact_id_key,

        permit_id AS permit_number,
        application_tracking_id,

        issued_date_key,
        work_start_date_key,
        work_end_date_key,

        location_key,
        permittee_id_key,
        permit_type_id_key,
        permit_status_key,

        1 AS permit_count,

        number_of_zones,
        total_square_feet AS total_sq_feet,
        estimated_number_of_cuts

    FROM permits_with_status

)
SELECT * FROM final_fact