{{
    config(
        severity = 'error',
        tags     = ['gold', 'fact', 'data-quality']
    )
}}

/*
  Test: assert_gold_revenue_per_night_positive
  ---------------------------------------------
  Asserts that `revenue_per_night` in fact_bookings is positive for
  all confirmed or completed bookings.

  Cancelled bookings may legitimately have zero-value records in
  some refund scenarios, so they are excluded from this check.

  Fails if revenue_per_night is NULL or <= 0 for non-cancelled bookings.
*/

SELECT
    booking_id,
    booking_status,
    total_booking_amount,
    nights_booked,
    revenue_per_night
FROM {{ ref('fact_bookings') }}
WHERE booking_status != 'cancelled'
  AND (
      revenue_per_night IS NULL
      OR revenue_per_night <= 0
  )
