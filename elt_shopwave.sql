-- ============================================================
--  PROYECTO ELT PRÁCTICO CON SQL — ShopWave
--  Dataset: Brazilian E-Commerce Public Dataset by Olist
--  Autor: Hugo Perez (IX)
--  Curso: Analítica de Datos
-- ============================================================


-- ============================================================
-- PARTE 1 — ARQUITECTURA ELT: CREAR SCHEMAS
-- ============================================================
-- Cada schema representa una etapa del ciclo de vida del dato.
-- RAW: datos crudos e inmutables
-- STAGING: datos limpios y estandarizados
-- MARTS: métricas listas para dashboards

CREATE SCHEMA IF NOT EXISTS raw;
CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS marts;


-- ============================================================
-- PARTE 2 — CAPA RAW: CARGAR DATOS CRUDOS
-- ============================================================
-- En RAW NO se limpian, transforman ni corrigen datos.
-- El objetivo es preservar la fuente original tal como llegó.
-- Todos los campos se definen como TEXT para evitar errores
-- de casting al momento de la ingestión.

-- Tabla: órdenes
CREATE TABLE IF NOT EXISTS raw.orders (
    order_id                          TEXT,
    customer_id                       TEXT,
    order_status                      TEXT,
    order_purchase_timestamp          TEXT,
    order_approved_at                 TEXT,
    order_delivered_carrier_date      TEXT,
    order_delivered_customer_date     TEXT,
    order_estimated_delivery_date     TEXT,
    cargado_en                        TIMESTAMP DEFAULT NOW()
);

-- Tabla: items de órdenes
CREATE TABLE IF NOT EXISTS raw.order_items (
    order_id              TEXT,
    order_item_id         TEXT,
    product_id            TEXT,
    seller_id             TEXT,
    shipping_limit_date   TEXT,
    price                 TEXT,
    freight_value         TEXT,
    cargado_en            TIMESTAMP DEFAULT NOW()
);

-- Tabla: clientes
CREATE TABLE IF NOT EXISTS raw.customers (
    customer_id               TEXT,
    customer_unique_id        TEXT,
    customer_zip_code_prefix  TEXT,
    customer_city             TEXT,
    customer_state            TEXT,
    cargado_en                TIMESTAMP DEFAULT NOW()
);

-- Tabla: productos
CREATE TABLE IF NOT EXISTS raw.products (
    product_id                   TEXT,
    product_category_name        TEXT,
    product_name_lenght          TEXT,
    product_description_lenght   TEXT,
    product_photos_qty           TEXT,
    product_weight_g             TEXT,
    product_length_cm            TEXT,
    product_height_cm            TEXT,
    product_width_cm             TEXT,
    cargado_en                   TIMESTAMP DEFAULT NOW()
);

-- ============================================================
-- INSTRUCCIONES PARA IMPORTAR LOS CSV EN pgAdmin / DBeaver:
-- ============================================================
-- Opción A — pgAdmin:
--   Click derecho en la tabla → Import/Export Data
--   Seleccionar el archivo CSV, activar "Header" y usar coma (,) como delimitador.
--
-- Opción B — DBeaver:
--   Click derecho en la tabla → Import Data → CSV
--   Mapear columnas y confirmar importación.
--
-- Opción C — COPY (desde terminal psql):
--   COPY raw.orders FROM '/ruta/olist_orders_dataset.csv' DELIMITER ',' CSV HEADER;
--   COPY raw.order_items FROM '/ruta/olist_order_items_dataset.csv' DELIMITER ',' CSV HEADER;
--   COPY raw.customers FROM '/ruta/olist_customers_dataset.csv' DELIMITER ',' CSV HEADER;
--   COPY raw.products FROM '/ruta/olist_products_dataset.csv' DELIMITER ',' CSV HEADER;


-- ============================================================
-- PARTE 3 — EXPLORACIÓN INICIAL DE DATOS
-- ============================================================
-- Objetivo: analizar calidad del dato antes de transformar.

-- 3.1 Conteo de registros por tabla
SELECT 'raw.orders'      AS tabla, COUNT(*) AS total_registros FROM raw.orders
UNION ALL
SELECT 'raw.order_items' AS tabla, COUNT(*) AS total_registros FROM raw.order_items
UNION ALL
SELECT 'raw.customers'   AS tabla, COUNT(*) AS total_registros FROM raw.customers
UNION ALL
SELECT 'raw.products'    AS tabla, COUNT(*) AS total_registros FROM raw.products;

