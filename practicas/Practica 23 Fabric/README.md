# Práctica 23 · Microsoft Fabric

**Rubén García Hernández** · Máster en Big Data e IA · Tajamar
Área de trabajo: `WS-DP600-Lab-RGH`

Arquitectura medallion en Microsoft Fabric que termina en un star schema, un modelo semántico Direct Lake y un informe de Power BI, orquestada con un pipeline.

| Capa | Ítem de Fabric | Contenido |
|---|---|---|
| Bronze | `LH_Bronze` (Lakehouse) | CSV crudos, con duplicados, nulos y pedidos de prueba |
| Silver | `LH_Silver` (Lakehouse) | 4 tablas Delta limpias; `ventas` con 1.200 filas |
| Gold | `WH_Gold` (Warehouse) | 4 dimensiones y `Fact_Sales` |
| Semántica e informe | `SM_Ventas`, `RPT_Ventas` | Direct Lake on SQL, informe de 4 páginas |
| Orquestación | `PL_Medallion` | Notebooks, procedimientos, refresco, correo y Teams |

## Estructura del repositorio

| Carpeta | Contenido |
|---|---|
| `notebooks/` | Ingesta Bronze y limpieza Silver |
| `sql/` | Scripts de `WH_Gold`, numerados |
| `rti/` | Simulador (sin connection string) y consultas KQL |
| `img/` | Capturas numeradas |
| `Practica23_Fabric.pptx` | Presentación de la práctica, con el guion en las notas del orador |
| `Guion_presentacion.md` | Guion de la presentación y posibles preguntas |

### Scripts SQL

| Script | Qué hace |
|---|---|
| `01_ddl_gold.sql` | Esquema `gold` y tablas |
| `02_dim_date.sql` | Carga de `Dim_Date` y fila -1 |
| `03_carga_dimensiones_special_members.sql` | Dimensiones y miembros -1 |
| `04_carga_fact_sales_auditoria.sql` | Carga inicial del fact y auditoría |
| `05_constraints_dim_order.sql` | Claves `NOT ENFORCED` y vista `Dim_Order` |
| `06_sp_load_dim_product_scd1.sql` | Procedimiento SCD tipo 1 |
| `07_sp_load_dim_customer_scd2.sql` | Procedimiento SCD tipo 2 |
| `08_sp_load_fact_sales.sql` | Carga incremental del fact |
| `09_prueba_scd2_c001.sql` | Prueba del SCD2 con el cliente C001 |
| `10_validacion_control7.sql` | Validación cruzada SQL / DAX |
| `11_datamarts_esquemas.sql` | Esquemas de los datamarts |
| `12_datamarts_vistas.sql` | Vistas de los datamarts (versión original) |
| `13_fix_vista_cliente_360.sql` | Corrección de `Cliente_360` |
| `14_consulta_cliente_360.sql` | Consulta de comprobación |
| `16_quality_gate.sql` | Tabla de auditoría, procedimiento del quality gate y prueba de fallo |

## Fases 0-1 · Área de trabajo

![Área de trabajo](img/01_workspace.png)

## Fase 2 · Bronze

Notebook: `notebooks/NB_01_Bronze_Ingesta.ipynb`. Genera 4 orígenes (productos, clientes, tiendas y ventas). Ventas llega con 1.225 líneas: 1.200 válidas, 15 duplicadas y 10 de prueba.

**Punto de control 1**

![Bronze](img/02_bronze_control1.png)

## Fase 3 · Silver

Notebook: `notebooks/NB_02_Silver_Limpieza.ipynb`. Elimina duplicados y pedidos `TEST-`, rellena nulos, convierte las fechas y usa `decimal` para los importes, porque `float` acumula errores de redondeo.

![Lectura de Bronze](img/03_silver_celda1_bronze.png)
![Productos](img/04_silver_celda2_productos.png)
![Ventas](img/05_silver_celda3_ventas.png)
![Tablas Delta](img/06_silver_celda4_tablas_delta.png)

**Punto de control 2**

![Silver](img/07_silver_control2.png)

## Fase 4 · Gold

![Tablas Gold](img/08_gold_tablas.png)

