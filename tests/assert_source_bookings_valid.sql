{{
    config(
        severity = 'error',
        tags     = ['source', 'bookings', 'data-quality']
    )
}}

/*
  Test: assert_source_bookings_valid
  ------------------------------------
  Validates business rules at the SOURCE layer (staging.bookings) before
  any bronze processing occurs.

  Fails (returns rows) if:
    - booking_amount is NULL, zero, or negative
    - nights_booked  is NULL or zero
    - booking_status is not one of the known lifecycle values
    - booking_date   is NULL
    - booking_id     is NULL
*/

SELECT
    booking_id,
    booking_amount,
    nights_booked,
    booking_status,
    booking_date,
    'booking_amount invalid'           AS failure_reason
FROM {{ source('staging', 'bookings') }}
WHERE booking_amount IS NULL
   OR booking_amount <= 0

UNION ALL

SELECT
    booking_id,
    booking_amount,
    nights_booked,
    booking_status,
    booking_date,
    'nights_booked invalid'
FROM {{ source('staging', 'bookings') }}
WHERE nights_booked IS NULL
   OR nights_booked <= 0

UNION ALL

SELECT
    booking_id,
    booking_amount,
    nights_booked,
    booking_status,
    booking_date,
    'booking_status invalid'
FROM {{ source('staging', 'bookings') }}
WHERE booking_status NOT IN ('confirmed', 'cancelled', 'completed')
   OR booking_status IS NULL

UNION ALL

SELECT
    booking_id,
    booking_amount,
    nights_booked,
    booking_status,
    booking_date,
    'booking_date NULL'
FROM {{ source('staging', 'bookings') }}
WHERE booking_date IS NULL

UNION ALL

SELECT
    booking_id,
    booking_amount,
    nights_booked,
    booking_status,
    booking_date,
    'booking_id NULL'
FROM {{ source('staging', 'bookings') }}
WHERE booking_id IS NULL
