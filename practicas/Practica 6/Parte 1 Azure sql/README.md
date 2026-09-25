# Práctica 6 - Parte 1: Exploración de Azure SQL Database (DP-900)

## 1. Objetivos

- Desplegar una base de datos relacional y un servidor lógico mediante **Azure SQL Database**.
- Configurar el acceso de red y reglas de firewall.
- Crear tablas con claves primarias y foráneas mediante **Query editor**.
- Insertar datos y ejecutar consultas de filtrado, ordenación y combinación (`JOIN`).
- Gestionar el ciclo de vida y eliminación de los recursos.

---

## 2. Aprovisionamiento de Azure SQL Database

### 2.1 Selección del Servicio en Azure Marketplace
En el portal de Azure, se buscó el servicio **Azure SQL** y se seleccionó la opción **SQL Database** (recurso único).

![Selección de Azure SQL en Marketplace](./img/01-MARKETPLACE.png)

### 2.2 Creación del Servidor Lógico SQL
Se configuró un nuevo servidor lógico con los siguientes parámetros:
- **Server name**: `practica06` (`practica06.database.windows.net`)
- **Location**: `(Europe) Austria East`
- **Authentication method**: *SQL authentication*
- **Server admin login**: `sqladmin`

![Creación del servidor lógico SQL](./img/02-SERVER-CREATION.png)

### 2.3 Configuración de la Base de Datos (Basics)
- **Subscription**: *Azure for Students*
- **Resource group**: `practica06-database-alumno07`
- **Database name**: `Dealership`
- **Server**: `practica06`
- **Compute + storage**: *General Purpose - Serverless* (Standard-series Gen5, 1 vCore, 32 GB)
- **Backup storage redundancy**: *Locally-redundant backup storage (LRS)*

![Configuración básica de la base de datos](./img/03-SQL-SERVER-CREATION.png)

### 2.4 Conectividad y Red (Networking)
- **Connectivity method**: *Public endpoint*
- **Allow Azure services and resources to access this server**: *Yes*
- **Add current client IP address**: *Yes*

![Configuración de red y firewall](./img/04-NETWORKING.png)

### 2.5 Seguridad (Security)
- **Enable Microsoft Defender for SQL**: *Not now*

![Configuración de seguridad](./img/05-SECURITY.png)

### 2.6 Ajustes Adicionales (Additional Settings)
- **Use existing data**: *None* (base de datos vacía)
- **Collation**: `SQL_Latin1_General_CP1_CI_AS`

![Ajustes adicionales](./img/06-ADDITIONAL-SETTNGS.png)

### 2.7 Revisión y Validación
Se verificó el resumen de configuración previo al despliegue.

![Revisión de parámetros](./img/07-REVIEW-CREATE.png)

### 2.8 Despliegue
Se completó el aprovisionamiento del servidor y la base de datos satisfactoriamente.

![Despliegue completado](./img/08-DEPLOYMENT%20.png)

---

## 3. Definición de Tablas y Carga de Datos

Desde la consola integrada **Query editor (preview)**, se iniciaron las operaciones DDL y DML.

### 3.1 Creación del Esquema Relacional (DDL)
Se definieron las tablas `Manufacturer` y `Vehicle`, vinculadas mediante clave foránea:

```sql
CREATE TABLE Manufacturer
(
    ManufacturerID   INT          PRIMARY KEY,
    ManufacturerName NVARCHAR(50) NOT NULL,
    Country          NVARCHAR(50)
);

CREATE TABLE Vehicle
(
    VehicleID      INT            PRIMARY KEY,
    ModelName      NVARCHAR(50)   NOT NULL,
    ManufacturerID INT            NOT NULL,
    ModelYear      INT,
    BodyType       NVARCHAR(30),
    ListPrice      DECIMAL(10, 2),
    FOREIGN KEY (ManufacturerID) REFERENCES Manufacturer(ManufacturerID)
);
```

![Creación de tablas en Query Editor](./img/09-TABLE-CREATION.png)

### 3.2 Inserción de Datos (DML)
Se insertaron 4 registros de fabricantes y 8 registros de vehículos:

```sql
INSERT INTO Manufacturer (ManufacturerID, ManufacturerName, Country) VALUES
(1, 'Toyota',        'Japan'),
(2, 'Ford',          'United States'),
(3, 'Volkswagen',    'Germany'),
(4, 'Hyundai',       'South Korea');

INSERT INTO Vehicle (VehicleID, ModelName, ManufacturerID, ModelYear, BodyType, ListPrice) VALUES
(101, 'Corolla',     1, 2024, 'Sedan',      24500.00),
(102, 'RAV4',        1, 2024, 'SUV',        31200.00),
(103, 'F-150',       2, 2023, 'Pickup',     38900.00),
(104, 'Mustang',     2, 2024, 'Coupe',      42500.00),
(105, 'Golf',        3, 2023, 'Hatchback',  27800.00),
(106, 'Tiguan',      3, 2024, 'SUV',        33400.00),
(107, 'Elantra',     4, 2024, 'Sedan',      22300.00),
(108, 'Tucson',      4, 2023, 'SUV',        29600.00);
```

![Inserción de datos](./img/10-DATA-INSERT.png)

---

## 4. Consultas SQL

### 4.1 Consulta General (`SELECT *`)
Recuperación de todos los registros y columnas de la tabla `Vehicle`:

```sql
SELECT * FROM Vehicle;
```

![Consulta general de Vehicle](./img/11-SELECT.png)

### 4.2 Proyección de Columnas
Extracción selectiva de atributos (`ModelName`, `BodyType`, `ListPrice`):

```sql
SELECT ModelName, BodyType, ListPrice
FROM Vehicle;
```

![Proyección de columnas](./img/12-SELECT-WHERE.png)

### 4.3 Filtrado y Ordenación (`WHERE` & `ORDER BY`)
Filtrado de vehículos con precio inferior a 30.000 USD, ordenados ascendentemente:

```sql
SELECT ModelName, BodyType, ListPrice
FROM Vehicle
WHERE ListPrice < 30000
ORDER BY ListPrice;
```

![Filtrado y ordenación](./img/13-SELECT-ORDER.png)

### 4.4 Combinación Multitabla (`INNER JOIN`)
Cruce relacional entre `Vehicle` y `Manufacturer` para obtener el fabricante y país de origen de cada vehículo:

```sql
SELECT
    v.ModelName,
    m.ManufacturerName,
    m.Country,
    v.ListPrice
FROM Vehicle AS v
INNER JOIN Manufacturer AS m
    ON v.ManufacturerID = m.ManufacturerID
ORDER BY m.ManufacturerName;
```

![Consulta con INNER JOIN](./img/14-SELECT-JOIN.png)

---

## 5. Limpieza de Recursos

Finalizada la práctica, se eliminó el grupo de recursos `practica06-database-alumno07`, cancelando el servidor lógico y la base de datos para evitar costes adicionales.

---

## 6. Conclusiones

1. **Gestión PaaS**: Azure SQL Database simplifica la administración eliminando la gestión de infraestructura base.
2. **Optimización de Costes**: El modelo *Serverless* con redundancia local (LRS) es ideal para entornos de desarrollo y aprendizaje al pausar el cómputo en inactividad.
3. **Integridad y Explotación Relacional**: El uso de claves primarias/foráneas garantiza la consistencia del modelo, permitiendo consultas estructuradas eficientes mediante T-SQL y operaciones `JOIN`.
