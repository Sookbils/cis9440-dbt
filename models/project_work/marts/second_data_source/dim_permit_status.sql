-- Permit status dimension for NYC Street Construction Permits
-- Grain: one row per distinct permit status

WITH stg_permits AS (

    SELECT *
    FROM {{ ref('stg_nyc_street_construction_permits') }}

),
-- Get unique permit status values
distinct_permit_statuses AS (

    SELECT DISTINCT
        permit_status
    FROM stg_permits
    WHERE permit_status IS NOT NULL
      AND TRIM(permit_status) != ''

),
-- Create the permit status dimension
dim_permit_status AS (

    SELECT
        {{ dbt_utils.generate_surrogate_key([
            'permit_status'
        ]) }} AS permit_status_key,

        permit_status

    FROM distinct_permit_statuses

)
SELECT * FROM dim_permit_status