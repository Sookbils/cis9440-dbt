-- Fact table for NYC DOT 311 Service Requests
-- Grain: one row per unique service request

WITH stg_311 AS (

    SELECT *
    FROM {{ ref('stg_nyc_311_dot') }}

),

dim_dates AS (

    SELECT *
    FROM {{ ref('dim_date') }}

),

dim_locations AS (

    SELECT *
    FROM {{ ref('dim_location') }}

),

dim_complaints AS (

    SELECT *
    FROM {{ ref('dim_complaint_type') }}

),

dim_agencies AS (

    SELECT *
    FROM {{ ref('dim_nycdot') }}

),
-- Connect each 311 request to its location dimension
requests_with_location AS (

    SELECT
        s.*,
        COALESCE(l.location_key, '-1') AS location_key

    FROM stg_311 s

    LEFT JOIN dim_locations l
        ON s.street_name = l.street_name

),
-- Connect each request to its created and closed dates
requests_with_dates AS (

    SELECT
        r.*,

        COALESCE(dc.date_key, '-1') AS created_date_key,
        COALESCE(dd.date_key, '-1') AS closed_date_key

    FROM requests_with_location r

    LEFT JOIN dim_dates dc
        ON CAST(r.created_date AS DATE) = dc.full_date

    LEFT JOIN dim_dates dd
        ON CAST(r.closed_date AS DATE) = dd.full_date

),
-- Connect each request to its complaint dimension
requests_with_complaints AS (

    SELECT
        r.*,
        c.complaint_type_key

    FROM requests_with_dates r

    LEFT JOIN dim_complaints c
        ON r.complaint_type = c.complaint_type
       AND (
            r.descriptor = c.descriptor
            OR (r.descriptor IS NULL AND c.descriptor IS NULL)
       )

),
-- Connect each request to its NYC DOT agency dimension
requests_with_agencies AS (

    SELECT
        r.*,
        a.agency_id_key

    FROM requests_with_complaints r

    LEFT JOIN dim_agencies a
        ON r.agency = a.department_code
       AND (
            r.agency_name = a.full_dept_name
            OR (r.agency_name IS NULL AND a.full_dept_name IS NULL)
       )

),
-- Create the final DOT 311 fact table
final_fact AS (

    SELECT
        {{ dbt_utils.generate_surrogate_key([
            'request_id'
        ]) }} AS request_fact_id_key,

        request_id,
        created_date_key,
        closed_date_key,
        location_key,
        complaint_type_key,
        agency_id_key,
        status,

        1 AS request_counts,

        DATE_DIFF(
            CAST(closed_date AS DATE),
            CAST(created_date AS DATE),
            DAY
        ) AS days_for_resolution

    FROM requests_with_agencies

)
SELECT * FROM final_fact