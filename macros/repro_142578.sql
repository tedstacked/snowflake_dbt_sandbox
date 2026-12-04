{# ZD 142578 repro: Fusion "Invalid relation type: EXTERNAL_TABLE" #}
{% macro setup_142578() %}
  {% if execute %}
    {% set sch = target.database ~ '.' ~ target.schema ~ '_ext142578' %}
    {% do run_query('create schema if not exists ' ~ sch) %}
    {% do run_query("create or replace stage " ~ sch ~ ".stg_142578 url='s3://snowflake-workshop-lab/weather-nyc/' file_format=(type=json)") %}
    {% do run_query("create or replace external table " ~ sch ~ ".ext_142578 location=@" ~ sch ~ ".stg_142578 auto_refresh=false refresh_on_create=false file_format=(type=json)") %}
    {% do run_query("create or replace table " ~ sch ~ ".plain_142578 as select 1 as id") %}
    {% set res = run_query('show objects in schema ' ~ sch) %}
    {% for r in res.rows %}
      {{ log('142578 show objects row: ' ~ (r.values() | list), info=True) }}
    {% endfor %}
  {% endif %}
{% endmacro %}

{% macro list_142578(method='list') %}
  {% if execute %}
    {% set sch = target.schema ~ '_ext142578' %}
    {{ log('142578 listing schema ' ~ sch ~ ' via ' ~ method, info=True) }}
    {% if method == 'get' %}
      {% set rel = adapter.get_relation(database=target.database, schema=sch, identifier='PLAIN_142578') %}
      {{ log('142578 get_relation -> ' ~ rel, info=True) }}
    {% else %}
      {% set rels = adapter.list_relations(database=target.database, schema=sch) %}
      {% for rel in rels %}
        {{ log('142578 list_relations -> ' ~ rel ~ ' type=' ~ rel.type, info=True) }}
      {% endfor %}
    {% endif %}
  {% endif %}
{% endmacro %}
