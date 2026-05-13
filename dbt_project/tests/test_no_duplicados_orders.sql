-- tests/validaciones.sql
-- Pruebas singulares de calidad del pipeline ShopWave
-- Regla dbt: esta consulta debe retornar 0 filas para pasar.
-- Si retorna filas, significa que hay registros problemáticos.
--
-- IMPORTANTE: En dbt las pruebas singulares son un archivo por prueba.
-- Este archivo contiene todas juntas para referencia — si quieres
-- ejecutarlas individualmente, crea un archivo separado por cada SELECT.
-- ─────────────────────────────────────────────────────────────────────

-- ✅ PRUEBA 1: No debe haber order_id duplicados en stg_orders
-- Si retorna filas, hay órdenes duplicadas que distorsionan métricas.
SELECT order_id, COUNT(*) AS apariciones
FROM {{ ref('stg_orders') }}
GROUP BY order_id
HAVING COUNT(*) > 1
