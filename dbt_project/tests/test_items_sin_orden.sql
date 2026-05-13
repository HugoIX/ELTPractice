-- tests/test_items_sin_orden.sql
-- Prueba: todos los order_id de stg_order_items deben existir en stg_orders.
-- Si retorna filas, hay items huérfanos que no pertenecen a ninguna orden
-- conocida — generarían ingresos sin orden asociada en los MARTS.

SELECT i.order_id
FROM {{ ref('stg_order_items') }} i
LEFT JOIN {{ ref('stg_orders') }} o ON i.order_id = o.order_id
WHERE o.order_id IS NULL
