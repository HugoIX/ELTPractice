-- models/staging/stg_customers.sql
-- Limpieza y estandarización de raw.customers
-- Decisiones:
--   - Se usa DISTINCT ON (customer_unique_id) para evitar duplicar clientes
--     que aparecen con distintos customer_id por tener múltiples órdenes
--   - Se normalizan ciudad y estado a MAYÚSCULAS para consistencia en agrupaciones
--   - Se eliminan registros sin ciudad o estado (no útiles para análisis geográfico)

SELECT DISTINCT ON (customer_unique_id)
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    UPPER(TRIM(customer_city))   AS ciudad,
    UPPER(TRIM(customer_state))  AS estado
FROM {{ source('raw', 'customers') }}
WHERE customer_id IS NOT NULL
  AND customer_city IS NOT NULL AND TRIM(customer_city) != ''
  AND customer_state IS NOT NULL AND TRIM(customer_state) != ''
ORDER BY customer_unique_id, customer_id
