-- Date dimension shared by DOT 311 service requests and NYC Street Construction Permits

-- Build initial CTEs for Jinja syntax to make refs to staging models easier
WITH stg_311 AS (
    SELECT * FROM {{ ref('stg_nyc_311_dot') }}
),

stg_second AS (
    SELECT * FROM {{ ref('stg_nyc_street_construction_permits') }}
),

-- Then union dates from the staging data together, collecting all possible dates
all_dates AS (

    -- 311 service requests: dates in created_date
    SELECT DISTINCT CAST(created_date AS DATE) AS full_date
    FROM stg_311
    WHERE created_date IS NOT NULL

    UNION DISTINCT

    -- 311 service requests: dates in closed_date
    SELECT DISTINCT CAST(closed_date AS DATE) AS full_date
    FROM stg_311
    WHERE closed_date IS NOT NULL

    UNION DISTINCT

    -- Street Construction Permits: permit issue dates
    SELECT DISTINCT CAST(permit_issue_date AS DATE) AS full_date
    FROM stg_second
    WHERE permit_issue_date IS NOT NULL

    UNION DISTINCT

    -- Street Construction Permits: work start dates
    SELECT DISTINCT CAST(work_start_date AS DATE) AS full_date
    FROM stg_second
    WHERE work_start_date IS NOT NULL

    UNION DISTINCT

    -- Street Construction Permits: work end dates
    SELECT DISTINCT CAST(work_end_date AS DATE) AS full_date
    FROM stg_second
    WHERE work_end_date IS NOT NULL

),
-- Date dimension with NYC fiscal year, Jul 1 - Jun 30
date_dimension AS (

    SELECT
        {{ dbt_utils.generate_surrogate_key(['full_date']) }} AS date_key,

        full_date,
        EXTRACT(YEAR FROM full_date) AS year,
        EXTRACT(QUARTER FROM full_date) AS quarter,
        EXTRACT(MONTH FROM full_date) AS month,
        FORMAT_DATE('%B', full_date) AS month_name,
        EXTRACT(DAY FROM full_date) AS day_of_month,
        EXTRACT(DAYOFWEEK FROM full_date) AS day_of_week,
        FORMAT_DATE('%A', full_date) AS weekday_name,
        EXTRACT(DAYOFWEEK FROM full_date) IN (1, 7) AS is_weekend,

        CASE
            WHEN EXTRACT(MONTH FROM full_date) >= 7 THEN EXTRACT(YEAR FROM full_date) + 1
            ELSE EXTRACT(YEAR FROM full_date)
        END AS fiscal_year

    FROM all_dates

),
-- Null placeholder row: to handle NULL values.
-- Building fact tables should COALESCE a null source date to this key
-- Keeps all fact and date_dim joins INNER JOINs safely
-- Kimball convention to be explicit.

null_placeholder AS (

    SELECT
        '-1' AS date_key,
        CAST(NULL AS DATE) AS full_date,
        CAST(NULL AS INT64) AS year,
        CAST(NULL AS INT64) AS quarter,
        CAST(NULL AS INT64) AS month,
        CAST(NULL AS STRING) AS month_name,
        CAST(NULL AS INT64) AS day_of_month,
        CAST(NULL AS INT64) AS day_of_week,
        CAST(NULL AS STRING) AS weekday_name,
        CAST(NULL AS BOOLEAN) AS is_weekend,
        CAST(NULL AS INT64) AS fiscal_year
)
-- Combine the date dimension with the null placeholder row
SELECT * FROM date_dimension
UNION ALL
SELECT * FROM null_placeholder
