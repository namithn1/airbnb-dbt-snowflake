{{
    config(
        materialized = 'ephemeral'
    )
}}

WITH listings AS 
(
    SELECT 
        listing_id,
        property_type,
        room_type,
        city,
        country,
        price_tag,
        created_at AS listing_created_at
    FROM {{ref('obt')}}
)

SELECT * FROM listings