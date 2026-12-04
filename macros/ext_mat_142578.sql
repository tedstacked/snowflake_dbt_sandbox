{# ZD 142578 repro: a custom materialization whose name is not a built-in relation type #}
{% materialization EXTERNAL_TABLE, default %}
  {% set target_relation = this %}
  {% call statement('main') %}
    select 1
  {% endcall %}
  {{ return({'relations': []}) }}
{% endmaterialization %}
