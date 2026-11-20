# Práctica guiada de jqGrid

Caso práctico: consolidar los clientes de una empresa con JSON y XML.

## 1. La empresa y su problema

**Distribuciones Ibérica Norte** es una empresa ficticia que distribuye productos a comercios de seis ciudades: Madrid, Sevilla, Valencia, Bilbao, Zaragoza y Málaga. Tras varios años de crecimiento, los datos de sus clientes están repartidos en cuatro sistemas que no comparten formato:

| Sistema | Qué guarda | Formato | Archivo de la práctica |
|---|---|---|---|
| CRM comercial | Ficha del cliente, pedidos y facturación del año | JSON plano | `clientes.json` (6 clientes) |
| ERP de facturación | Clientes con facturación electrónica | XML con una etiqueta por campo | `clientes.xml` (4 clientes) |
| Tienda online | Clientes que compran por la web | JSON anidado | `clientes_anidado.json` (4 clientes) |
| Partner logístico | Clientes atendidos por un socio de reparto | XML con atributos | `clientes_atributos.xml` (4 clientes) |

Cada mes, la analista de datos reconcilia estas fuentes a mano en una hoja de cálculo. La dirección comercial quiere dejar de hacerlo.

## 2. Lo que pide la dirección

Tú eres el analista de datos. La directora comercial te pide esto para decidir en qué ciudades concentrar las ventas del próximo trimestre:

- Una **tabla única** con los clientes de las cuatro fuentes, sin duplicados, con sus pedidos y su facturación del año.
- Revisar los datos: **ordenar, filtrar y buscar** para detectar clientes de interés.
- Dar de **alta** a un cliente nuevo y de **baja** a los clientes inactivos (3 pedidos o menos).
- Una vista **agrupada por ciudad** con subtotales y total general, con los clientes de **más de 2.000 €** resaltados y el **ticket medio** (facturación entre pedidos).
- Tres **ficheros de entrega**: JSON para la API interna, XML para contabilidad y CSV para finanzas.

## 3. Material

| Archivo | Para qué sirve |
|---|---|
| `practica_jqgrid.html` | La tabla jqGrid, vacía al abrirla, con botones y parámetros. Se abre con doble clic en el navegador (Chrome, Edge o Firefox). Necesita internet. |
| `clientes.json`, `clientes.xml`, `clientes_anidado.json`, `clientes_atributos.xml` | Los datos de las cuatro fuentes. |

**Cómo se usa la página.** A la izquierda está la lista **Pasos del caso**, que se marca sola al completar cada paso, y el panel **Funciones avanzadas**. Sobre la tabla hay una línea de mensajes que explica qué ha pasado y los botones numerados. Debajo, el código jqGrid que se está usando. Las importaciones se fusionan por ID: si un cliente ya está, se sustituye, no se duplica.

**Capturas.** Tras cada paso se muestra una captura de referencia, guardada en la carpeta `capturas/`. Haz tu propia captura y comprueba que coincide con lo que se indica en *Debes ver*.

---

## 4. Guía de pasos

### Antes de empezar

**Qué hacer**

1. Abre `practica_jqgrid.html`. La tabla aparece vacía.
2. En *Parámetros de la tabla* pon el título **Clientes consolidados**, 10 filas por página y activa `rownumbers`, `multiselect` y `altRows`.
3. Cambia el color de cabecera al azul corporativo que prefieras y sube la letra a 15 px.

**Debes ver:** una tabla vacía con el texto "Tabla vacía: importa un archivo", tu título y los colores elegidos. El cuadro de código inferior refleja cada parámetro.

**Conceptos:** `caption`, `width`, `height`, `rowNum`, `rowList`, `rownumbers`, `multiselect`, `altRows`, `pager`, `viewrecords`, `emptyrecords`, estilos CSS de cabecera, filas y letra.

*Captura: tabla vacía con tus parámetros.*

![antes de empezar](capturas/00-inicio.png)

### Paso 1. Importar el CRM (JSON plano)

**Qué hacer**

