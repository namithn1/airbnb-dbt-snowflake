{{
    config(
        materialized         = 'incremental',
        incremental_strategy = 'append',
        schema               = 'bronze',
        tags                 = ['bronze', 'hosts']
    )
}}

/*
  bronze_hosts
  ------------
  Raw ingestion of host records from the Airbnb staging source.
  Performs no transformation — every column from the source is preserved.
  A metadata column `_ingested_at` records the pipeline load timestamp.

  Incremental strategy: append-only, filtered on `created_at`.
*/

{% set incremental_column = 'created_at' %}

SELECT
    host_id,
    host_name,
    host_since,
    is_superhost,
    response_rate,
    created_at,
    CURRENT_TIMESTAMP() AS _ingested_at

FROM {{ source('staging', 'hosts') }}

{% if is_incremental() %}
WHERE {{ incremental_column }} > (
    SELECT COALESCE(MAX({{ incremental_column }}), '1900-01-01'::DATE)
    FROM {{ this }}
)
{% endif %}
