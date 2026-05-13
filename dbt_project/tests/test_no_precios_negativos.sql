-- tests/test_no_precios_negativos.sql
-- Prueba: ningún item debe tener precio negativo o cero.
-- Si retorna filas, hay registros con precios inválidos que afectan
-- los ingresos totales calculados en MARTS.

SELECT order_id, product_id, precio
FROM {{ ref('stg_order_items') }}
WHERE precio IS NULL OR precio <= 0
