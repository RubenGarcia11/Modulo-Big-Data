# Entrega – Pipeline ELT en Supabase

Pipeline ELT con ventas de tres canales (Web, App, Tienda): tabla raw → validación → tabla limpia → indicadores → función programada con Supabase Cron.

Manual: [Manual_practico_Supabase_Pipeline_ELT.md](Manual_practico_Supabase_Pipeline_ELT.md)

## 1. Preparación del entorno

Creación de la organización y del proyecto en Supabase (la primera contraseña fue rechazada por ser demasiado común).

![Crear organización](img/01_crear_organizacion.png)
![Contraseña débil rechazada](img/02_crear_proyecto_password_debil.png)
![Contraseña fuerte aceptada](img/03_crear_proyecto_password_fuerte.png)

## 2. Paso 1 – Zona raw y datos de prueba

Esquema `demo`, tabla `demo.ventas_raw` y 10.000 filas generadas con `generate_series`.

![Crear raw y generar datos](img/04_paso1_crear_raw_y_datos.png)

**Comprobación 1:** `total_registros = 10000` ✔

![Comprobación 1](img/05_comprobacion1_total_registros.png)

## 3. Paso 2 – Validación

8.000 ventas pagadas, 143 con importe ≤ 0 y 7.857 candidatas limpias ✔

![Validación de datos](img/06_paso2_validacion_datos.png)

## 4. Paso 3 – Tabla de destino

`demo.ventas_limpias` con clave primaria y `CHECK (importe > 0)`.

![Crear ventas_limpias](img/07_paso3_crear_ventas_limpias.png)

## 5. Paso 4 – Carga incremental

Solo se insertan ventas pagadas, con importe positivo y no cargadas antes.

![Carga incremental](img/08_paso4_carga_incremental.png)

**Resultado:** 7.857 filas en `ventas_limpias` ✔

![Comprobación de la carga](img/09_paso4_comprobacion_ventas_limpias.png)

## 6. Paso 5 – Indicadores por canal

Cada canal tiene 2.619 ventas; App lidera en ingresos (157.184,70) ✔

![Indicadores por canal](img/10_paso5_indicadores_por_canal.png)

## 7. Paso 6 – Función `demo.procesar_ventas()`

Encapsula la carga incremental y devuelve el número de filas nuevas. Devuelve `0` porque todo estaba ya procesado ✔

![Función procesar_ventas](img/11_paso6_funcion_procesar_ventas.png)

## 8. Paso 7 – Nueva venta

Se inserta la venta `10001` en raw y la función la lleva a `ventas_limpias` ✔

![Nueva venta 10001](img/12_paso7_nueva_venta_10001.png)

## 9. Programación con Supabase Cron

Cron instalado desde **Integrations**, y job `demo-procesar-ventas` con `* * * * *` (cada minuto) que ejecuta `SELECT demo.procesar_ventas();`.

![Cron instalado](img/13_cron_instalado.png)
![Crear cron job](img/14_cron_crear_job.png)
![Job con SQL snippet](img/15_cron_job_sql_snippet.png)