-- 3.2 Valores nulos en orders
SELECT
    COUNT(*) FILTER (WHERE order_id IS NULL)                       AS nulos_order_id,
    COUNT(*) FILTER (WHERE customer_id IS NULL)                    AS nulos_customer_id,
    COUNT(*) FILTER (WHERE order_status IS NULL)                   AS nulos_order_status,
    COUNT(*) FILTER (WHERE order_purchase_timestamp IS NULL)       AS nulos_purchase_ts,
    COUNT(*) FILTER (WHERE order_delivered_customer_date IS NULL)  AS nulos_delivered_date
FROM raw.orders;

-- 3.3 Valores nulos en order_items
SELECT
    COUNT(*) FILTER (WHERE order_id IS NULL)    AS nulos_order_id,
    COUNT(*) FILTER (WHERE product_id IS NULL)  AS nulos_product_id,
    COUNT(*) FILTER (WHERE price IS NULL)       AS nulos_price,
    COUNT(*) FILTER (WHERE freight_value IS NULL) AS nulos_freight
FROM raw.order_items;

-- 3.4 Valores nulos en customers
SELECT
    COUNT(*) FILTER (WHERE customer_id IS NULL)        AS nulos_customer_id,
    COUNT(*) FILTER (WHERE customer_city IS NULL)      AS nulos_city,
    COUNT(*) FILTER (WHERE customer_state IS NULL)     AS nulos_state
FROM raw.customers;

-- 3.5 Valores nulos en products
SELECT
    COUNT(*) FILTER (WHERE product_id IS NULL)               AS nulos_product_id,
    COUNT(*) FILTER (WHERE product_category_name IS NULL)    AS nulos_categoria
FROM raw.products;

-- 3.6 Verificar duplicados en orders (order_id debe ser único)
SELECT order_id, COUNT(*) AS apariciones
FROM raw.orders
GROUP BY order_id
HAVING COUNT(*) > 1;

-- 3.7 Verificar duplicados en customers
SELECT customer_id, COUNT(*) AS apariciones
FROM raw.customers
GROUP BY customer_id
HAVING COUNT(*) > 1;

-- 3.8 Revisar formatos de fecha (muestra de valores)
SELECT DISTINCT order_purchase_timestamp
FROM raw.orders
LIMIT 10;

-- 3.9 Revisar distribución de estados de órdenes
SELECT order_status, COUNT(*) AS total
FROM raw.orders
GROUP BY order_status
ORDER BY total DESC;

-- 3.10 Revisar precios inconsistentes (valores en texto)
SELECT price, freight_value
FROM raw.order_items
WHERE price = '' OR price = '0' OR freight_value = ''
LIMIT 20;


-- ============================================================
-- PARTE 4 — CAPA STAGING: LIMPIEZA Y ESTANDARIZACIÓN
-- ============================================================
-- Aquí se resuelven problemas técnicos: tipos, nulos, duplicados.
-- NO se crean métricas de negocio todavía.

-- 4.1 Staging: orders
-- Se convierten fechas de TEXT a TIMESTAMP.
-- Se excluyen registros sin order_id o customer_id (nulos críticos).
-- Se conservan todos los estados para trazabilidad.

CREATE TABLE staging.stg_orders AS
SELECT
    order_id,
    customer_id,
    order_status,
    order_purchase_timestamp::TIMESTAMP          AS fecha_compra,
    order_approved_at::TIMESTAMP                 AS fecha_aprobacion,
    order_delivered_carrier_date::TIMESTAMP      AS fecha_despacho,
    order_delivered_customer_date::TIMESTAMP     AS fecha_entrega_cliente,
    order_estimated_delivery_date::TIMESTAMP     AS fecha_estimada_entrega,
    NOW()                                        AS procesado_en
FROM raw.orders
WHERE order_id IS NOT NULL
  AND customer_id IS NOT NULL
  AND order_purchase_timestamp IS NOT NULL;