**Punto de control 3.** La captura se tomó después de la fase 5, por eso `Dim_Customer` tiene 8 filas y 7 códigos de cliente: C001 ya tiene dos versiones.

![Dimensiones](img/09_gold_control3_dimensiones.png)

**Punto de control 4.** 1.200 filas y ninguna clave desconocida.

![Auditoría](img/10_gold_control4_fact_sales.png)

## Fase 5 · Procedimientos y SCD tipo 2

Ana García (C001) se muda de Madrid a Zaragoza. La celda que hace el cambio es la última de `NB_02`: el pipeline ejecuta el notebook entero y, si no fuera la última, Ana volvería a Madrid.

![Celda Zaragoza](img/11_scd2_celda5_zaragoza.png)

**Punto de control 5.** Hay dos versiones de C001 y las ventas históricas siguen en Madrid.

![Versiones](img/12_scd2_control5_versiones.png)
![Ventas históricas](img/13_scd2_control5_ventas_madrid.png)

## Fase 6 · Modelo semántico `SM_Ventas`

Modelo Direct Lake on SQL con 5 relaciones (una inactiva, por `ShipDateKey`), campos técnicos ocultos y tabla `_Medidas`. Para el extra de monitorización se añadió después la tabla `Load_Audit`, sin relaciones.

![Vista de modelo](img/14_modelo_vista_relaciones.png)

**Punto de control 7.** Mismos valores en SQL y en DAX, sin filtros.

![SQL](img/15_control7_sql.png)
![Tarjetas DAX](img/16_control7_tarjetas_dax.png)

## Fase 7 · Informe `RPT_Ventas` (Power BI)

### Resumen ejecutivo
Tarjetas, evolución mensual frente al año anterior, ventas por categoría, matriz con drill-down y segmentaciones.

La variación interanual del total aparece como 0,00 %. `Dim_Date` llega hasta 2027, así que al desplazar un año todo el calendario el periodo comparado incluye las mismas ventas.

![Resumen ejecutivo](img/17_informe_resumen_ejecutivo.png)

### Logística
Compara las ventas por fecha de pedido y por fecha de envío (`USERELATIONSHIP`) y muestra los días medios de envío.

![Logística](img/18_informe_logistica.png)

### Efecto SCD2
Ana García aparece en Madrid y en Zaragoza. Para ver sus ventas consolidadas se agrupa por `CustomerCode` en lugar de por `City`, como hace el datamart `Cliente_360`.

![Efecto SCD2](img/19_informe_efecto_scd2.png)

## Fase 8 · Pipeline `PL_Medallion`

`NB_01` → `NB_02` → `sp_Load_Dim_Product` → `sp_Load_Dim_Customer` → `sp_Load_Fact_Sales` → `Quality Gate` → refresco de `SM_Ventas` → correo y Teams en paralelo. La captura de la ejecución correcta es anterior a la incorporación del quality gate (ver Extras).

![Pipeline](img/20_pipeline_succeeded.png)
![Correo](img/21_pipeline_correo.png)
![Teams](img/22_pipeline_teams.png)

## Bonus A · Tres datamarts

| Datamart (esquema) | Vista | Pregunta que responde |
|---|---|---|
| `mart_ventas` | `Ventas_Mensuales_Categoria` | ¿Cuánto vende cada categoría por mes y canal? |
| `mart_logistica` | `Tiempos_Envio` | ¿Cuántos días tarda en enviar cada tienda? |
| `mart_clientes` | `Cliente_360` | ¿Cuánto ha comprado cada cliente, uniendo sus versiones SCD2? |

![mart_ventas](img/23_bonusA_consulta_mart_ventas.png)
![mart_logistica](img/24_bonusA_consulta_mart_logistica.png)
![mart_clientes](img/25_bonusA_consulta_mart_clientes.png)
![Esquemas](img/26_bonusA_esquemas_mart.png)
![Columnas Cliente_360](img/27_bonusA_columnas_cliente_360.png)
![Columnas Tiempos_Envio](img/28_bonusA_columnas_tiempos_envio.png)
![Columnas Ventas_Mensuales](img/29_bonusA_columnas_ventas_mensuales.png)

Cada datamart tiene su propio modelo semántico:

