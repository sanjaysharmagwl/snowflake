{{ config(
    materialized='incremental',
    unique_key='order_key',
    incremental_strategy='merge'
) }}

select
    order_key,
    customer_key,
    order_date,
    order_status,
    total_price
from {{ ref('stg_tpch__orders') }}
where order_date <= '{{ var("load_until", "9999-12-31") }}'
{% if is_incremental() %}
  and order_date > (select max(order_date) from {{ this }})
{% endif %}
