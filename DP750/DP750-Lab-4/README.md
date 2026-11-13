# Laboratorio 4: Proteger objetos en Unity Catalog

Guía original: [04-secure-unity-catalog-objects](https://microsoftlearning.github.io/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/Instructions/Labs/04-secure-unity-catalog-objects.html)

Se securiza la tabla de clientes de *NorthMart Retail*: permisos a un grupo, filtro de filas, máscara de columna y secretos de Key Vault.

> **⚠️ El Ejercicio 4 (Azure Key Vault) no se puede completar.** El scope `retail-kv-scope` no existe porque mi cuenta de Azure no tiene permisos para crear el Key Vault ni el secret scope respaldado por él. Ver [Ejercicio 4](#ejercicio-4-azure-key-vault-secrets--no-realizable).

Se importa el notebook y se adjunta a cómputo **Serverless**.

![Notebook](img/01-notebook-importado.png)

## Ejercicio 1: Control de acceso

Catálogo `retail_catalog`, esquema `security_lab` y tabla `customers` con 6 filas:

```python
spark.sql(f"""
    CREATE CATALOG IF NOT EXISTS retail_catalog
    MANAGED LOCATION '{storage_root}'
    COMMENT 'Catalog for NorthMart Retail data assets'
""")
```

![Catálogo](img/02-catalogo.png)

```sql
CREATE SCHEMA IF NOT EXISTS retail_catalog.security_lab;
CREATE OR REPLACE TABLE retail_catalog.security_lab.customers AS SELECT * FROM VALUES ...;
```

![Esquema y tabla](img/03-esquema-tabla.png)

Permisos al grupo `retail-analysts` en los tres niveles de la jerarquía:

```sql
GRANT USE CATALOG ON CATALOG retail_catalog TO `retail-analysts`;
GRANT USE SCHEMA  ON SCHEMA  retail_catalog.security_lab TO `retail-analysts`;
GRANT SELECT      ON TABLE   retail_catalog.security_lab.customers TO `retail-analysts`;
```

![Grants](img/04-grants.png)

Verificación: `retail-analysts` aparece con `SELECT` sobre la tabla.

```sql
SHOW GRANTS ON TABLE retail_catalog.security_lab.customers;
```

![SHOW GRANTS](img/05-show-grants.png)

## Ejercicio 2: Filtro de filas

La función devuelve `TRUE` para la región `North` o para mi usuario. El usuario se obtiene con `current_user()` en Python, sin escribir el email en el notebook.

```python
me = spark.sql("SELECT current_user()").first()[0]
spark.sql(f"""
    CREATE OR REPLACE FUNCTION retail_catalog.security_lab.region_filter(region STRING)
    RETURN region = 'North' OR current_user() = '{me}'
""")
```

![Función filtro](img/06-funcion-filtro.png)

```sql
ALTER TABLE retail_catalog.security_lab.customers
SET ROW FILTER retail_catalog.security_lab.region_filter ON (region);
```

![Aplicar filtro](img/07-aplicar-filtro.png)

Al ser el usuario privilegiado se ven las **6 filas**. Otro usuario solo vería las 2 de `North`.

![Test filtro](img/08-test-filtro.png)

Se elimina el filtro y se confirman las 6 filas:

```sql
ALTER TABLE retail_catalog.security_lab.customers DROP ROW FILTER;
```

![Quitar filtro](img/09-quitar-filtro.png)

## Ejercicio 3: Máscara de columna

```python
spark.sql(f"""
    CREATE OR REPLACE FUNCTION retail_catalog.security_lab.mask_email(email STRING)
    RETURN CASE WHEN current_user() = '{me}' THEN email ELSE '***@***.com' END
""")
```

![Función máscara](img/10-funcion-mascara.png)

```sql
ALTER TABLE retail_catalog.security_lab.customers
ALTER COLUMN email SET MASK retail_catalog.security_lab.mask_email;
```

![Aplicar máscara](img/11-aplicar-mascara.png)

Como usuario privilegiado se ven los emails reales. Otro usuario vería `***@***.com`.

![Test máscara](img/12-test-mascara.png)

```sql
ALTER TABLE retail_catalog.security_lab.customers ALTER COLUMN email DROP MASK;
```

![Quitar máscara](img/13-quitar-mascara.png)

## Ejercicio 4: Azure Key Vault Secrets — NO REALIZABLE

**Motivo:** los permisos de la suscripción de Azure no permiten crear el Key Vault, añadir el secreto `loyalty-api-key` ni crear el secret scope `retail-kv-scope` (requisitos previos de la guía). Sin el scope, todas las tareas del ejercicio fallan:

```python
display(dbutils.secrets.list("retail-kv-scope"))
```

```
IllegalArgumentException: Scope does not exist with name retail-kv-scope
```

![Error secretos](img/14-error-secretos.png)

El código de las tareas 4.1 a 4.4 está escrito en el notebook pero **no se ha ejecutado**:

```python
api_key = dbutils.secrets.get(scope="retail-kv-scope", key="loyalty-api-key")
connection_string = f"https://loyalty.northmart.com/api?key={api_key}"
```

```sql
SELECT secret('retail-kv-scope', 'loyalty-api-key');
```

## Limpieza

La celda final elimina filtro, máscara, funciones, tabla, esquema y catálogo.
