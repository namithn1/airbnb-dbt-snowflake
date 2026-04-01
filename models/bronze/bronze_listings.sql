{{
    config(
        materialized = 'table',
        schema       = 'bronze',
        tags         = ['bronze', 'listings']
    )
}}

/*
  bronze_listings
  ---------------
  Full snapshot of listing records from the Airbnb staging source.
  Listings rarely change and there is no `created_at` watermark column
  in the source, so this model is a full refresh table rather than
  incremental. A metadata column `_ingested_at` records the load time.
*/

SELECT
    listing_id,
    host_id,
    property_type,
    room_type,
    city,
    country,
    accommodates,
    bedrooms,
    bathrooms,
    price_per_night,
    created_at,
    CURRENT_TIMESTAMP() AS _ingested_at

FROM {{ source('staging', 'listings') }}
