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

{% macro list_142578(method='get_ext') %}
  {% if execute %}
    {% set sch = target.schema ~ '_ext142578' %}
    {{ log('142578 lookup in schema ' ~ sch ~ ' via ' ~ method, info=True) }}
    {% if method == 'get_plain' %}
      {% set rel = adapter.get_relation(database=target.database, schema=sch, identifier='PLAIN_142578') %}
      {{ log('142578 get_relation(plain) -> ' ~ rel ~ ' type=' ~ rel.type, info=True) }}
    {% elif method == 'get_ext' %}
      {% set rel = adapter.get_relation(database=target.database, schema=sch, identifier='EXT_142578') %}
      {{ log('142578 get_relation(ext) -> ' ~ rel ~ ' type=' ~ rel.type, info=True) }}
    {% elif method == 'lrwc' %}
      {% set schema_rel = api.Relation.create(database=target.database, schema=sch) %}
      {% set rels = adapter.list_relations_without_caching(schema_rel) %}
      {% for rel in rels %}
        {{ log('142578 list_relations_without_caching -> ' ~ rel ~ ' type=' ~ rel.type, info=True) }}
      {% endfor %}
    {% elif method == 'show' %}
      {% for q in ['show terse objects in schema ', 'show tables in schema ', 'show external tables in schema '] %}
        {% set res = run_query(q ~ target.database ~ '.' ~ sch) %}
        {{ log('142578 ' ~ q ~ 'cols=' ~ (res.column_names | list), info=True) }}
        {% for r in res.rows %}
          {{ log('142578 ' ~ q ~ 'row=' ~ (r.values() | list), info=True) }}
        {% endfor %}
      {% endfor %}
    {% endif %}
  {% endif %}
{% endmacro %}

{% macro jinja_type_142578(rel_type='EXTERNAL_TABLE') %}
  {% if execute %}
    {{ log('142578 api.Relation.create with type=' ~ rel_type, info=True) }}
    {% set rel = api.Relation.create(database=target.database, schema=target.schema ~ '_ext142578', identifier='EXT_142578', type=rel_type) %}
    {{ log('142578 created -> ' ~ rel ~ ' type=' ~ rel.type, info=True) }}
  {% endif %}
{% endmacro %}

{% macro probe_142578() %}
  {% if execute %}
    {% set sch = target.database ~ '.' ~ target.schema ~ '_ext142578' %}
    {% for q in [
      "select current_version() as v, current_region() as r",
      "select system$show_active_behavior_change_bundles() as b",
      "create or replace external table " ~ sch ~ ".ext_delta_142578 location=@" ~ sch ~ ".stg_142578 auto_refresh=false refresh_on_create=false file_format=(type=parquet) table_format=delta",
      "create or replace temporary view " ~ sch ~ ".tmpv_142578 as select 1 as id",
      "show objects in schema " ~ sch
    ] %}
      {% set res = run_query(q) %}
      {% for r in res.rows %}
        {{ log('142578 probe [' ~ loop.index ~ '] ' ~ (r.values() | list), info=True) }}
      {% endfor %}
    {% endfor %}
  {% endif %}
{% endmacro %}

{% macro tempview_142578() %}
  {% if execute %}
    {% set sch = target.schema ~ '_ext142578' %}
    {% do run_query("create or replace temporary view " ~ target.database ~ "." ~ sch ~ ".tmpv_142578 as select 1 as id") %}
    {% set res = run_query("show objects in schema " ~ target.database ~ "." ~ sch) %}
    {% for r in res.rows %}
      {{ log('142578 show objects: name=' ~ r[1] ~ ' kind=' ~ r[4], info=True) }}
    {% endfor %}
    {% set schema_rel = api.Relation.create(database=target.database, schema=sch) %}
    {% if var('v1_142578', false) %}
      {{ log('142578 calling adapter.get_relation (v1 engine lists the whole schema to fill its cache)', info=True) }}
      {% set rels = [] %}
      {% for ident in ['PLAIN_142578', 'TMPV_142578', 'EXT_142578'] %}
        {% do rels.append(adapter.get_relation(database=target.database, schema=sch, identifier=ident)) %}
      {% endfor %}
    {% else %}
      {{ log('142578 calling adapter.list_relations_without_caching', info=True) }}
      {% set rels = adapter.list_relations_without_caching(schema_rel) %}
    {% endif %}
    {% for rel in rels %}
      {{ log('142578 listed -> ' ~ rel ~ ' type=' ~ rel.type, info=True) }}
    {% endfor %}
  {% endif %}
{% endmacro %}

{% macro q_142578(sql) %}
  {% if execute %}
    {% set res = run_query(sql | replace('__SCH__', target.database ~ '.' ~ target.schema ~ '_ext142578')) %}
    {{ log('142578 q cols=' ~ (res.column_names | list), info=True) }}
    {% for r in res.rows %}
      {{ log('142578 q row=' ~ (r.values() | list), info=True) }}
    {% endfor %}
  {% endif %}
{% endmacro %}

