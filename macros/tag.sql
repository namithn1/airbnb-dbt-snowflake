{% macro tag(col) %}
    {#
        Categorises a numeric price column into low / medium / high buckets.

        Args:
            col (str) : SQL expression representing the price value.

        Returns:
            SQL CASE expression:
                < 100  → 'low'
                < 200  → 'medium'
                >= 200 → 'high'

        Example usage in a model:
            {{ tag('CAST(price_per_night AS INT)') }}
    #}
    CASE
        WHEN {{ col }} < 100  THEN 'low'
        WHEN {{ col }} < 200  THEN 'medium'
        ELSE 'high'
    END
{% endmacro %}
