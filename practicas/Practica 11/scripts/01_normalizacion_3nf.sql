-- Ejemplo de repaso de Normalizacion 3NF
-- Clase 16 - SQL: Proyectos Habituales


-- ==== 0. Preparación del entorno en SQL Server ====
CREATE DATABASE NormalizacionVentas;
GO

USE NormalizacionVentas;
GO


-- ==== Tabla inicial sin normalizar (0NF) ====
CREATE TABLE Ventas_0NF (
    PedidoID INT PRIMARY KEY,
    ClienteNombre NVARCHAR(100),
    Ciudad NVARCHAR(100),
    Productos NVARCHAR(200),
    Cantidades NVARCHAR(100)
);

INSERT INTO Ventas_0NF
    (PedidoID, ClienteNombre, Ciudad, Productos, Cantidades)
VALUES
    (101, 'Ana García', 'Madrid', 'Teclado, Ratón', '1, 2'),
    (102, 'Luis Pérez', 'Sevilla', 'Monitor', '1'),
    (103, 'Ana García', 'Madrid', 'Teclado, Monitor', '2, 1');

SELECT * FROM Ventas_0NF;


-- ==== Paso 1. Crear la tabla en 1NF ====
CREATE TABLE Ventas_1NF (
    PedidoID INT NOT NULL,
    ClienteID VARCHAR(10) NOT NULL,
    ClienteNombre NVARCHAR(100) NOT NULL,
    Ciudad NVARCHAR(100),
    ProductoID VARCHAR(10) NOT NULL,
    ProductoNombre NVARCHAR(100) NOT NULL,
    Cantidad INT NOT NULL,

    CONSTRAINT PK_Ventas_1NF
        PRIMARY KEY (PedidoID, ProductoID),

    CONSTRAINT CK_Ventas_1NF_Cantidad
        CHECK (Cantidad > 0)
);


-- ==== Paso 2. Insertar los datos normalizados ====
INSERT INTO Ventas_1NF
    (PedidoID, ClienteID, ClienteNombre, Ciudad,
     ProductoID, ProductoNombre, Cantidad)
VALUES
    (101, 'C01', 'Ana García', 'Madrid',
     'P01', 'Teclado', 1),

    (101, 'C01', 'Ana García', 'Madrid',
     'P02', 'Ratón', 2),

    (102, 'C02', 'Luis Pérez', 'Sevilla',
     'P03', 'Monitor', 1),

    (103, 'C01', 'Ana García', 'Madrid',
     'P01', 'Teclado', 2),

    (103, 'C01', 'Ana García', 'Madrid',
     'P03', 'Monitor', 1);


-- ==== Paso 3. Comprobar la tabla ====
SELECT
    PedidoID,
    ClienteNombre,
    ProductoNombre,
    Cantidad
FROM Ventas_1NF
ORDER BY PedidoID, ProductoID;


-- ==== Paso 1. Crear las tablas ====
-- Tabla de pedidos
CREATE TABLE Pedidos_2NF (
    PedidoID INT PRIMARY KEY,
    ClienteID VARCHAR(10) NOT NULL,
    ClienteNombre NVARCHAR(100) NOT NULL,
    Ciudad NVARCHAR(100)
);

-- Tabla de productos
CREATE TABLE Productos_2NF (
    ProductoID VARCHAR(10) PRIMARY KEY,
    ProductoNombre NVARCHAR(100) NOT NULL
);

-- Tabla de detalle de pedidos
CREATE TABLE DetallePedidos_2NF (
    PedidoID INT NOT NULL,
    ProductoID VARCHAR(10) NOT NULL,
    Cantidad INT NOT NULL,

    CONSTRAINT PK_Detalle_2NF
        PRIMARY KEY (PedidoID, ProductoID),

    CONSTRAINT FK_Detalle_Pedidos_2NF
        FOREIGN KEY (PedidoID)
        REFERENCES Pedidos_2NF(PedidoID),

    CONSTRAINT FK_Detalle_Productos_2NF
        FOREIGN KEY (ProductoID)
        REFERENCES Productos_2NF(ProductoID),

    CONSTRAINT CK_Detalle_2NF_Cantidad
        CHECK (Cantidad > 0)
);


-- ==== Paso 2. Migrar los datos desde la tabla 1NF ====
INSERT INTO Pedidos_2NF
    (PedidoID, ClienteID, ClienteNombre, Ciudad)
SELECT DISTINCT
    PedidoID,
    ClienteID,
    ClienteNombre,
    Ciudad
FROM Ventas_1NF;


-- ==== Paso 2. Migrar los datos desde la tabla 1NF ====
INSERT INTO Productos_2NF
    (ProductoID, ProductoNombre)
SELECT DISTINCT
    ProductoID,
    ProductoNombre
