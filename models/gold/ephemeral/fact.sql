{% set configs = [
    {
        "table" : ref('obt'),
        "columns" : "gold_obt.booking_id, gold_obt.listing_id, gold_obt.host_id, gold_obt.total_booking_amount, gold_obt.accommodates, gold_obt.bedrooms, gold_obt.bathrooms, gold_obt.price_per_night, gold_obt.service_fee, gold_obt.cleaning_fee",
        "alias" : "gold_obt"
    },
    {  
        "table" : ref('silver_listings'),
        "columns" : "",
        "alias" : "dim_listings",
        "join": "gold_obt.listing_id = dim_listings.listing_id"
    },
    {
        "table" : ref('silver_hosts'),
        "columns" : "",
        "alias" : "dim_hosts",
        "join": "gold_obt.host_id = dim_hosts.host_id"
    }
] %}

SELECT 
    {% set column_list = [] %}
    {% for config_item in configs %}
        {% if config_item['columns'] | trim != "" %}
            {% do column_list.append(config_item['columns']) %}
        {% endif %}
    {% endfor %}
    {{ column_list | join(', ') }}
FROM 
    {% for config_item in configs %}
        {% if loop.first %}
            {{ config_item['table'] }} AS {{ config_item['alias'] }}
        {% else %}
            LEFT JOIN {{ config_item['table'] }} AS {{ config_item['alias'] }} ON {{ config_item['join'] }}
        {% endif %}
    {% endfor %}