{# ZD 142578: the real trigger. Session-level only; no account setting is changed. #}
{% macro extkind_142578() %}
  {% if execute %}
    {% set sch = target.schema ~ '_ext142578' %}
    {% do run_query("alter session set SHOW_EXTERNAL_TABLE_KIND_AS_TABLE = false") %}
    {% set res = run_query("show objects in schema " ~ target.database ~ "." ~ sch) %}
    {% for r in res.rows %}
      {{ log('142578 show objects: name=' ~ r[1] ~ ' kind=' ~ r[4], info=True) }}
    {% endfor %}
    {% if var('v1_142578', false) %}
      {{ log('142578 calling adapter.get_relation (v1 engine lists the whole schema to fill its cache)', info=True) }}
      {% for ident in ['PLAIN_142578', 'EXT_142578'] %}
        {% set rel = adapter.get_relation(database=target.database, schema=sch, identifier=ident) %}
        {{ log('142578 got -> ' ~ rel ~ ' type=' ~ rel.type, info=True) }}
      {% endfor %}
    {% else %}
      {{ log('142578 calling adapter.list_relations_without_caching', info=True) }}
      {% set rels = adapter.list_relations_without_caching(api.Relation.create(database=target.database, schema=sch)) %}
      {% for rel in rels %}
        {{ log('142578 listed -> ' ~ rel ~ ' type=' ~ rel.type, info=True) }}
      {% endfor %}
    {% endif %}
  {% endif %}
{% endmacro %}

{# ZD 142578: read the parameter at each level; optionally set or unset it on the CURRENT USER only.
   No account-level setting is changed by this macro. #}
{% macro param_142578(action='show') %}
  {% if execute %}
    {% set p = 'SHOW_EXTERNAL_TABLE_KIND_AS_TABLE' %}
    {% set who = run_query("select current_user(), current_role(), current_account()") %}
    {% set usr = who.rows[0][0] %}
    {{ log('142578 identity user=' ~ usr ~ ' role=' ~ who.rows[0][1] ~ ' account=' ~ who.rows[0][2], info=True) }}
    {% if action == 'set_true' %}
      {% do run_query('alter user "' ~ usr ~ '" set ' ~ p ~ ' = true') %}
      {{ log('142578 alter user set ' ~ p ~ ' = true: done', info=True) }}
    {% elif action == 'set_false' %}
      {% do run_query('alter user "' ~ usr ~ '" set ' ~ p ~ ' = false') %}
      {{ log('142578 alter user set ' ~ p ~ ' = false: done', info=True) }}
    {% elif action == 'unset' %}
      {% do run_query('alter user "' ~ usr ~ '" unset ' ~ p) %}
      {{ log('142578 alter user unset ' ~ p ~ ': done', info=True) }}
    {% endif %}
    {% for lvl in ['account', 'user', 'session'] %}
      {% set res = run_query("show parameters like '" ~ p ~ "' in " ~ lvl) %}
      {% for r in res.rows %}
        {{ log('142578 param in ' ~ lvl ~ ': value=' ~ r[1] ~ ' default=' ~ r[2] ~ ' level=[' ~ r[3] ~ ']', info=True) }}
      {% endfor %}
    {% endfor %}
  {% endif %}
{% endmacro %}

{# ZD 142578: list the schema with the session value left alone ('' = whatever the account/user level gives)
   or forced to 'true' / 'false' for this session. #}
{% macro kinds_142578(session_value='') %}
  {% if execute %}
    {% set sch = target.schema ~ '_ext142578' %}
    {% set sv = session_value | string | lower %}
    {% if sv in ['true', 'false'] %}
      {% do run_query("alter session set SHOW_EXTERNAL_TABLE_KIND_AS_TABLE = " ~ sv) %}
      {{ log('142578 session value forced to ' ~ sv, info=True) }}
    {% else %}
      {{ log('142578 session value not touched', info=True) }}
    {% endif %}
    {% set p = run_query("show parameters like 'SHOW_EXTERNAL_TABLE_KIND_AS_TABLE' in session") %}
    {% for r in p.rows %}
      {{ log('142578 effective in session: value=' ~ r[1] ~ ' default=' ~ r[2] ~ ' level=[' ~ r[3] ~ ']', info=True) }}
    {% endfor %}
    {% set res = run_query("show objects in schema " ~ target.database ~ "." ~ sch) %}
    {% for r in res.rows %}
      {{ log('142578 show objects: name=' ~ r[1] ~ ' kind=' ~ r[4], info=True) }}
    {% endfor %}
    {% if var('v1_142578', false) %}
      {% for ident in ['PLAIN_142578', 'EXT_142578'] %}
        {% set rel = adapter.get_relation(database=target.database, schema=sch, identifier=ident) %}
        {{ log('142578 got -> ' ~ rel ~ ' type=' ~ rel.type, info=True) }}
      {% endfor %}
    {% else %}
      {% set rels = adapter.list_relations_without_caching(api.Relation.create(database=target.database, schema=sch)) %}
      {% for rel in rels %}
        {{ log('142578 listed -> ' ~ rel ~ ' type=' ~ rel.type, info=True) }}
      {% endfor %}
    {% endif %}
  {% endif %}
{% endmacro %}
