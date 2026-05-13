-- models/marts/ventas_por_producto.sql
-- ¿Qué productos generan más ingresos? ¿Qué productos se venden más?

SELECT
    i.product_id,
    p.categoria,
    COUNT(i.order_id)     AS veces_vendido,
    SUM(i.precio)         AS ingresos_totales,
    AVG(i.precio)         AS precio_promedio,
    SUM(i.valor_flete)    AS flete_total
FROM {{ ref('stg_order_items') }} i
JOIN {{ ref('stg_products') }} p ON i.product_id = p.product_id
GROUP BY i.product_id, p.categoria
ORDER BY ingresos_totales DESC
