{{
    config(
        materialized = 'table',
        schema       = 'gold',
        tags         = ['gold', 'dim']
    )
}}

/*
  dim_listings
  ------------
  Dimension table for listing descriptive attributes.
  Grain: one row per listing.

  Joins to fact_bookings on listing_id.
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
    price_tag,
    created_at AS listing_created_at

FROM {{ ref('silver_listings') }}

WHERE listing_id IS NOT NULL