1. Pulsa **1 · Importar JSON** y elige `clientes.json`.
2. Abre el archivo en un editor y localiza `page`, `total`, `records` y `rows`. Compáralos con el `jsonReader` del código.

**Debes ver:** 6 clientes (ID 1 a 6). El mensaje cita `datatype` jsonstring + `jsonReader`.

**Conceptos:** `datatype: jsonstring`, `datastr`, `jsonReader {root, page, total, records, repeatitems:false}`, `setGridParam` + `reloadGrid`, `loadonce` (los datos pasan a local y el navegador pagina y ordena), `colModel`, `key:true`. Datos: ingesta de una fuente plana, contrato de API.

*Captura: tabla con los 6 clientes del CRM.*

![paso 1](capturas/01-crm.png)

### Paso 2. Importar la facturación (XML)

**Qué hacer**

1. Pulsa **4 · Importar XML** y elige `clientes.xml`.
2. Compara el `xmlReader` con el `jsonReader`: ¿qué cambia?

**Debes ver:** 10 clientes: los 6 anteriores se conservan y se suman 4 (ID 11 a 14). El mensaje cita xmlstring + `xmlReader`.

**Conceptos:** `datatype: xmlstring`, `xmlReader {root, row, page:"rows>page", total, records, repeatitems:false}`. Mismo grid, solo cambian `datatype` y el lector. Datos: fuentes heterogéneas, fusión por clave, idempotencia.

*Captura: tabla con 10 clientes.*

![paso 2](capturas/02-erp.png)

### Paso 3. Importar la tienda online (JSON anidado)

**Qué problema resuelve este paso.** Hasta ahora, cada cliente del JSON era una fila "plana": todos sus datos estaban al mismo nivel y la clave de cada dato coincidía con el nombre de la columna de la tabla (`"nombre"`, `"ciudad"`...). La tienda online exporta el mismo cliente de otra forma: agrupa los datos en objetos dentro de otros objetos (esto es lo que se llama **JSON anidado**).

Compara el mismo tipo de cliente en las dos formas:

| JSON plano (CRM, paso 1) | JSON anidado (tienda online, este paso) |
|---|---|
| `{ "id": 1,`<br>`"nombre": "Ana Torres",`<br>`"email": "ana.torres@mail.com",`<br>`"ciudad": "Madrid",`<br>`"pedidos": 12,`<br>`"total": 1840.5 }` | `{ "id": 21,`<br>`"cliente": { "nombre": "Nuria Campos", "email": "nuria.campos@mail.com" },`<br>`"direccion": { "ciudad": "Madrid" },`<br>`"resumen": { "pedidos": 8, "total": 2210.0 } }` |

Con el JSON anidado, jqGrid no encuentra la clave `"nombre"` en el primer nivel (está dentro de `"cliente"`), así que la columna saldría vacía. La solución es decirle a cada columna **por qué camino llegar** a su dato. Eso es lo que hace la propiedad `jsonmap`: es una ruta separada por puntos.

| Columna de la tabla | Ruta `jsonmap` | Dato que recoge de Nuria Campos |
|---|---|---|
| ID | (ninguna, está en el primer nivel) | 21 |
| Nombre | `cliente.nombre` | Nuria Campos |
| Email | `cliente.email` | nuria.campos@mail.com |
| Ciudad | `direccion.ciudad` | Madrid |
| Pedidos | `resumen.pedidos` | 8 |
| Total (€) | `resumen.total` | 2210 |

**Qué hacer**

1. Abre `clientes_anidado.json` con el Bloc de notas o con un editor de código. Fíjate en que cada cliente tiene tres bloques (`cliente`, `direccion`, `resumen`) y que el `id` está fuera de ellos.
2. Localiza a **Nuria Campos** (ID 21) y comprueba en qué bloque está cada uno de sus datos, comparándolo con la tabla de rutas de arriba.
3. Vuelve a la página y pulsa **1 · Importar JSON** (es el mismo botón que en el paso 1).
4. En la ventana del sistema, elige `clientes_anidado.json` y confirma.
5. Lee la línea de mensajes sobre la tabla: dice que se ha detectado un formato anidado y que se usa `jsonmap`. No tienes que elegir nada: la página mira si el primer cliente tiene el bloque `cliente` y, si es así, aplica las rutas de la tabla anterior antes de leer el archivo.
6. Mira la tabla: deben aparecer 4 clientes nuevos (ID 21 a 24) con **todas** sus columnas rellenas, igual que los demás.