-- 4.2 Staging: order_items
-- Se castean price y freight_value a NUMERIC.
-- Se descartan filas con price nulo o igual a cero (no aportan al análisis).
-- Se renombran columnas para mayor claridad.

CREATE TABLE staging.stg_order_items AS
SELECT
    order_id,
    order_item_id::INTEGER          AS numero_item,
    product_id,
    seller_id,
    shipping_limit_date::TIMESTAMP  AS fecha_limite_envio,
    price::NUMERIC                  AS precio,
    freight_value::NUMERIC          AS valor_flete,
    (price::NUMERIC + freight_value::NUMERIC) AS total_item,
    NOW()                           AS procesado_en
FROM raw.order_items
WHERE price IS NOT NULL
  AND price != ''
  AND price::NUMERIC > 0
  AND freight_value IS NOT NULL
  AND freight_value != '';

-- 4.3 Staging: customers
-- Se eliminan registros con ciudad o estado vacíos (no útiles geográficamente).
-- Se normalizan ciudad y estado a mayúsculas para consistencia.
-- Se usa customer_unique_id para evitar duplicar clientes con múltiples órdenes.

CREATE TABLE staging.stg_customers AS
SELECT DISTINCT ON (customer_unique_id)
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    UPPER(TRIM(customer_city))   AS ciudad,
    UPPER(TRIM(customer_state))  AS estado,
    NOW()                        AS procesado_en
FROM raw.customers
WHERE customer_id IS NOT NULL
  AND customer_city IS NOT NULL AND TRIM(customer_city) != ''
  AND customer_state IS NOT NULL AND TRIM(customer_state) != ''
ORDER BY customer_unique_id, customer_id;

-- 4.4 Staging: products
-- Se eliminan productos sin categoría (no clasificables para análisis).
-- Se castean campos numéricos de dimensiones/peso.
-- Se reemplaza NULL en categoría con 'sin_categoria' como fallback.

CREATE TABLE staging.stg_products AS
SELECT
    product_id,
    COALESCE(NULLIF(TRIM(product_category_name), ''), 'sin_categoria') AS categoria,
    NULLIF(product_name_lenght, '')::INTEGER         AS longitud_nombre,
    NULLIF(product_description_lenght, '')::INTEGER  AS longitud_descripcion,
    NULLIF(product_photos_qty, '')::INTEGER          AS cantidad_fotos,
    NULLIF(product_weight_g, '')::NUMERIC            AS peso_gramos,
    NOW()                                            AS procesado_en
FROM raw.products
WHERE product_id IS NOT NULL;


-- ============================================================
-- PARTE 5 — CAPA MARTS: MÉTRICAS DE NEGOCIO
-- ============================================================
-- Tablas optimizadas para dashboards y análisis.
-- Se responden preguntas concretas de negocio.

-- 5.1 MART: ventas_por_cliente
-- Responde: ¿Qué clientes compran más? ¿Cuál es el ticket promedio?
-- Se une stg_orders → stg_order_items → stg_customers

CREATE TABLE marts.ventas_por_cliente AS
SELECT
    c.customer_unique_id,
    c.ciudad,
    c.estado,
    COUNT(DISTINCT o.order_id)       AS total_ordenes,
    SUM(i.precio)                    AS ingresos_totales,
    AVG(i.precio)                    AS ticket_promedio,
    MIN(o.fecha_compra)              AS primera_compra,
    MAX(o.fecha_compra)              AS ultima_compra
FROM staging.stg_orders o
JOIN staging.stg_order_items i  ON o.order_id = i.order_id
JOIN staging.stg_customers c    ON o.customer_id = c.customer_id
GROUP BY c.customer_unique_id, c.ciudad, c.estado
ORDER BY ingresos_totales DESC;

-- 5.2 MART: ventas_por_producto
-- Responde: ¿Qué productos generan más ingresos? ¿Cuáles se venden más?

CREATE TABLE marts.ventas_por_producto AS
SELECT
    i.product_id,
    p.categoria,
    COUNT(i.order_id)         AS veces_vendido,
    SUM(i.precio)             AS ingresos_totales,
    AVG(i.precio)             AS precio_promedio,
    SUM(i.valor_flete)        AS flete_total
FROM staging.stg_order_items i
JOIN staging.stg_products p ON i.product_id = p.product_id
GROUP BY i.product_id, p.categoria
ORDER BY ingresos_totales DESC;

