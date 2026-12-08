-- Permit type dimension for NYC Street Construction Permits
-- Grain: one row per distinct application type, permit type,
-- and permit series combination

WITH stg_permits AS (

    SELECT *
    FROM {{ ref('stg_nyc_street_construction_permits') }}

),
-- Get unique permit type combinations
distinct_permit_types AS (

    SELECT DISTINCT
        application_type,
        permit_type,
        permit_series
    FROM stg_permits
    WHERE permit_type IS NOT NULL

),
-- Create the permit type dimension
dim_permit_type AS (

    SELECT
        {{ dbt_utils.generate_surrogate_key([
            'application_type',
            'permit_type',
            'permit_series'
        ]) }} AS permit_type_id_key,

        application_type,
        permit_type,
        permit_series

    FROM distinct_permit_types

)
SELECT * FROM dim_permit_type