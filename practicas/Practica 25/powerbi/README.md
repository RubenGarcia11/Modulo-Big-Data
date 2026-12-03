# Obtener `Dashboard_TechVentas.pbix`

El `.pbix` solo lo genera **Power BI Desktop (Windows)**. Esta carpeta contiene lo necesario para sacarlo en un equipo Windows o en una máquina virtual.

## Contenido

| Ruta | Qué es |
|---|---|
| `1_sin_azure/` | Proyecto Power BI con los datos incrustados. No necesita Azure ni credenciales |
| `2_con_databricks/` | El mismo informe, conectado a un SQL Warehouse de Databricks |
| `sql/01_crear_tablas_gold.sql` | Crea y rellena las 4 tablas Gold en Databricks |
| `sql/02_comprobaciones.sql` | Recuento de filas y facturación total |
| `datos/*.csv` | Las 4 tablas Gold, por si hay que montar el informe a mano |
| `generar.py` | Regenera todo lo anterior (`python3 generar.py`, sin dependencias) |

Cifras de control: **facturación total 1.953.741,60 €**, categoría top *Deportes*, canal top *Teléfono*. Filas: 48 (`ventas_mensual_categoria`), 29 (`kpi_segmento`), 20 (`ranking_productos`), 48 (`ventas_canal`).

> Los proyectos están escritos por script y **no se han podido abrir en Power BI Desktop**. Se ha comprobado que los JSON son válidos y que los campos de los visuales existen en el modelo. Si alguno falla, usar la opción C.

## Antes de empezar (opciones A y B)

1. Instalar Power BI Desktop (Microsoft Store).
2. *Archivo → Opciones → Características en versión preliminar*: activar, si aparecen, **Proyecto de Power BI (.pbip)**, **TMDL** y **formato de informe mejorado (PBIR)**. Reiniciar Desktop.
3. Copiar la carpeta `powerbi` entera a una ruta corta (por ejemplo `C:\pbi\`). Windows falla con rutas largas.

## Opción A · Sin Azure (la más rápida)

1. Abrir `1_sin_azure\Dashboard_TechVentas.pbip`.
2. Pulsar **Actualizar** (*Inicio → Actualizar*). Hasta entonces los visuales salen vacíos.
3. Comprobar que la tarjeta de facturación muestra 1,95 mill.
4. *Archivo → Guardar como* → tipo **Archivo de Power BI (`.pbix`)** → `Dashboard_TechVentas.pbix`.

Este `.pbix` no está conectado a Databricks. Si la entrega exige la conexión, usar la opción B.

## Opción B · Conectado a Databricks

Crear recursos en Azure consume crédito. Borrarlos al terminar.

1. En Azure, crear un workspace de Databricks llamado `databricks-techventas-pbi` (Premium, tipo *Serverless*). Su catálogo será `databricks_techventas_pbi`.
2. En el workspace, *SQL Warehouses → Create* (Serverless, 2X-Small, parada automática a 5 minutos).
3. En *SQL Editor*, ejecutar entero `sql/01_crear_tablas_gold.sql` y después `sql/02_comprobaciones.sql`.
   - Como alternativa a este paso, importar y ejecutar en orden los notebooks 01 a 04 de `../notebooks_serverless_python/`.
4. En el warehouse, pestaña *Connection details*, copiar **Server hostname** y **HTTP path**.
5. Abrir `2_con_databricks\Dashboard_TechVentas.pbip`.
6. *Inicio → Transformar datos → Editar parámetros*: rellenar `ServerHostname`, `HttpPath` y, si el catálogo se llama de otra forma, `Catalogo`.
7. **Actualizar**. Autenticarse con *Azure Active Directory* / *Cuenta organizativa*.
8. *Archivo → Guardar como* → `Dashboard_TechVentas.pbix`.
9. Borrar el grupo de recursos en Azure.

## Opción C · A mano, si el proyecto no abre

1. Power BI Desktop → *Obtener datos → Texto o CSV*, uno por cada fichero de `datos/` (codificación UTF-8). Elegir *Transformar datos*.
2. Los CSV usan **punto decimal**. En cada columna decimal: *Tipo de datos → Usar configuración regional → Número decimal, Inglés (Estados Unidos)*. Si no, en un Windows en español las cifras salen multiplicadas.
3. *Cerrar y aplicar* y crear estos visuales:

| Visual | Tabla | Campos |
|---|---|---|
| Tarjeta | `ventas_mensual_categoria` | Suma de `facturacion_neta` |
| Tarjeta | `kpi_segmento` | Suma de `transacciones` |
| Tarjeta | `ventas_mensual_categoria` | Promedio de `ticket_medio` |
| Segmentador | `ventas_mensual_categoria` | `trimestre` (estilo lista) |
| Segmentador | `ventas_mensual_categoria` | `categoria` |
| Barras apiladas | `kpi_segmento` | Eje `segmento`, valor `revenue_total`, leyenda `ciudad` |
| Treemap | `ranking_productos` | Categoría `categoria`, detalles `producto`, valor `revenue` |
| Líneas | `ventas_mensual_categoria` | Eje X `mes`, valor `facturacion_neta`, leyenda `categoria` |
| Áreas | `ventas_canal` | Eje X `mes`, valor `facturacion`, leyenda `canal` |

4. Guardar como `Dashboard_TechVentas.pbix`.

Los segmentadores filtran solo los visuales de `ventas_mensual_categoria`, porque las tablas no están relacionadas entre sí.

Referencia visual del resultado: `../capturas/29_powerbi_dashboard_final.jpg`.
