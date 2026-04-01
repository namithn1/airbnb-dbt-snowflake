{% set incremental_flag = 1 %}
{% set incremental_column = 'created_at' %}

SELECT * FROM {{ ref('bronze_bookings') }}
{% if incremental_flag == 1 %}
WHERE {{ incremental_column }} > (SELECT COALESCE(MAX({{ incremental_column }}), '1900-01-01') FROM {{ ref('bronze_bookings') }})
{% endif %}