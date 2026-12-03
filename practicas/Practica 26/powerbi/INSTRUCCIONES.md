# Cómo sacar `Dashboard_NebulaPlay.pbix`

Necesitas **Power BI Desktop** (Windows). No hace falta base de datos ni SQL: el informe lee los CSV de `datos/`.

## Qué hay en esta carpeta

| Elemento | Para qué |
| --- | --- |
| `Dashboard_NebulaPlay.pbip` + carpetas `.Report` y `.SemanticModel` | El proyecto ya montado (opción A) |
| `datos/` | Los 8 CSV (punto decimal, fechas ISO) |
| `consultas.m` | Código Power Query de las 8 tablas (opción B) |
| `medidas.dax` | Las 7 medidas (opción B) |

Copia la carpeta `powerbi` **entera** al PC con Windows, a una ruta corta (p. ej. `C:\nebula\powerbi`).

## Opción A: abrir el proyecto (unos 5 minutos)

El proyecto no se ha podido abrir en Desktop al generarlo. Si da error, anota el mensaje o usa la opción B.

1. Archivo → Opciones y configuración → Opciones → **Características en versión preliminar**: activa las que mencionen **PBIP / proyecto de Power BI**, **TMDL** y **PBIR** (si alguna no aparece, ya viene incluida en tu versión). Reinicia Desktop.
2. Abre `Dashboard_NebulaPlay.pbip`.
3. Inicio → Transformar datos → **Editar parámetros** → `RutaDatos` = la carpeta de los CSV **con barra final**, p. ej. `C:\nebula\powerbi\datos\`. Aplicar cambios.
4. Inicio → **Actualizar**.
5. En la página 2, selecciona la matriz → Formato → Elementos de celda → **Color de fondo** (escala de rojo a verde).
6. Archivo → **Guardar como** → tipo `.pbix` → `Dashboard_NebulaPlay.pbix`.
7. Haz una captura de cada una de las 3 páginas.

## Opción B: montarlo a mano

### 1. Preparar
1. Informe en blanco.
2. Archivo → Opciones → Archivo actual → **Configuración regional** → *Inglés (Estados Unidos)*. Si no, `10.61` se lee como 1061.

### 2. Cargar las 8 tablas
La forma corta: Inicio → Obtener datos → **Texto/CSV**, una vez por cada fichero de `datos/` (UTF-8, delimitador coma) → Cargar.

Con `consultas.m`: Transformar datos → Administrar parámetros → nuevo parámetro de texto `RutaDatos`. Después, por cada bloque: Nuevo origen → Consulta en blanco → Editor avanzado → pega el bloque y pon a la consulta el nombre indicado.

Las tablas **no se relacionan** entre sí. Si Desktop crea relaciones solo, bórralas en la vista Modelo.

### 3. Medidas
Copia las de `medidas.dax`, una a una, en la tabla que indica cada comentario. Aplica el formato (€, % o número entero).

### 4. Página 1 · «Negocio»
En los ejes con `mes`, elige el campo `mes` y no la *Jerarquía de fechas*.

| Visual | Campos |
| --- | --- |
| 4 tarjetas | `MRR último mes`, `Clientes activos`, `MRR vs año anterior %`, `Churn medio %` |
| Columnas agrupadas y líneas, «Altas, bajas y churn mensual» | `kpi_mensual`: eje X `mes`; columnas `altas`, `bajas`; línea `tasa_churn_pct` |
| Áreas apiladas, «MRR por país (EUR)» | `kpi_pais_plan`: eje X `mes`; eje Y `mrr_eur`; leyenda `pais` |
| Líneas, «ARPU por plan» | `kpi_pais_plan`: eje X `mes`; eje Y medida `ARPU`; leyenda `plan` |
| Anillos, «¿Por qué se van?» | `bajas_detalle`: leyenda `motivo_baja`; valores `bajas` |
| Segmentación | `kpi_pais_plan[plan]` |
| Cuadro de texto | «oct-2025: estreno de El último Faro» y «mar-2026: subida de precio del plan Estándar» |

### 5. Página 2 · «Contenido y soporte»

| Visual | Campos |
| --- | --- |
| Barras agrupadas, «Top 10 contenidos» | `ranking_contenidos`: eje Y `titulo`; eje X `horas`; leyenda `origen`. Filtro de `titulo`: N superior = 10 por `horas` |
| Barras apiladas 100 % | `engagement`: eje Y `tipo`; eje X `horas`; leyenda `dispositivo` |
| Matriz de cohortes | `cohortes_retencion`: filas `cohorte`; columnas `meses_desde_alta`; valores `pct_retencion` (**Promedio**); color de fondo de rojo a verde |
| Líneas, satisfacción | `soporte`: eje X `mes`; eje Y `satisfaccion_media` (Promedio); leyenda `categoria` |
| Tarjeta | `ranking_contenidos[horas]` con filtro del visual `ranking_global` = 1 |

### 6. Página 3 · «Riesgo de baja»

| Visual | Campos (tabla `riesgo_churn`) |
| --- | --- |
| 2 tarjetas | `Clientes en riesgo alto`, `MRR en riesgo alto` |
| Columnas apiladas | eje X `pais`; eje Y recuento de `cliente_id`; leyenda `segmento_riesgo` |
| Barras | eje Y `plan_actual`; eje X `prob_baja` (Promedio) |
| Dispersión | X `horas_30d`; Y `prob_baja`; leyenda `segmento_riesgo`; detalles `cliente_id` |
| Tabla, «Lista de llamadas del equipo de retención» | `cliente_id`, `pais`, `plan_actual`, `dias_desde_ultima_sesion`, `pagos_fallidos_90d`, `prob_baja`. Filtro `segmento_riesgo` = Alto; orden `prob_baja` descendente |

Guarda como `Dashboard_NebulaPlay.pbix` y haz las 3 capturas.

## Comprueba que las cifras cuadran

| Dato (sin filtrar por plan) | Valor |
| --- | --- |
| MRR último mes | 93.655,44 € |
| Clientes activos | 8.946 |
| MRR vs año anterior | 58,4 % |
| Churn medio | 4,4 % |
| Clientes en riesgo alto | 843 |
| MRR en riesgo alto | 8.215,90 € |
| Contenido nº 1 | El último Faro, 127.990 horas |

Si salen números miles de veces mayores, la configuración regional está mal.

## Qué entregar
`Dashboard_NebulaPlay.pbix` y una captura de cada página.
