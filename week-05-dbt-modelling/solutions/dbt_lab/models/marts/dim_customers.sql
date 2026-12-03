select
    c.customer_key,
    c.customer_name,
    c.market_segment,
    c.account_balance,
    n.nation_name
from {{ ref('stg_tpch__customers') }} c
left join {{ ref('stg_tpch__nations') }} n on n.nation_key = c.nation_key
