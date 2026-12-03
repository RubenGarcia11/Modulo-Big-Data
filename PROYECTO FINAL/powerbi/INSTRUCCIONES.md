# Cómo obtener el .pbix

## Contenido de la carpeta

| Elemento | Qué es |
|---|---|
| `Dashboard_Iberian_Logistics.pbip` + carpetas `.Report` y `.SemanticModel` | Proyecto de Power BI con datos, medidas y 3 páginas (Ruta A) |
| `datos_csv/` | Las 3 tablas Gold en CSV, UTF-8 (Ruta B) |
| `medidas.dax` | Medidas DAX (Ruta B) |
| `sql/01_vistas_gold.sql` | Definición en Spark SQL de los 3 datamarts (como vistas) |
| `sql/02_preguntas_negocio.sql` | Consultas de las 4 preguntas de dirección |
| `sql/03_optimize_gold.sql` | `OPTIMIZE … ZORDER BY` |

**Para sacar el `.pbix` no hace falta ejecutar ningún SQL**: los datos ya están calculados. Los SQL sirven de referencia o para revisar las cifras en Spark.

## Ruta A — Abrir el proyecto (2 minutos)

1. Copia la carpeta `powerbi` completa a Windows, a una ruta corta (por ejemplo `C:\powerbi`). Las rutas muy largas dan error con los proyectos `.pbip`.
2. Instala o actualiza **Power BI Desktop**.
3. Si tu versión lo pide: **Archivo → Opciones y configuración → Opciones → Características de vista previa** y activa *Guardar como proyecto de Power BI (.pbip)*, *almacenar modelo semántico en formato TMDL* y *formato de informe mejorado (PBIR)*. Reinicia.
4. Doble clic en `Dashboard_Iberian_Logistics.pbip`.
5. Pulsa **Actualizar** (pestaña Inicio) para cargar los datos. No pide credenciales: van incrustados.
6. Revisa las 3 páginas.
7. **Archivo → Guardar como** → tipo **Archivo de Power BI (.pbix)**.

> El proyecto no se ha podido probar en Power BI Desktop. Si da un error al abrir, usa la Ruta B.

## Ruta B — Montarlo a mano (20-30 minutos)

### 1. Cargar los datos
**Inicio → Obtener datos → Texto/CSV**, uno por cada fichero de `datos_csv/`. En cada uno:
- *Origen del archivo*: **65001: Unicode (UTF-8)**.
- Pulsa **Transformar datos**. Los decimales usan punto: si Windows está en español, clic derecho en la columna → **Cambiar tipo → Usar configuración regional** → *Número decimal*, **Inglés (Estados Unidos)**. Hazlo con todas las columnas de importes, medias y porcentajes.
- `last_order_date` debe ser de tipo Fecha.
- Mantén el nombre de cada tabla igual que el del fichero.

No hace falta crear relaciones entre las tablas: cada página usa una sola.

### 2. Crear las medidas
Copia las de `medidas.dax`, una a una (**Nueva medida**), en su tabla correspondiente.

### 3. Crear las 3 páginas

**Página 1 — Comercial / Ventas** (`gold_dm_sales_performance`)

| Visual | Campos |
|---|---|
| 3 tarjetas | Facturación total · Pedidos · Ticket medio |
| Segmentación de datos | `segment` |
| Barras agrupadas | Eje `city`, valor Facturación total |
| Columnas agrupadas | Eje `product_category`, valor Facturación total |
| Líneas | Eje `year_month`, valor Facturación total |

**Página 2 — Operaciones / SLA Logístico** (`gold_dm_logistics_sla`)

| Visual | Campos |
|---|---|
| 3 tarjetas | SLA a tiempo (%) · Retraso medio (días) · Envíos |
| Segmentación de datos | `delivery_status` |
| Barras agrupadas | Eje `carrier`, valor SLA a tiempo (%) |
| Columnas agrupadas | Eje `city`, valor Retraso medio (días) |
| Tabla | `carrier`, Envíos, SLA a tiempo (%), Retraso medio (días), Coste de envío medio |

**Página 3 — Fidelización / RFM** (`gold_dm_customer_360_rfm`)

| Visual | Campos |
|---|---|
| 3 tarjetas | Clientes · LTV total · Clientes en riesgo |
| Segmentación de datos | `rfm_tier` |
| Anillo | Leyenda `rfm_tier`, valor Clientes |
| Columnas agrupadas | Eje `rfm_tier`, valor LTV total |
| Dispersión | X `frequency_orders`, Y `monetary_ltv`, Valores `customer_id` |
| Tabla | `customer_id`, `full_name`, `city`, `segment`, `frequency_orders`, `monetary_ltv`, `recency_days`, `rfm_tier` |

## Comprobación de cifras (sin filtros)

| Página | Medida | Valor esperado |
|---|---|---|
| Ventas | Facturación total | 637 386,90 € |
| Ventas | Pedidos | 486 |
| Ventas | Ticket medio | 1 311,50 € |
| SLA | Envíos | 609 |
| SLA | SLA a tiempo (%) | 61,41 |
| SLA | Retraso medio (días) | 0,78 |
| RFM | Clientes | 129 |
| RFM | LTV total | 637 386,90 € |
| RFM | Clientes en riesgo | 35 |

Al filtrar la página 2 por `DELIVERED`, TransNorte debe salir como el peor operador (57,32 %).

## Antes de entregar

- Guarda el `.pbix` junto al notebook y al informe.
- Haz una captura de cada una de las 3 páginas y añádelas al apartado 9 del informe.
- La carpeta `powerbi` es material de trabajo: **no hace falta entregarla**, solo el `.pbix`.

## Si quieres ejecutar los SQL

Con el clúster Spark en marcha y las tablas Silver y Gold creadas, ejecuta cada sentencia con `spark.sql(...)` desde una sesión con Hive y Delta activados. En Databricks se pueden pegar en celdas `%sql`.