**Debes ver:** 14 clientes en total. Los 10 anteriores siguen ahí y se han sumado Nuria Campos (Madrid, 8 pedidos, 2.210 €), Hugo Navarro, Alba Prieto y Diego Santos. Si alguna columna de los nuevos saliera vacía, el mapeo no se habría aplicado.

**Qué has aprendido.** Aunque el origen tenga una estructura distinta, la tabla final tiene siempre las mismas columnas: la diferencia se resuelve al **leer** los datos, no al mostrarlos. En ingeniería de datos esto se llama aplanar o normalizar el esquema.

**Conceptos:** `jsonmap` por columna (ruta con puntos, p. ej. `cliente.nombre`), `getColProp` (cambia el mapeo de una columna en caliente), `repeatitems:false` (cada dato se busca por su nombre, no por su posición). Datos: normalización de un esquema anidado a las mismas columnas, mapeo origen-destino.

*Captura: tabla con 14 clientes.*

![paso 3](capturas/03-tienda.png)

### Paso 4. Importar el partner logístico (XML con atributos)

**Qué problema resuelve este paso.** En el paso 2 el XML de facturación guardaba cada dato en **su propia etiqueta**: `<nombre>Elena Soto</nombre>`. El partner logístico escribe el mismo tipo de información de otra forma: cada cliente es **una sola etiqueta** `<row>` y los datos van dentro de ella como **atributos** (`nombre="..."`). Ocupa menos, pero jqGrid no lo lee igual.

Compara las dos formas de escribir un cliente en XML:

| XML con etiquetas (ERP, paso 2) | XML con atributos (partner, este paso) |
|---|---|
| `<row>`<br>`  <id>11</id>`<br>`  <nombre>Elena Soto</nombre>`<br>`  <email>elena.soto@mail.com</email>`<br>`  <ciudad>Málaga</ciudad>`<br>`  <pedidos>7</pedidos>`<br>`  <total>865.4</total>`<br>`</row>` | `<row id="31" nombre="Inés Molina"`<br>`     email="ines.molina@mail.com"`<br>`     ciudad="Zaragoza" pedidos="10"`<br>`     total="1890.0"/>` |

Con etiquetas, el `xmlReader` encuentra cada dato buscando una etiqueta con el nombre de la columna. Con atributos no hay etiquetas hijas que buscar: los datos están en la propia etiqueta `<row>`. La propiedad `xmlmap` permite indicar, para cada columna, una **función** que sabe sacar el dato: aquí, `row.getAttribute("nombre")` lee el atributo `nombre` de la fila.

| Columna de la tabla | Qué hace el `xmlmap` | Dato que recoge de Inés Molina |
|---|---|---|
| ID | `row.getAttribute("id")` | 31 |
| Nombre | `row.getAttribute("nombre")` | Inés Molina |
| Email | `row.getAttribute("email")` | ines.molina@mail.com |
| Ciudad | `row.getAttribute("ciudad")` | Zaragoza |
| Pedidos | `row.getAttribute("pedidos")` | 10 |
| Total (€) | `row.getAttribute("total")` | 1890 |

**Qué hacer**

1. Abre `clientes_atributos.xml` con el Bloc de notas o con un editor de código. Comprueba que hay 4 líneas `<row ... />`, una por cliente, y que no hay etiquetas `<nombre>` ni `<ciudad>`: todo está dentro de cada `<row>`.
2. Localiza a **Inés Molina** (ID 31) y relaciona cada atributo con una columna de la tabla anterior.
3. Vuelve a la página y pulsa **4 · Importar XML** (el mismo botón que en el paso 2).
4. En la ventana del sistema, elige `clientes_atributos.xml` y confirma.
5. Lee la línea de mensajes sobre la tabla: dice que se ha detectado un formato con atributos y que se usa `xmlmap` con `getAttribute`. Tampoco aquí tienes que elegir nada: la página comprueba si el primer `<row>` tiene el atributo `nombre`.
6. Mira la tabla: deben aparecer 4 clientes nuevos (ID 31 a 34) con todas sus columnas rellenas.
7. Mira el pie de la tabla: debe indicar 18 registros. Con ello ya tienes las cuatro fuentes en una sola tabla.

