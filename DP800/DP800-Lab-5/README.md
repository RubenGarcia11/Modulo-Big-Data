# Laboratorio: Implementar Seguridad y Cumplimiento con SQL

## Introducción
Este documento detalla el procedimiento realizado durante el laboratorio para implementar medidas de seguridad y cumplimiento normativo en una base de datos Azure SQL. A través de este laboratorio, se han aplicado conceptos fundamentales como el enmascaramiento dinámico de datos y la seguridad a nivel de filas, garantizando un acceso controlado a la información sensible.

## Configuración del Entorno

En esta primera fase, se provisionan los recursos necesarios en la plataforma Microsoft Azure, estableciendo un servidor y una base de datos con conectividad configurada adecuadamente para permitir las pruebas locales.

### Creación del Servidor
Se inicia el proceso mediante la creación de un nuevo servidor de base de datos SQL, definiendo los credenciales de administrador y la región de despliegue.
![01-CREATE-SERVER](img/01-CREATE-SERVER.png)

### Creación de la Base de Datos
A continuación, se configura una nueva base de datos SQL asociada al servidor previamente creado, seleccionando el nivel de cómputo y almacenamiento requerido.
![02-CREATE-DATABASE](img/02-CREATE-DATABASE.png)

### Configuración de Redes
Para garantizar la conectividad desde las herramientas cliente, se ajustan las reglas de firewall del servidor, permitiendo el acceso a la dirección IP local.
![03-CONFIGURE-NETWORKING](img/03-CONFIGURE-NETWORKING.png)

### Verificación del Despliegue
Finalmente, se confirma la finalización exitosa del despliegue de los recursos en Azure.
![04-VERIFY-DEPLOYMENT](img/04-VERIFY-DEPLOYMENT.png)

## Preparación de Datos

Una vez establecido el entorno de base de datos, se procede a su inicialización con las estructuras y datos requeridos para los escenarios de seguridad.

### Inserción de Datos
Se ejecutan los scripts SQL correspondientes para la creación de las tablas de empleados y clientes, insertando un conjunto de datos representativo.
![05-INSERT-DATA](img/05-INSERT-DATA.png)

## Enmascaramiento Dinámico de Datos (Dynamic Data Masking)

El enmascaramiento dinámico de datos se implementa para ocultar información sensible a los usuarios sin privilegios, sin alterar los datos subyacentes.

### Enmascaramiento de Tarjetas de Crédito
Se configura una regla de enmascaramiento parcial en la columna que almacena números de tarjetas de crédito, dejando visibles únicamente los últimos cuatro dígitos.
![06-MASK-CARD](img/06-MASK-CARD.png)

### Enmascaramiento de Números de Teléfono
De manera similar, se aplica una función de enmascaramiento a la columna de teléfonos para ocultar los primeros dígitos.
![07-MASK-PHONE](img/07-MASK-PHONE.png)

### Pruebas de Enmascaramiento
Se verifica el correcto funcionamiento del enmascaramiento consultando los datos con un usuario sin privilegios específicos, visualizando así los datos enmascarados.
![08-TEST-MASKING](img/08-TEST-MASKING.png)

## Seguridad a Nivel de Filas (Row-Level Security)

Se procede a implementar seguridad a nivel de filas, lo que permite restringir el acceso a los registros de una tabla basándose en las características del usuario que ejecuta la consulta.

### Creación de Usuarios
Se crean los usuarios correspondientes a diferentes regiones de ventas, a los cuales se les otorgan permisos de lectura sobre las tablas.
![09-CREATE-USERS](img/09-CREATE-USERS.png)

### Creación de Función de Predicado
Se define un esquema de seguridad y se desarrolla una función en T-SQL que actúa como predicado, evaluando si el usuario actual tiene acceso a una región de ventas específica o si posee privilegios de administrador.
![10-CREATE-FUNCTION](img/10-CREATE-FUNCTION.png)

### Creación de Política de Seguridad
Se implementa una política de seguridad que vincula la función de predicado previamente creada a la tabla objetivo, activando el filtrado de filas.
![11-CREATE-POLICY](img/11-CREATE-POLICY.png)

### Pruebas de Seguridad a Nivel de Filas
Se valida la configuración ejecutando consultas bajo el contexto de diferentes representantes de ventas, comprobando que cada usuario únicamente puede acceder a los registros correspondientes a su región asignada.
![12-TEST-RLS](img/12-TEST-RLS.png)
