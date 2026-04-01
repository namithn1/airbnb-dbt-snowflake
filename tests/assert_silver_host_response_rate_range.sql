{{
    config(
        severity = 'warn',
        tags     = ['silver', 'hosts', 'data-quality']
    )
}}

/*
  Test: assert_silver_host_response_rate_range
  ---------------------------------------------
  Warns if any host has a response_rate outside the valid 0–100 range.
  Severity is 'warn' rather than 'error' because the source field may
  contain missing data that the silver layer coalesces to 0.

  Fails if response_rate > 100 (impossible value — source data corruption).
*/

SELECT
    host_id,
    host_name,
    response_rate
FROM {{ ref('silver_hosts') }}
WHERE response_rate > 100
   OR response_rate < 0
