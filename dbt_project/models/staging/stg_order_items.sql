-- models/staging/stg_order_items.sql
-- Limpieza y tipado de la tabla raw.order_items
-- Decisiones:
--   - Se castean price y freight_value a NUMERIC para poder hacer cálculos
--   - Se eliminan filas con precio nulo o cero (no aportan ingresos reales)
--   - Se crea columna total_item = precio + flete para facilitar agregaciones

SELECT
    order_id,
    order_item_id::INTEGER          AS numero_item,
    product_id,
    seller_id,
    shipping_limit_date::TIMESTAMP  AS fecha_limite_envio,
    price::NUMERIC                  AS precio,
    freight_value::NUMERIC          AS valor_flete,
    (price::NUMERIC + freight_value::NUMERIC) AS total_item
FROM {{ source('raw', 'order_items') }}
WHERE price IS NOT NULL
  AND price != ''
  AND price::NUMERIC > 0
  AND freight_value IS NOT NULL
  AND freight_value != ''