**Debes ver:** 18 clientes en total (los 14 anteriores más Inés Molina, Tomás Vidal, Clara Rey y Óscar Gil), **199 pedidos** y **35.420,45 €** de facturación entre todos. Si no cuadran estas cifras, alguna fuente no se ha importado bien: repasa los pasos anteriores.

**Qué has aprendido.** Un mismo XML puede guardar los datos en etiquetas o en atributos, y jqGrid se adapta a ambos con `xmlReader` (etiquetas) o con `xmlmap` (atributos). Con este paso las cuatro fuentes (JSON plano, XML con etiquetas, JSON anidado y XML con atributos) convergen en un **único esquema**: id, nombre, email, ciudad, pedidos y total.

**Conceptos:** `xmlmap` como función (`row.getAttribute("nombre")`), diferencia entre datos en etiquetas y en atributos, `xmlReader` (dónde está cada fila). Datos: las cuatro fuentes convergen en un esquema único; esto es la fase de transformación de un pipeline, hecha en la lectura.

*Captura: tabla con los 18 clientes.*

![paso 4](capturas/04-partner.png)

### Paso 5. Revisar los datos: ordenar, filtrar y buscar

**Qué hacer**

1. Haz clic en la cabecera **Total** y después en **Pedidos** para ordenar.
2. Activa `filterToolbar` y **Filtros con operadores**. Filtra Ciudad que contiene "Mad".
3. Pulsa la lupa del pie (búsqueda avanzada) y busca Ciudad igual a Madrid **Y** Total mayor que 2000.
4. Ordena por Pedidos de menor a mayor y localiza los clientes con 3 pedidos o menos.

**Debes ver:** el filtro por "Mad" devuelve 5 clientes. La búsqueda avanzada devuelve 3 (Nuria, Hugo y Óscar). Los clientes con 3 pedidos o menos son Pedro Ruiz (ID 4) y Sara León (ID 13).

**Conceptos:** `sortname`, `sorttype` (orden local con `loadonce`; con servidor serían `sidx` y `sord`), `filterToolbar`, `searchOperators`, `multipleSearch`. Datos: control de calidad y exploración.

*Captura: tabla filtrada o con la búsqueda avanzada.*

![paso 5](capturas/05-revision.png)

### Paso 6. Alta de un cliente nuevo

**Qué hacer**

1. Pulsa **2 · Añadir entrada**. El formulario propone el ID 35.
2. Antes de enviar, prueba los errores: nombre vacío, email sin arroba y letras en Pedidos.
3. Rellena Marina Quesada, `marina.quesada@mail.com`, Madrid, 6 pedidos y 1250 de total, y envía.
4. Activa **Edición en línea**, selecciona a Marina, pulsa el lápiz del pie, cambia el email a `marina.q@mail.com` y guarda.

**Debes ver:** 19 clientes. Marina aparece con su ID 35 y el email corregido.

**Conceptos:** `navGrid {add, edit, del, search}`, `editGridRow`, `editurl:"clientArray"`, `edittype:"select"`, `editrules {required, integer, email, number}`, `afterSubmit`, `inlineNav`. Datos: validación en el origen, clave primaria; en un sistema real se enviaría `oper=add` u `oper=edit` a una API.

*Captura: Marina Quesada en la tabla.*

![paso 6](capturas/06-alta.png)

### Paso 7. Baja de clientes inactivos

**Qué hacer**

1. Ordena por Pedidos de menor a mayor.
2. Marca con las casillas a **Pedro Ruiz (ID 4)** y **Sara León (ID 13)**.
3. Pulsa **5 · Eliminar entrada** (también sirve la papelera del pie, que pide confirmación).

