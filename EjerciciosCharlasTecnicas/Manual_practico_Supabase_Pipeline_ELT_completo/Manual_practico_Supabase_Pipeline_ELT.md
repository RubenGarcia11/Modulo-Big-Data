# Supabase / Data Engineering

## Manual del laboratorio

# 1. Presentación del reto

Vas a trabajar como si formaras parte del equipo de datos de una tienda
online. La empresa registra transacciones procedentes de tres canales:
Web, App y Tienda. Tu tarea será almacenar las transacciones, detectar
datos que no cumplen las reglas de negocio, cargar únicamente las ventas
válidas y generar indicadores para el negocio.

### Qué vas a construir

Un pipeline ELT pequeño dentro de Supabase: tabla raw → validación →
tabla limpia → consultas analíticas. Como ampliación, encapsularás la
carga en una función y la programarás con Supabase Cron.

### Resultados de aprendizaje

-   Crear un proyecto de Supabase y ejecutar SQL desde el Dashboard.
-   Crear tablas y comprender claves primarias y restricciones.
-   Generar datos de prueba reproducibles.
-   Identificar registros que incumplen reglas de calidad.
-   Realizar una carga incremental sin duplicar ventas.
-   Crear consultas de agregación por canal.
-   Crear una función PostgreSQL y programarla con Cron.

# 2. Preparación del entorno

1.  Accede a <https://supabase.com/> y entra en tu cuenta.
2.  Crea un proyecto nuevo desde el Dashboard. Asigna un nombre,
    selecciona una región y establece una contraseña segura para la base
    de datos.
3.  Espera a que Supabase termine de aprovisionar el proyecto.
4.  Abre el proyecto y localiza **SQL Editor** en el menú lateral.
5.  Crea una consulta nueva. Ejecutaremos los bloques SQL de este manual
    en ese editor.

> **No confundas los dos editores**
>
> Table Editor permite inspeccionar visualmente tablas y filas. SQL
> Editor permite ejecutar instrucciones SQL. En este laboratorio
> utilizaremos principalmente SQL Editor y volveremos a Table Editor
> para verificar los resultados.

# 3. Paso 1 --- Crear la zona raw y generar datos

Primero crearemos un esquema llamado `demo` y una tabla `ventas_raw`. El
esquema sirve para agrupar los objetos de la práctica y mantenerlos
separados de otros objetos del proyecto.

Copia el bloque completo en SQL Editor y pulsa **Run**:

``` sql
CREATE SCHEMA IF NOT EXISTS demo;

CREATE TABLE IF NOT EXISTS demo.ventas_raw (
   venta_id INTEGER PRIMARY KEY,
   canal TEXT NOT NULL,
   estado TEXT NOT NULL,
   importe NUMERIC(10,2) NOT NULL,
   fecha_venta DATE NOT NULL
);

INSERT INTO demo.ventas_raw
  (venta_id, canal, estado, importe, fecha_venta)
SELECT
  n AS venta_id,
  CASE n % 3
     WHEN 0 THEN 'Web'
     WHEN 1 THEN 'App'
     ELSE 'Tienda'
  END AS canal,
  CASE
     WHEN n % 10 = 0 THEN 'Cancelada'
     WHEN n % 10 = 1 THEN 'Pendiente'
     ELSE 'Pagada'
  END AS estado,
  (
    CASE
       WHEN n % 97 = 0 THEN 0
       WHEN n % 131 = 0 THEN -15
       ELSE 10 + (n % 29000) / 100.0
    END
  )::NUMERIC(10,2) AS importe,
  DATE '2026-01-01' + (n % 30)::INTEGER AS fecha_venta
FROM generate_series(1, 10000) AS serie(n)
ON CONFLICT (venta_id) DO NOTHING;
```

### ¿Qué hace este código?

-   `CREATE SCHEMA IF NOT EXISTS demo`: crea el esquema solo si todavía
    no existe.
-   `CREATE TABLE IF NOT EXISTS`: crea la tabla de origen si no existe.
-   `venta_id` es la clave primaria: identifica de forma única cada
    transacción.
-   `canal` y `estado` son columnas de texto; `importe` es numérico con
    dos decimales; `fecha_venta` almacena la fecha.
