# Laboratorio 6: Modelado de datos con Unity Catalog

Guía original: [06-design-implement-data-modeling-unity-catalog](https://microsoftlearning.github.io/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/Instructions/Labs/06-design-implement-data-modeling-unity-catalog.html)
Notebook: [06-design-implement-data-modeling-unity-catalog-2.ipynb](06-design-implement-data-modeling-unity-catalog-2.ipynb)

**Escenario:** Northbank Financial necesita historial de clientes, transacciones rápidas de consultar, auditoría (Basel III / FCA) y recuperación ante errores.
**Requisitos:** workspace Databricks Premium con Unity Catalog, privilegio `CREATE CATALOG` y cómputo **Serverless**.

> En las capturas el catálogo se llama `banking_lab_ruben`; aquí se usa `banking_lab` como en la guía.

## Modelo

```
banking_lab.silver
├── dim_customer       SCD2 · CLUSTER BY (customer_id) · CDF
└── fact_transactions  CLUSTER BY (customer_id, transaction_date) · CDF
```

![Notebook](img/01-NOTEBOOK-EJERCICIO-1.png)

## Ejercicio 1: Catálogo, esquema y tablas

El catálogo hereda la ubicación de almacenamiento del catálogo por defecto:

```python
default_catalog = spark.catalog.currentCatalog()
storage_root = (spark.sql(f"DESCRIBE CATALOG EXTENDED {default_catalog}")
    .filter("info_name = 'Storage Root'").select("info_value").first()[0])

spark.sql(f"""
    CREATE CATALOG IF NOT EXISTS banking_lab
    MANAGED LOCATION '{storage_root}'
    COMMENT 'Northbank Financial lakehouse platform for customer analytics and regulatory reporting'
""")
```

![Catálogo](img/02-CREAR-CATALOGO.png)

```sql
CREATE SCHEMA IF NOT EXISTS banking_lab.silver
  COMMENT 'Cleansed and enriched banking data — customer dimensions and transaction facts';
```

![Esquema silver](img/03-CREAR-ESQUEMA-SILVER.png)

`dim_customer` usa una clave sustituta `GENERATED ALWAYS AS IDENTITY`, `CLUSTER BY` (liquid clustering) y Change Data Feed:

```sql
CREATE TABLE IF NOT EXISTS banking_lab.silver.dim_customer (
  customer_sk  BIGINT GENERATED ALWAYS AS IDENTITY,
  customer_id  STRING NOT NULL,
  full_name STRING, email STRING, city STRING, segment STRING, account_type STRING,
  valid_from   TIMESTAMP NOT NULL,
  valid_to     TIMESTAMP NOT NULL,
  is_current   BOOLEAN
)
USING DELTA
CLUSTER BY (customer_id)
COMMENT 'Customer dimension — SCD Type 2'
TBLPROPERTIES (delta.enableChangeDataFeed = true);
```

![dim_customer](img/04-CREAR-DIM-CUSTOMER.png)

`fact_transactions` agrupa por cliente y fecha, y permite valores por defecto en columnas:

```sql
CREATE TABLE IF NOT EXISTS banking_lab.silver.fact_transactions (
  transaction_id   STRING NOT NULL,
  account_id       STRING,
  customer_id      STRING,
  transaction_type STRING,
  amount           DECIMAL(15,2),
  currency         STRING DEFAULT 'GBP',
  transaction_date DATE,
  description      STRING
)
USING DELTA
CLUSTER BY (customer_id, transaction_date)
COMMENT 'Banking payment transactions'
TBLPROPERTIES (delta.enableChangeDataFeed = true, 'delta.feature.allowColumnDefaults'='supported');
```

![fact_transactions](img/05-CREAR-FACT-TRANSACTIONS.png)

## Ejercicio 2: SCD Tipo 2 en la dimensión de clientes

Se cargan 8 clientes con `valid_from = 2020-01-01`, `valid_to = 9999-12-31` e `is_current = true`.

![Carga inicial](img/06-CARGA-CLIENTES-INICIAL.png)

```sql
SELECT customer_sk, customer_id, full_name, city, segment, is_current
FROM banking_lab.silver.dim_customer ORDER BY customer_sk;
```

![8 clientes](img/07-VERIF-CLIENTES-INICIALES.png)

Los cambios llegan en una vista temporal `staging_customers`: C-1001 (se muda a Oxford y pasa a Premium), C-1003 (a Londres), C-1006 (cambia el email) y C-1009 (cliente nuevo).

![Staging](img/08-DATOS-STAGING.png)

**Paso 1.** `MERGE` cierra las versiones cambiadas (3 filas actualizadas):

```sql
MERGE INTO banking_lab.silver.dim_customer AS target
USING staging_customers AS source
ON target.customer_id = source.customer_id AND target.is_current = true
WHEN MATCHED AND (
     target.city <> source.city OR target.segment <> source.segment
  OR target.email <> source.email OR target.account_type <> source.account_type
) THEN UPDATE SET target.valid_to = current_timestamp(), target.is_current = false;
```

![MERGE](img/09-SCD2-MERGE-CIERRE.png)

**Paso 2.** `INSERT ... WHERE NOT EXISTS` añade las versiones nuevas y el cliente nuevo (4 filas):

```sql
INSERT INTO banking_lab.silver.dim_customer
  (customer_id, full_name, email, city, segment, account_type, valid_from, valid_to, is_current)
SELECT s.customer_id, s.full_name, s.email, s.city, s.segment, s.account_type,
       current_timestamp(), TIMESTAMP '9999-12-31 00:00:00', true
FROM staging_customers s
WHERE NOT EXISTS (
  SELECT 1 FROM banking_lab.silver.dim_customer d
  WHERE d.customer_id = s.customer_id AND d.is_current = true
);
```

![INSERT](img/10-SCD2-INSERT-VERSIONES.png)

Historial de C-1001: versión 1 London/Retail (cerrada) y versión 2 Oxford/Premium (vigente).

```sql
SELECT customer_sk, customer_id, full_name, city, segment, valid_from, valid_to, is_current
FROM banking_lab.silver.dim_customer
WHERE customer_id = 'C-1001' ORDER BY valid_from ASC;
```

![Historial de C-1001](img/11-HISTORIAL-CLIENTE-C1001.png)

Consulta puntual a 2020-06-15: devuelve los 8 clientes originales, sin Oxford ni el cambio de Sophia.

```sql
SELECT customer_id, full_name, city, segment, account_type, valid_from, valid_to
FROM banking_lab.silver.dim_customer
WHERE valid_from <= TIMESTAMP '2020-06-15 00:00:00'
  AND valid_to   >  TIMESTAMP '2020-06-15 00:00:00'
ORDER BY customer_id;
```

![Consulta puntual](img/12-CONSULTA-PUNTUAL.png)

## Ejercicio 3: Change Data Feed y auditoría FCA

Se insertan 10 transacciones:

![Carga de transacciones](img/13-CARGA-TRANSACCIONES.png)

Y se corrigen dos: TXN-003 (275,50) y TXN-007 (1450,00):

```sql
UPDATE banking_lab.silver.fact_transactions
SET amount = 275.50, description = 'Grocery store (corrected)' WHERE transaction_id = 'TXN-003';

UPDATE banking_lab.silver.fact_transactions
SET amount = 1450.00, description = 'Business expense (disputed amount)' WHERE transaction_id = 'TXN-007';
```

![Correcciones](img/14-CORRECCIONES.png)

`table_changes` devuelve el rastro completo: `insert`, `update_preimage` y `update_postimage`.

```sql
SELECT transaction_id, amount, description, _change_type, _commit_version, _commit_timestamp
FROM table_changes('banking_lab.silver.fact_transactions', 0)
ORDER BY _commit_timestamp, transaction_id;
```

![Change Data Feed](img/15-CDF-COMPLETO.png)

Filtrando `update_postimage` se aíslan los registros corregidos para el informe FCA:

```sql
... WHERE _change_type = 'update_postimage' ORDER BY transaction_id;
```

![Post-imagen](img/16-CDF-POSTIMAGE.png)

## Ejercicio 4: Time travel

`DESCRIBE HISTORY` muestra las versiones: 0 `CREATE TABLE`, 1 `WRITE`, 2 y 3 `UPDATE`, 4 `OPTIMIZE`.

```sql
DESCRIBE HISTORY banking_lab.silver.fact_transactions;
```

![Historial](img/17-DESCRIBE-HISTORY.png)

La versión 1 conserva los importes originales (250,00 y 1500,00):

```sql
SELECT transaction_id, amount, description
FROM banking_lab.silver.fact_transactions VERSION AS OF 1
WHERE transaction_id IN ('TXN-003', 'TXN-007');
```

![Time travel](img/18-TIME-TRAVEL.png)

`RESTORE` devuelve la tabla a la versión 1:

```sql
RESTORE TABLE banking_lab.silver.fact_transactions TO VERSION AS OF 1;
```

![RESTORE](img/19-RESTORE.png)

Tras el `RESTORE`, TXN-003 vuelve a 250,00 y TXN-007 a 1500,00:

![Verificación](img/20-VERIF-RESTORE.png)

## Verificación en Catalog Explorer

Las dos tablas son `MANAGED` y tienen `enableChangeDataFeed = true` y la característica `clustering` activa.

![dim_customer en Catalog Explorer](img/21-CATALOG-DIM-CUSTOMER.png)

![fact_transactions en Catalog Explorer](img/22-CATALOG-FACT-TRANSACTIONS.png)

## Conceptos

- **Liquid clustering:** agrupa los datos según las claves elegidas, sin particiones ni ZORDER.
- **SCD Tipo 2:** una fila por versión de cada cliente.
- **CDF:** registro consultable de inserts, updates y deletes.
- **Time travel / RESTORE:** consultar o volver a versiones anteriores sin backups.
- **Tabla gestionada vs. externa:** en la gestionada, Unity Catalog controla también los datos; en la externa solo los metadatos.
