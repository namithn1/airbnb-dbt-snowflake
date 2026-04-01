{{
    config(
        materialized         = 'incremental',
        incremental_strategy = 'merge',
        unique_key           = 'booking_id',
        schema               = 'silver',
        tags                 = ['silver', 'bookings']
    )
}}

/*
  silver_bookings
  ---------------
  Cleaned and enriched booking records built from the bronze layer.

  Transformations applied:
    - total_booking_amount  : Derived cost = (nights × rate) + cleaning_fee + service_fee
    - NULL guards           : Rows where booking_amount, nights_booked, or booking_date
                              are NULL are excluded to protect downstream aggregations.
    - Incremental merge     : New or updated rows (by booking_id) are upserted on each run.
*/

SELECT
    booking_id,
    listing_id,
    nights_booked,
    booking_amount,
    booking_date,
    COALESCE(service_fee,  0)                                          AS service_fee,
    COALESCE(cleaning_fee, 0)                                          AS cleaning_fee,
    {{ multiply('nights_booked', 'booking_amount', 2) }}
        + COALESCE(cleaning_fee, 0)
        + COALESCE(service_fee,  0)                                    AS total_booking_amount,
    booking_status,
    created_at

FROM {{ ref('bronze_bookings') }}

WHERE
    booking_amount   IS NOT NULL
    AND nights_booked IS NOT NULL
    AND booking_date  IS NOT NULL

{% if is_incremental() %}
    AND created_at > (
        SELECT COALESCE(MAX(created_at), '1900-01-01'::DATE)
        FROM {{ this }}
    )
{% endif %}
