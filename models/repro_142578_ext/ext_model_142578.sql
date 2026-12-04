{{ config(materialized='EXTERNAL_TABLE', static_analysis='off') }}
select 1 as id
