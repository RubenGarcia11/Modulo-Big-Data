# Laboratorio: Implementar CI/CD con Proyectos de Base de Datos SQL

## Introducción
Este documento detalla el procedimiento realizado durante el laboratorio para automatizar el despliegue de cambios de esquema en Azure SQL Database. Se crea un proyecto de base de datos SQL (SDK-style) que actúa como fuente de verdad del esquema, se publica en un repositorio de GitHub y se configura un pipeline de GitHub Actions que compila el proyecto en un `.dacpac` y lo despliega automáticamente en cada `push` a `main`.

## Configuración del Entorno

En esta primera fase se provisionan los recursos en Azure y se prepara el entorno de desarrollo local.

### Creación del Servidor
Se crea un nuevo servidor SQL con autenticación mixta (SQL y Microsoft Entra), definiendo el administrador del servidor y la región de despliegue.
![01-CREATE-SERVER](img/01-CREATE-SERVER.png)

### Creación de la Base de Datos
Se crea la base de datos `AdventureWorksLT` asociada al servidor, con entorno de desarrollo, cómputo Hyperscale Serverless y almacenamiento de copias de seguridad localmente redundante.
![02-CREATE-DATABASE](img/02-CREATE-DATABASE.png)

### Configuración de Redes
Se habilita el punto de conexión público y se activan las reglas de firewall para permitir el acceso desde servicios de Azure (necesario para el despliegue desde GitHub Actions) y desde la IP del cliente.
![03-CONFIGURE-NETWORKING](img/03-CONFIGURE-NETWORKING.png)

### Datos de Ejemplo
En la pestaña de configuración adicional se selecciona **Sample** como origen de datos, de modo que se cree la base de datos de ejemplo AdventureWorksLT.
![04-SAMPLE-DATA](img/04-SAMPLE-DATA.png)

### Verificación de Herramientas
Desde la terminal de Visual Studio Code se comprueba que Git, GitHub CLI y .NET SDK están instalados.
![05-VERIFY-TOOLS](img/05-VERIFY-TOOLS.png)

### Configuración de la Identidad de Git
Se configuran el nombre y el correo electrónico globales de Git.
![06-CONFIGURE-GIT](img/06-CONFIGURE-GIT.png)

### Autenticación con GitHub
Se ejecuta `gh auth login` y se completa la autenticación mediante el navegador con el protocolo HTTPS.
![07-AUTH-GITHUB](img/07-AUTH-GITHUB.png)

### Instalación de las Plantillas de Proyecto SQL
Se instala el paquete `Microsoft.Build.Sql.Templates`, que añade la plantilla `sqlproj` a la CLI de .NET.
```bash
dotnet new install Microsoft.Build.Sql.Templates
```
![08-INSTALL-TEMPLATES](img/08-INSTALL-TEMPLATES.png)

## Creación del Proyecto de Base de Datos SQL

Se crea el proyecto con Azure SQL Database como plataforma de destino (`-tp SqlAzureV12`), de modo que el `.dacpac` generado sea desplegable en Azure.

```bash
mkdir AdventureWorksDB
cd AdventureWorksDB
dotnet new sqlproj -tp SqlAzureV12
mkdir Tables
mkdir StoredProcedures
```

### Definición de la Tabla
Se añade el archivo `Tables/InventoryLog.sql` con la definición de la tabla de registro de inventario.
```sql
CREATE TABLE [dbo].[InventoryLog] (
    [LogID] INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    [ProductID] INT NOT NULL,
    [ChangeDate] DATETIME2 NOT NULL DEFAULT GETDATE(),
    [QuantityChange] INT NOT NULL,
    [ChangeType] NVARCHAR(20) NOT NULL
);
```
![09-CREATE-TABLE](img/09-CREATE-TABLE.png)

### Definición del Procedimiento Almacenado y Compilación
Se añade `StoredProcedures/uspLogInventoryChange.sql`, que inserta registros en la tabla anterior, y se compila el proyecto con `dotnet build`. La compilación finaliza sin advertencias ni errores y genera `bin/Debug/AdventureWorksDB.dacpac`.
```sql
CREATE PROCEDURE [dbo].[uspLogInventoryChange]
    @ProductID INT,
    @QuantityChange INT,
    @ChangeType NVARCHAR(20)
AS
BEGIN
    INSERT INTO [dbo].[InventoryLog] (ProductID, QuantityChange, ChangeType)
    VALUES (@ProductID, @QuantityChange, @ChangeType);
END;
```
![10-CREATE-PROCEDURE-BUILD](img/10-CREATE-PROCEDURE-BUILD.png)

## Control de Versiones y Secretos

### Inicialización de Git
Se inicializa el repositorio local con la rama `main`.
```bash
git init -b main
```
![11-INIT-GIT](img/11-INIT-GIT.png)

### Creación del Repositorio y Secreto de Conexión
Se crea el archivo `.gitignore` (excluyendo `bin/` y `obj/`), se crea el repositorio privado en GitHub con `gh repo create` y se guarda la cadena de conexión como secreto `SQL_CONNECTION_STRING` (autenticación SQL). GitHub cifra el valor y nunca se muestra en los logs.
```bash
gh repo create AdventureWorksDB --private --source=. --remote=origin
gh secret set SQL_CONNECTION_STRING
```
![12-CREATE-REPO-SECRET](img/12-CREATE-REPO-SECRET.png)

