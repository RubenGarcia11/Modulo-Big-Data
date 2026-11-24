# Práctica 20 — Ingesta EL con Azure Data Factory (SQL, Cosmos DB y Blob Storage hacia ADLS Gen2)

**Autor:** Rubén García  
**Módulo:** Máster Big Data / IA — Tajamar  
**Fecha:** 24 de noviembre de 2026  
**Origen del enunciado:** Clase 23 — Sesión 2: Ejercicios de ingesta EL con ADF  

---

## Sección 1 — Escenario

Se construye la zona **raw** de un data lake en Azure Data Lake Storage Gen2 (ADLS Gen2) y se alimenta con tres orígenes distintos mediante **Azure Data Factory (ADF)**. En los tres casos solo se **extrae y se carga** (EL): no hay transformación y el dato aterriza tal y como sale del origen.

| Ejercicio | Origen | Destino (ADLS Gen2) | Formato | Tipo de copia |
| :--- | :--- | :--- | :--- | :--- |
| **1** | Azure SQL Database (vista relacional) | `raw/ventas/fecha_carga=AAAA-MM-DD/` | CSV | Tabular, con esquema |
| **2** | Azure Cosmos DB for NoSQL (documentos) | `raw/eventos/fecha_carga=AAAA-MM-DD/` | JSON | Documental, sin esquema fijo |
| **3** | Azure Blob Storage (CSV históricos) | `raw/ventas/historico/fecha_carga=.../ejecucion=.../` | CSV tal cual | Binaria (byte a byte) |

Todos los recursos se han creado en la región **Spain Central** (suscripción *Azure for Students*) y cada ejercicio vive en su propio grupo de recursos para poder borrarlo por separado.

| Grupo de recursos | Contenido |
| :--- | :--- |
| `rg-practica1` | SQL server, base de datos, ADLS Gen2 y ADF del Ejercicio 1 (el Ejercicio 2 reutiliza ADF y ADLS) |
| `rg-practica2` | Cuenta de Cosmos DB del Ejercicio 2 |
| `rg-practica3` | Blob Storage (origen), ADLS Gen2 (destino) y ADF del Ejercicio 3 |

> **Seguridad:** las contraseñas y la clave de Cosmos DB no aparecen en este documento ni en las capturas.

---

## Ejercicio 1 — Azure SQL Database → ADLS Gen2 (CSV)

### 1.1 Azure SQL Database
Creo el servidor `server-practica1-rg11` y la base de datos `sqldb-ventas`.

![Resumen del grupo de recursos](img/E1-01-resource-group-review.jpg)
![Configuración del servidor SQL](img/E1-02-sql-server-config.jpg)
![Red del servidor SQL](img/E1-03-sql-networking.jpg)
![Revisión y creación](img/E1-04-sql-review-create.jpg)

El enunciado propone la oferta gratuita de Azure SQL, pero **no estaba disponible en Spain Central** y la región alternativa me la rechazó por la política de la suscripción:

![Error: oferta gratuita y región](img/E1-07-error-free-offer-region.jpg)

Elegí la capa **Basic (5 DTU, unos 4,90 USD/mes)**:

![Capa Basic](img/E1-08-sql-basic-tier.jpg)
![Revisión de la base de datos Basic](img/E1-09-sql-basic-review.jpg)

### 1.2 Modelo relacional y validación
Ejecuto el script del enunciado (copia en [scripts/ej1_azure_sql.sql](scripts/ej1_azure_sql.sql)), que crea las tablas, carga los datos y define la vista `vw_ventas_extraccion`.

![Script ejecutado](img/E1-11-sql-script-ejecutado.jpg)
![Validación de recuentos](img/E1-12-validacion-conteos.jpg)

Los recuentos coinciden con los esperados: **10 clientes, 12 productos, 4 tiendas, 30 ventas y 30 filas en la vista**.

### 1.3 ADLS Gen2
Cuenta `storagepractica1rg11` con **espacio de nombres jerárquico** activado. Se crea el contenedor `datalake` y la estructura `raw/ventas`.

![Namespace jerárquico](img/E1-05-adls-hierarchical-namespace.jpg)
![Revisión de la cuenta ADLS](img/E1-06-adls-review.jpg)
![Estructura datalake/raw/ventas](img/E1-13-datalake-raw-ventas.jpg)

