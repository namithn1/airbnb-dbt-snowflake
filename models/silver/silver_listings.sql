{{
    config(
        materialized         = 'incremental',
        incremental_strategy = 'merge',
        unique_key           = 'listing_id',
        schema               = 'silver',
        tags                 = ['silver', 'listings']
    )
}}

/*
  silver_listings
  ---------------
  Cleaned and enriched listing records built from the bronze layer.

  Transformations applied:
    - price_tag   : Price bucket label ('low' / 'medium' / 'high') derived via
                    the `tag()` macro from the integer cast of price_per_night.
    - Incremental merge : Listing rows are upserted by listing_id so attribute
                          changes (e.g. price updates) are reflected.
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
    COALESCE(bathrooms, 0)                               AS bathrooms,
    price_per_night,
    {{ tag('CAST(price_per_night AS INT)') }}             AS price_tag,
    created_at

FROM {{ ref('bronze_listings') }}

WHERE
    listing_id      IS NOT NULL
    AND host_id     IS NOT NULL
    AND price_per_night IS NOT NULL

{% if is_incremental() %}
    AND created_at > (
        SELECT COALESCE(MAX(created_at), '1900-01-01'::DATE)
        FROM {{ this }}
    )
{% endif %}
