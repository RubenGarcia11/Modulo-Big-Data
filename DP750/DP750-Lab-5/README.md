# Laboratorio 5: Gobernar objetos en Unity Catalog

Guía original: [05-govern-unity-catalog-objects](https://microsoftlearning.github.io/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/Instructions/Labs/05-govern-unity-catalog-objects.html)

Gobierno de datos de *AutoSphere AG*: etiquetas de PII, retención, linaje y auditoría. Notebook: [05-govern-unity-catalog-objects.ipynb](05-govern-unity-catalog-objects%202026-11-13%2012_32_30.ipynb), en cómputo **Serverless**.

> En las capturas el catálogo se llama `automotive_catalog_ruben`; aquí se usa `automotive_catalog` como en la guía.

## Ejercicio 1: Preparación del entorno

Se crean el catálogo `automotive_catalog`, el esquema `governance_lab` y las tablas `customer_registrations` y `vehicle_telemetry`, con comentarios. La captura muestra la inserción de las 6 filas de telemetría.

![Esquema y tablas](img/01-CREAR-ESQUEMA-TABLAS.png)

## Ejercicio 2: Etiquetas

Etiquetas a nivel de tabla:

```sql
ALTER TABLE automotive_catalog.governance_lab.customer_registrations
SET TAGS ('domain' = 'customer', 'data_classification' = 'confidential');
```

![Etiquetas de tabla](img/02-ETIQUETAS-TABLA.png)

Etiquetas de PII a nivel de columna:

```sql
ALTER TABLE automotive_catalog.governance_lab.customer_registrations
ALTER COLUMN email SET TAGS ('pii' = 'email');

ALTER TABLE automotive_catalog.governance_lab.customer_registrations
ALTER COLUMN driver_license_no SET TAGS ('pii' = 'driver_license');
```

![Etiquetas de columna](img/03-ETIQUETAS-COLUMNAS.png)

Verificación con `system.information_schema.table_tags` y `column_tags`:

```sql
SELECT tag_name, tag_value
FROM system.information_schema.table_tags
WHERE catalog_name = 'automotive_catalog' AND schema_name = 'governance_lab'
  AND table_name = 'customer_registrations';
```

![Verificar etiquetas de tabla](img/04-VERIF-ETIQUETAS-TABLA.png)

```sql
SELECT column_name, tag_name, tag_value
FROM system.information_schema.column_tags
WHERE catalog_name = 'automotive_catalog' AND schema_name = 'governance_lab'
  AND table_name = 'customer_registrations';
```

![Verificar etiquetas de columna](img/05-VERIF-ETIQUETAS-COLUMNAS.png)

## Ejercicio 3: Retención

Propiedades de retención de 14 días en `vehicle_telemetry`:

```sql
ALTER TABLE automotive_catalog.governance_lab.vehicle_telemetry
SET TBLPROPERTIES ('delta.logRetentionDuration' = 'interval 14 days',
                   'delta.deletedFileRetentionDuration' = 'interval 14 days');
```

![Propiedades de retención](img/06-PROPIEDADES-RETENCION.png)

Solicitud de borrado GDPR (derecho al olvido): se eliminan los registros del vehículo `VH-003` y quedan 5 filas.

```sql
DELETE FROM automotive_catalog.governance_lab.vehicle_telemetry WHERE vehicle_id = 'VH-003';
SELECT * FROM automotive_catalog.governance_lab.vehicle_telemetry;
```

![Borrado GDPR](img/07-BORRADO-GDPR.png)

`VACUUM` elimina los ficheros que ya no referencia ninguna versión. En Serverless no se puede reducir el mínimo de 168 h, así que se usa el valor por defecto:

```sql
VACUUM automotive_catalog.governance_lab.vehicle_telemetry;
```

![VACUUM](img/08-VACUUM.png)

Optimización predictiva en el esquema:

```sql
ALTER SCHEMA automotive_catalog.governance_lab ENABLE PREDICTIVE OPTIMIZATION;
```

![Predictive optimization](img/09-PREDICTIVE-OPTIMIZATION.png)

## Ejercicio 4: Linaje

```sql
SELECT source_table_full_name, COUNT(DISTINCT event_id) AS event_count
FROM system.access.table_lineage
WHERE source_table_full_name LIKE 'automotive_catalog%'
  AND event_time >= current_timestamp() - INTERVAL 7 DAYS
GROUP BY source_table_full_name ORDER BY event_count DESC;
```

En este workspace la consulta **falla** con `INSUFFICIENT_PERMISSIONS`: el usuario no tiene `USE SCHEMA` sobre `system.access`. Hace falta que un administrador del metastore conceda el permiso.

![Linaje: error de permisos](img/10-LINAJE-ERROR-PERMISOS.png)

`DESCRIBE HISTORY` sí funciona y muestra todas las operaciones de la tabla: `CREATE TABLE`, `WRITE`, `SET TBLPROPERTIES`, `DELETE` (versión 3), `OPTIMIZE` y `VACUUM START/END`.

```sql
DESCRIBE HISTORY automotive_catalog.governance_lab.vehicle_telemetry;
```

![Historial Delta](img/11-HISTORIAL-DELTA.png)

## Ejercicio 5: Auditoría (`system.access.audit`)

```sql
-- 5.1 Accesos a customer_registrations (30 días)
SELECT user_identity.email, action_name, event_time
FROM system.access.audit
WHERE request_params.full_name_arg = 'automotive_catalog.governance_lab.customer_registrations'
  AND action_name IN ('getTable', 'createTable')
  AND event_time >= current_timestamp() - INTERVAL 30 DAYS
ORDER BY event_time DESC;
```

Igual que en el ejercicio 4, falla por falta de permisos sobre `system.access`.

![Auditoría: error de permisos](img/12-AUDITORIA-ERROR-PERMISOS.png)

```sql
-- 5.2 Cambios de permisos (30 días)
SELECT event_time, user_identity.email, request_params.securable_type,
       request_params.securable_full_name, request_params.changes
FROM system.access.audit
WHERE service_name = 'unityCatalog' AND action_name = 'updatePermissions'
  AND request_params.securable_full_name LIKE 'automotive_catalog%'
  AND event_time >= current_timestamp() - INTERVAL 30 DAYS
ORDER BY event_time DESC;

-- 5.3 Eventos por usuario (7 días)
SELECT user_identity.email, COUNT(*) AS event_count
FROM system.access.audit
WHERE service_name = 'unityCatalog'
  AND event_time >= current_timestamp() - INTERVAL 7 DAYS
GROUP BY user_identity.email ORDER BY event_count DESC;
```

La 5.2 y la 5.3 tienen el mismo problema.

![Resumen de auditoría: error de permisos](img/13-AUDITORIA-RESUMEN-ERROR.png)

> Las tablas `system.access.*` requieren permisos explícitos y además tienen retardo de ingesta: los eventos recientes pueden tardar en aparecer.