-   `generate_series(1, 10000)` genera 10.000 números, uno por cada fila
    que insertaremos.
-   `CASE` asigna un canal y un estado de forma reproducible. No usamos
    datos aleatorios para que todos obtengan los mismos resultados.
-   Algunas filas reciben importe `0` o `-15` para simular errores de
    calidad.
-   `ON CONFLICT (venta_id) DO NOTHING` evita insertar otra vez una
    venta cuyo identificador ya exista.

> **Resultado esperado**
>
> La tabla `demo.ventas_raw` debe contener 10.000 filas. Si ejecutas el
> bloque por segunda vez, la clave primaria y `ON CONFLICT` evitan que
> se dupliquen los identificadores.

### Comprobación 1

``` sql
SELECT COUNT(*) AS total_registros
FROM demo.ventas_raw;
```

**Resultado esperado:** `total_registros = 10000`.

# 4. Paso 2 --- Inspeccionar y validar los datos

Antes de transformar los datos, hay que entender qué hemos recibido. En
un pipeline real, esta fase ayuda a detectar anomalías, cambios de
formato y valores que no cumplen las reglas de negocio.

``` sql
SELECT
  estado,
  COUNT(*) AS registros
FROM demo.ventas_raw
GROUP BY estado
ORDER BY estado;

SELECT
  COUNT(*) FILTER (WHERE estado = 'Pagada') AS ventas_pagadas,
  COUNT(*) FILTER (
     WHERE estado = 'Pagada' AND importe <= 0
  ) AS pagadas_invalidas,
  COUNT(*) FILTER (
     WHERE estado = 'Pagada' AND importe > 0
  ) AS candidatas_limpias
FROM demo.ventas_raw;
```

### Resultados que debes obtener

  Estado        Número de filas
  ----------- -----------------
  Pagada                  8.000
  Cancelada               1.000
  Pendiente               1.000
  **Total**          **10.000**

  Indicador                   Resultado esperado
  ------------------------- --------------------
  Ventas pagadas                           8.000
  Pagadas con importe ≤ 0                    143
  Pagadas válidas                          7.857

**Interpretación:** el estado `Pagada` no es suficiente para considerar
que una fila es válida. También exigiremos que el importe sea positivo.
Las ventas `Cancelada` y `Pendiente` no entrarán en la tabla limpia.

# 5. Paso 3 --- Crear la tabla de destino

Ahora crearemos `ventas_limpias`. Esta tabla almacenará exclusivamente
las ventas que cumplen las reglas definidas.

``` sql
CREATE TABLE IF NOT EXISTS demo.ventas_limpias (
   venta_id INTEGER PRIMARY KEY,
   canal TEXT NOT NULL,
   importe NUMERIC(10,2) NOT NULL CHECK (importe > 0),
   fecha_venta DATE NOT NULL,
   procesado_en TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

### Explicación de las restricciones

-   `PRIMARY KEY (venta_id)`: no puede haber dos filas con el mismo
    identificador.
-   `NOT NULL`: obliga a que las columnas indicadas tengan valor.
-   `CHECK (importe > 0)`: PostgreSQL rechazará cualquier importe cero o
    negativo.
-   `DEFAULT NOW()`: registra automáticamente el momento en que se
    insertó la fila en la tabla limpia.

> **Idea importante**
>
> Las reglas de calidad no deberían depender únicamente de que una
> persona recuerde filtrar los datos. Cuando sea posible, conviene
> reforzarlas con restricciones en la propia base de datos.

# 6. Paso 4 --- Ejecutar la carga incremental

Vamos a insertar en `ventas_limpias` las filas que estén pagadas, tengan
un importe positivo y todavía no existan en la tabla de destino.

``` sql
INSERT INTO demo.ventas_limpias
   (venta_id, canal, importe, fecha_venta)
SELECT
   r.venta_id,
   r.canal,
   r.importe,
   r.fecha_venta
FROM demo.ventas_raw AS r
WHERE r.estado = 'Pagada'
 AND r.importe > 0
 AND NOT EXISTS (
    SELECT 1
    FROM demo.ventas_limpias AS l
    WHERE l.venta_id = r.venta_id
 )
