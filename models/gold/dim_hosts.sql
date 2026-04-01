{{
    config(
        materialized = 'table',
        schema       = 'gold',
        tags         = ['gold', 'dim']
    )
}}

/*
  dim_hosts
  ---------
  Dimension table for host descriptive attributes.
  Grain: one row per host.

  Joins to fact_bookings on host_id.
*/

SELECT
    host_id,
    host_name,
    host_since,
    is_superhost,
    response_rate_quality,
    created_at AS host_created_at

FROM {{ ref('silver_hosts') }}

WHERE host_id IS NOT NULL