**Debes ver:** 17 clientes. Ya no aparecen los IDs 4 y 13.

**Conceptos:** `multiselect`, `selarrrow`, `delRowData`, `navGrid del`, `reloadGrid`. Datos: depuración por regla de negocio. En producción se suele marcar como inactivo en lugar de borrar.

*Captura: tabla con 17 clientes.*

![paso 7](capturas/07-baja.png)

### Paso 8. Preparar el análisis para la dirección

**Qué hacer**

1. Activa **Agrupar por ciudad**, **Fila de totales** y **Resaltar total mayor que** (2000). Activa también **Barras en Pedidos**.
2. Localiza la columna **Ticket medio**: no existe en ningún archivo, se calcula en el navegador.
3. En *Columnas visibles*, oculta Email y vuelve a mostrarlo.
4. Desactiva la agrupación y activa el **Subgrid de pedidos**: abre al cliente que más factura para ver su detalle.

**Debes ver:** cada ciudad con su cabecera, número de clientes y subtotales. El pie dice TOTAL (17 clientes) con 200 pedidos y 36425.20 €. Hay 8 clientes resaltados en amarillo. Madrid: 6 clientes y 14.846,90 €.

**Conceptos:** `grouping`, `groupingView`, `groupSummary`, `summaryType`, `footerrow`, `footerData`, `cellattr` (resaltado y barras), `formatter` personalizado (ticket medio), `hideCol` / `showCol`, `subGrid`, `subGridRowExpanded`, `getLocalRow`. Datos: agregación, métrica derivada, regla visual de negocio, capa de consumo.

*Captura: vista agrupada con totales y resaltado.*

![paso 8](capturas/08-analisis.png)

### Paso 9. Entregar los ficheros

**Qué hacer**

1. Pulsa **Guardar JSON**, **Guardar XML** y **Exportar CSV**.
2. Abre los tres archivos descargados y comprueba que tienen 17 clientes y que Marina aparece con su email corregido.
3. Pulsa *Vaciar tabla* (la lista de pasos se reinicia, es normal) e importa `clientes_guardado.json`: debes recuperar los mismos 17 clientes.

**Debes ver:** tres archivos: `clientes_guardado.json`, `clientes_guardado.xml` y `clientes.csv`, con 17 filas cada uno.

**Conceptos:** `getGridParam("data")`, serialización a JSON, XML y CSV, `jsonstring` para releer lo guardado. Datos: tres consumidores con tres formatos de salida; la salida de un sistema vuelve a ser entrada de otro.

*Captura: los tres archivos descargados.*

![paso 9](capturas/09-entrega.png)

---

## 5. Preguntas sobre la práctica

Responde con tus palabras, en una o dos frases.

1. ¿Qué dos cosas cambian en la configuración de jqGrid cuando se lee un XML en lugar de un JSON?

   Respuesta:

2. Tras importar los cuatro archivos, ¿cuántos clientes hay en la tabla y cuánto suman en facturación?

   Respuesta:

3. ¿Para qué sirven `jsonmap` y `xmlmap`? Pon un ejemplo de esta práctica.

   Respuesta:

4. Al final del caso, ¿qué ciudad factura más y cuánto? ¿Cuántos clientes superan los 2.000 €?

   Respuesta:

5. Si recargas la página sin guardar, ¿qué les pasa a tus cambios? ¿Qué has hecho en la práctica para conservarlos?

   Respuesta:

---

## 6. Detalles de entrega

Al terminar, sube **todo junto** en una sola carpeta comprimida. Debe contener:

1. **Este documento en Markdown** (`Practica_Guiada_jqGrid.md`), con **tus propias capturas** de cada paso. Sustituye las imágenes de referencia por las tuyas, o añade las tuyas debajo.
2. **Las respuestas a las 5 preguntas**, escritas en el propio documento, en la línea "Respuesta:" de cada una (apartado 5).
3. **Los tres ficheros finales de la práctica**, tal como los descarga la página en el paso 9:
   - `clientes_guardado.json`
   - `clientes_guardado.xml`
   - `clientes.csv`