ON CONFLICT (venta_id) DO NOTHING;
```

### Entender la consulta

-   `INSERT INTO ... SELECT`: inserta en la tabla destino el resultado
    de una consulta sobre la tabla raw.
-   `WHERE estado = 'Pagada'`: excluye ventas canceladas y pendientes.
-   `AND importe > 0`: excluye importes cero o negativos.
-   `NOT EXISTS`: comprueba que el identificador todavía no está en la
    tabla limpia.
-   `ON CONFLICT DO NOTHING`: evita que un conflicto de clave primaria
    interrumpa la carga.

Comprueba el número de filas:

``` sql
SELECT COUNT(*) AS ventas_limpias
FROM demo.ventas_limpias;
```

> **Resultado esperado**
>
> La tabla `demo.ventas_limpias` debe contener 7.857 filas. Si vuelves a
> ejecutar la carga incremental, no debe insertar ninguna fila adicional
> porque todos esos identificadores ya existen.

### ¿Por qué es incremental?

La consulta no vuelve a copiar todas las ventas: selecciona únicamente
las que aún no aparecen en la tabla destino. La clave primaria y
`NOT EXISTS` ayudan a evitar duplicados. Este patrón es adecuado para un
ejemplo *append-only*, es decir, cuando una venta ya procesada no se
modifica.

> **Limitación del patrón**
>
> Si el sistema de origen puede corregir una venta después de haberla
> cargado, este ejemplo no actualizará esa fila. En un escenario real
> habría que detectar cambios (por ejemplo, mediante `updated_at` o CDC)
> y diseñar una estrategia de UPSERT o sincronización. No confundas una
> carga incremental append-only con una solución completa de CDC.

# 7. Paso 5 --- Crear indicadores analíticos

Una vez depurados los datos, podemos responder preguntas del negocio. En
este caso calcularemos cuántas ventas válidas hay por canal, cuánto se
ha ingresado y cuál es el importe medio de una venta.

``` sql
SELECT
  canal,
  COUNT(*) AS total_ventas,
  ROUND(SUM(importe), 2) AS ingresos,
  ROUND(AVG(importe), 2) AS ticket_medio
FROM demo.ventas_limpias
GROUP BY canal
ORDER BY ingresos DESC;
```

Con el conjunto de datos de esta práctica, los resultados esperados son:

  Canal      Ventas     Ingresos   Ticket medio
  -------- -------- ------------ --------------
  App         2.619   157.184,70          60,02
  Tienda      2.619   157.138,95          60,00
  Web         2.619   157.101,06          59,99

-   `COUNT(*)` cuenta las ventas de cada canal.
-   `SUM(importe)` calcula los ingresos acumulados.
-   `AVG(importe)` calcula el ticket medio.
-   `GROUP BY canal` agrupa las filas para obtener una fila de resultado
    por canal.
-   `ORDER BY ingresos DESC` ordena los canales desde el mayor ingreso
    al menor.

# 8. Paso 6 --- Encapsular el proceso en una función

Hasta ahora hemos ejecutado manualmente la carga incremental. Para
reutilizarla, la guardaremos como una función de PostgreSQL. La función
devolverá el número de filas nuevas que haya insertado.

``` sql
CREATE OR REPLACE FUNCTION demo.procesar_ventas()
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
  v_nuevas INTEGER;
BEGIN
  INSERT INTO demo.ventas_limpias
     (venta_id, canal, importe, fecha_venta)
  SELECT
     r.venta_id,
     r.canal,
     r.importe,
     r.fecha_venta
  FROM demo.ventas_raw AS r
  WHERE r.estado = 'Pagada'
   AND r.importe > 0
   AND NOT EXISTS (
      SELECT 1
      FROM demo.ventas_limpias AS l
      WHERE l.venta_id = r.venta_id
   )
  ON CONFLICT (venta_id) DO NOTHING;

  GET DIAGNOSTICS v_nuevas = ROW_COUNT;
  RETURN v_nuevas;
END;
$$;

