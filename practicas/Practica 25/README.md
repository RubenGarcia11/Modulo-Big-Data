# Práctica 25 · ETL en Azure Databricks con Scala

Pipeline ETL con arquitectura Medallion (Bronze → Silver → Gold) sobre Delta Lake y Unity Catalog para **TechVentas S.L.**

## Resumen

| Fase | Estado | Notas |
| --- | --- | --- |
| 0 · Comprobación previa | ✅ | Regiones permitidas: belgiumcentral, denmarkeast, francecentral, norwayeast, spaincentral |
| 1 · Workspace Azure Databricks | ✅ | `databricks-techventas-ruben` · France Central · Premium · Hybrid |
| 2 · Cluster Scala 2.13 | ❌ bloqueado | `AZURE_QUOTA_EXCEEDED_EXCEPTION` (ver más abajo) |
| 3 · Notebooks | ✅ | Versión Scala importada + versión PySpark equivalente |
| 4–8 · Generación, Bronze, Silver, Gold, Delta avanzado | ✅ | Ejecutado en **Serverless** (PySpark) y validado en local en **Scala** |
| 9 · Power BI | ✅ | Power BI web conectado al SQL Warehouse de Databricks. Sin `.pbix`: Power BI Desktop solo existe para Windows y se trabajó desde macOS |

## Estructura

```
Practica 25/
├── notebooks/etl-techventas/                  ← Notebooks SCALA (formato fuente Databricks, importables)
│   ├── 01_generacion_datos/generar_datos.scala
│   ├── 02_bronze/etl_bronze.scala
│   ├── 03_silver/etl_silver.scala
│   ├── 04_gold/etl_gold.scala
│   └── 05_delta_avanzado/delta_avanzado.scala
├── notebooks_serverless_python/etl-techventas-py/   ← Traducción 1:1 a PySpark (ejecutada en Serverless)
├── validacion_local/                          ← Ejecución local de los notebooks Scala (Spark 3.5.2 + Scala 2.13 + Delta 3.2)
│   ├── build.sh / prelude.scala
│   └── salida_local.log
└── capturas/                                  ← Evidencias
```

## Fase 0 · Comprobación de la suscripción

El script del enunciado tenía un error de sintaxis (`if !echo` sin espacio) y tarda mucho con `az vm list-skus` por cada VM. Lo ejecuté corregido en Cloud Shell:

![Regiones y VM](capturas/01_fase0_comprobacion_regiones_vm.jpg)

- `belgiumcentral`, `denmarkeast` y `spaincentral`: **no tienen Azure Databricks**.
- `francecentral` y `norwayeast`: Databricks disponible, cuota de 6 vCPU, pero **`Standard_DS3_v2`, `Standard_D4ds_v4` y `Standard_D4_v2` aparecen como `NotAvailableForSubscription`**.

**Ficha de práctica**

```
Región elegida:        francecentral
Tamaño de VM:          (ninguno disponible; ver Fase 2)
Nombre del workspace:  databricks-techventas-ruben
```

## Fase 1 · Workspace

![Formulario](capturas/02_crear_workspace_basico.jpg)

El plan **Trial falla** en Azure for Students (*"Trial workspace creation is not supported for Azure Free Trial and Azure for Students"*), así que el workspace se creó con plan **Premium**:

![Error Trial](capturas/04_error_trial_no_soportado.jpg)
![Validación Premium](capturas/03_workspace_validacion.jpg)
![Despliegue completado](capturas/06_despliegue_completado.jpg)
![Recurso](capturas/07_recurso_databricks.jpg)
![Workspace](capturas/08_workspace_databricks.jpg)

## Fase 2 · Cluster (bloqueado por la suscripción)

Configuración: `curso-scala-etl` · Unrestricted · Single node · **16.4 LTS (Scala 2.13, Spark 3.5.2)** · sin Photon · terminar tras 30 min.

![Config cluster](capturas/11_config_cluster.jpg)

- Databricks deshabilita `Standard_DS3_v2` y los demás tamaños de la guía (la SKU está restringida en la suscripción).
- Los únicos tamaños de 4 vCPU desplegables en France Central son de las familias v7/FX, **todas con cuota 0** en Azure for Students (solo tienen cuota las familias antiguas, que están restringidas):

![SKUs 4 vCPU](capturas/10_skus_4vcpu_francecentral.jpg)

