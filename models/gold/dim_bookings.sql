{{
    config(
        materialized = 'table',
        schema       = 'gold',
        tags         = ['gold', 'dim']
    )
}}

/*
  dim_bookings
  ------------
  Dimension table for booking descriptive attributes.
  Grain: one row per booking.

  Contains all non-numeric booking attributes.
  Numeric measures (amounts, fees, nights) live in fact_bookings.
*/

SELECT
    booking_id,
    listing_id,
    booking_date,
    booking_status,
    created_at AS booking_created_at

FROM {{ ref('silver_bookings') }}

WHERE booking_id IS NOT NULL