SELECT demo.procesar_ventas();
```

### Qué debes observar

-   `CREATE OR REPLACE FUNCTION` crea la función o sustituye su
    definición anterior.
-   `RETURNS INTEGER` indica que devuelve un número entero.
-   `PL/pgSQL` permite declarar variables y ejecutar varias
    instrucciones.
-   `GET DIAGNOSTICS ... ROW_COUNT` obtiene el número de filas afectadas
    por el `INSERT`.
-   `SELECT demo.procesar_ventas()` ejecuta la función.

Si ya has procesado todas las filas existentes, la función devolverá
`0`. Esto es correcto: no hay nuevas ventas que insertar.

# 9. Paso 7 --- Simular una nueva venta

Vamos a simular que el sistema recibe una venta nueva después de la
primera carga. Insertaremos la venta `10001` en raw y llamaremos a la
función para procesarla.

``` sql
INSERT INTO demo.ventas_raw
  (venta_id, canal, estado, importe, fecha_venta)
VALUES
  (10001, 'Web', 'Pagada', 125.50, DATE '2026-01-31')
ON CONFLICT (venta_id) DO NOTHING;

SELECT demo.procesar_ventas();

SELECT venta_id, canal, importe, fecha_venta
FROM demo.ventas_limpias
WHERE venta_id = 10001;
```

> **Resultado esperado**
>
> La función debe devolver `1` y la consulta final debe mostrar la venta
> `10001` en `ventas_limpias`. Si vuelves a ejecutar la función sin
> añadir otra venta, debe devolver `0`.

Esta comprobación demuestra el comportamiento incremental: la función
detecta el nuevo identificador, lo inserta y no vuelve a insertar los
registros anteriores.

# 10. Programar la función con Supabase Cron

Supabase Cron utiliza la extensión PostgreSQL `pg_cron` para programar
tareas recurrentes. Para una demostración en clase podemos ejecutarla
cada minuto. En un sistema real, la frecuencia se decide según el
volumen, la necesidad de actualización y la capacidad de la base de
datos.

## Opción A: desde el Dashboard

1.  Instala Cron desde **Integrations** en el dashboard.

![Captura del Dashboard de Supabase Cron](assets/image1.png)

2.  Abre el apartado **Jobs**.
3.  Crea un nuevo Job con el nombre `demo-procesar-ventas`.
4.  Configura la frecuencia cada minuto (expresión cron: `* * * * *`).
5.  Selecciona una instrucción SQL o una función de base de datos y
    configura la ejecución de `SELECT demo.procesar_ventas();`.
6.  Guarda el Job y consulta el historial de ejecuciones después de que
    pase el siguiente minuto.

## Opción B: mediante SQL

``` sql
SELECT cron.schedule(
   'demo-procesar-ventas',
   '* * * * *',
   $$ SELECT demo.procesar_ventas(); $$
);

-- Consultar las últimas ejecuciones:
SELECT
   jobid,
   status,
   start_time,
   end_time,
   return_message
FROM cron.job_run_details
ORDER BY start_time DESC
LIMIT 10;
```

La expresión `* * * * *` significa que el trabajo se ejecuta cada
minuto. La consulta de historial permite comprobar el estado y el
mensaje devuelto por las ejecuciones.

> **Si Cron no está disponible**
>
> Comprueba que el módulo `pg_cron` está habilitado en el proyecto y que
> estás utilizando el Dashboard del proyecto correcto. La opción de
> crear Jobs desde la interfaz es la alternativa más sencilla para el
> laboratorio.

### Eliminar el Job al terminar

``` sql
SELECT cron.unschedule(jobid)
FROM cron.job
WHERE jobname = 'demo-procesar-ventas';
```

# 11. Entregables de la práctica

Para documentar y demostrar la realización de la práctica, entrega las
siguientes capturas de pantalla:

1.  **Consultas SQL ejecutadas:** capturas de las consultas SQL
    realizadas en Supabase SQL Editor. Deben permitir identificar la
    consulta ejecutada y visualizar el resultado obtenido. Incluye las
    comprobaciones y consultas principales de los distintos pasos del
    laboratorio.
2.  **Job de Supabase Cron:** una captura del Job `demo-procesar-ventas`
    creado en Supabase, donde se pueda comprobar su configuración y que
    está funcionando. Debe mostrarse, siempre que sea posible, el
    historial de ejecuciones con ejecuciones satisfactorias.