- Al intentarlo con `Standard_D4ads_v7` el cluster termina con `AZURE_QUOTA_EXCEEDED_EXCEPTION`:

![Error cuota](capturas/12_error_cuota_cluster.jpg)

Conclusión: con esta suscripción **no hay ningún cluster clásico posible** en las regiones permitidas que tienen Databricks.

## Fases 3–8 · Pipeline

### Notebooks Scala

Los notebooks Scala están en `notebooks/etl-techventas` y se importaron al workspace (`Workspace → Import → .zip`):

![Estructura](capturas/13_estructura_carpetas.jpg)

Correcciones respecto al enunciado:

| Problema en el enunciado | Corrección |
| --- | --- |
| `.toString.padLeft(2,'0')` no existe en `String` de Scala | `f"${n}%02d"` |
| `f"${rnd.nextInt(31)}%.2f"`: Int con formato de Double | `"%.2f".formatLocal(Locale.ROOT, x.toDouble)` |
| `f"...%.2f"` usa el locale del sistema (con es_ES saldría `123,45` y el cast a Double daría null) | `formatLocal(Locale.ROOT, …)` |
| Espacios perdidos en las interpolaciones (`EXISTS$catalog`, `IN$catalog`…) | Restaurados |
| Informe de calidad: contaba Silver antes de guardar | Cuenta sobre la tabla `silver.ventas` |

Serverless **no admite Scala** (*"Scala is not yet supported by Serverless compute"*):

![Scala no soportado](capturas/14_scala_no_soportado_serverless.jpg)

### Validación del código Scala (local)

Para comprobar que el código Scala compila y produce resultados, `validacion_local/build.sh` concatena los 5 notebooks y los ejecuta con **Spark 3.5.2 + Scala 2.13.14 + Delta 3.2.0 (JVM 17)**. Para ello sustituye los Volumes de Unity Catalog por un directorio local y `display`/`dbutils` por equivalentes. Resultado (`salida_local.log`):

```
Bronze ventas 2000 → Silver 1829 (91,5 %) · 171 eliminados
Facturación total: EUR 1.954.240,82 · Categoría top: Electrónica · Canal principal: App Móvil
Gold: ventas_mensual_cat 48 · kpi_segmento 29 · ranking_productos 20 · ventas_canal 48
```

Para reproducirlo: `bash validacion_local/build.sh && scala-cli run validacion_local/pipeline_local.sc --server=false`

### Ejecución en Azure Databricks (Serverless + PySpark)

La traducción 1:1 a PySpark (`notebooks_serverless_python/`) se ejecutó completa en Serverless sobre el catálogo `databricks_techventas_ruben`. Los cambios necesarios fueron solo de lenguaje, más uno más: se eliminó `.cache()`, que Serverless no admite. Los números difieren un poco de la versión Scala porque el generador aleatorio de Python no es el de Scala.

**Generación de datos**

![Entorno](capturas/15_generar_datos_entorno.jpg)
![Productos](capturas/16_generar_datos_productos.jpg)
![Ventas](capturas/17_generar_datos_ventas.jpg)

**Bronze**: 3 tablas registradas en Unity Catalog

![Bronze](capturas/18_bronze_tablas_uc.jpg)

**Silver**: 2000 → 1848 ventas válidas (152 eliminadas: `NULL`, cantidades y precios negativos, duplicados)

![Silver](capturas/19_silver_informe_calidad.jpg)

**Gold**: facturación total EUR 1.953.741,60 · categoría top Deportes · canal principal Teléfono

![Gold](capturas/20_gold_resumen_ejecutivo.jpg)

**Delta avanzado**: Time Travel, MERGE, OPTIMIZE e inventario

![Time travel](capturas/21_delta_time_travel.jpg)
![Merge y Optimize](capturas/22_delta_merge_optimize.jpg)
![Inventario](capturas/23_delta_inventario.jpg)
![Catalog Explorer](capturas/24_catalog_explorer_gold.jpg)

## Fase 9 · Power BI

Power BI Desktop solo existe para Windows, así que se hizo en **Power BI web** (app.powerbi.com) con el conector nativo *Azure Databricks*. Como el workspace de la ejecución anterior ya estaba borrado, se creó uno nuevo (`databricks-techventas-pbi`, tipo *Serverless*, France Central, Premium), se reimportaron los notebooks PySpark y se reejecutó el pipeline Bronze → Silver → Gold en Serverless (catálogo `databricks_techventas_pbi`).

