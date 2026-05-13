-- tests/test_no_ingresos_negativos.sql
-- Prueba: ningún cliente en el mart debe tener ingresos negativos o cero.
-- Si retorna filas, algo salió mal en la agregación de precios
-- y el dashboard mostraría clientes con ventas negativas.

SELECT customer_unique_id, ingresos_totales
FROM {{ ref('ventas_por_cliente') }}
WHERE ingresos_totales IS NULL OR ingresos_totales <= 0
