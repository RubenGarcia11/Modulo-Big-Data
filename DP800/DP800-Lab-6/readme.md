# Laboratorio: Optimizar el rendimiento de consultas

## Introducción
Este documento detalla el procedimiento realizado durante el laboratorio para investigar consultas lentas en Azure SQL Database. A través de planes de ejecución, vistas de administración dinámica (DMV) y Query Store, se identifica un índice faltante, se simula y corrige una regresión de plan causada por *parameter sniffing*, se aplica una sugerencia de Query Store y se diagnostica un escenario de bloqueo entre dos escritores.

El ejercicio se plantea desde el rol de administrador de base de datos de Adventure Works, donde el equipo de atención al cliente reporta que las consultas de pedidos son más lentas tras un despliegue reciente.

> Las consultas se han ejecutado desde Visual Studio Code con la extensión MSSQL (conexión `Lab06`), en lugar de SSMS. Por ello, las vistas gráficas de Query Store se sustituyen por consultas T-SQL equivalentes.

## Configuración del Entorno

En esta primera fase se provisiona la base de datos AdventureWorksLT sobre un nuevo servidor de Azure SQL.

### Creación del Servidor
Se crea un nuevo servidor lógico en la región Sweden Central, utilizando autenticación SQL con un usuario administrador.
![01-CREATE-SERVER](img/01-CREATE-SERVER.png)

### Creación de la Base de Datos
Se configura la base de datos `AdventureWorksLT` asociada al servidor, con entorno de desarrollo y nivel de cómputo Hyperscale Serverless.
![02-CREATE-DATABASE](img/02-CREATE-DATABASE.png)

### Configuración de Redes
Se selecciona el punto de conexión público y se habilitan el acceso de servicios de Azure y la IP del cliente actual en el firewall.
![03-CONFIGURE-NETWORKING](img/03-CONFIGURE-NETWORKING.png)

### Datos de Ejemplo
En la pestaña de configuración adicional se indica que la base de datos se cree a partir de los datos de ejemplo (Sample), que generan AdventureWorksLT.
![04-SAMPLE-DATA](img/04-SAMPLE-DATA.png)

### Revisión y Creación
Se revisa el resumen de la configuración y se lanza el despliegue de los recursos.
![05-REVIEW-CREATE](img/05-REVIEW-CREATE.png)

## Preparación de Datos

Las tablas de AdventureWorksLT son pequeñas, por lo que se crea una tabla más grande para obtener planes de ejecución y estadísticas significativos.

### Creación de la Tabla OrderHistory
Se crea la tabla `dbo.OrderHistory` y se puebla con 80.000 filas combinando clientes y productos reales de la base de datos de ejemplo.
![06-CREATE-TABLE](img/06-CREATE-TABLE.png)

### Verificación de Filas
Se comprueba con un `COUNT(*)` que la tabla contiene las 80.000 filas esperadas.
![07-VERIFY-ROWS](img/07-VERIFY-ROWS.png)

## Query Store

Query Store captura el texto de las consultas, sus planes y estadísticas de ejecución dentro de la propia base de datos.

### Activación de Query Store
Se activa Query Store en modo lectura/escritura con captura automática y captura de estadísticas de espera, y se limpian los datos previos.
![08-ENABLE-QUERY-STORE](img/08-ENABLE-QUERY-STORE.png)

### Verificación del Estado
Se consulta `sys.database_query_store_options` y se confirma que el estado actual y el deseado son `READ_WRITE`.
![09-VERIFY-QUERY-STORE](img/09-VERIFY-QUERY-STORE.png)

## Análisis de Planes de Ejecución e Índice Faltante

Se analiza una consulta lenta del equipo de atención al cliente, se interpreta su plan y se corrige con un índice cubriente.

### Activación del Plan Real
Mediante la paleta de comandos se habilita la captura del plan de ejecución real (Enable Actual Plan) del editor.
![10-ENABLE-ACTUAL-PLAN](img/10-ENABLE-ACTUAL-PLAN.png)

### Plan con Escaneo de Índice Clustered
Al ejecutar la consulta de pedidos recientes de un cliente, el plan muestra un *Clustered Index Scan* sobre `OrderHistory` y una sugerencia de índice faltante con una mejora estimada superior al 95 %.
![11-PLAN-INDEX-SCAN](img/11-PLAN-INDEX-SCAN.png)

### Detalles del Índice Faltante
Se abre el script generado a partir de la sugerencia, que propone como clave `CustomerID` y `OrderDate`, e incluye el resto de columnas de la consulta.
![12-MISSING-INDEX-DETAILS](img/12-MISSING-INDEX-DETAILS.png)

### Creación del Índice Cubriente
Se crea el índice no clustered sobre `CustomerID` y `OrderDate`, incluyendo las columnas necesarias para evitar búsquedas de clave.
![13-CREATE-COVERING-INDEX](img/13-CREATE-COVERING-INDEX.png)