### 1.4 Azure Data Factory y permisos
Creo `adf-practica1-rg11` y asigno a su **identidad administrada** el rol **Storage Blob Data Contributor** sobre el ADLS, para que escriba sin claves.

![Creación de ADF](img/E1-10-adf-basics.jpg)
![Rol asignado a ADF](img/E1-14-iam-role-adf.jpg)

### 1.5 Linked services
- `ls_adls_gen2`: identidad administrada.
- `ls_azure_sql_ventas`: autenticación SQL.

![Linked service ADLS](img/E1-15-ls-adls-connection-successful.jpg)
![Linked service SQL](img/E1-16-ls-sql-connection-successful.jpg)

### 1.6 Datasets
- **Origen** `ds_sql_vw_ventas_extraccion`, sobre la vista.
- **Destino** `ds_adls_raw_ventas_csv`, **parametrizado** con `pDirectorio` y `pArchivo` para no fijar la ruta.

![Dataset origen](img/E1-17-dataset-origen-propiedades.jpg)
![Preview del origen](img/E1-18-preview-data-origen.jpg)
![Dataset destino](img/E1-19-dataset-destino-propiedades.jpg)
![Parámetros del destino](img/E1-20-dataset-destino-parametros.jpg)
![Conexión parametrizada](img/E1-21-dataset-destino-conexion-parametrizada.jpg)

### 1.7 Pipeline `pl_sql_ventas_to_adls_raw`
Actividad **Copy** `cp_vw_ventas_to_raw`. Los parámetros del sink generan una ruta con la fecha de carga y un nombre de fichero con marca de tiempo:

```text
pDirectorio = @concat('raw/ventas/fecha_carga=', formatDateTime(utcNow(),'yyyy-MM-dd'))
pArchivo    = @concat('ventas_', formatDateTime(utcNow(),'yyyyMMdd_HHmmss'), '.csv')
```

![Parámetros del sink](img/E1-22-pipeline-sink-parametros.jpg)
![Consulta de origen](img/E1-23-pipeline-source-query.jpg)
![Pipeline validado](img/E1-24-pipeline-validado.jpg)
![Debug correcto](img/E1-25-debug-succeeded.jpg)

### 1.8 Verificación del resultado
El CSV aparece en `datalake/raw/ventas/fecha_carga=2026-11-24/` (11,05 KiB) con la cabecera y las **30 filas** más la columna técnica `FechaExtraccionUtc`.

![CSV en ADLS](img/E1-26-csv-en-adls.jpg)
![Propiedades del CSV](img/E1-27-csv-propiedades.jpg)
![Contenido del CSV](img/E1-28-csv-contenido.jpg)

### 1.9 Trigger programado y monitorización
Trigger `trg_diario_ventas`: cada día a las 02:00 (Madrid), desde el 25/11/2026. Se lanza además un *Trigger now* para comprobarlo.

![Trigger diario](img/E1-29-trigger-diario.jpg)
![Monitor — Pipeline runs](img/E1-30-monitor-pipeline-runs.jpg)
![Detalle de la copia: 30 filas](img/E1-31-copy-detalle-30-filas.jpg)

| Comprobación | Origen | Destino |
| :--- | :--- | :--- |
| Filas | 30 (vista) | 30 leídas / 30 escritas |
| Ficheros | — | 1 |

---

## Ejercicio 2 — Azure Cosmos DB for NoSQL → ADLS Gen2 (JSON)

### 2.1 Cuenta, base de datos y contenedor
Cuenta `cosmos-practica2-rg11` (Free Tier, rendimiento provisionado con límite de capacidad activado). UK South me lo rechazó la política de la suscripción (`RequestDisallowedByAzure`), así que usé Spain Central.

![Configuración básica](img/E2-01-cosmos-basics-freetier.jpg)
![Revisión y creación](img/E2-02-cosmos-review-create.jpg)
![Cuenta creada](img/E2-03-cosmos-overview.jpg)

Base de datos `db-eventos`, contenedor `eventos`, clave de partición **`/usuario_id`**, 400 RU/s manuales y almacén analítico desactivado.

![Nuevo contenedor](img/E2-04-nuevo-contenedor.jpg)

### 2.2 Carga de documentos
Cargo [data/eventos_web.json](data/eventos_web.json) (**30 documentos** con campos opcionales distintos, para ver el esquema flexible) con *Upload Item*. La subida la hago desde el panel de Data Explorer.

![30 documentos creados](img/E2-05-upload-30-creados.jpg)

