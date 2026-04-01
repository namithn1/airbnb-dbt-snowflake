{% macro trimmer(column_name) %}
    {#
        Returns a SQL expression that trims whitespace and upper-cases a text column.

        Args:
            column_name (str) : The SQL column reference to clean.

        Returns:
            SQL expression — UPPER(TRIM(column_name))

        Example usage in a model:
            {{ trimmer('host_name') }}
            -- renders as: UPPER(TRIM(host_name))
    #}
    UPPER(TRIM({{ column_name }}))
{% endmacro %}
