-- tests/test_items_sin_producto.sql
-- Prueba: todos los product_id de stg_order_items deben existir en stg_products.
-- Si retorna filas, hay items con productos no registrados en el catálogo.
-- Estos ítems no podrían clasificarse por categoría en los MARTS.

SELECT i.order_id, i.product_id
FROM {{ ref('stg_order_items') }} i
LEFT JOIN {{ ref('stg_products') }} p ON i.product_id = p.product_id
WHERE p.product_id IS NULL
