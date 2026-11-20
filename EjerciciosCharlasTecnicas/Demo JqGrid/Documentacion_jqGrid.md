# Práctica jqGrid: consolidar clientes

Objetivo: unir en una tabla jqGrid los clientes de 4 fuentes (JSON plano, XML, JSON anidado, XML con atributos) y exportarlos a JSON, XML y CSV.

## 1. CRM (JSON plano)
Botón **1 · Importar JSON** con `clientes.json`. Usa `jsonstring` + `jsonReader`. → **6 clientes**.

![Paso 1](img/01-crm.png)

## 2. ERP (XML)
Botón **4 · Importar XML** con `clientes.xml`. Solo cambia a `xmlstring` + `xmlReader`. → **10 clientes**.

![Paso 2](img/02-erp.png)

## 3. Tienda online (JSON anidado)
Botón **1 · Importar JSON** con `clientes_anidado.json`. Se usa `jsonmap` (p. ej. `cliente.nombre`) para aplanar. → **14 clientes**.

![Paso 3](img/03-tienda.png)

## 4. Partner (XML con atributos)
Botón **4 · Importar XML** con `clientes_atributos.xml`. Se usa `xmlmap` con `getAttribute`. → **18 clientes**.

![Paso 4](img/04-partner.png)

## 5. Ordenar y filtrar
Orden por Pedidos (los inactivos quedan arriba) y filtro Ciudad contiene "Mad" → 5 clientes.

![Ordenar](img/05a-ordenar.png)
![Filtro](img/05b-filtro.png)

## 6. Alta de cliente
Botón **2 · Añadir entrada**: alta de Marina (ID 35). → **19 clientes**.

![Paso 6](img/06-alta.png)

> Marina quedó sin apellido, con 0 pedidos, 0 € y sin corregir el email.

## 7. Baja de inactivos
Eliminados Pedro Ruiz (ID 4) y Sara León (ID 13) con **5 · Eliminar entrada**. → **17 clientes**.

![Paso 7](img/07-baja.png)

## 8. Análisis
Agrupado por ciudad, con fila de totales y total > 2000 resaltado. Total: 17 clientes, **194 pedidos, 35.175,20 €**.

![Paso 8](img/08-analisis.png)

> La guía espera 200 pedidos y 36.425,20 €; la diferencia es lo que falta de Marina.

## 9. Entrega
Descargados `clientes_guardado.json`, `clientes_guardado.xml` y `clientes.csv` (17 clientes cada uno, en `output/`).

![Descargas](img/09a-descargas.png)
![XML](img/09b-xml.png)
![CSV](img/09c-csv.png)
