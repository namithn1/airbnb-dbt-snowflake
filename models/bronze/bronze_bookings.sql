{{
    config(
        materialized      = 'incremental',
        incremental_strategy = 'append',
        schema            = 'bronze',
        tags              = ['bronze', 'bookings']
    )
}}

/*
  bronze_bookings
  ---------------
  Raw ingestion of booking records from the Airbnb staging source.
  Performs no transformation — every column from the source is preserved.
  A metadata column `_ingested_at` records the pipeline load timestamp.

  Incremental strategy: append-only, filtered on `created_at`.
  New rows with a `created_at` value greater than the current max are appended
  on each run; existing rows are never updated or deleted at this layer.
*/

{% set incremental_column = 'created_at' %}

SELECT
    booking_id,
    listing_id,
    nights_booked,
    booking_amount,
    booking_date,
    service_fee,
    cleaning_fee,
    booking_status,
    created_at,
    CURRENT_TIMESTAMP() AS _ingested_at

FROM {{ source('staging', 'bookings') }}

{% if is_incremental() %}
WHERE {{ incremental_column }} > (
    SELECT COALESCE(MAX({{ incremental_column }}), '1900-01-01'::DATE)
    FROM {{ this }}
)
{% endif %}
