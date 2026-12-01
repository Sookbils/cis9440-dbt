-- Location dimension shared by DOT 311 service requests
-- and NYC Street Construction Permits

WITH stg_311 AS (
    SELECT * FROM {{ ref('stg_nyc_311_dot') }}
),

stg_second AS (
    SELECT * FROM {{ ref('stg_nyc_street_construction_permits') }}
),

all_locations AS (

    SELECT DISTINCT
        CAST(street_name AS STRING) AS street_name
    FROM stg_311
    WHERE street_name IS NOT NULL

    UNION DISTINCT

    SELECT DISTINCT
        CAST(on_street_name AS STRING) AS street_name
    FROM stg_second
    WHERE on_street_name IS NOT NULL

),
location_dimension AS (

    SELECT
        {{ dbt_utils.generate_surrogate_key([
            'street_name'
        ]) }} AS location_key,

        street_name

    FROM all_locations
),
-- Null placeholder row to handle NULL values
null_placeholder AS (

    SELECT
        '-1' AS location_key,
        CAST(NULL AS STRING) AS street_name
)
SELECT * FROM location_dimension
UNION ALL
SELECT * FROM null_placeholder