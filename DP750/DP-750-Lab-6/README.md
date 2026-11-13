# Lab 06 – Modelado de datos con Unity Catalog (DP-750)

Cuaderno: [06-design-implement-data-modeling-unity-catalog.ipynb](06-design-implement-data-modeling-unity-catalog.ipynb)
Enunciado: <https://microsoftlearning.github.io/DP-750T00-Implement-Data-Engineering-Solutions-using-Azure-Databricks/Instructions/Labs/06-design-implement-data-modeling-unity-catalog.html>

**Escenario:** Northbank Financial necesita historial de clientes, transacciones rápidas de consultar, auditoría (Basel III / FCA) y recuperación ante errores.
**Requisitos:** workspace Databricks Premium con Unity Catalog, privilegio `CREATE CATALOG`, cómputo Serverless.

## Modelo

```
banking_lab.silver
├── dim_customer       SCD2 · CLUSTER BY (customer_id) · CDF
└── fact_transactions  CLUSTER BY (customer_id, transaction_date) · CDF
```

## Pasos

| Ej. | Qué se hace | Clave |
|---|---|---|
| 1 | Crear catálogo, esquema y las 2 tablas gestionadas | `CLUSTER BY` + `delta.enableChangeDataFeed = true`; `customer_sk` con `GENERATED ALWAYS AS IDENTITY` |
| 2 | Cargar 8 clientes y aplicar cambios con SCD Tipo 2 | `MERGE` cierra versiones cambiadas (`valid_to`, `is_current=false`) y después `INSERT ... WHERE NOT EXISTS` añade las nuevas |
| 2 | Historial y consulta puntual | `valid_from <= D AND valid_to > D` (D = 2020-06-15 → 8 clientes originales) |
| 3 | Cargar 10 transacciones y corregir 2 (TXN-003, TXN-007) | `table_changes(tabla, 0)`; filtrar `_change_type = 'update_postimage'` para el estado corregido |
| 4 | Time travel | `DESCRIBE HISTORY`, `VERSION AS OF 1`, `RESTORE TABLE ... TO VERSION AS OF 1` |

## Resultados esperados

- Tras cargar: 8 filas en `dim_customer`.
- Tras el SCD2: C-1001 con 2 versiones (London/Retail → Oxford/Premium); C-1009 nuevo.
- Post-imagen CDF: TXN-003 = 275,50 y TXN-007 = 1450,00.
- Tras `RESTORE`: TXN-003 = 250,00 y TXN-007 = 1500,00.

## Conceptos

- **Liquid clustering:** agrupa los datos según las claves elegidas, sin particiones ni ZORDER.
- **SCD Tipo 2:** una fila por versión de cada cliente.
- **CDF:** registro consultable de inserts, updates y deletes.
- **Time travel / RESTORE:** consultar o volver a versiones anteriores sin backups.
- **Tabla gestionada vs. externa:** en la gestionada, Unity Catalog controla también los datos; en la externa solo los metadatos.
