-- models/marts/ventas_por_categoria.sql
-- ¿Qué categorías generan más dinero? ¿Qué categorías tienen mejor rendimiento?

SELECT
    p.categoria,
    COUNT(i.order_id)             AS total_ventas,
    COUNT(DISTINCT i.product_id)  AS productos_distintos,
    SUM(i.precio)                 AS ingresos_totales,
    AVG(i.precio)                 AS precio_promedio,
    SUM(i.valor_flete)            AS flete_total
FROM {{ ref('stg_order_items') }} i
JOIN {{ ref('stg_products') }} p ON i.product_id = p.product_id
GROUP BY p.categoria
ORDER BY ingresos_totales DESC