![SM_Mart_Ventas](img/30_bonusA_modelo_mart_ventas.png)
![SM_Mart_Logistica](img/31_bonusA_modelo_mart_logistica.png)
![SM_Mart_Clientes](img/32_bonusA_modelo_mart_clientes.png)

### Por qué esquemas del Warehouse y no Datamarts de Power BI

El asistente de «Nuevo elemento» todavía muestra «Datamart (versión preliminar)». Sin embargo, según [Microsoft Learn](https://learn.microsoft.com/fabric/data-warehouse/datamart-upgrade-to-warehouse), desde el 1 de junio de 2025 crear un datamart redirige a Warehouse, y desde el 1 de noviembre de 2025 los datamarts de Power BI ya no tienen soporte. Por eso los tres datamarts son esquemas de `WH_Gold`.

![Datamart en el tenant](img/33_bonusA_estado_datamart.png)

## Bonus B · Real-Time Intelligence

`NB_03_Simulador_RT` envía 300 ventas a `ES_Ventas` (Custom endpoint), que las guarda en la tabla `VentasRT` de `EH_Ventas`. `RTD_Ventas` tiene 3 gráficos y actualización en directo con un límite de 30 s.

El notebook del repositorio usa el marcador `PEGA_AQUI_LA_CONNECTION_STRING` en lugar de la connection string. Las consultas están en `rti/consultas.kql`.

![Eventstream](img/34_bonusB_eventstream.png)
![Consulta KQL](img/35_bonusB_consulta_kql.png)
![Dashboard](img/36_bonusB_dashboard.png)

Ejecución del simulador. La captura muestra parte de una connection string antigua, que ya no es válida:

![Simulador](img/37_bonusB_simulador.png)

**Alerta.** La regla de Activator «Alerta ventas por minuto > 5000» envió este correo durante la ejecución de `NB_04`. Después detuve la regla.

![Regla de la alerta](img/39_bonusB_alerta_regla.png)
![Correo de la alerta](img/38_bonusB_alerta.png)

## Extras de la guía

### 1 · Quality gate

`gold.sp_Quality_Gate` (`sql/16_quality_gate.sql`) se ejecuta entre `sp_Load_Fact_Sales` y el refresco del modelo. Registra cada ejecución en `gold.Load_Audit` y lanza un error si hay pedidos duplicados o si más del 1 % de las filas tiene alguna clave desconocida. Si falla, el modelo no se refresca.

**Prueba de fallo.** Inserté 20 filas temporales `QG-TEST-` con `Product_SK = -1` (20 de 1.220) y ejecuté el pipeline. `Quality Gate` terminó en error y no se ejecutaron el refresco, el correo de fin ni Teams. Después borré las filas: `Fact_Sales` volvió a 1.200 filas y 1.537.141,92 de ventas netas.

![Historial de ejecuciones: la prueba de fallo en estado Erróneo](img/40_extra_quality_gate_error.png)
![Auditoría OK y FAIL](img/41_extra_quality_gate_audit.png)

Decisiones sobre la prueba:

- Una sola venta con un código inexistente es un 0,08 %, por debajo del umbral del 1 %.
- Añadir ventas en Silver no sirve, porque `NB_02` reescribe la tabla `ventas` en cada ejecución.

### 2 · Correo si falla la carga

`Correo_Fallo` depende solo de `Quality Gate`, con las condiciones **Con errores** u **Omitido**. Así avisa tanto si falla el gate como si falla un paso anterior (el gate queda omitido). No uní las salidas de error de varias actividades en una sola: las dependencias de actividades distintas se combinan con AND y el correo no se enviaría. El cuerpo incluye el `RunId`; no incluye el mensaje de error del gate porque, si el gate se omite, no existe.

En la prueba de fallo, la actividad `Correo_Fallo` terminó correctamente y llegó este correo:

![Correo de fallo](img/45_extra_correo_fallo.png)

### 3 · Seguridad de nivel de fila (RLS)

`SM_Ventas` tiene los roles `Region_Centro`, `Region_Este` y `Region_Online`, con un filtro sobre `Dim_Store[Region]`.

![Roles de RLS](img/42_extra_rls_roles.png)

`Region_Este` tiene un usuario asignado (nombre oculto en la captura); los otros dos roles no tienen miembros. El filtrado con ese usuario no está comprobado.

![Miembro asignado a Region_Este](img/42b_extra_rls_miembro.png)

**Limitación encontrada.** «Probar como rol» responde «Incompatible: la prueba como función no funciona con el inicio de sesión único (SSO)», así que no hay captura del informe filtrado.

![Prueba de rol incompatible con SSO](img/43_extra_rls_prueba_sso.png)

La captura de la prueba es anterior a asignar el miembro.

Según Microsoft Learn, hay que [validar el rol con un usuario real](https://learn.microsoft.com/fabric/security/service-admin-row-level-security#validate-the-role-within-the-power-bi-service) con permiso de lectura. Para RLS en Direct Lake se recomienda además una [conexión con identidad fija](https://learn.microsoft.com/fabric/fundamentals/direct-lake-security-integration). RLS no se aplica a los roles Admin, Miembro y Colaborador del área de trabajo. No cambié la conexión del modelo.

### 4 · Página de monitorización

Cuarta página de `RPT_Ventas`: historial de `Load_Audit`, con `FAIL` en rojo, y tarjeta con el estado de la última ejecución (medida `Ultimo Estado Carga`). Muestra `FAIL` porque la última ejecución registrada es la prueba de fallo.

![Monitorización](img/44_extra_monitorizacion.png)

## Datos sucios en directo

La tabla original `VentasRT` tenía tipos fijos y perdía datos (ver Error 3). Para la segunda versión:

1. `NB_04_Simulador_Sucio` envió 452 eventos (420 pedidos y 32 repetidos), uno por segundo más los repetidos. Mezcla eventos limpios con duplicados, nulos, importes como texto, fechas con varios formatos, códigos inexistentes, espacios y minúsculas, y cantidades no válidas.
2. `ES_Ventas` tiene un segundo destino, la tabla `VentasRT_Raw`.
3. `VentasRT_Marcado()` normaliza y etiqueta cada fila, `VentasRT_Limpias()` descarta las no válidas y los duplicados, y `VentasRT_Calidad()` resume el resultado (`rti/consultas.kql`).

**Antes.** El panel, que todavía lee la tabla `VentasRT`, muestra la tienda inexistente `S99`, códigos en minúsculas y un valor vacío:

![Datos sucios en el panel](img/46_datos_sucios_antes.png)

**Después** (`VentasRT_Calidad()`):

| Resultado | Filas |
|---|---|
| Total recibido | 452 |
| Filas limpias | 332 |
| Duplicados eliminados | 32 |
| Rechazadas: importe no válido | 29 |
| Rechazadas: cliente no válido | 14 |
| Rechazadas: fecha no válida | 13 |
| Rechazadas: cantidad no válida | 12 |
| Rechazadas: producto no válido | 11 |
| Rechazadas: tienda no válida | 9 |

![Resumen de calidad](img/47_datos_sucios_calidad.png)

Cada fila se cuenta una sola vez, con el primer motivo que la invalida. El panel no se ha cambiado para leer `VentasRT_Limpias()`.

**Limitación.** La intención era guardar todo como texto, pero no se consiguió para fecha, cantidad e importe (ver Error 4).

## Cómo llevarlo a producción

Esto es una propuesta; en la práctica no está implementado.

| Aspecto | Propuesta |
|---|---|
| Entornos | Tres áreas de trabajo: desarrollo, pruebas y producción. En producción no se edita a mano. |
| Versionado y despliegue | Integración con Git en desarrollo, revisión por pull request y canalizaciones de implementación para promover a pruebas y producción, con reglas para cambiar las conexiones por entorno. |
| Parámetros | Nombres de lakehouse, destinatarios y umbrales fuera del código. |
| Permisos | Grupos en lugar de personas y mínimo privilegio. Consumidores con permiso de lectura, `GRANT` por esquema en los datamarts y RLS probado con un usuario sin rol de edición. |
| Secretos | Ninguna connection string en notebooks ni en Git. Guardarla en Azure Key Vault y leerla al ejecutar, o autenticar el productor con Microsoft Entra ID. Rotar la clave si se expone. |
| Propietario de las ejecuciones | Una identidad de servicio, donde Fabric la admita, en lugar de una cuenta personal. |
| Calidad | El quality gate antes de publicar datos, con más reglas: recuento mínimo de filas, conciliación de importes y frescura. |
| Supervisión y alertas | Centro de supervisión, historial en `Load_Audit`, correo si falla el pipeline y alertas de Activator con un grupo de guardia como destinatario. |
| Recuperación | Reintentos en las actividades, carga incremental repetible sin duplicar y procedimiento escrito para volver a la versión anterior. |
| Costes | Capacidad F dimensionada con la aplicación Fabric Capacity Metrics; pausar la de desarrollo fuera de horario y revisar el consumo del tiempo real, que se ejecuta de forma continua. |

## Errores encontrados

### Error 1 · `s_prod` no está definido

- **Fase / paso:** 3, `NB_02`, celda 4
- **Mensaje:** `NameError: name 's_prod' is not defined`
- **Captura** (tomada en una sesión nueva):

![Error s_prod](img/err_01_s_prod.png)

- **Causa:** la celda 2, que define `s_prod`, no se había ejecutado en la sesión actual. Las variables no se conservan entre sesiones.
- **Solución:** usar «Ejecutar todo», en orden de la celda 1 a la 5.
- **Ejecución correcta** (captura de una ejecución anterior a la del error):

![Ejecución correcta](img/err_01_s_prod_ejecucion_correcta.png)

- **Lección:** ejecutar el notebook completo y en orden cuando empieza una sesión nueva.

### Error 2 · `Cliente_360` sin nombre ni ciudad para C001

- **Fase / paso:** Bonus A, vista `mart_clientes.Cliente_360`
- **Síntoma:** C001 devolvía `NULL` en `Cliente` y `CiudadActual`, sin mensaje de error.
- **Captura** (reproducción posterior con la consulta original lanzada como `SELECT`, sin cambiar la vista):

![Antes](img/err_02_cliente360_antes.png)

- **Causa:** las ventas de C001 apuntan a la versión antigua del cliente. Al unir solo por `Customer_SK`, la versión vigente no entraba en el grupo.
- **Solución:** un segundo `LEFT JOIN` por `CustomerCode` a la versión vigente (`sql/13_fix_vista_cliente_360.sql`).
- **Tras la solución:**

![Después](img/25_bonusA_consulta_mart_clientes.png)

- **Lección:** con SCD2, los atributos actuales se buscan por la clave de negocio, no solo por la clave subrogada del fact.

### Error 3 · Ventas en tiempo real sin importe

- **Fase / paso:** Bonus B, tabla `VentasRT` de `EH_Ventas`
- **Síntoma:** 216 de 900 eventos con `NetAmount` nulo, sin mensaje de error: los 100 de `P003` y los 116 de `P008`.
- **Captura:**

![Importes nulos por producto](img/err_03_netamount_antes.png)

- **Causa:** `NetAmount` se creó como `long`, un tipo entero, y los importes con decimales no se guardaron.
- **Solución:** segundo destino `VentasRT_Raw`. En él, `NetAmount_1` es de tipo `real` y admite decimales. La tabla antigua conserva los nulos.
- **Lección:** revisar los tipos de la tabla de destino antes de enviar datos.

### Error 4 · La limpieza rechazaba todos los eventos

- **Fase / paso:** datos sucios, `VentasRT_Calidad()`
- **Síntoma:** los 452 eventos salían como «fecha no valida», sin mensaje de error.
- **Causa:** la tabla se creó con todas las columnas de texto, pero el destino de Eventstream cargó fecha, cantidad e importe en columnas nuevas con tipo (`EventTime_1`, `Quantity_1`, `NetAmount_1`). Las columnas de texto quedaron vacías. Se ve en el mapeo de ingesta de la tabla.
- **Solución:** `VentasRT_Marcado()` lee las columnas nuevas.
- **Consecuencia:** los valores que no se pudieron convertir (13 sin fecha, 6 sin cantidad y 29 sin importe) llegan vacíos y no se pueden recuperar con KQL. Para recuperarlos habría que configurar el mapeo del destino con todo en texto y enviar los datos de nuevo.
- **Lección:** comprobar el esquema y el mapeo reales, no solo los que se pretendían crear.
