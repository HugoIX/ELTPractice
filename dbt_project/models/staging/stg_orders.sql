-- models/staging/stg_orders.sql
-- Limpieza y tipado de la tabla raw.orders
-- Decisiones:
--   - Se convierten fechas de TEXT a TIMESTAMP
--   - Se excluyen filas sin order_id o customer_id (nulos críticos sin los que no hay análisis posible)
--   - Se excluyen filas sin fecha de compra (no se puede ubicar en el tiempo)

SELECT
    order_id,
    customer_id,
    order_status,
    order_purchase_timestamp::TIMESTAMP         AS fecha_compra,
    order_approved_at::TIMESTAMP                AS fecha_aprobacion,
    order_delivered_carrier_date::TIMESTAMP     AS fecha_despacho,
    order_delivered_customer_date::TIMESTAMP    AS fecha_entrega_cliente,
    order_estimated_delivery_date::TIMESTAMP    AS fecha_estimada_entrega
FROM {{ source('raw', 'orders') }}
WHERE order_id IS NOT NULL
  AND customer_id IS NOT NULL
  AND order_purchase_timestamp IS NOT NULL
