-- models/marts/ventas_mensuales.sql
-- Desafío adicional: ventas agregadas por mes para análisis de tendencias

SELECT
    TO_CHAR(o.fecha_compra, 'YYYY-MM')  AS mes,
    COUNT(DISTINCT o.order_id)          AS total_ordenes,
    COUNT(DISTINCT o.customer_id)       AS clientes_unicos,
    SUM(i.precio)                       AS ingresos_totales,
    AVG(i.precio)                       AS ticket_promedio
FROM {{ ref('stg_orders') }} o
JOIN {{ ref('stg_order_items') }} i ON o.order_id = i.order_id
GROUP BY TO_CHAR(o.fecha_compra, 'YYYY-MM')
ORDER BY mes
