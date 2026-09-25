# Práctica: Consultas Avanzadas en T-SQL

Documentación práctica sobre el uso de funciones **JSON**, **CTEs** y **funciones de ventana** en **T-SQL** utilizando la base de datos de ejemplo `AdventureWorksLT`.

---

## 1. Verificación de la Base de Datos

Comprobación de conectividad y consulta inicial de las tablas `SalesLT.Product` y `SalesLT.ProductCategory`.

```sql
SELECT TOP (5) ProductID, Name, ListPrice 
FROM SalesLT.Product;

SELECT TOP (5) ProductCategoryID, Name 
FROM SalesLT.ProductCategory;
```

![Verificación de base de datos](img/01-VERIF-DATABASE.png)

---

## 2. Generación de Salidas JSON

### 2.1. Array JSON simple (`FOR JSON PATH`)

Conversión de los registros de productos filtrados con color a formato JSON.

```sql
SELECT 
    ProductID,
    Name,
    Color,
    ListPrice
FROM SalesLT.Product
WHERE Color IS NOT NULL
ORDER BY ListPrice DESC
FOR JSON PATH;
```

![JSON simple con FOR JSON PATH](img/02-BUILD-JSON.png)

### 2.2. JSON anidado con categorías (`JSON_OBJECT`)

Generación de un objeto anidado para la categoría dentro de cada producto.

```sql
SELECT 
    p.ProductID,
    p.Name AS ProductName,
    p.ListPrice,
    JSON_OBJECT(
        'CategoryID': pc.ProductCategoryID,
        'CategoryName': pc.Name
    ) AS Category
FROM SalesLT.Product AS p
INNER JOIN SalesLT.ProductCategory AS pc
    ON p.ProductCategoryID = pc.ProductCategoryID
ORDER BY p.ListPrice DESC
FOR JSON PATH;
```

![JSON anidado con categorías](img/03-CREATE-NESTED-JSON.png)

---

## 3. CTEs, Funciones de Ventana y Salida JSON

### 3.1. Ranking de precios por categoría (`ROW_NUMBER`)

Uso de una CTE con función de ventana particionada para obtener el top 3 de productos más caros por categoría.

```sql
WITH RankedProducts AS (
    SELECT 
        p.ProductID,
        p.Name AS ProductName,
        pc.Name AS CategoryName,
        p.ListPrice,
        ROW_NUMBER() OVER (
            PARTITION BY pc.ProductCategoryID 
            ORDER BY p.ListPrice DESC
        ) AS PriceRank
    FROM SalesLT.Product AS p
    INNER JOIN SalesLT.ProductCategory AS pc
        ON p.ProductCategoryID = pc.ProductCategoryID
    WHERE p.ListPrice > 0
)
SELECT 
    ProductID,
    ProductName,
    CategoryName,
    ListPrice,
    PriceRank
FROM RankedProducts
WHERE PriceRank <= 3
ORDER BY CategoryName, PriceRank;
```

![CTE y ranking con ROW_NUMBER](img/04-JSON-CTE-FUNC.png)

### 3.2. Exportación a JSON con nodo raíz (`ROOT`)

Formateo del ranking anterior como array JSON envuelto en un elemento raíz `TopProducts`.

```sql
WITH RankedProducts AS (
    SELECT 
        p.ProductID,
        p.Name AS ProductName,
        pc.Name AS CategoryName,
        p.ListPrice,
        ROW_NUMBER() OVER (
            PARTITION BY pc.ProductCategoryID 
            ORDER BY p.ListPrice DESC
        ) AS PriceRank
    FROM SalesLT.Product AS p
    INNER JOIN SalesLT.ProductCategory AS pc
        ON p.ProductCategoryID = pc.ProductCategoryID
    WHERE p.ListPrice > 0
)
SELECT 
    ProductID,
    ProductName,
    CategoryName,
    ListPrice,
    PriceRank
FROM RankedProducts
WHERE PriceRank <= 3
ORDER BY CategoryName, PriceRank
FOR JSON PATH, ROOT('TopProducts');
```

![Salida JSON con nodo raíz](img/05-OUTPUT-RANKED-JSON.png)

---

## 4. Parseo y Unión de JSON con `OPENJSON`

### 4.1. Deserialización tabular (`OPENJSON` + `WITH`)

Transformación de un documento JSON con datos de actualización en una estructura tabular tipada.

```sql
DECLARE @ProductUpdates NVARCHAR(MAX) = N'[
    {"ProductID": 680, "NewPrice": 1250.00},
    {"ProductID": 706, "NewPrice": 1450.00},
    {"ProductID": 707, "NewPrice": 38.99}
]';

SELECT 
    ProductID,
    NewPrice
FROM OPENJSON(@ProductUpdates)
WITH (
    ProductID INT '$.ProductID',
    NewPrice DECIMAL(10,2) '$.NewPrice'
);
```

![Parseo con OPENJSON](img/06-PARSE-OPENJSON.png)

### 4.2. Cruce de datos (`JOIN` con `OPENJSON`)

Unión del conjunto JSON deserializado con la tabla `SalesLT.Product` para comparar precios actuales con los nuevos.

```sql
DECLARE @ProductUpdates NVARCHAR(MAX) = N'[
    {"ProductID": 680, "NewPrice": 1250.00},
    {"ProductID": 706, "NewPrice": 1450.00},
    {"ProductID": 707, "NewPrice": 38.99}
]';

SELECT 
    p.ProductID,
    p.Name,
    p.ListPrice AS CurrentPrice,
    updates.NewPrice,
    updates.NewPrice - p.ListPrice AS PriceDifference
FROM SalesLT.Product AS p
INNER JOIN OPENJSON(@ProductUpdates)
WITH (
    ProductID INT '$.ProductID',
    NewPrice DECIMAL(10,2) '$.NewPrice'
) AS updates
    ON p.ProductID = updates.ProductID;
```

![JOIN entre tabla relacional y OPENJSON](img/07-JOIN-PARSED-JSON.png)

---

## Conclusiones

- `FOR JSON PATH` y `JSON_OBJECT` permiten serializar datos relacionales a estructuras JSON complejas y anidadas directamente en la base de datos.
- Las **CTEs** combinadas con `ROW_NUMBER() OVER(PARTITION BY...)` facilitan cálculos analíticos y rankings por grupo.
- `OPENJSON` con la cláusula `WITH` posibilita consumir e integrar datos JSON externos tratándolos como tablas relacionales nativas.
