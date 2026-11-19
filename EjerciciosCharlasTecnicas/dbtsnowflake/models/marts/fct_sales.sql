-- PUZZLE: la fuente del mart y la regla de negocio necesitan correccion.
-- Pista: el mart depende del modelo intermedio, no directamente del staging.
select
    order_id,
    customer_name,
    product_name,
    quantity,
    unit_price,
    total_amount,
    status
from {{ ref('int_sales_enriched') }}        -- PIEZA 3 corregida: el mart depende del intermedio
where status in ('SHIPPED', 'DELIVERED')     -- PIEZA 4 corregida: solo estados facturables
