{{
    config(
        materialized         = 'incremental',
        incremental_strategy = 'merge',
        unique_key           = 'host_id',
        schema               = 'silver',
        tags                 = ['silver', 'hosts']
    )
}}

/*
  silver_hosts
  ------------
  Cleaned and enriched host records built from the bronze layer.

  Transformations applied:
    - host_name              : Spaces replaced with underscores for consistent
                               identifiers in downstream joins.
    - response_rate_quality  : Categorical label derived from the numeric
                               response_rate percentage:
                                 > 95  → 'Very Good'
                                 > 80  → 'Good'
                                 > 60  → 'Average'
                                 ≤ 60  → 'Poor'
    - Incremental merge      : Host rows are upserted by host_id so attribute
                               changes (e.g. superhost status) are reflected.
*/

SELECT
    host_id,
    REPLACE(host_name, ' ', '_')                       AS host_name,
    host_since,
    is_superhost,
    COALESCE(response_rate, 0)                         AS response_rate,
    CASE
        WHEN response_rate > 95 THEN 'Very Good'
        WHEN response_rate > 80 THEN 'Good'
        WHEN response_rate > 60 THEN 'Average'
        ELSE 'Poor'
    END                                                AS response_rate_quality,
    created_at

FROM {{ ref('bronze_hosts') }}

WHERE host_id IS NOT NULL

{% if is_incremental() %}
    AND created_at > (
        SELECT COALESCE(MAX(created_at), '1900-01-01'::DATE)
        FROM {{ this }}
    )
{% endif %}
