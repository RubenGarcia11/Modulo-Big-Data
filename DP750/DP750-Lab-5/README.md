# Laboratorio 5: Gobernar objetos en Unity Catalog

Guía original: [05-govern-unity-catalog-objects](https://microsoftlearning.github.io/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/Instructions/Labs/05-govern-unity-catalog-objects.html)

Gobierno de datos de *AutoSphere AG*: etiquetas de PII, retención, linaje y auditoría. Notebook: [05-govern-unity-catalog-objects.ipynb](05-govern-unity-catalog-objects.ipynb), en cómputo **Serverless**.

## Ejercicio 1: Preparación del entorno

Se crean el catálogo `automotive_catalog`, el esquema `governance_lab` y las tablas `customer_registrations` y `vehicle_telemetry`, con comentarios.

## Ejercicio 2: Etiquetas

```sql
ALTER TABLE automotive_catalog.governance_lab.customer_registrations
SET TAGS ('domain' = 'customer', 'data_classification' = 'confidential');

ALTER TABLE automotive_catalog.governance_lab.customer_registrations
ALTER COLUMN email SET TAGS ('pii' = 'email');

ALTER TABLE automotive_catalog.governance_lab.customer_registrations
ALTER COLUMN driver_license_no SET TAGS ('pii' = 'driver_license');
```

Verificación con las vistas `system.information_schema.table_tags` y `column_tags`.

## Ejercicio 3: Retención

```sql
ALTER TABLE automotive_catalog.governance_lab.vehicle_telemetry
SET TBLPROPERTIES ('delta.logRetentionDuration' = 'interval 14 days',
                   'delta.deletedFileRetentionDuration' = 'interval 14 days');

DELETE FROM automotive_catalog.governance_lab.vehicle_telemetry WHERE vehicle_id = 'VH-003';

VACUUM automotive_catalog.governance_lab.vehicle_telemetry;  -- 168 h por defecto

ALTER SCHEMA automotive_catalog.governance_lab ENABLE PREDICTIVE OPTIMIZATION;
```

## Ejercicio 4: Linaje

```sql
SELECT source_table_full_name, COUNT(DISTINCT event_id) AS event_count
FROM system.access.table_lineage
WHERE source_table_full_name LIKE 'automotive_catalog%'
  AND event_time >= current_timestamp() - INTERVAL 7 DAYS
GROUP BY source_table_full_name ORDER BY event_count DESC;

DESCRIBE HISTORY automotive_catalog.governance_lab.vehicle_telemetry;  -- versión con DELETE
```

## Ejercicio 5: Auditoría (`system.access.audit`)

```sql
-- 5.1 Accesos a customer_registrations (30 días)
SELECT user_identity.email, action_name, event_time
FROM system.access.audit
WHERE request_params.full_name_arg = 'automotive_catalog.governance_lab.customer_registrations'
  AND action_name IN ('getTable', 'createTable')
  AND event_time >= current_timestamp() - INTERVAL 30 DAYS
ORDER BY event_time DESC;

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

> Las tablas `system.access.*` tienen retardo de ingesta: los eventos recientes pueden tardar en aparecer.
