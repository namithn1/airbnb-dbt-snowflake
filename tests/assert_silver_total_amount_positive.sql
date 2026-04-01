{{
    config(
        severity = 'error',
        tags     = ['silver', 'bookings', 'data-quality']
    )
}}

/*
  Test: assert_silver_total_amount_positive
  ------------------------------------------
  Asserts that every row in silver_bookings has a positive
  total_booking_amount after fee derivation.

  A zero or negative value indicates a data quality issue in the
  source (e.g. negative nightly rate or corrupt fee values).

  Fails if any row has total_booking_amount <= 0.
*/

SELECT
    booking_id,
    total_booking_amount,
    nights_booked,
    booking_amount,
    service_fee,
    cleaning_fee
FROM {{ ref('silver_bookings') }}
WHERE total_booking_amount <= 0
   OR total_booking_amount IS NULL
