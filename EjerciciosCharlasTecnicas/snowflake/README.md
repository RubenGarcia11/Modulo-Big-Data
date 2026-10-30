# Ejercicios propuestos de Snowflake

Documentación de los cinco ejercicios sobre la tabla `SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.LINEITEM` (6.001.215 filas, según el Query Profile). Las consultas se ejecutaron en Snowsight con el warehouse `DEMOSAMUEL` (tipo Standard, tamaño X-Small, auto-suspend de 5 minutos).

```sql
USE WAREHOUSE DEMOSAMUEL;
```

---

## Ejercicio 1. Análisis de pedidos

```sql
SELECT
    L_SHIPMODE                 AS modalidad_envio,
    COUNT(*)                   AS num_lineas,
    SUM(L_EXTENDEDPRICE)       AS importe_total
FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.LINEITEM
GROUP BY L_SHIPMODE
ORDER BY importe_total DESC;
```

![Resultado del GROUP BY por modalidad de envío](img/ej1_resultado_group_by.png)

Resultado obtenido (7 filas):

| Modalidad | Líneas de pedido | Importe total |
|---|---:|---:|
| AIR | 858.104 | 32.865.367.493,67 |
| SHIP | 858.036 | 32.834.781.409,90 |
| REG AIR | 856.868 | 32.790.976.513,70 |
| FOB | 857.324 | 32.789.413.996,58 |
| RAIL | 856.484 | 32.777.480.854,89 |
| MAIL | 857.401 | 32.773.546.128,… |
| TRUCK | 856.998 | 32.745.744.503,81 |

Los importes de RAIL y MAIL aparecen cortados en la captura por el botón flotante de Snowsight, así que no se dan completos.

**1. ¿Qué modalidad de envío tiene el importe total más elevado?**
**AIR**, con 32.865.367.493,67. Le siguen SHIP (32.834.781.409,90) y REG AIR (32.790.976.513,70). La diferencia entre la primera y la última (TRUCK) es de solo un 0,4 %, porque los datos de TPC-H se generan de forma casi uniforme.

**2. ¿Qué hace `GROUP BY`?**
Agrupa las filas que comparten el mismo valor en la columna indicada (aquí `L_SHIPMODE`). Sobre cada grupo se calculan las funciones de agregación (`COUNT`, `SUM`…), y devuelve una fila por grupo. Aquí convierte 6 millones de filas en 7.

**3. ¿Por qué es útil agregar los datos en lugar de mostrar todas las filas?**
Porque 6 millones de filas no se pueden leer ni interpretar a mano. Agregar resume los datos en pocas filas con significado de negocio y reduce el volumen que se transfiere al cliente. Con la agregación, Snowflake devolvió solo 7 filas.

---

## Ejercicio 2. Modificar la consulta

```sql
SELECT
    L_SHIPMODE,
    COUNT(*)             AS num_lineas,
    SUM(L_EXTENDEDPRICE) AS importe_total
FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.LINEITEM
GROUP BY L_SHIPMODE
HAVING SUM(L_EXTENDEDPRICE) > 1000000000
ORDER BY importe_total DESC;
```

![Resultado con HAVING](img/ej2_resultado_having.png)

El resultado vuelve a tener **7 filas**. Todas las modalidades superan con mucho los 1.000 millones (rondan los 32.800 millones), así que el filtro no excluye ninguna.

**1. ¿Qué cláusula debes utilizar para filtrar los grupos?**
`HAVING`, que se evalúa después del `GROUP BY`, sobre el resultado de la agregación.

**2. ¿En qué se diferencia `WHERE` de `HAVING`?**

| | `WHERE` | `HAVING` |
|---|---|---|
| Filtra | Filas individuales | Grupos ya agregados |
| Se evalúa | Antes del `GROUP BY` | Después del `GROUP BY` |
| Admite funciones de agregación | No | Sí |

Si el filtro se puede aplicar a filas (por ejemplo, `L_SHIPMODE = 'AIR'`), es mejor `WHERE`, porque reduce los datos antes de agrupar.

---

## Ejercicio 3. Investigar la ejecución

