-- models/staging/stg_products.sql
-- Limpieza y tipado de raw.products
-- Decisiones:
--   - Se usa COALESCE + NULLIF para reemplazar categorías vacías con 'sin_categoria'
--     en lugar de eliminarlas, para no perder productos del análisis
--   - Se castean campos de dimensiones a NUMERIC/INTEGER para uso analítico futuro
--   - Se eliminan solo filas sin product_id (sin ID no hay forma de hacer JOIN)

SELECT
    product_id,
    COALESCE(NULLIF(TRIM(product_category_name), ''), 'sin_categoria') AS categoria,
    NULLIF(product_name_lenght, '')::INTEGER         AS longitud_nombre,
    NULLIF(product_description_lenght, '')::INTEGER  AS longitud_descripcion,
    NULLIF(product_photos_qty, '')::INTEGER          AS cantidad_fotos,
    NULLIF(product_weight_g, '')::NUMERIC            AS peso_gramos
FROM {{ source('raw', 'products') }}
WHERE product_id IS NOT NULL