**1. SQL Warehouse y datos de conexión.** No hay cluster clásico, así que se creó un SQL Warehouse Serverless 2X-Small (`wh-techventas-pbi`, parada automática a 5 min) y se copiaron *Server Hostname* y *HTTP Path* de `Connection details`:

![Connection details](capturas/27_powerbi_databricks_connection_details.jpg)

**2. Conectar y elegir tablas.** En Power BI: *Crear → Obtener datos → Azure Databricks*, modo *Importar* y autenticación con *Cuenta de organización* (Entra ID, sin token). Se marcan las 4 tablas de `databricks_techventas_pbi.gold`:

![Tablas Gold](capturas/28_powerbi_tablas_gold_seleccionadas.jpg)

**3. Dashboard** `Dashboard_TechVentas` (guardado en *Mi área de trabajo*): 3 tarjetas (facturación total, transacciones, ticket medio con *Promedio*), líneas por mes y categoría, barras apiladas por segmento y ciudad, treemap de productos, áreas por canal y los segmentadores de trimestre y categoría:

![Dashboard](capturas/29_powerbi_dashboard_final.jpg)

> **No hay fichero `.pbix`.** Se trabajó desde macOS y Power BI Desktop (el único que genera `.pbix`) solo existe para Windows. El informe está guardado en el servicio de Power BI web y la opción *Descargar este archivo* no está disponible para informes creados allí. La evidencia de entrega es la captura del dashboard (`capturas/29_powerbi_dashboard_final.jpg`). Desde un equipo Windows se obtendría el `.pbix` conectando Power BI Desktop al *Server Hostname* y *HTTP Path* de un SQL Warehouse, con los pasos de la guía.

**Proyecto Power BI (`.pbip`) para abrir en Desktop.** Para poder obtener el `.pbix` desde un equipo Windows se generó el proyecto [`powerbi/Dashboard_TechVentas.pbip`](powerbi/Dashboard_TechVentas.pbip): un proyecto de Power BI con el modelo semántico (4 tablas Gold conectadas a Azure Databricks, modo Importar) y el informe con los 9 visuales en la misma disposición. Se regenera con `python3 powerbi/generar_pbip.py`.

1. Power BI Desktop (Windows) → *Archivo → Abrir* → `Dashboard_TechVentas.pbip` (puede pedir activar *Vista previa de formato de proyecto de Power BI (PBIP)* y *TMDL* en *Opciones → Características en versión preliminar*).
2. *Transformar datos → Administrar parámetros*: poner `ServerHostname` y `HttpPath` de un SQL Warehouse de Databricks que tenga el catálogo `databricks_techventas_pbi` (el workspace de esta práctica ya está borrado, hay que recrearlo y reejecutar el pipeline).
3. Autenticarse (*Cuenta de organización* o token) y *Actualizar*.
4. *Archivo → Guardar como* → `Dashboard_TechVentas.pbix`.

> El proyecto se escribió a mano y **no se ha podido abrir en Power BI Desktop** (no hay Desktop en macOS). Si Desktop protesta por algún visual, se rehace en un minuto arrastrando campos como en la guía.

Diferencias respecto a la guía: se usa Power BI web y no Desktop; los visuales se colocaron con el panel *Formato → General → Propiedades*. En la web `mes` y `trimestre` son numéricos, por eso `mes` hay que pasarlo al eje con *Mover a → Eje X* y el segmentador de trimestre sale como rango. La tarjeta de transacciones muestra "1 mil" por el redondeo del formato automático.

## Limpieza

Al terminar la ejecución del pipeline se borraron los grupos de recursos `rg-databricks-curso` (workspace y NAT Gateway) y `databricks-rg-databricks-techventas-ruben-5nidoyssm5544` (el grupo gestionado, con la storage account del catálogo y el access connector). Así no queda nada que facture.

![Borrado del RG](capturas/25_cleanup_borrar_rg.jpg)
![Estado final](capturas/26_cleanup_final_resource_groups.jpg)

Los grupos que quedan (`rg-dp750`, `databricks-rg-adb-dp750-…`, `NetworkWatcherRG`) no son de esta práctica.
