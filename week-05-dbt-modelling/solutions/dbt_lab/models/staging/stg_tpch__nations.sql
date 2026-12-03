select
    n_nationkey as nation_key,
    n_name      as nation_name
from {{ source('tpch', 'nation') }}
