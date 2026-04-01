{% macro generate_schema_name(custom_schema_name, node) -%}
    {#
        Overrides dbt's default schema-naming convention.

        When a model/seed/snapshot declares `+schema: <name>` in dbt_project.yml,
        dbt normally prepends the target schema to produce `<target>_<custom>`.
        This macro strips that prefix so the schema is used exactly as declared,
        keeping Snowflake schemas clean (e.g. `bronze`, `silver`, `gold` rather
        than `dbt_schema_bronze`).

        Args:
            custom_schema_name (str | none) : Value from the `+schema` config.
            node               (dict)       : dbt node object (unused here).

        Returns:
            str : The schema name to use.
    #}
    {%- set default_schema = target.schema -%}
    {%- if custom_schema_name is none -%}
        {{ default_schema }}
    {%- else -%}
        {{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