### Plan con Búsqueda de Índice
Tras repetir la consulta, el plan sustituye el escaneo por un *Index Seek* sobre el nuevo índice, reduciendo el coste relativo de la operación.
![14-PLAN-INDEX-SEEK](img/14-PLAN-INDEX-SEEK.png)

### Lecturas Lógicas
En la pestaña de mensajes, con `SET STATISTICS IO ON`, se observa que las lecturas lógicas sobre `OrderHistory` caen a tan solo 3 páginas.
![15-LOGICAL-READS](img/15-LOGICAL-READS.png)

## Uso de DMV para Encontrar las Consultas más Costosas

Mientras que un plan de ejecución analiza una sola consulta, las DMV ofrecen una visión global de la carga de trabajo.

### Top 5 por Tiempo Medio de CPU
Se consulta `sys.dm_exec_query_stats` para obtener las cinco consultas con mayor tiempo medio de CPU, junto con su número de ejecuciones y lecturas lógicas medias.
![16-DMV-TOP-CPU](img/16-DMV-TOP-CPU.png)

### Informe de Pedidos Pendientes
Se ejecuta cinco veces el informe del almacén, que filtra por `Status` y `OrderDate`, para que el optimizador acumule estadísticas de índices faltantes.
![17-REPORT-PENDING](img/17-REPORT-PENDING.png)

### DMV de Índices Faltantes
Se consultan las DMV de índices faltantes. El resultado recomienda un índice con `Status` como columna de igualdad y `OrderDate` como columna de desigualdad, ordenado por la medida de mejora.
![18-DMV-MISSING-INDEX](img/18-DMV-MISSING-INDEX.png)

## Regresión de Plan con Query Store

El *parameter sniffing* provoca que un plan compilado para un valor de parámetro se reutilice para otros valores donde no es óptimo.

### Preparación de Query Store
Se limpia Query Store y se configura la captura en modo `ALL` para registrar todas las ejecuciones del procedimiento.
![19-QUERY-STORE-CAPTURE-ALL](img/19-QUERY-STORE-CAPTURE-ALL.png)

### Eliminación del Índice Cubriente
Se elimina el índice cubriente para sustituirlo por uno no cubriente.
![20-DROP-INDEX](img/20-DROP-INDEX.png)

### Creación del Índice no Cubriente
Se crea de nuevo el índice solo con `CustomerID` y `OrderDate DESC`, sin columnas incluidas. Así, el optimizador debe decidir entre búsqueda con *key lookups* o escaneo completo según el número de filas estimadas.
![21-CREATE-NONCOVERING-INDEX](img/21-CREATE-NONCOVERING-INDEX.png)

### Inserción de Datos Sesgados
Se insertan 50.000 filas para el cliente 1, de modo que este concentra muchos más pedidos que el resto y se crean las condiciones para el *parameter sniffing*.
![22-INSERT-SKEWED-DATA](img/22-INSERT-SKEWED-DATA.png)

### Actualización de Estadísticas
Se actualizan las estadísticas de la tabla para que el optimizador conozca la nueva distribución de los datos.
![23-UPDATE-STATISTICS](img/23-UPDATE-STATISTICS.png)

### Creación del Procedimiento Almacenado
Se crea `dbo.GetCustomerOrders`, que encapsula la consulta de pedidos por cliente. Al ser un procedimiento, su plan queda en caché.
![24-CREATE-PROCEDURE](img/24-CREATE-PROCEDURE.png)

### Compilación del Plan Rápido
Se limpia la caché de procedimientos y se ejecuta el procedimiento con el cliente 29485, que tiene pocas filas. El optimizador compila un plan con *Index Seek*.
![25-EXEC-FAST-PLAN](img/25-EXEC-FAST-PLAN.png)

### Compilación del Plan Lento
Se limpia de nuevo la caché y se ejecuta con el cliente 1, que devuelve más de 50.000 filas. El optimizador compila un plan con escaneo del índice clustered.
![26-EXEC-SLOW-PLAN](img/26-EXEC-SLOW-PLAN.png)

### Provocación de la Regresión
Se vuelve a ejecutar el procedimiento con el cliente 29485. Se reutiliza el plan de escaneo compilado para el cliente 1, lo que supone la regresión de rendimiento.
![27-EXEC-REGRESSION](img/27-EXEC-REGRESSION.png)

### Volcado de Query Store
Se ejecuta `sp_query_store_flush_db` para volcar a disco los datos capturados y poder consultarlos de inmediato.
![28-FLUSH-QUERY-STORE](img/28-FLUSH-QUERY-STORE.png)

