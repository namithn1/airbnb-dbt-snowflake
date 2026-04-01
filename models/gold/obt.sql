{{
    config(
        materialized = 'table',
        schema       = 'gold',
        tags         = ['gold', 'obt']
    )
}}

/*
  One Big Table (OBT)
  -------------------
  Denormalised wide table joining all three silver-layer entities.
  Intended for direct BI consumption and as the source for the gold
  ephemeral dimension/fact views.

  Grain: one row per booking
*/

{% set tables = [
    {
        "ref"     : ref('silver_bookings'),
        "columns" : "silver_bookings.*",
        "alias"   : "silver_bookings"
    },
    {
        "ref"     : ref('silver_listings'),
        "columns" : [
            "silver_listings.host_id",
            "silver_listings.property_type",
            "silver_listings.room_type",
            "silver_listings.city",
            "silver_listings.country",
            "silver_listings.accommodates",
            "silver_listings.bedrooms",
            "silver_listings.bathrooms",
            "silver_listings.price_per_night",
            "silver_listings.price_tag",
            "silver_listings.created_at AS listing_created_at"
        ] | join(', '),
        "alias"   : "silver_listings",
        "join_on" : "silver_bookings.listing_id = silver_listings.listing_id"
    },
    {
        "ref"     : ref('silver_hosts'),
        "columns" : [
            "silver_hosts.host_name",
            "silver_hosts.host_since",
            "silver_hosts.is_superhost",
            "silver_hosts.response_rate",
            "silver_hosts.response_rate_quality",
            "silver_hosts.created_at AS host_created_at"
        ] | join(', '),
        "alias"   : "silver_hosts",
        "join_on" : "silver_listings.host_id = silver_hosts.host_id"
    }
] %}

SELECT
    {% for t in tables %}
        {{ t['columns'] }}{% if not loop.last %},{% endif %}
    {% endfor %}

FROM
    {% for t in tables %}
        {% if loop.first %}
            {{ t['ref'] }} AS {{ t['alias'] }}
        {% else %}
            LEFT JOIN {{ t['ref'] }} AS {{ t['alias'] }} ON {{ t['join_on'] }}
        {% endif %}
    {% endfor %}
