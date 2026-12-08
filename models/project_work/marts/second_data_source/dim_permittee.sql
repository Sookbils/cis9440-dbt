-- Permittee dimension for NYC Street Construction Permits
-- Grain: one row per distinct permittee name

WITH stg_permits AS (

    SELECT *
    FROM {{ ref('stg_nyc_street_construction_permits') }}

),
-- Get unique permittee names
distinct_permittees AS (

    SELECT DISTINCT
        TRIM(permittee_name) AS permittee_name
    FROM stg_permits
    WHERE permittee_name IS NOT NULL
      AND TRIM(permittee_name) != ''

),
-- Create the permittee dimension
dim_permittee AS (

    SELECT
        {{ dbt_utils.generate_surrogate_key([
            'permittee_name'
        ]) }} AS permittee_id_key,

        permittee_name AS permittee_full_name

    FROM distinct_permittees

)
SELECT * FROM dim_permittee