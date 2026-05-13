# Parte 8 — Preguntas Conceptuales: ELT práctico con SQL
**Autor:** Hugo Perez (IX)
**Curso:** Analítica de Datos

---

## 1️⃣ ¿Por qué la capa RAW no debe modificarse?

La capa RAW es la **única copia fiel de la fuente original**. Si se modifica, se pierde la trazabilidad: ya no se puede saber si un error ocurrió en la fuente o fue introducido en el pipeline.

Su inmutabilidad cumple tres funciones críticas:

- **Auditoría:** permite comparar en cualquier momento el dato original con el transformado.
- **Reprocesamiento:** si una transformación falla o introduce errores, se puede volver a ejecutar desde RAW sin necesidad de reingestar los datos.
- **Confianza:** cualquier métrica publicada en MARTS puede rastrearse hasta su origen exacto en RAW.

> Regla de oro: en RAW nunca se hace `UPDATE`, `DELETE` ni ningún tipo de modificación. Si algo debe corregirse, se corrige en STAGING mediante una nueva transformación.

---

## 2️⃣ ¿Qué ventajas tiene ELT frente a ETL tradicional?

En **ETL** (Extract → Transform → Load), la transformación ocurre *antes* de cargar, en un servidor externo o en código Python/Spark. En **ELT** (Extract → Load → Transform), los datos se cargan primero crudos y la transformación ocurre *dentro* del warehouse con SQL.

| Criterio | ETL | ELT |
|---|---|---|
| Dónde transforma | Servidor externo | Dentro del warehouse |
| Escalabilidad | Limitada por el servidor | Elástica (cloud o PostgreSQL) |
| Velocidad de ingestión | Lenta (transforma antes de cargar) | Rápida (carga directa) |
| Mantenimiento | Alto (múltiples sistemas) | Bajo (SQL centralizado) |
| Acceso a datos crudos | No siempre disponible | Siempre disponible en RAW |
| Herramientas | Python, Spark, Airflow pesado | SQL, dbt, PostgreSQL |

La ventaja principal de ELT es que **la potencia de cómputo reside en el warehouse**, no en servidores intermedios. Esto lo hace más eficiente, más simple de mantener y más adecuado para volúmenes grandes de datos.

---

## 3️⃣ ¿Por qué es importante separar STAGING de MARTS?

Porque resuelven problemas completamente distintos:

- **STAGING** resuelve problemas *técnicos*: tipos de datos incorrectos, nulos, duplicados, formatos inconsistentes. No sabe nada de negocio.
- **MARTS** resuelve problemas *de negocio*: ¿cuánto vendió cada cliente?, ¿qué categoría creció más?. No sabe nada de limpieza técnica.

Si se mezclan ambas responsabilidades en una sola capa:

- Una corrección técnica podría romper una métrica de negocio sin que nadie lo note.
- Un cambio en la lógica de negocio podría afectar la limpieza de los datos.
- Los errores son más difíciles de rastrear porque no se sabe en qué punto del proceso ocurrieron.

La separación garantiza que **cada capa haga una sola cosa bien**, lo que hace el pipeline más fácil de mantener, probar y depurar.

---

## 4️⃣ ¿Qué problemas ocurren cuando se mezcla limpieza con lógica de negocio?

Cuando limpieza y lógica de negocio conviven en la misma capa o consulta, se generan varios problemas:

- **Errores silenciosos:** una corrección de tipo de dato puede alterar un cálculo de negocio sin que el error sea evidente.
- **Imposibilidad de reutilización:** si la limpieza y la agregación están mezcladas, no se puede reutilizar la limpieza para otros análisis.
- **Dificultad para depurar:** cuando una métrica es incorrecta, no se sabe si el error está en la limpieza o en la lógica de negocio.
- **Pipelines frágiles:** cualquier cambio en las reglas de negocio obliga a reescribir también la lógica de limpieza, y viceversa.
- **Pérdida de trazabilidad:** no hay un estado intermedio limpio y estable al que referirse.

> En la industria, esto se conoce como "mezcla de responsabilidades" y es una de las causas más frecuentes de dashboards con inconsistencias.

---

## 5️⃣ ¿Por qué SQL se convirtió en el motor principal de transformación moderna?

SQL se consolidó como el motor de transformación moderno por varias razones convergentes:

1. **Ubicuidad:** SQL es el lenguaje más conocido por analistas, ingenieros y científicos de datos. No requiere aprender Python, Scala ni Spark para transformar datos.

2. **Cómputo en el warehouse:** con el auge de cloud warehouses como Snowflake, BigQuery y Redshift, la potencia de cómputo ya reside donde están los datos. Mover la transformación al warehouse con SQL es más eficiente que transformar externamente.

3. **Expresividad moderna:** SQL moderno incluye `CTEs (WITH)`, `Window Functions`, `CASE WHEN`, `COALESCE`, `NULLIF`, `FILTER`, `LATERAL` y muchas otras funciones que permiten implementar lógica de negocio compleja de forma declarativa.

4. **Materialización por capas:** el patrón `CREATE TABLE AS SELECT (CTAS)` permite construir el pipeline capa a capa, materializando cada transformación como una nueva tabla — exactamente el modelo RAW → STAGING → MARTS.

5. **Ecosistema dbt:** herramientas como **dbt (data build tool)** estandarizaron el uso de SQL como lenguaje de transformación, añadiendo versionado, documentación y pruebas automáticas. Esto elevó SQL al nivel de cualquier lenguaje de programación en términos de ingeniería de software.

> SQL pasó de ser un lenguaje de *consulta* a ser un lenguaje de *construcción* de pipelines de datos. En el stack moderno, SQL no lee datos: los transforma, los organiza y los prepara para el negocio.
