-- models/marts/ventas_por_cliente.sql
-- ¿Qué clientes compran más? ¿Cuál es el ticket promedio? ¿Cuántas órdenes tiene cada cliente?
-- Se usa ref() para referenciar modelos de staging — dbt gestiona las dependencias

SELECT
    c.customer_unique_id,
    c.ciudad,
    c.estado,
    COUNT(DISTINCT o.order_id)  AS total_ordenes,
    SUM(i.precio)               AS ingresos_totales,
    AVG(i.precio)               AS ticket_promedio,
    MIN(o.fecha_compra)         AS primera_compra,
    MAX(o.fecha_compra)         AS ultima_compra
FROM {{ ref('stg_orders') }} o
JOIN {{ ref('stg_order_items') }} i  ON o.order_id = i.order_id
JOIN {{ ref('stg_customers') }} c    ON o.customer_id = c.customer_id
GROUP BY c.customer_unique_id, c.ciudad, c.estado
ORDER BY ingresos_totales DESC