### 2.3 Linked service y datasets
- `ls_cosmos_eventos`: la clave se selecciona **desde la suscripción** de Azure, sin pegarla en ningún sitio.
- `ds_cosmos_eventos`: esquema *None*, porque los documentos no son uniformes.
- `ds_adls_raw_eventos_json`: JSON parametrizado (`pDirectorio`, `pArchivo`).

![Linked service Cosmos](img/E2-06-ls-cosmos-connection-successful.jpg)
![Dataset de origen](img/E2-07-dataset-cosmos-propiedades.jpg)
![Preview de Cosmos](img/E2-08-preview-cosmos.jpg)
![Dataset destino JSON](img/E2-09-dataset-destino-json-parametrizado.jpg)
![Parámetros del destino](img/E2-09a-dataset-destino-parametros.jpg)

### 2.4 Pipeline `pl_cosmos_eventos_to_adls_raw`
Actividad **Copy** `cp_eventos_to_raw`, origen *Container* completo, sin mapeo explícito:

```text
pDirectorio = @concat('raw/eventos/fecha_carga=', formatDateTime(utcNow(),'yyyy-MM-dd'))
pArchivo    = @concat('eventos_', formatDateTime(utcNow(),'yyyyMMdd_HHmmss'), '.json')
```

![Origen Cosmos](img/E2-10-pipeline-source-cosmos.jpg)
![Parámetros del sink](img/E2-11-pipeline-sink-parametros.jpg)
![Pipeline validado](img/E2-12-pipeline-validado.jpg)
![Debug correcto](img/E2-13-debug-succeeded.jpg)
![Detalle: 30 filas](img/E2-14-copy-detalle-30-filas.jpg)
![Publish all](img/E2-15-publish-all.jpg)

### 2.5 Verificación
El JSON aparece en `datalake/raw/eventos/fecha_carga=2026-11-24/` (12,24 KiB).

![JSON en ADLS](img/E2-16-json-en-adls.jpg)

| Comprobación | Origen | Destino |
| :--- | :--- | :--- |
| Documentos | 30 | 30 leídos / 30 escritos |
| Ficheros | — | 1 |

---

## Ejercicio 3 — Blob Storage → ADLS Gen2 (copia binaria de CSV históricos)

### 3.1 Idea
Los CSV históricos (`ventas_2020.csv`, `ventas_2021.csv`, `ventas_2022.csv`, 60 filas cada uno) ya existen como ficheros. No hace falta interpretarlos: se copian **sin parsear** con datasets **Binary**, que garantiza una copia byte a byte (cabecera, BOM y separadores intactos).

Se usan dos cuentas distintas para ver la diferencia entre ambos tipos de almacenamiento:

| Cuenta | Tipo | Espacio de nombres jerárquico |
| :--- | :--- | :--- |
| `stblobpractica3rg11` | Blob Storage (origen) | **No** |
| `stadlspractica3rg11` | ADLS Gen2 (destino) | **Sí** |

![Cuenta de origen sin HNS](img/E3-02-blob-sin-hns.jpg)

### 3.2 Origen: contenedor `historico` y carga de los CSV
Creo el contenedor `historico` y subo los tres CSV a `historico/ventas/` como **Block blob**.

![Contenedor historico](img/E3-05-contenedor-historico.jpg)
![CSV subidos](img/E3-06-csv-subidos-blob.jpg)

### 3.3 Destino: ADLS Gen2
Contenedor `datalake` con la estructura inicial `raw/ventas/historico`.

![Estructura inicial en el destino](img/E3-08-adls-datalake-raw-ventas-historico.jpg)

### 3.4 Permisos (RBAC con identidad administrada)
Se crea `adf-practica3-rg11` y se aplica el **mínimo privilegio**: lectura en el origen y escritura en el destino.

| Cuenta | Rol asignado a la identidad de ADF |
| :--- | :--- |
| `stblobpractica3rg11` (origen) | **Storage Blob Data Reader** |
| `stadlspractica3rg11` (destino) | **Storage Blob Data Contributor** |

![Reader en el origen](img/E3-10-iam-reader-blob.jpg)
![Contributor en el destino](img/E3-11-iam-contributor-adls.jpg)

### 3.5 Linked services
Ambos con identidad administrada y *Test connection* correcto (esperé unos minutos a que se propagasen los roles).

