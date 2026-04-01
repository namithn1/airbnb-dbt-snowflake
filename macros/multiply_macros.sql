{% macro multiply(x, y, precision=2) %}
    {#
        Multiplies two numeric columns/expressions and rounds to the given precision.

        Args:
            x         (str) : Left operand — column name or SQL expression.
            y         (str) : Right operand — column name or SQL expression.
            precision (int) : Decimal places to round to. Default: 2.

        Returns:
            SQL expression — ROUND(x * y, precision)

        Example usage in a model:
            {{ multiply('nights_booked', 'booking_amount', 2) }}
            -- renders as: ROUND(nights_booked * booking_amount, 2)
    #}
    ROUND({{ x }} * {{ y }}, {{ precision }})
{% endmacro %}
