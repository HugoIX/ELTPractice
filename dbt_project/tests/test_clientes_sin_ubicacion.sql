-- tests/test_clientes_sin_ubicacion.sql
-- Prueba: ningún cliente en el mart debe tener ciudad o estado nulo.
-- Si retorna filas, hay clientes que pasaron el filtro de staging
-- pero llegaron al mart sin ubicación — afectarían análisis geográficos.

SELECT customer_unique_id, ciudad, estado
FROM {{ ref('ventas_por_cliente') }}
WHERE ciudad IS NULL OR estado IS NULL
