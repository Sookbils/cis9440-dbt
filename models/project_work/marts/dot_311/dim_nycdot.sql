-- NYC DOT agency dimension
-- Grain: one row per distinct agency and agency_name combination

WITH stg_311 AS (

    SELECT *
    FROM {{ ref('stg_nyc_311_dot') }}

),
-- Get unique agency and agency name combinations
distinct_agencies AS (

    SELECT DISTINCT
        agency,
        agency_name
    FROM stg_311
    WHERE agency IS NOT NULL

),
-- Create the NYC DOT agency dimension
dim_nycdot AS (

    SELECT
        {{ dbt_utils.generate_surrogate_key([
            'agency', 'agency_name'
        ]) }} AS agency_id_key,

        agency AS department_code,
        agency_name AS full_dept_name

    FROM distinct_agencies

)
SELECT * FROM dim_nycdot