## Pipeline de GitHub Actions

### Creación del Workflow
Se crea `.github/workflows/build-deploy.yml`, que en cada `push` a `main` compila el proyecto, instala SqlPackage y publica el `.dacpac` con `azure/sql-action`.
```yaml
name: Build and Deploy SQL Database Project

on:
  push:
    branches:
      - main

jobs:
  build-and-deploy:
    runs-on: ubuntu-latest

    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Setup .NET SDK
        uses: actions/setup-dotnet@v4
        with:
          dotnet-version: '8.x'

      - name: Build SQL project
        run: dotnet build AdventureWorksDB.sqlproj

      - name: Install SqlPackage
        run: dotnet tool install -g microsoft.sqlpackage

      - name: Deploy to Azure SQL Database
        uses: azure/sql-action@v2.3
        with:
          connection-string: ${{ secrets.SQL_CONNECTION_STRING }}
          path: ./bin/Debug/AdventureWorksDB.dacpac
          action: publish
```
![13-CREATE-WORKFLOW](img/13-CREATE-WORKFLOW.png)

## Primer Despliegue

### Push Inicial
Se añaden todos los archivos, se realiza el commit inicial y se sube a GitHub.
```bash
git add -A
git commit -m "Initial SQL project with InventoryLog table and CI/CD pipeline"
git push -u origin main
```
![14-PUSH-INITIAL](img/14-PUSH-INITIAL.png)

### Verificación del Repositorio
El repositorio privado `AdventureWorksDB` contiene ya el proyecto, el workflow y el commit inicial.
![15-VERIFY-REPO](img/15-VERIFY-REPO.png)

### Ejecución del Workflow
En la pestaña **Actions** aparece la ejecución del workflow lanzada por el push, en estado *In progress*.
![16-ACTIONS-RUNNING](img/16-ACTIONS-RUNNING.png)

### Despliegue en Curso
Se observa el detalle del job `build-and-deploy`: los pasos de preparación, compilación e instalación de SqlPackage se completan y el paso de despliegue publica en la base de datos `AdventureWorksLT`.
![17-DEPLOY-IN-PROGRESS](img/17-DEPLOY-IN-PROGRESS.png)

### Despliegue Completado
El workflow finaliza con éxito (marca verde) tras 1 min 35 s.
![18-DEPLOY-SUCCESS](img/18-DEPLOY-SUCCESS.png)

### Verificación de la Tabla
Desde la extensión MSSQL se comprueba que el pipeline creó la tabla `dbo.InventoryLog`.
```sql
SELECT TABLE_SCHEMA, TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_NAME = 'InventoryLog';
```
![19-VERIFY-TABLE](img/19-VERIFY-TABLE.png)

### Verificación del Procedimiento Almacenado
Se confirma que también se desplegó `dbo.uspLogInventoryChange`.
```sql
SELECT ROUTINE_SCHEMA, ROUTINE_NAME
FROM INFORMATION_SCHEMA.ROUTINES
WHERE ROUTINE_NAME = 'uspLogInventoryChange';
```
![20-VERIFY-PROCEDURE](img/20-VERIFY-PROCEDURE.png)

## Cambio de Esquema

### Adición de la Columna Notes
Se edita `Tables/InventoryLog.sql` para añadir la columna `Notes` y se compila de nuevo. El proyecto es declarativo: se modifica el `CREATE TABLE` y no se escribe ningún `ALTER TABLE`.
```sql
CREATE TABLE [dbo].[InventoryLog] (
    [LogID] INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    [ProductID] INT NOT NULL,
    [ChangeDate] DATETIME2 NOT NULL DEFAULT GETDATE(),
    [QuantityChange] INT NOT NULL,
    [ChangeType] NVARCHAR(20) NOT NULL,
    [Notes] NVARCHAR(200) NULL
);
```
![21-ADD-NOTES-COLUMN](img/21-ADD-NOTES-COLUMN.png)

### Push del Cambio
Se confirma y sube el cambio, lo que dispara de nuevo el pipeline.
```bash
git add -A
git commit -m "Add Notes column to InventoryLog table"
git push
```
![22-PUSH-CHANGE](img/22-PUSH-CHANGE.png)

### Verificación de la Columna
Tras finalizar el workflow, se consulta el catálogo y se comprueba que `Notes` (`nvarchar`, `IS_NULLABLE = YES`) existe en la tabla: el pipeline detectó la diferencia entre el `.dacpac` y la base de datos y aplicó el `ALTER TABLE` automáticamente.
```sql
SELECT COLUMN_NAME, DATA_TYPE, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'InventoryLog'
ORDER BY ORDINAL_POSITION;
```
![23-VERIFY-COLUMN](img/23-VERIFY-COLUMN.png)

## Conclusiones
- El proyecto SQL es la fuente de verdad del esquema y se define de forma declarativa.
- `dotnet build` compila el T-SQL en un `.dacpac`, el artefacto desplegable.
- GitHub Actions con `azure/sql-action` compara el `.dacpac` con la base de datos de destino y genera las sentencias `CREATE`/`ALTER` necesarias, evitando scripts manuales ejecutados fuera de orden.