-- 5.3 MART: ventas_por_categoria
-- Responde: ¿Qué categorías generan más dinero? ¿Cuál tiene mejor rendimiento?

CREATE TABLE marts.ventas_por_categoria AS
SELECT
    p.categoria,
    COUNT(i.order_id)             AS total_ventas,
    COUNT(DISTINCT i.product_id)  AS productos_distintos,
    SUM(i.precio)                 AS ingresos_totales,
    AVG(i.precio)                 AS precio_promedio,
    SUM(i.valor_flete)            AS flete_total
FROM staging.stg_order_items i
JOIN staging.stg_products p ON i.product_id = p.product_id
GROUP BY p.categoria
ORDER BY ingresos_totales DESC;


-- ============================================================
-- PARTE 6 — CONSULTAS ANALÍTICAS
-- ============================================================
-- Se consumen únicamente las tablas MARTS.

-- 6.1 Top 10 clientes con mayores ingresos
SELECT
    customer_unique_id,
    ciudad,
    estado,
    total_ordenes,
    ingresos_totales,
    ticket_promedio
FROM marts.ventas_por_cliente
LIMIT 10;

-- 6.2 Top 10 productos más vendidos
SELECT
    product_id,
    categoria,
    veces_vendido,
    ingresos_totales,
    precio_promedio
FROM marts.ventas_por_producto
ORDER BY veces_vendido DESC
LIMIT 10;

-- 6.3 Top 10 categorías con mayores ingresos
SELECT
    categoria,
    total_ventas,
    productos_distintos,
    ingresos_totales,
    precio_promedio
FROM marts.ventas_por_categoria
LIMIT 10;

-- 6.4 Promedio de ventas diarias (total de ingresos / días activos)
SELECT
    DATE(o.fecha_compra)        AS fecha,
    COUNT(DISTINCT o.order_id)  AS ordenes_del_dia,
    SUM(i.precio)               AS ingresos_del_dia
FROM staging.stg_orders o
JOIN staging.stg_order_items i ON o.order_id = i.order_id
GROUP BY DATE(o.fecha_compra)
ORDER BY fecha;

-- 6.5 Mes con más ventas
SELECT
    TO_CHAR(o.fecha_compra, 'YYYY-MM')  AS mes,
    COUNT(DISTINCT o.order_id)          AS total_ordenes,
    SUM(i.precio)                       AS ingresos_totales
FROM staging.stg_orders o
JOIN staging.stg_order_items i ON o.order_id = i.order_id
GROUP BY TO_CHAR(o.fecha_compra, 'YYYY-MM')
ORDER BY ingresos_totales DESC
LIMIT 5;

-- 6.6 Tendencias de compra por trimestre
SELECT
    EXTRACT(YEAR FROM o.fecha_compra)    AS anio,
    EXTRACT(QUARTER FROM o.fecha_compra) AS trimestre,
    COUNT(DISTINCT o.order_id)           AS total_ordenes,
    SUM(i.precio)                        AS ingresos_totales
FROM staging.stg_orders o
JOIN staging.stg_order_items i ON o.order_id = i.order_id
GROUP BY anio, trimestre
ORDER BY anio, trimestre;


-- ============================================================
-- PARTE 7 — VALIDACIONES DE CALIDAD
-- ============================================================
-- Garantizar que el pipeline sea confiable antes de exponer a BI.

-- 7.1 Verificar duplicados en staging.stg_orders
SELECT order_id, COUNT(*) AS apariciones
FROM staging.stg_orders
GROUP BY order_id
HAVING COUNT(*) > 1;
-- Esperado: 0 filas

-- 7.2 Verificar nulos críticos en stg_order_items
SELECT COUNT(*) AS items_sin_precio
FROM staging.stg_order_items
WHERE precio IS NULL OR precio <= 0;
-- Esperado: 0

-- 7.3 Verificar métricas negativas en marts
SELECT COUNT(*) AS registros_negativos
FROM marts.ventas_por_cliente
WHERE ingresos_totales < 0 OR total_ordenes < 0;
-- Esperado: 0

