# Memoria de Práctica: Implementación de Soluciones SQL mediante Herramientas Asistidas por IA

## 1. Introducción y Objetivos
El objetivo principal de esta práctica es integrar y utilizar herramientas de Inteligencia Artificial, concretamente **GitHub Copilot**, para acelerar y estandarizar el flujo de trabajo en el desarrollo de bases de datos. A lo largo del ejercicio, se ha procedido a desplegar una base de datos en Azure, configurar el entorno de desarrollo local y utilizar IA para generar, analizar y optimizar código T-SQL siguiendo unas directrices predefinidas.

## 2. Requisitos Previos y Entorno
Para el desarrollo de esta práctica se ha utilizado el siguiente entorno y recursos:
*   **Suscripción a Microsoft Azure** activa.
*   Cuenta de **GitHub** con acceso habilitado a **GitHub Copilot**.
*   **Visual Studio Code** como Entorno de Desarrollo Integrado (IDE).
*   Extensiones de VS Code: *GitHub Copilot Chat* y *SQL Server (mssql)*.

## 3. Desarrollo de la Práctica

### 3.1. Aprovisionamiento de Azure SQL Database
El primer paso consistió en crear una instancia de base de datos para trabajar. Desde el portal de Azure, se provisionó un nuevo servidor SQL y una base de datos denominada `AdventureWorksLT` utilizando la base de datos de muestra que proporciona Azure. 

![Creación del servidor](img/01-CREATE-SERVER.png)
![Creación de SQL Database](img/02-CREATE-SQL-DATABASE.png)

Se configuró el entorno para un uso de **Desarrollo** y con redundancia local para las copias de seguridad.
En el apartado de red, se habilitó el acceso público y se añadió la dirección IP del cliente para permitir las conexiones desde el equipo local de desarrollo.

![Configuración de Red](img/03-NETWORKING.png)

A continuación, se revisaron los ajustes y se inició el despliegue del recurso.

![Despliegue en proceso](img/04-DEPLOYMENT.png)
![Despliegue finalizado](img/05-FINISHED-DEPLOYMENT.png)

### 3.2. Configuración del Entorno de Desarrollo (VS Code)
Una vez disponible la base de datos, se preparó el entorno local instalando las extensiones necesarias en Visual Studio Code: *GitHub Copilot Chat* y *SQL Server (mssql)*.

![Extensión GitHub Copilot](img/06-COPILOT-EXTENSION.png)
![Extensión SQL Server](img/07-MSSQL-EXTENSION.png)

A continuación, se inició sesión en GitHub para habilitar Copilot en el editor. 

![Inicio de sesión en Copilot](img/08-LOGIN-COPILOT.png)

### 3.3. Conexión a la Base de Datos
A través de la extensión de SQL Server, se estableció la conexión a la base de datos `AdventureWorksLT` en Azure utilizando las credenciales de administrador SQL configuradas previamente, verificando así el acceso a las tablas, vistas y procedimientos almacenados.

![Conexión a la Base de Datos](img/09-DATABASE-CONNECTION.png)

### 3.4. Estandarización mediante Instrucciones Personalizadas
Para asegurar que el código generado por Copilot mantuviera los estándares de calidad del equipo, se creó un archivo de directrices personalizadas. En el directorio del proyecto, dentro de la carpeta `.github`, se generó el archivo `copilot-instructions.md`.
Este archivo incluye reglas específicas de desarrollo en T-SQL (como convenciones de nomenclatura, uso de TRY...CATCH y evitar `SELECT *`).

![Instrucciones de Copilot](img/10-COPILOT-INSTRUCTIONS.png)

### 3.5. Generación de Objetos de Base de Datos con Copilot
Con las directrices activas, se utilizó Copilot Chat para generar distintos objetos SQL:

**1. Procedimiento Almacenado:** 
Se solicitó la creación de un procedimiento (`usp_GetCustomerOrderSummary`) para obtener un resumen de pedidos de un cliente. 

![Prompt Procedimiento Almacenado](img/11-PROMPT-1.png)

Copilot generó correctamente el código implementando los `INNER JOIN` correspondientes sobre el esquema `SalesLT`, incluyendo el manejo de errores mediante `TRY...CATCH` y respetando las convenciones solicitadas.

![Procedimiento Almacenado Generado](img/12-GENERATED-STORED-PROCEDURE.png)

Posteriormente se le pidió refinar el código para añadir cabeceras y comentarios.

![Refinamiento del Código](img/13-REFINING.png)

**2. Vista SQL:** 
Del mismo modo, se pidió generar una vista (`vw_ProductSalesAnalysis`) para analizar las ventas de productos (cantidades, ingresos y medias). El código proporcionado por la IA se ajustó a los estándares requeridos.

![Prompt para Vista](img/14-CREATE-VIEW.png)
![Vista Generada](img/15-VIEW.png)

### 3.6. Análisis y Explicación de Código Existente
Copilot demostró ser una herramienta útil para la comprensión de código heredado. Se seleccionó la vista existente `SalesLT.vGetAllCategories` y se le pidió a Copilot que explicara su funcionamiento (uso de CTE recursivo).

![Explicación de Código](img/16-EXPLAIN-VIEW.png)

### 3.7. Optimización de Consultas
Como última prueba, se proporcionó a Copilot una consulta T-SQL ineficiente (utilizando joins separados por comas y `SELECT *`). Copilot sugirió de forma proactiva una serie de optimizaciones aplicando mejores prácticas como sintaxis ANSI JOIN y prefijos de esquema.

![Optimización de Consultas](img/17-QUIERY-OPTIM.png)

## 4. Conclusiones
La realización de este laboratorio ha demostrado de forma práctica cómo los asistentes de Inteligencia Artificial pueden integrarse en el flujo de trabajo de un desarrollador de bases de datos. GitHub Copilot no solo facilita la escritura ágil de código, sino que, mediante el uso de instrucciones personalizadas (`copilot-instructions.md`), es capaz de adaptarse a la normativa de un proyecto y asegurar la calidad del código, además de servir como una excelente herramienta analítica para optimización y comprensión de consultas complejas.
