-- ZD 141212: target-based snowflake_warehouse in the model's config block
{{ config(snowflake_warehouse=('WH_BLOCK_DEFAULT_X' if target.name == 'default' else 'WH_BLOCK_OTHER_X')) }}
select 1 as x
