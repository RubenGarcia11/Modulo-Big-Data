# Documentación · Puzzle Snowflake + dbt (Data Mart de ventas)

Resolución del ejercicio del repositorio
[`Practica_alumnos_Snowflake_dbt`](https://github.com/imagar2025-web/Practica_alumnos_Snowflake_dbt),
ejecutado en una cuenta trial propia de Snowflake (Workspaces + dbt).

## 1. Objetivo

Reconstruir el pipeline de un Data Mart de ventas para una empresa de equipamiento de motoristas:

- Reparar **3 dependencias `ref()`** para que el DAG coincida con el objetivo.
- Corregir **1 regla de negocio**: no facturar pedidos cancelados.
- Ejecutar `dbt seed` / `dbt build` en un esquema propio y mostrar el resultado.

Resultado esperado: **3 pedidos facturables por 220,00 €**.

## 2. DAG objetivo

```mermaid
flowchart TD
    O[(orders.csv)] --> SO[stg_orders]
    C[(customers.csv)] --> SC[stg_customers]
    P[(products.csv)] --> SP[stg_products]
    SO --> INT[int_sales_enriched]
    SC --> INT
    SP --> INT
    INT --> MART[fct_sales]
```

## 3. Entorno en Snowflake

Se ejecutó `setup/01_crear_entorno.sql` en un worksheet SQL de la cuenta trial:

| Objeto | Valor |
|---|---|
| Rol | `ACCOUNTADMIN` |
| Warehouse | `RIDERS_LAB_WH` (X-Small, auto-suspend 60 s) |
| Base de datos | `RIDERS_LAB_DB` |
| Esquema | `PUZZLE` |

El proyecto se importó en **Snowsight → Projects → Workspaces → Create workspace from Git repository**
(repositorio público, sin token). Como el repo es público, el workspace no permite hacer commit ni push:
las correcciones se aplicaron directamente en el editor del workspace.

## 4. Errores encontrados y correcciones

### Piezas 1 y 2 · `models/intermediate/int_sales_enriched.sql`

Los alias de los `JOIN` apuntaban a los modelos equivocados (`c` es cliente y `p` es producto, pero
estaban cruzados), lo que provocaba `invalid identifier CUSTOMER_ID`.

```diff
-join {{ ref('stg_products') }} c using (customer_id)  -- PIEZA 1
-join {{ ref('stg_customers') }} p using (product_id)  -- PIEZA 2
+join {{ ref('stg_customers') }} c using (customer_id)
+join {{ ref('stg_products') }} p using (product_id)
```

### Pieza 3 · `models/marts/fct_sales.sql` (origen del mart)

El mart leía directamente de `stg_orders`, saltándose el modelo intermedio que calcula `total_amount`
y aporta `customer_name` y `product_name`.

```diff
-from {{ ref('stg_orders') }}
+from {{ ref('int_sales_enriched') }}
```

### Pieza 4 · `models/marts/fct_sales.sql` (regla de negocio)

El filtro solo excluía `PENDING`, de modo que los pedidos `CANCELLED` se facturaban. Se pasa a una lista
positiva de estados facturables.

```diff
-where status != 'PENDING'
+where status in ('SHIPPED', 'DELIVERED')
```

Código final de `fct_sales.sql`:

![fct_sales.sql corregido](img/captura0_fct_sales_corregido.jpg)

## 5. Ejecución

En el panel de dbt del workspace se ejecutó **Build** sobre todo el proyecto
(`dbt build --target dev`, sin `--select`). `build` incluye las seeds, los modelos y los tests,
por lo que no hizo falta ejecutar `dbt seed` por separado (el desplegable de Workspaces no ofrece
esa operación).

Resultado: **`Done. PASS=18 WARN=0 ERROR=0 SKIP=0 TOTAL=18`** — 3 seeds, 4 vistas, 1 tabla y 10 tests.
El test singular `assert_no_cancelled_sales` pasa (devuelve 0 filas).

![dbt build: tests en PASS](img/captura2a_dbt_build_tests_OK_hq.jpg)

## 6. DAG final

Las tres seeds alimentan sus modelos de staging, estos convergen en `int_sales_enriched` y este
alimenta a `fct_sales`. Se muestran los 8 de 8 nodos. Coincide con el DAG objetivo.

![DAG final](img/captura1_DAG_final_legible.jpg)

**Por qué el linaje tiene ese orden:** cada `ref()` crea una dependencia explícita y dbt ordena el
grafo con ellas. El staging (vistas) debe existir antes que el intermedio, que combina pedidos,
clientes y productos y calcula el importe. El mart (tabla) solo se construye cuando el intermedio
está listo.

## 7. Resultado del mart

`dbt show --select fct_sales`:

![dbt show de fct_sales](img/captura2b_dbt_show_fct_sales_hq.jpg)

| Pedido | Cliente | Producto | Cantidad | Precio unit. | Estado | Total (€) |
|---|---|---|---:|---:|---|---:|
| 1001 | Ana | Casco urbano | 2 | 50 | DELIVERED | 100,00 |
| 1002 | Luis | Guantes tecnicos | 1 | 30 | SHIPPED | 30,00 |
| 1003 | Ana | Guantes tecnicos | 3 | 30 | DELIVERED | 90,00 |

El pedido 1004 (`CANCELLED`) queda fuera del mart.

Verificación con SQL sobre `RIDERS_LAB_DB.PUZZLE.FCT_SALES`:

```sql
SELECT COUNT(*) AS PEDIDOS_FACTURABLES, SUM(TOTAL_AMOUNT) AS FACTURACION_TOTAL
FROM RIDERS_LAB_DB.PUZZLE.FCT_SALES;
```

Resultado: **3 pedidos, 220,00 €**.

![Consulta de verificación](img/captura3_consulta_total_220.jpg)

## 8. Preguntas de la entrega

**¿Por qué hay que construir staging antes de intermedio y mart?**
Porque cada capa depende de la anterior mediante `ref()`. El intermedio necesita las vistas de staging
para unir pedidos, clientes y productos, y el mart necesita el intermedio. dbt deduce ese orden del
DAG y lo respeta al ejecutar.

**¿Por qué no podemos contar `CANCELLED` como venta?**
Un pedido cancelado nunca llegó a facturarse, así que incluirlo inflaría la facturación (aquí daría
270 € en lugar de 220 €). Por eso el filtro usa una lista positiva (`SHIPPED`, `DELIVERED`) en vez de
excluir estados uno a uno, y el test `assert_no_cancelled_sales` lo vigila.

## 9. Estructura de esta carpeta

```
dbtsnowflake/
├── DOCUMENTACION.md        ← este documento
├── img/                    ← capturas
├── models/                 ← modelos dbt (con las correcciones)
├── seeds/  tests/  setup/  docs/  presentacion/
├── dbt_project.yml
└── profiles.yml
```

## 10. Notas

- La captura del DAG tiene poca resolución porque el navegador integrado entrega las capturas a un
  máximo de 800 px de ancho. Los nombres de los nodos se leen, pero no los detalles pequeños.
- No se incluyeron credenciales en ningún archivo. `profiles.yml` es el del repositorio original.
