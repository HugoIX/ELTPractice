-- models/marts/crecimiento_mensual.sql
-- Desafío adicional: variación porcentual de ingresos mes a mes
-- Usa {{ ref('ventas_mensuales') }} — dbt ejecuta ventas_mensuales primero automáticamente

WITH base AS (
    SELECT
        mes,
        ingresos_totales,
        LAG(ingresos_totales) OVER (ORDER BY mes) AS ingresos_mes_anterior
    FROM {{ ref('ventas_mensuales') }}
)
SELECT
    mes,
    ingresos_totales,
    ingresos_mes_anterior,
    CASE
        WHEN ingresos_mes_anterior IS NULL OR ingresos_mes_anterior = 0 THEN NULL
        ELSE ROUND(
            ((ingresos_totales - ingresos_mes_anterior) / ingresos_mes_anterior) * 100,
        2)
    END AS variacion_porcentual
FROM base
ORDER BY mes