```sql
SELECT L_SHIPMODE, COUNT(*)
FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.LINEITEM
GROUP BY L_SHIPMODE;
```

![Consulta ejecutada sobre LINEITEM](img/ej3_consulta_lineitem.png)

Después se localizó la consulta en el historial de consultas del warehouse `DEMOSAMUEL` (Compute → DEMOSAMUEL → Query history), que mostraba 3 consultas con estado *Success*.

![Query history del warehouse DEMOSAMUEL](img/ej3_warehouse_query_history.png)

Se abrió la consulta (`01c814f7-0002-4c69-0002-ec2a0001e106`) y la pestaña **Query Profile**:

![Query Profile](img/ej3_query_profile.png)

Datos que muestra el perfil:

| Elemento | Valor |
|---|---|
| Operadores (de abajo arriba) | `TableScan [2]` → `Aggregate [1]` (`COUNT(*)`) → `Result [0]` |
| Filas entre TableScan y Aggregate | 6,001 M |
| Filas entre Aggregate y Result | 7 |
| Total execution time | 44 ms |
| Bytes scanned | 2,41 MB |
| Percentage scanned from cache | 100 % |
| Partitions scanned / total | 10 / 10 |
| Query insights | Ninguno detectado |

**1. ¿Qué información muestra el Query Profile?**
El plan de ejecución como grafo de operadores, con el número de filas que fluye entre ellos y el porcentaje de tiempo de cada uno. En el panel lateral resume el tiempo total, los bytes escaneados, el porcentaje leído de caché y las particiones escaneadas frente a las totales. También avisa de posibles problemas en *Query insights*.

**2. ¿Qué significa que una consulta haya examinado muchos bytes?**
Que ha leído mucho dato del almacenamiento. Esto suele implicar más tiempo y más consumo de cómputo, sobre todo si se leen columnas o particiones innecesarias. Aquí solo se leyeron 2,41 MB: Snowflake almacena los datos por columnas y la consulta solo necesita `L_SHIPMODE`. Se escanearon 10 de 10 particiones porque no hay ningún filtro que permita descartar particiones.

**3. ¿Qué ventajas tiene poder visualizar las operaciones de una consulta?**
Permite localizar cuellos de botella, detectar escaneos completos innecesarios, joins costosos o volcados a disco, y comprobar si una optimización funciona. En este caso confirma que la agregación reduce 6 millones de filas a 7.

---

## Ejercicio 4. Comprender la caché

Se ejecutó dos veces seguidas la consulta del ejercicio 1, sin modificar los datos. La segunda ejecución, vista desde el worksheet, tardó 82 ms:

![Segunda ejecución de la consulta](img/ej4_segunda_ejecucion.png)

Comparación en Query History (pestaña *Query Details*):

| | Primera ejecución | Segunda ejecución |
|---|---|---|
| Query ID | `01c814fa-0002-4c69-0002-ec2a0001e1b2` | `01c814fa-0002-4be6-0002-ec2a0001bade` |
| Hora de inicio | 8:06:50 PM | 8:06:52 PM |
| Duración | **148 ms** | **82 ms** |
| Attributed Compute Credits | Hay créditos atribuidos (*Show credits*) | `—` (ninguno) |
| Parameterized query hash | `80ad132b…b006` | `80ad132b…b006` (el mismo) |

![Detalle de la primera ejecución](img/ej4_detalle_primera_ejecucion.png)

![Detalle de la segunda ejecución](img/ej4_detalle_segunda_ejecucion.png)

La segunda ejecución tardó casi la mitad y no consumió créditos de cómputo. Es la señal de que se sirvió desde la caché de resultados, sin usar el warehouse.

**1. ¿Puede la segunda ejecución ser más rápida?**
Sí, y aquí lo fue: 82 ms frente a 148 ms.

**2. ¿Qué es la caché de resultados?**
Snowflake guarda durante 24 horas el resultado de cada consulta. Si llega la misma consulta y los datos subyacentes no han cambiado, devuelve el resultado guardado sin ejecutarla de nuevo ni usar el warehouse. El plazo se renueva cada vez que se reutiliza, hasta un máximo de 31 días.

