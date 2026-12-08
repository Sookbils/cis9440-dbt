-- Clean and standardize NYC Street Construction Permit data
-- One row per permit

WITH source AS (
    SELECT *
    FROM {{ source('raw', 'source_street_construction_permits') }}
),

cleaned AS (
    SELECT
        -- Identifiers
        CAST(permitnumber AS STRING) AS permit_id,
        CAST(applicationtrackingid AS STRING) AS application_tracking_id,
        CAST(sequencenumber AS STRING) AS sequence_number,

        -- Permit classification and status
        CAST(applicationtypeshortdesc AS STRING) AS application_type,
        UPPER(TRIM(CAST(permitstatusshortdesc AS STRING))) AS permit_status,
        CAST(permitseriesshortdesc AS STRING) AS permit_series,
        CAST(permittypedesc AS STRING) AS permit_type,

        -- Permit measurements
        CAST(permitnumberofzones AS FLOAT64) AS number_of_zones,
        CAST(permitlinearfeet AS FLOAT64) AS linear_feet,
        CAST(permittotalsqfeet AS FLOAT64) AS total_square_feet,
        CAST(permitestimatednumberofcuts AS FLOAT64) AS estimated_number_of_cuts,

        -- Standardized borough for conformed geography
        CASE
            WHEN UPPER(TRIM(boroughname)) IN ('MANHATTAN', 'NEW YORK COUNTY') THEN 'Manhattan'
            WHEN UPPER(TRIM(boroughname)) IN ('BRONX', 'THE BRONX') THEN 'Bronx'
            WHEN UPPER(TRIM(boroughname)) IN ('BROOKLYN', 'KINGS COUNTY') THEN 'Brooklyn'
            WHEN UPPER(TRIM(boroughname)) IN ('QUEENS', 'QUEEN', 'QUEENS COUNTY') THEN 'Queens'
            WHEN UPPER(TRIM(boroughname)) IN ('STATEN ISLAND', 'RICHMOND COUNTY') THEN 'Staten Island'
            ELSE 'UNKNOWN or CITYWIDE'
        END AS borough,

        -- Location
        CAST(onstreetname AS STRING) AS on_street_name,
        CAST(fromstreetname AS STRING) AS from_street_name,
        CAST(tostreetname AS STRING) AS to_street_name,
        CAST(permithousenumber AS STRING) AS house_number,

        -- Dates
        DATE(SAFE_CAST(permitissuedate AS DATETIME)) AS permit_issue_date,
        DATE(SAFE_CAST(issuedworkstartdate AS DATETIME)) AS work_start_date,
        DATE(SAFE_CAST(issuedworkenddate AS DATETIME)) AS work_end_date,

        -- Other useful permit details
        CAST(permitteename AS STRING) AS permittee_name,
        CAST(equipmenttypedesc AS STRING) AS equipment_type,
        CAST(pavementshortdesc AS STRING) AS pavement_type,
        CAST(sidewalkshortdesc AS STRING) AS sidewalk_type,
        CAST(permitlocationcomments AS STRING) AS location_comments,
        CAST(permitpurposecomments AS STRING) AS purpose_comments,
        CAST(specificstipulations AS STRING) AS specific_stipulations,

        -- Metadata
        CURRENT_TIMESTAMP() AS _stg_loaded_at

    FROM source

    -- Keep records that have the primary permit identifier
    WHERE permitnumber IS NOT NULL
      AND TRIM(CAST(permitnumber AS STRING)) != ''

    -- Deduplicate by permit number
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY permitnumber
        ORDER BY permitissuedate DESC
    ) = 1
)

SELECT * FROM cleaned