-- 7.4 Verificar integridad referencial: todos los order_id de items existen en orders
SELECT COUNT(*) AS items_sin_orden
FROM staging.stg_order_items i
LEFT JOIN staging.stg_orders o ON i.order_id = o.order_id
WHERE o.order_id IS NULL;
-- Esperado: 0

-- 7.5 Verificar integridad referencial: todos los product_id de items existen en products
SELECT COUNT(*) AS items_sin_producto
FROM staging.stg_order_items i
LEFT JOIN staging.stg_products p ON i.product_id = p.product_id
WHERE p.product_id IS NULL;
-- Nota: puede haber algunos — los productos sin categoría se conservaron en staging

-- 7.6 Verificar que no haya clientes en marts sin ciudad o estado
SELECT COUNT(*) AS clientes_sin_ubicacion
FROM marts.ventas_por_cliente
WHERE ciudad IS NULL OR estado IS NULL;
-- Esperado: 0

-- 7.7 Verificar tipos de datos críticos (precio debe ser numérico y positivo)
SELECT
    MIN(precio)  AS precio_minimo,
    MAX(precio)  AS precio_maximo,
    AVG(precio)  AS precio_promedio
FROM staging.stg_order_items;
-- Si precio_minimo es negativo o NULL, hay un problema de limpieza


-- ============================================================
-- PARTE 9 — DESAFÍO ADICIONAL (Nivel Intermedio)
-- ============================================================
-- Tablas analíticas para ventas mensuales, crecimiento y tendencias.

-- 9.1 Ventas mensuales
CREATE TABLE marts.ventas_mensuales AS
SELECT
    TO_CHAR(o.fecha_compra, 'YYYY-MM')   AS mes,
    COUNT(DISTINCT o.order_id)           AS total_ordenes,
    COUNT(DISTINCT o.customer_id)        AS clientes_unicos,
    SUM(i.precio)                        AS ingresos_totales,
    AVG(i.precio)                        AS ticket_promedio
FROM staging.stg_orders o
JOIN staging.stg_order_items i ON o.order_id = i.order_id
GROUP BY TO_CHAR(o.fecha_compra, 'YYYY-MM')
ORDER BY mes;

-- 9.2 Crecimiento mensual (variación porcentual respecto al mes anterior)
-- Usa LAG() para comparar con el mes previo
CREATE TABLE marts.crecimiento_mensual AS
WITH base AS (
    SELECT
        mes,
        ingresos_totales,
        LAG(ingresos_totales) OVER (ORDER BY mes) AS ingresos_mes_anterior
    FROM marts.ventas_mensuales
)
SELECT
    mes,
    ingresos_totales,
    ingresos_mes_anterior,
    CASE
        WHEN ingresos_mes_anterior IS NULL OR ingresos_mes_anterior = 0 THEN NULL
        ELSE ROUND(((ingresos_totales - ingresos_mes_anterior) / ingresos_mes_anterior) * 100, 2)
    END AS variacion_porcentual
FROM base
ORDER BY mes;

-- 9.3 Tendencia: categorías con mayor crecimiento (primero vs último semestre)
CREATE TABLE marts.tendencia_categorias AS
WITH semestres AS (
    SELECT
        p.categoria,
        CASE
            WHEN o.fecha_compra < '2018-01-01' THEN 'primer_semestre'
            ELSE 'segundo_semestre'
        END AS periodo,
        SUM(i.precio) AS ingresos
    FROM staging.stg_orders o
    JOIN staging.stg_order_items i ON o.order_id = i.order_id
    JOIN staging.stg_products p    ON i.product_id = p.product_id
    GROUP BY p.categoria, periodo
)
SELECT
    categoria,
    MAX(CASE WHEN periodo = 'primer_semestre'  THEN ingresos END) AS ingresos_s1,
    MAX(CASE WHEN periodo = 'segundo_semestre' THEN ingresos END) AS ingresos_s2,
    ROUND(
        (MAX(CASE WHEN periodo = 'segundo_semestre' THEN ingresos END) -
         MAX(CASE WHEN periodo = 'primer_semestre'  THEN ingresos END)) /
        NULLIF(MAX(CASE WHEN periodo = 'primer_semestre' THEN ingresos END), 0) * 100,
    2) AS crecimiento_porcentual
FROM semestres
GROUP BY categoria
ORDER BY crecimiento_porcentual DESC NULLS LAST;
