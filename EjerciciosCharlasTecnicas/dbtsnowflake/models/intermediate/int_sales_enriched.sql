-- Modelo intermedio: une pedidos con clientes y productos y calcula el importe.
select
    o.order_id,
    c.customer_name,
    p.product_name,
    o.quantity,
    p.unit_price,
    o.quantity * p.unit_price as total_amount,
    o.status
from {{ ref('stg_orders') }} o
join {{ ref('stg_customers') }} c using (customer_id)  -- PIEZA 1 corregida: clientes
join {{ ref('stg_products') }} p using (product_id)    -- PIEZA 2 corregida: productos