**3. ¿Está garantizado que la segunda ejecución sea más rápida? Justifica tu respuesta.**
No. La reutilización solo ocurre si se cumplen todas estas condiciones:
- El texto de la consulta es idéntico.
- Los datos de las tablas no han cambiado.
- No han pasado más de 24 horas desde que se guardó el resultado, o 31 si se ha ido renovando.
- La consulta no usa funciones no deterministas como `CURRENT_TIMESTAMP()` o `RANDOM()`.
- `USE_CACHED_RESULT` está activo.
- El rol tiene permisos sobre los objetos consultados.

Además, estas duraciones son muy pequeñas y cualquier variación de red o de carga afecta a la medida, así que la diferencia no es una prueba por sí sola. Los créditos atribuidos son la mejor evidencia.

---

## Ejercicio 5. Experimentar con la caché

Se desactivó la reutilización de resultados y se ejecutó otra vez la misma consulta:

```sql
ALTER SESSION SET USE_CACHED_RESULT = FALSE;

SELECT L_SHIPMODE, COUNT(*) AS num_lineas, SUM(L_EXTENDEDPRICE) AS importe_total
FROM SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.LINEITEM
GROUP BY L_SHIPMODE
ORDER BY importe_total DESC;
```

![Ejecución con la caché de resultados desactivada](img/ej5_cache_desactivada.png)

Después se reactivó la caché y se volvió a ejecutar la consulta:

```sql
ALTER SESSION SET USE_CACHED_RESULT = TRUE;
```

![Tras reactivar la caché, ejecución 1](img/ej5_cache_reactivada_1.png)

![Tras reactivar la caché, ejecución 2](img/ej5_cache_reactivada_2.png)

Tiempos medidos en el worksheet (el resultado fue el mismo en todos los casos):

| Situación | Tiempo |
|---|---:|
| Ej. 1: primera ejecución | 543 ms |
| Ej. 4: segunda ejecución (con caché de resultados) | 82 ms |
| Ej. 5: `USE_CACHED_RESULT = FALSE` | 166 ms |
| Ej. 5: `USE_CACHED_RESULT = TRUE`, ejecución 1 | 133 ms |
| Ej. 5: `USE_CACHED_RESULT = TRUE`, ejecución 2 | 102 ms |

**1. ¿Qué cambia al desactivar la caché de resultados?**
La consulta se ejecuta de nuevo en el warehouse aunque exista un resultado idéntico guardado. Con la caché desactivada tardó 166 ms, el doble que los 82 ms de la ejecución servida desde la caché de resultados.

**2. ¿Significa esto que Snowflake deja de utilizar cualquier tipo de caché?**
No. Solo se desactiva la caché de resultados. Siguen activas:
- **La caché local del warehouse:** guarda en disco local los datos leídos de las micro-particiones. La consulta del ejercicio 5 tardó 166 ms frente a los 543 ms de la primera ejecución del ejercicio 1, y el Query Profile del ejercicio 3 mostró un 100 % escaneado desde caché. Esa caché se pierde si el warehouse se suspende.
- **Los metadatos de la capa de servicios:** sirven para descartar particiones y para responder consultas como `COUNT(*)` o `MIN/MAX` sin leer datos.

**3. Reactivar la reutilización.**
Se ejecutó `ALTER SESSION SET USE_CACHED_RESULT = TRUE;`, como muestra la línea 33 del worksheet en las dos últimas capturas.

---

## Conclusiones

- `GROUP BY` resume millones de filas en pocas filas útiles, y `HAVING` filtra esos grupos ya agregados.
- El Query Profile permite ver cómo se ejecutó una consulta, por ejemplo cuántos bytes y particiones escaneó o qué porcentaje salió de caché.
- La caché de resultados evita ejecutar de nuevo una consulta idéntica sobre datos sin cambios, y no consume créditos del warehouse. No está garantizada, y se puede desactivar por sesión con `USE_CACHED_RESULT`.
- Desactivar la caché de resultados no desactiva la caché del warehouse ni los metadatos.
- Con tablas pequeñas como esta, los tiempos son de milisegundos y varían entre ejecuciones. Los créditos atribuidos y el Query Profile son pruebas más fiables que la duración.
