# Práctica 12 - Modelo estrella

Data Warehouse en SQL Server con arquitectura Medallón (Bronze → Silver → Gold) a partir de dos orígenes (CRM y ERP) en CSV.

## Scripts

| Script | Contenido |
| --- | --- |
| [init_database.sql](scripts/init_database.sql) | Base `DataWarehouse` y esquemas (**borra la base si existe**) |
| [bronze/ddl_bronze.sql](scripts/bronze/ddl_bronze.sql) | Tablas Bronze |
| [bronze/proc_load_bronze.sql](scripts/bronze/proc_load_bronze.sql) | Carga Bronze (Windows) |
| [bronze/proc_load_bronze_macos.sql](scripts/bronze/proc_load_bronze_macos.sql) | Carga Bronze (macOS/Docker) |
| [silver/ddl_silver.sql](scripts/silver/ddl_silver.sql) | Tablas Silver |
| [silver/proc_load_silver.sql](scripts/silver/proc_load_silver.sql) | Limpieza y estandarización |
| [gold/ddl_gold.sql](scripts/gold/ddl_gold.sql) | Vistas `dim_customers`, `dim_products`, `fact_sales` |
| [job_carga_diaria.sql](scripts/job_carga_diaria.sql) | Job de SQL Server Agent (Bronze → Silver, diario a las 06:00) |
| [consultas_gold.sql](scripts/consultas_gold.sql) | Consultas de negocio |
| [tests/](tests/) | Controles de calidad de Silver y Gold |

## Ejecución

1. Colocar los 6 CSV en `source_crm/` y `source_erp/` (nombres en minúsculas).
   - **Windows:** `C:\sql\dwh_project\datasets\`
   - **macOS:** `datasets/` de esta carpeta, y `docker compose up -d` (SQL Server en Docker, conexión `localhost,1433`, usuario `sa`).
2. Ejecutar en orden: `init_database`, `ddl_bronze`, `proc_load_bronze` (en macOS, la versión `_macos`), `ddl_silver`, `proc_load_silver`, `ddl_gold`.
3. `EXEC bronze.load_bronze;` y `EXEC silver.load_silver;`
4. Validar con `tests/` y explotar con `consultas_gold.sql`.

Notas para macOS: los CSV son `CRLF` (el script usa `ROWTERMINATOR = '0x0d0a'`) y cada archivo debe terminar en salto de línea, o `BULK INSERT` pierde la última fila.

## Resultados

| Tabla | Bronze | Silver |
| --- | --- | --- |
| crm_cust_info | 18.494 | 18.484 |
| crm_prd_info | 397 | 397 |
| crm_sales_details | 60.398 | 60.398 |
| erp_cust_az12 | 18.484 | 18.484 |
| erp_loc_a101 | 18.484 | 18.484 |
| erp_px_cat_g1v2 | 37 | 37 |

Gold: `dim_customers` 18.484 · `dim_products` 295 · `fact_sales` 60.398 · ventas totales 29.356.250.

## Capturas

**Entorno:** ![Conexión](img/00_conexion.png) ![Contenedor](img/01_docker_up.png) ![Esquemas](img/02_esquemas.png)

**Carga:** ![Bronze](img/03_load_bronze.png) ![Silver](img/04_load_silver.png) ![Conteos](img/05_conteos.png)

**Gold:** ![Vistas](img/06_gold_vistas.png)

**Calidad:** ![Silver 1](img/07a_quality_silver.png) ![Silver 2](img/07b_quality_silver.png) ![Silver 3](img/07c_quality_silver.png) ![Gold](img/08_quality_gold.png)

**Consultas de negocio:** ![11.1-11.4](img/09a_consultas_gold.png) ![11.5-11.7](img/09b_consultas_gold.png)

**Job de Agent:** ![Creado](img/10_job_agent.png) ![Inicio](img/11a_job_inicio.png) ![Historial](img/11b_job_historial.png)
