# Práctica 11 - Clase 16: SQL, proyectos habituales

Ejemplos resueltos de la clase 16 en SQL Server (SSMS). Scripts en [scripts/](scripts/), capturas en [img/](img/).

| Script | Base de datos | Contenido |
| --- | --- | --- |
| [01_normalizacion_3nf.sql](scripts/01_normalizacion_3nf.sql) | `NormalizacionVentas` | De 0NF a 3NF |
| [02_kimball_datamart_ventas.sql](scripts/02_kimball_datamart_ventas.sql) | `KimballTienda` | Data Mart en estrella: `DimProducto`, `DimFecha`, `FactVentas` |
| [03_data_vault.sql](scripts/03_data_vault.sql) | `PracticaDataVault` | Hubs, Satellites, Link, Business Vault y Data Mart, más el ejercicio 11 |

Ejecuta cada script de arriba abajo en SSMS. Crean su propia base de datos.

## 1. Normalización

| Captura | Resultado |
| --- | --- |
| ![0NF](img/01_normalizacion_0nf.png) | 0NF: listas de texto en una celda |
| ![1NF](img/02_normalizacion_1nf.png) | 1NF: una fila por producto de cada pedido |
| ![2NF](img/03_normalizacion_2nf_tablas.png) | 2NF: pedidos, productos y detalle |
| ![JOIN 2NF](img/04_normalizacion_2nf_join.png) | `JOIN` sobre 2NF |
| ![3NF](img/05_normalizacion_3nf_tablas.png) | 3NF: clientes, productos, pedidos y detalle |
| ![Consulta 3NF](img/06_normalizacion_3nf_consulta.png) | Consulta sobre 3NF |
| ![Antes de 3NF](img/07_normalizacion_antes_3nf_update.png) | Antes de 3NF: el cambio de ciudad afecta a 2 filas |
| ![Después de 3NF](img/08_normalizacion_despues_3nf_update.png) | Después de 3NF: afecta a 1 fila |

## 2. Kimball

| Captura | Resultado |
| --- | --- |
| ![Stage](img/09_kimball_stage.png) | `Stage_Ventas`: 4 ventas |
| ![DimProducto](img/10_kimball_dimproducto.png) | `DimProducto` |
| ![DimFecha](img/11_kimball_dimfecha.png) | `DimFecha` |
| ![FactVentas](img/12_kimball_factventas.png) | `FactVentas` tras el ETL |
| ![Data Mart](img/13_kimball_consulta_datamart.png) | Ventas por producto: Monitor 300, Teclado 75, Ratón 45 |

## 3. Data Vault

| Captura | Resultado |
| --- | --- |
| ![Raw Vault](img/14_datavault_raw_vault.png) | Stage, Hubs, Satellites y Link |
| ![Histórico](img/15_datavault_historico_ana.png) | Histórico de Ana: dos versiones del nombre |
| ![BV](img/16_datavault_bv_clienteactual.png) | `BV_ClienteActual` |
| ![Mart](img/17_datavault_vista_mart_ventas.png) | `Vista_Mart_Ventas` con las 3 ventas iniciales |
| ![Unidades](img/18_datavault_unidades_por_producto.png) | Unidades por producto |
| ![Recuentos](img/19_datavault_recuentos.png) | Recuento de filas por tabla |
| ![Ejercicio 11](img/20_datavault_carga_incremental_venta4.png) | Ejercicio 11: la venta 4 cargada de forma incremental |

### Ejercicio 11: carga incremental

Solución al final de `03_data_vault.sql`. Cada `INSERT` comprueba antes que la fila no exista (Hubs, versiones nuevas en Satellites, Link y `Sat_Venta`), así que puede repetirse sin duplicados ni errores de clave primaria.