![Linked service Blob](img/E3-12-ls-blob-conexion-correcta.jpg)
![Linked service ADLS](img/E3-13-ls-adls-conexion-correcta.jpg)
![Linked services creados](img/E3-14-linked-services-creados.jpg)

### 3.6 Datasets Binary
- **Origen** `ds_blob_historico_ventas_bin`: contenedor `historico`, directorio `ventas`, **sin nombre de fichero** (se elige con comodín en el pipeline).
- **Destino** `ds_adls_raw_ventas_bin`: sistema de ficheros `datalake`, directorio `@dataset().pDirectorio` (parámetro con valor por defecto `raw/ventas/historico`).

![Dataset origen](img/E3-07-dataset-origen-blob-binary.jpg)
![Datasets validados](img/E3-08-datasets-validados.jpg)

### 3.7 Pipeline `pl_blob_historico_to_adls_raw`
Actividad **Copy** `cp_ventas_historicas_to_raw`:

| Ajuste | Valor |
| :--- | :--- |
| Origen · File path type | **Wildcard file path** |
| Origen · Ruta comodín | `historico` / `ventas` / `ventas_*.csv` |
| Origen · Recursively | Desactivado |
| Origen · Delete files after completion | Desactivado (el origen se conserva) |
| Sink · `pDirectorio` | ver expresión siguiente |
| Sink · Copy behavior | **Preserve hierarchy** |

```text
pDirectorio = @concat('raw/ventas/historico/fecha_carga=', formatDateTime(utcNow(),'yyyy-MM-dd'),
                      '/ejecucion=', formatDateTime(utcNow(),'yyyyMMdd_HHmmss'))
```

La carpeta `ejecucion=` impide que una segunda ejecución pise los ficheros de la primera y deja trazabilidad de cada carga.

![Origen con comodín](img/E3-09-pipeline-source-wildcard.jpg)
![Parámetros del sink](img/E3-10b-pipeline-sink-parametros.jpg)
![Pipeline validado](img/E3-11b-pipeline-validado.jpg)

### 3.8 Ejecución en Debug
Resultado **Succeeded** en 22 s.

![Debug correcto](img/E3-12b-debug-succeeded.jpg)
![Detalle: 3 ficheros](img/E3-13b-copy-detalle-3-ficheros.jpg)

| Métrica | Valor |
| :--- | :--- |
| Files read / Files written | **3 / 3** |
| Data read / Data written | 43 444 / 43 444 |

> **Nota sobre los bytes:** el enunciado esperaba 43 627. Mis tres ficheros suman **43 444 bytes** y ADF informa exactamente esa cifra; la diferencia con el enunciado se debe a que mis CSV se generaron por separado. Lo relevante es que lo leído y lo escrito **coinciden**. ADF rotula la cifra como "KB" pero el valor son bytes.

### 3.9 Publicación, trigger manual y monitorización
Tras *Publish all* lanzo **Trigger now** y compruebo en *Monitor → Pipeline runs → Triggered*: ejecución **Succeeded** en 28 s.

![Publish all](img/E3-14b-publish-all.jpg)
![Ejecución desencadenada](img/E3-15-monitor-trigger-succeeded.jpg)

### 3.10 Verificación en ADLS Gen2
En `datalake/raw/ventas/historico/fecha_carga=2026-11-24/` hay **dos carpetas `ejecucion=`**: una por el Debug y otra por el Trigger. Las horas de la carpeta están en UTC (una hora menos que la hora local mostrada por el portal). Cada carpeta contiene los **3 CSV** (14,07 / 14,14 / 14,21 KiB).

![Dos ejecuciones](img/E3-16-adls-dos-ejecuciones.jpg)
![Tres CSV copiados](img/E3-17-adls-3-csv-copiados.jpg)

---

## Resumen

| Ejercicio | Resultado | Destino |
| :--- | :--- | :--- |
| 1 · SQL → CSV | 30 filas, 1 fichero, trigger diario | `raw/ventas/fecha_carga=.../` |
| 2 · Cosmos DB → JSON | 30 documentos, 1 fichero | `raw/eventos/fecha_carga=.../` |
| 3 · Blob → ADLS (binario) | 3 ficheros por ejecución | `raw/ventas/historico/fecha_carga=.../ejecucion=.../` |

**Notas:** nombres con sufijo `-rg11`, todo en Spain Central, Azure SQL en capa Basic de pago (la gratuita no estaba disponible) y el Ej. 2 reutiliza el ADF y el ADLS del Ej. 1.