FROM Ventas_1NF;


-- ==== Paso 2. Migrar los datos desde la tabla 1NF ====
INSERT INTO DetallePedidos_2NF
    (PedidoID, ProductoID, Cantidad)
SELECT
    PedidoID,
    ProductoID,
    Cantidad
FROM Ventas_1NF;


-- ==== Paso 3. Comprobar las tres tablas ====
SELECT * FROM Pedidos_2NF;
SELECT * FROM Productos_2NF;
SELECT * FROM DetallePedidos_2NF;


-- ==== Paso 4. Recuperar los datos utilizando JOIN ====
SELECT
    p.PedidoID,
    p.ClienteNombre,
    pr.ProductoNombre,
    d.Cantidad
FROM Pedidos_2NF AS p
INNER JOIN DetallePedidos_2NF AS d
    ON p.PedidoID = d.PedidoID
INNER JOIN Productos_2NF AS pr
    ON d.ProductoID = pr.ProductoID
ORDER BY p.PedidoID, pr.ProductoID;


-- ==== Paso 1. Crear el modelo final ====
-- 1. Clientes
CREATE TABLE Clientes_3NF (
    ClienteID VARCHAR(10) PRIMARY KEY,
    ClienteNombre NVARCHAR(100) NOT NULL,
    Ciudad NVARCHAR(100)
);

-- 2. Productos
CREATE TABLE Productos_3NF (
    ProductoID VARCHAR(10) PRIMARY KEY,
    ProductoNombre NVARCHAR(100) NOT NULL
);

-- 3. Pedidos
CREATE TABLE Pedidos_3NF (
    PedidoID INT PRIMARY KEY,
    ClienteID VARCHAR(10) NOT NULL,

    CONSTRAINT FK_Pedidos_Clientes_3NF
        FOREIGN KEY (ClienteID)
        REFERENCES Clientes_3NF(ClienteID)
);

-- 4. Detalle de pedidos
CREATE TABLE DetallePedidos_3NF (
    PedidoID INT NOT NULL,
    ProductoID VARCHAR(10) NOT NULL,
    Cantidad INT NOT NULL,

    CONSTRAINT PK_Detalle_3NF
        PRIMARY KEY (PedidoID, ProductoID),

    CONSTRAINT FK_Detalle_Pedidos_3NF
        FOREIGN KEY (PedidoID)
        REFERENCES Pedidos_3NF(PedidoID),

    CONSTRAINT FK_Detalle_Productos_3NF
        FOREIGN KEY (ProductoID)
        REFERENCES Productos_3NF(ProductoID),

    CONSTRAINT CK_Detalle_3NF_Cantidad
        CHECK (Cantidad > 0)
);


-- ==== Paso 2. Cargar los clientes ====
INSERT INTO Clientes_3NF
    (ClienteID, ClienteNombre, Ciudad)
SELECT DISTINCT
    ClienteID,
    ClienteNombre,
    Ciudad
FROM Pedidos_2NF;


-- ==== Paso 3. Cargar productos y pedidos ====
-- Copiar productos
INSERT INTO Productos_3NF
    (ProductoID, ProductoNombre)
SELECT
    ProductoID,
    ProductoNombre
FROM Productos_2NF;

-- Copiar pedidos sin datos descriptivos del cliente
INSERT INTO Pedidos_3NF
    (PedidoID, ClienteID)
SELECT
    PedidoID,
    ClienteID
FROM Pedidos_2NF;


-- ==== Paso 4. Cargar el detalle de pedidos ====
INSERT INTO DetallePedidos_3NF
    (PedidoID, ProductoID, Cantidad)
SELECT
    PedidoID,
    ProductoID,
    Cantidad
FROM DetallePedidos_2NF;


-- ==== Paso 5. Consultar el modelo normalizado ====
SELECT
    p.PedidoID,
    c.ClienteNombre,
    c.Ciudad,
    pr.ProductoNombre,
    d.Cantidad
FROM Pedidos_3NF AS p
INNER JOIN Clientes_3NF AS c
    ON p.ClienteID = c.ClienteID
INNER JOIN DetallePedidos_3NF AS d
    ON p.PedidoID = d.PedidoID
INNER JOIN Productos_3NF AS pr
    ON d.ProductoID = pr.ProductoID
ORDER BY p.PedidoID, pr.ProductoID;


-- ==== Antes de 3NF ====
UPDATE Pedidos_2NF
SET Ciudad = 'Valencia'
WHERE ClienteID = 'C01';


-- ==== Después de 3NF ====
UPDATE Clientes_3NF
SET Ciudad = 'Valencia'
WHERE ClienteID = 'C01';

SELECT *
FROM Clientes_3NF
WHERE ClienteID = 'C01';
