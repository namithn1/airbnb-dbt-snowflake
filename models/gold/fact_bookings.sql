{{
    config(
        materialized = 'table',
        schema       = 'gold',
        tags         = ['gold', 'fact']
    )
}}

/*
  fact_bookings
  -------------
  Star-schema fact table. Grain: one row per booking.

  Contains only foreign keys and numerical measures.
  All descriptive attributes live in the three dim tables:
    - dim_bookings  (booking_id)
    - dim_listings  (listing_id)
    - dim_hosts     (host_id)
*/

SELECT
    -- Foreign keys
    b.booking_id,
    b.listing_id,
    l.host_id,

    -- Numerical measures
    b.nights_booked,
    b.booking_amount,
    b.service_fee,
    b.cleaning_fee,
    b.total_booking_amount,
    ROUND(
        b.total_booking_amount / NULLIF(b.nights_booked, 0),
        2
    )                                                       AS revenue_per_night,
    l.price_per_night,
    CASE WHEN h.is_superhost = TRUE THEN 1 ELSE 0 END       AS is_superhost_flag,
    h.response_rate

FROM {{ ref('silver_bookings') }}   b
LEFT JOIN {{ ref('silver_listings') }} l ON b.listing_id = l.listing_id
LEFT JOIN {{ ref('silver_hosts') }}    h ON l.host_id    = h.host_id

WHERE b.booking_id IS NOT NULL
