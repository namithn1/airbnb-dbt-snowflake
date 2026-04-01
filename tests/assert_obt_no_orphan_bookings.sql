{{
    config(
        severity = 'warn',
        tags     = ['gold', 'obt', 'referential-integrity']
    )
}}

/*
  Test: assert_obt_no_orphan_bookings
  ------------------------------------
  Checks referential integrity in the OBT: every booking should resolve
  to a valid listing and host after the LEFT JOINs.

  Orphan bookings (where listing or host details are NULL after the join)
  indicate missing dimension records in the silver layer.

  Severity is 'warn' to surface data gaps without failing the pipeline.
*/

SELECT
    booking_id,
    listing_id,
    host_id,
    city,
    host_name
FROM {{ ref('obt') }}
WHERE
    -- Listing join failed
    city IS NULL
    -- Host join failed
    OR host_name IS NULL