### Detección de los Planes en Query Store
Se consultan las vistas de Query Store. La misma consulta (`query_id` 4) presenta dos planes con duraciones muy distintas: el plan 10, de escaneo, con una duración media de más de 1,4 s, y el plan 9, de búsqueda, con unos 860 µs.
![29-QUERY-STORE-PLANS](img/29-QUERY-STORE-PLANS.png)

### Forzado del Plan Rápido
Se fuerza el plan de búsqueda (plan 9) para la consulta 4 con `sp_query_store_force_plan`.
![30-FORCE-PLAN](img/30-FORCE-PLAN.png)

### Verificación del Plan Forzado
Se consulta `sys.query_store_plan` y se comprueba que el plan 9 aparece con `is_forced_plan = 1`.
![31-VERIFY-FORCED-PLAN](img/31-VERIFY-FORCED-PLAN.png)

### Prueba del Plan Forzado con el Cliente 29485
Se ejecuta el procedimiento con el cliente de pocas filas y la consulta devuelve su resultado con el plan forzado.
![32-TEST-FORCED-PLAN-FAST](img/32-TEST-FORCED-PLAN-FAST.png)

### Prueba del Plan Forzado con el Cliente 1
Se ejecuta con el cliente de más de 50.000 filas. El plan forzado se mantiene, aunque con este cliente su rendimiento sea menor, lo que evita la regresión para el resto.
![33-TEST-FORCED-PLAN-SLOW](img/33-TEST-FORCED-PLAN-SLOW.png)

### Restauración del Índice Cubriente
Se elimina el procedimiento y se restaura el índice cubriente original para los siguientes apartados.
![34-RESTORE-COVERING-INDEX](img/34-RESTORE-COVERING-INDEX.png)

## Sugerencias de Query Store (Query Store Hints)

Las sugerencias de Query Store permiten modificar la ejecución de una consulta sin tocar el código de la aplicación.

### Consulta de Agregación Pesada
Se ejecuta una consulta que agrupa por cliente, producto, categoría y estado y aplica varias funciones de ventana con distintas particiones. Su coste elevado hace que el optimizador elija un plan paralelo.
![35-HEAVY-QUERY](img/35-HEAVY-QUERY.png)

### Localización del query_id
Se busca la consulta en Query Store a partir de su texto y se obtiene su `query_id` (17).
![36-FIND-QUERY-ID](img/36-FIND-QUERY-ID.png)

### Aplicación de la Sugerencia MAXDOP 1
Se aplica con `sp_query_store_set_hints` la sugerencia `OPTION (MAXDOP 1)` a la consulta 17 para forzar su ejecución en un solo hilo.
![37-SET-HINT](img/37-SET-HINT.png)

### Eliminación de la Sugerencia
Una vez probado el efecto, se elimina la sugerencia con `sp_query_store_clear_hints`.
![38-CLEAR-HINT](img/38-CLEAR-HINT.png)

## Identificación y Resolución de Bloqueos

En Azure SQL Database, RCSI está activado por defecto, de modo que las lecturas no bloquean a las escrituras. Sin embargo, dos escrituras sobre la misma fila sí se bloquean entre sí.

### Transacción sin Confirmar (Ventana 1)
Se inicia una transacción que actualiza el estado del pedido 1 y no se confirma, simulando una aplicación que se detuvo a mitad de transacción.
![39-BEGIN-TRANSACTION](img/39-BEGIN-TRANSACTION.png)

### Sesión Bloqueada (Ventana 3)
Mientras la actualización de la ventana 2 queda en espera, se consulta `sys.dm_exec_requests`. La sesión 51 está bloqueada por la sesión 82, con un tiempo de espera creciente.
![40-BLOCKED-SESSIONS](img/40-BLOCKED-SESSIONS.png)

### Investigación del Bloqueador Principal
Se consultan `sys.dm_exec_sessions` y `sys.dm_exec_connections` para obtener el programa, el host y la última consulta ejecutada por la sesión implicada.
![41-HEAD-BLOCKER](img/41-HEAD-BLOCKER.png)

### Resolución del Bloqueo
En la ventana 1 se ejecuta `ROLLBACK TRANSACTION`, lo que libera el bloqueo exclusivo sobre la fila.
![42-ROLLBACK](img/42-ROLLBACK.png)

### Actualización Desbloqueada
La actualización de la ventana 2 se completa tras haber estado bloqueada algo más de un minuto, confirmando que el bloqueo se ha resuelto.
![43-UPDATE-UNBLOCKED](img/43-UPDATE-UNBLOCKED.png)

## Conclusiones
Se ha comprobado cómo un índice cubriente reduce drásticamente las lecturas lógicas, cómo las DMV y Query Store permiten localizar consultas costosas y regresiones de plan, y cómo forzar un plan o aplicar una sugerencia de Query Store ofrece una mitigación rápida sin modificar el código. Asimismo, se ha diagnosticado un bloqueo entre escritores identificando la sesión bloqueadora mediante DMV.
