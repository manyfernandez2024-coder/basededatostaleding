/*
PROYECTO FINAL SQL - ELECTROTECH
Manuel Fernández | Talendig | SQL Server 2022

Archivo completo: estructura, datos, consultas, objetos, seguridad,
índices, pruebas y visualización de las siete tablas del proyecto.

Conectarse a SQL Server y ejecutar TODO el archivo, incluidos los GO.
Crea electrotech si falta y conserva la instalación de demostración existente.
Las pruebas requieren los datos de ejemplo y revierten sus cambios.
No elimina bases, tablas ni datos existentes.
Las tablas de otros esquemas, como clase, permanecen independientes.
Los resultados se muestran en Resultados; los mensajes de prueba, en Messages.
*/


-- ============================================================
-- 1. BASE DE DATOS Y TABLAS
-- Origen: 01_ddl.sql
-- ============================================================
-- Crear solo lo que falta; conservar la instalación y sus datos al repetir.
IF DB_ID(N'electrotech') IS NULL
    EXEC(N'CREATE DATABASE [electrotech];');
ELSE
    PRINT N'La base electrotech ya existe; se conserva.';
GO
USE electrotech;
GO
/* Manuel Fernández | Proyecto final de bases de datos | SQL Server 2022.
   En una instalación nueva, continuar con 02 a 06.
   Este archivo puede repetirse: omite las tablas que ya existen.
   No migra ni corrige estructuras anteriores con columnas diferentes.
   Instala el proyecto en la base electrotech; no elimina bases existentes.
   Inventario global: las sucursales registran ventas, no existencias separadas.
*/
SET XACT_ABORT ON;
GO
IF OBJECT_ID(N'dbo.Categorias', N'U') IS NULL
CREATE TABLE dbo.Categorias (
    ID_Categoria INT IDENTITY(1,1) NOT NULL,
    Nombre NVARCHAR(60) NOT NULL,
    CONSTRAINT PK_Categorias PRIMARY KEY (ID_Categoria),
    CONSTRAINT UQ_Categorias_Nombre UNIQUE (Nombre)
);

IF OBJECT_ID(N'dbo.Clientes', N'U') IS NULL
CREATE TABLE dbo.Clientes (
    ID_Cliente INT IDENTITY(1,1) NOT NULL,
    Nombre NVARCHAR(100) NOT NULL,
    Email NVARCHAR(150) NOT NULL,
    Telefono NVARCHAR(25) NULL,
    FechaRegistro DATE NOT NULL CONSTRAINT DF_Clientes_FechaRegistro DEFAULT (CONVERT(DATE, SYSDATETIME())),
    CONSTRAINT PK_Clientes PRIMARY KEY (ID_Cliente),
    CONSTRAINT UQ_Clientes_Email UNIQUE (Email)
);

IF OBJECT_ID(N'dbo.Sucursales', N'U') IS NULL
CREATE TABLE dbo.Sucursales (
    ID_Sucursal INT IDENTITY(1,1) NOT NULL,
    Codigo VARCHAR(10) NOT NULL,
    Ciudad NVARCHAR(60) NOT NULL,
    Direccion NVARCHAR(150) NOT NULL,
    CONSTRAINT PK_Sucursales PRIMARY KEY (ID_Sucursal),
    CONSTRAINT UQ_Sucursales_Codigo UNIQUE (Codigo)
);

IF OBJECT_ID(N'dbo.Productos', N'U') IS NULL
CREATE TABLE dbo.Productos (
    ID_Producto INT IDENTITY(1,1) NOT NULL,
    SKU VARCHAR(20) NOT NULL,
    Nombre NVARCHAR(100) NOT NULL,
    Precio DECIMAL(12,2) NOT NULL,
    Stock INT NOT NULL CONSTRAINT DF_Productos_Stock DEFAULT (0),
    ID_Categoria INT NOT NULL,
    CONSTRAINT PK_Productos PRIMARY KEY (ID_Producto),
    CONSTRAINT UQ_Productos_SKU UNIQUE (SKU),
    CONSTRAINT CK_Productos_Precio CHECK (Precio > 0),
    CONSTRAINT CK_Productos_Stock CHECK (Stock >= 0),
    CONSTRAINT FK_Productos_Categorias FOREIGN KEY (ID_Categoria) REFERENCES dbo.Categorias(ID_Categoria)
);

IF OBJECT_ID(N'dbo.Pedidos', N'U') IS NULL
CREATE TABLE dbo.Pedidos (
    ID_Pedido INT IDENTITY(1,1) NOT NULL,
    Fecha DATETIME2(0) NOT NULL CONSTRAINT DF_Pedidos_Fecha DEFAULT (SYSDATETIME()),
    ID_Cliente INT NOT NULL,
    ID_Sucursal INT NOT NULL,
    CONSTRAINT PK_Pedidos PRIMARY KEY (ID_Pedido),
    CONSTRAINT FK_Pedidos_Clientes FOREIGN KEY (ID_Cliente) REFERENCES dbo.Clientes(ID_Cliente),
    CONSTRAINT FK_Pedidos_Sucursales FOREIGN KEY (ID_Sucursal) REFERENCES dbo.Sucursales(ID_Sucursal)
);

IF OBJECT_ID(N'dbo.DetallePedidos', N'U') IS NULL
CREATE TABLE dbo.DetallePedidos (
    ID_Pedido INT NOT NULL,
    ID_Producto INT NOT NULL,
    Cantidad INT NOT NULL CONSTRAINT DF_DetallePedidos_Cantidad DEFAULT (1),
    PrecioUnitario DECIMAL(12,2) NOT NULL,
    CONSTRAINT PK_DetallePedidos PRIMARY KEY (ID_Pedido, ID_Producto),
    CONSTRAINT CK_DetallePedidos_Cantidad CHECK (Cantidad > 0),
    CONSTRAINT CK_DetallePedidos_Precio CHECK (PrecioUnitario > 0),
    CONSTRAINT FK_DetallePedidos_Pedidos FOREIGN KEY (ID_Pedido) REFERENCES dbo.Pedidos(ID_Pedido),
    CONSTRAINT FK_DetallePedidos_Productos FOREIGN KEY (ID_Producto) REFERENCES dbo.Productos(ID_Producto)
);

IF OBJECT_ID(N'dbo.AuditoriaPrecios', N'U') IS NULL
CREATE TABLE dbo.AuditoriaPrecios (
    ID_Auditoria INT IDENTITY(1,1) NOT NULL,
    ID_Producto INT NOT NULL,
    PrecioAnterior DECIMAL(12,2) NOT NULL,
    PrecioNuevo DECIMAL(12,2) NOT NULL,
    FechaCambio DATETIME2(0) NOT NULL CONSTRAINT DF_AuditoriaPrecios_Fecha DEFAULT (SYSDATETIME()),
    Usuario NVARCHAR(128) NOT NULL CONSTRAINT DF_AuditoriaPrecios_Usuario DEFAULT (ORIGINAL_LOGIN()),
    CONSTRAINT PK_AuditoriaPrecios PRIMARY KEY (ID_Auditoria),
    CONSTRAINT FK_AuditoriaPrecios_Productos FOREIGN KEY (ID_Producto) REFERENCES dbo.Productos(ID_Producto),
    CONSTRAINT CK_AuditoriaPrecios_Precios CHECK (PrecioAnterior > 0 AND PrecioNuevo > 0 AND PrecioAnterior <> PrecioNuevo)
);
GO
PRINT N'01 completado: siete tablas disponibles en electrotech; las existentes se conservaron.';
GO


-- ============================================================
-- 2. DATOS DE DEMOSTRACIÓN
-- Origen: 02_datos.sql
-- ============================================================
USE electrotech;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
/* Datos completamente ficticios. Carga inicial después de 01.
   Si alguna tabla ya contiene datos, se conserva la carga existente.
   No intenta completar automáticamente una carga parcial o de otro ejercicio.
   Los 12 productos comienzan con 100 unidades; al cargar las ventas se
   descuentan manualmente porque el trigger se instala después, en 04.
   Los precios y los importes están expresados en pesos dominicanos (DOP).
*/
IF EXISTS (SELECT 1 FROM dbo.Categorias)
   OR EXISTS (SELECT 1 FROM dbo.Clientes)
   OR EXISTS (SELECT 1 FROM dbo.Sucursales)
   OR EXISTS (SELECT 1 FROM dbo.Productos)
   OR EXISTS (SELECT 1 FROM dbo.Pedidos)
   OR EXISTS (SELECT 1 FROM dbo.DetallePedidos)
   OR EXISTS (SELECT 1 FROM dbo.AuditoriaPrecios)
BEGIN
    PRINT N'02: ya hay datos; se conservan sin duplicar registros ni descontar stock nuevamente.';
END
ELSE
BEGIN
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.Categorias (Nombre) VALUES
    (N'Computadoras'), (N'Celulares'), (N'Periféricos'), (N'Audio'),
    (N'Monitores'), (N'Almacenamiento'), (N'Redes'), (N'Impresión'),
    (N'Energía'), (N'Accesorios');

    INSERT dbo.Clientes (Nombre, Email, Telefono, FechaRegistro) VALUES
    (N'Ana Pérez', N'ana@example.com', N'809-555-0101', '20260110'),
    (N'Luis Gómez', N'luis@example.com', N'809-555-0102', '20260111'),
    (N'María Reyes', N'maria@example.com', NULL, '20260112'),
    (N'José Peña', N'jose@example.com', N'809-555-0104', '20260113'),
    (N'Carmen Taveras', N'carmen@example.com', N'809-555-0105', '20260114'),
    (N'Pedro Almonte', N'pedro@example.com', N'809-555-0106', '20260115'),
    (N'Sofía Díaz', N'sofia@example.com', N'809-555-0107', '20260116'),
    (N'Carlos Núñez', N'carlos@example.com', N'809-555-0108', '20260117'),
    (N'Laura Martínez', N'laura@example.com', N'809-555-0109', '20260118'),
    (N'Diego Santos', N'diego@example.com', NULL, '20260119');

    INSERT dbo.Sucursales (Codigo, Ciudad, Direccion) VALUES
    ('SUC-01', N'Santo Domingo', N'Local ficticio 01, avenida Central'),
    ('SUC-02', N'Santiago', N'Local ficticio 02, avenida Central'),
    ('SUC-03', N'La Romana', N'Local ficticio 03, avenida Central'),
    ('SUC-04', N'Puerto Plata', N'Local ficticio 04, avenida Central'),
    ('SUC-05', N'San Pedro de Macorís', N'Local ficticio 05, avenida Central'),
    ('SUC-06', N'San Cristóbal', N'Local ficticio 06, avenida Central'),
    ('SUC-07', N'Higüey', N'Local ficticio 07, avenida Central'),
    ('SUC-08', N'San Francisco de Macorís', N'Local ficticio 08, avenida Central'),
    ('SUC-09', N'Bonao', N'Local ficticio 09, avenida Central'),
    ('SUC-10', N'Baní', N'Local ficticio 10, avenida Central');

    INSERT dbo.Productos (SKU, Nombre, Precio, Stock, ID_Categoria) VALUES
    ('ET-001', N'Laptop Dell Inspiron', 44900.00, 100, 1),
    ('ET-002', N'Samsung Galaxy A55', 24400.00, 100, 2),
    ('ET-003', N'Mouse inalámbrico', 550.00, 100, 3),
    ('ET-004', N'Audífonos Bluetooth', 1700.00, 100, 4),
    ('ET-005', N'Monitor de 24 pulgadas', 8900.00, 100, 5),
    ('ET-006', N'SSD de 1 TB', 4100.00, 100, 6),
    ('ET-007', N'Router inalámbrico', 2800.00, 100, 7),
    ('ET-008', N'Impresora multifunción', 12400.00, 100, 8),
    ('ET-009', N'UPS de 1000 VA', 6400.00, 100, 9),
    ('ET-010', N'Mochila para laptop', 1100.00, 100, 10),
    ('ET-011', N'Teclado mecánico', 3100.00, 100, 3),
    ('ET-012', N'Bocina portátil', 2800.00, 100, 4);

    -- Doce ajustes simulados de +100 DOP. Capturamos valores reales del UPDATE.
    -- OUTPUT se dirige primero a una variable: la tabla final tiene FK y CHECK.
    DECLARE @Cambios TABLE (ID_Producto INT, PrecioAnterior DECIMAL(12,2), PrecioNuevo DECIMAL(12,2));
    UPDATE dbo.Productos SET Precio = Precio + 100.00
    OUTPUT inserted.ID_Producto, deleted.Precio, inserted.Precio INTO @Cambios;
    INSERT dbo.AuditoriaPrecios (ID_Producto, PrecioAnterior, PrecioNuevo, FechaCambio, Usuario)
    SELECT ID_Producto, PrecioAnterior, PrecioNuevo, '20260201', N'Carga inicial simulada'
    FROM @Cambios;

    INSERT dbo.Pedidos (Fecha, ID_Cliente, ID_Sucursal) VALUES
    ('2026-03-02T10:00:00', 1, 1), ('2026-03-03T10:00:00', 2, 2),
    ('2026-03-05T10:00:00', 1, 3), ('2026-03-08T10:00:00', 3, 4),
    ('2026-03-10T10:00:00', 4, 5), ('2026-03-14T10:00:00', 5, 6),
    ('2026-03-18T10:00:00', 6, 7), ('2026-03-22T10:00:00', 7, 8),
    ('2026-03-27T10:00:00', 8, 9), ('2026-03-30T10:00:00', 9, 10);

    INSERT dbo.DetallePedidos (ID_Pedido, ID_Producto, Cantidad, PrecioUnitario)
    SELECT v.ID_Pedido, v.ID_Producto, v.Cantidad, p.Precio
    FROM (VALUES
        (1,1,1),(1,3,2), (2,2,1),(2,4,1), (3,5,2),(3,6,1),
        (4,7,1),(4,8,1), (5,9,1),(5,10,2), (6,1,1),(6,4,2),
        (7,2,2),(7,3,3), (8,5,1),(8,6,2), (9,7,2),(9,8,1),
        (10,9,1),(10,10,1)
    ) AS v(ID_Pedido, ID_Producto, Cantidad)
    INNER JOIN dbo.Productos AS p ON p.ID_Producto = v.ID_Producto;

    UPDATE p SET Stock = p.Stock - d.CantidadVendida
    FROM dbo.Productos AS p
    INNER JOIN (
        SELECT ID_Producto, SUM(Cantidad) AS CantidadVendida
        FROM dbo.DetallePedidos GROUP BY ID_Producto
    ) AS d ON d.ID_Producto = p.ID_Producto;
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
END;

-- Evidencia: todas las tablas contienen al menos diez filas.
SELECT N'Categorias' AS Tabla, COUNT(*) AS Filas FROM dbo.Categorias
UNION ALL SELECT N'Clientes', COUNT(*) FROM dbo.Clientes
UNION ALL SELECT N'Sucursales', COUNT(*) FROM dbo.Sucursales
UNION ALL SELECT N'Productos', COUNT(*) FROM dbo.Productos
UNION ALL SELECT N'Pedidos', COUNT(*) FROM dbo.Pedidos
UNION ALL SELECT N'DetallePedidos', COUNT(*) FROM dbo.DetallePedidos
UNION ALL SELECT N'AuditoriaPrecios', COUNT(*) FROM dbo.AuditoriaPrecios;

-- DEMO: la cantidad 0 debe fallar por el CHECK, sin dejar una fila insertada.
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.DetallePedidos (ID_Pedido, ID_Producto, Cantidad, PrecioUnitario)
    VALUES (1,12,0,2900);
    ROLLBACK TRANSACTION;
    THROW 51010, N'Fallo: se permitió una cantidad cero.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER() <> 547 OR CHARINDEX(N'CK_DetallePedidos_Cantidad', ERROR_MESSAGE()) = 0
        THROW;
    PRINT N'OK: CHECK rechazó cantidad cero.';
END CATCH;

-- DEMO: la FK conserva los pedidos; no hay borrado en cascada.
BEGIN TRY
    BEGIN TRANSACTION;
    DELETE dbo.Clientes WHERE ID_Cliente = 1;
    ROLLBACK TRANSACTION;
    THROW 51011, N'Fallo: se eliminó un cliente con pedidos.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER() <> 547 OR CHARINDEX(N'FK_Pedidos_Clientes', ERROR_MESSAGE()) = 0
        THROW;
    PRINT N'OK: FK impidió borrar un cliente con pedidos.';
END CATCH;
GO
GO


-- ============================================================
-- 3. CONSULTAS
-- Origen: 03_consultas.sql
-- ============================================================
USE electrotech;
GO
SET NOCOUNT ON;

-- JOIN 1. ¿Qué compró cada cliente, en qué sucursal y por cuánto?
-- Esperado: 20 líneas; el precio histórico procede del detalle, no del catálogo.
SELECT pe.ID_Pedido, pe.Fecha, c.Nombre AS Cliente, s.Codigo AS Sucursal,
       pr.Nombre AS Producto, d.Cantidad, d.PrecioUnitario,
       d.Cantidad * d.PrecioUnitario AS Subtotal
FROM dbo.Pedidos AS pe
INNER JOIN dbo.Clientes AS c ON c.ID_Cliente = pe.ID_Cliente
INNER JOIN dbo.Sucursales AS s ON s.ID_Sucursal = pe.ID_Sucursal
INNER JOIN dbo.DetallePedidos AS d ON d.ID_Pedido = pe.ID_Pedido
INNER JOIN dbo.Productos AS pr ON pr.ID_Producto = d.ID_Producto
ORDER BY pe.ID_Pedido, pr.ID_Producto;

-- JOIN 2. ¿Qué pedidos tiene cada cliente, incluyendo quienes no han comprado?
-- Esperado: 11 filas. Diego aparece una vez, con ID_Pedido NULL.
SELECT c.ID_Cliente, c.Nombre, pe.ID_Pedido, pe.Fecha
FROM dbo.Clientes AS c
LEFT JOIN dbo.Pedidos AS pe ON pe.ID_Cliente = c.ID_Cliente
ORDER BY c.ID_Cliente, pe.ID_Pedido;

-- JOIN 3. ¿Qué productos aún no se han vendido y a qué categoría pertenecen?
-- Esperado: Teclado mecánico y Bocina portátil.
SELECT p.SKU, p.Nombre AS Producto, c.Nombre AS Categoria
FROM dbo.Productos AS p
INNER JOIN dbo.Categorias AS c ON c.ID_Categoria = p.ID_Categoria
LEFT JOIN dbo.DetallePedidos AS d ON d.ID_Producto = p.ID_Producto
WHERE d.ID_Pedido IS NULL
ORDER BY p.ID_Producto;

-- AGREGACIÓN 1. ¿Cuánto vendió cada sucursal y cuántos pedidos recibió?
-- COUNT DISTINCT evita contar cada línea como si fuera un pedido diferente.
SELECT s.Codigo, s.Ciudad, COUNT(DISTINCT pe.ID_Pedido) AS Pedidos,
       COALESCE(SUM(d.Cantidad * d.PrecioUnitario), 0) AS TotalVendido
FROM dbo.Sucursales AS s
LEFT JOIN dbo.Pedidos AS pe ON pe.ID_Sucursal = s.ID_Sucursal
LEFT JOIN dbo.DetallePedidos AS d ON d.ID_Pedido = pe.ID_Pedido
GROUP BY s.ID_Sucursal, s.Codigo, s.Ciudad
ORDER BY TotalVendido DESC, s.Codigo;

-- AGREGACIÓN 2. ¿Qué clientes compraron más de 40000 DOP?
-- HAVING filtra el total agrupado; WHERE filtraría filas antes de sumar.
SELECT c.ID_Cliente, c.Nombre, SUM(d.Cantidad * d.PrecioUnitario) AS TotalComprado
FROM dbo.Clientes AS c
INNER JOIN dbo.Pedidos AS pe ON pe.ID_Cliente = c.ID_Cliente
INNER JOIN dbo.DetallePedidos AS d ON d.ID_Pedido = pe.ID_Pedido
GROUP BY c.ID_Cliente, c.Nombre
HAVING SUM(d.Cantidad * d.PrecioUnitario) > 40000
ORDER BY TotalComprado DESC, c.ID_Cliente;

-- SUBCONSULTA 3. ¿Qué productos tienen un precio mayor al promedio del catálogo?
SELECT SKU, Nombre, Precio
FROM dbo.Productos
WHERE Precio > (SELECT AVG(Precio) FROM dbo.Productos)
ORDER BY Precio DESC, ID_Producto;
GO
GO


-- ============================================================
-- 4. VISTA, PROCEDIMIENTO Y TRIGGERS
-- Origen: 04_objetos.sql
-- ============================================================
USE electrotech;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

CREATE OR ALTER VIEW dbo.vw_VentasDetalle
AS
SELECT pe.ID_Pedido, pe.Fecha, pe.ID_Sucursal, s.Codigo AS Sucursal,
       s.Ciudad, c.Nombre AS Cliente, p.ID_Producto, p.Nombre AS Producto,
       d.Cantidad, d.PrecioUnitario, d.Cantidad * d.PrecioUnitario AS Subtotal
FROM dbo.Pedidos AS pe
INNER JOIN dbo.Sucursales AS s ON s.ID_Sucursal = pe.ID_Sucursal
INNER JOIN dbo.Clientes AS c ON c.ID_Cliente = pe.ID_Cliente
INNER JOIN dbo.DetallePedidos AS d ON d.ID_Pedido = pe.ID_Pedido
INNER JOIN dbo.Productos AS p ON p.ID_Producto = d.ID_Producto;
GO

CREATE OR ALTER PROCEDURE dbo.usp_VentasPorSucursal
    @ID_Sucursal INT
AS
BEGIN
    SET NOCOUNT ON;
    IF @ID_Sucursal IS NULL OR NOT EXISTS (
        SELECT 1 FROM dbo.Sucursales WHERE ID_Sucursal = @ID_Sucursal
    )
        THROW 51001, N'La sucursal indicada no existe.', 1;

    SELECT ID_Pedido, Fecha, Cliente, Producto, Cantidad, PrecioUnitario, Subtotal
    FROM dbo.vw_VentasDetalle
    WHERE ID_Sucursal = @ID_Sucursal
    ORDER BY ID_Pedido, ID_Producto;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_Detalle_ActualizarStock
ON dbo.DetallePedidos
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    IF ROWCOUNT_BIG() = 0 RETURN;
    SET NOCOUNT ON;
    /* inserted y deleted son conjuntos, no una sola fila.
       INSERT resta, DELETE devuelve, UPDATE aplica la diferencia.
       Agrupar también cubre un mismo producto en varios pedidos.
       La resta se hace en un UPDATE atómico sobre el stock actual.
       CK_Productos_Stock rechaza stock negativo y revierte la operación.
    */
    ;WITH Movimientos AS (
        SELECT ID_Producto, CONVERT(BIGINT, Cantidad) AS Cambio FROM inserted
        UNION ALL
        SELECT ID_Producto, -CONVERT(BIGINT, Cantidad) FROM deleted
    ), Totales AS (
        SELECT ID_Producto, SUM(Cambio) AS Cambio
        FROM Movimientos GROUP BY ID_Producto
    )
    UPDATE p SET Stock = p.Stock - t.Cambio
    FROM dbo.Productos AS p
    INNER JOIN Totales AS t ON t.ID_Producto = p.ID_Producto
    WHERE t.Cambio <> 0;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_Productos_AuditarPrecio
ON dbo.Productos
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(Precio) RETURN;
    INSERT dbo.AuditoriaPrecios (ID_Producto, PrecioAnterior, PrecioNuevo)
    SELECT i.ID_Producto, d.Precio, i.Precio
    FROM inserted AS i
    INNER JOIN deleted AS d ON d.ID_Producto = i.ID_Producto
    WHERE i.Precio <> d.Precio;
END;
GO

-- DEMO de vista y procedimiento: 20 filas en la vista; 2 en sucursal 1.
SELECT * FROM dbo.vw_VentasDetalle ORDER BY ID_Pedido, ID_Producto;
EXEC dbo.usp_VentasPorSucursal @ID_Sucursal = 1;
BEGIN TRY
    EXEC dbo.usp_VentasPorSucursal @ID_Sucursal = NULL;
    THROW 51012, N'Fallo: el procedimiento aceptó NULL.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 51001 THROW;
    PRINT N'OK: procedimiento rechazó sucursal inexistente.';
END CATCH;
GO

-- DEMO MULTIFILA: tres líneas en un INSERT, dos del mismo producto.
-- Pruebas reversibles sobre los datos iniciales. No quedan ventas de prueba.
DECLARE @Stock11 INT = (SELECT Stock FROM dbo.Productos WHERE ID_Producto = 11);
DECLARE @Stock12 INT = (SELECT Stock FROM dbo.Productos WHERE ID_Producto = 12);
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.DetallePedidos (ID_Pedido, ID_Producto, Cantidad, PrecioUnitario)
    VALUES (1,11,2,3200), (2,11,3,3200), (1,12,4,2900);
    IF (SELECT Stock FROM dbo.Productos WHERE ID_Producto = 11) <> @Stock11 - 5
       OR (SELECT Stock FROM dbo.Productos WHERE ID_Producto = 12) <> @Stock12 - 4
        THROW 51013, N'Fallo en el trigger de INSERT múltiple.', 1;
    SELECT N'Después de INSERT: -5 y -4' AS Prueba, ID_Producto, Stock
    FROM dbo.Productos WHERE ID_Producto IN (11,12);

    UPDATE dbo.DetallePedidos SET Cantidad = Cantidad + 1
    WHERE (ID_Pedido IN (1,2) AND ID_Producto = 11) OR (ID_Pedido = 1 AND ID_Producto = 12);
    IF (SELECT Stock FROM dbo.Productos WHERE ID_Producto = 11) <> @Stock11 - 7
       OR (SELECT Stock FROM dbo.Productos WHERE ID_Producto = 12) <> @Stock12 - 5
        THROW 51014, N'Fallo en el trigger de UPDATE múltiple.', 1;

    DELETE dbo.DetallePedidos
    WHERE (ID_Pedido IN (1,2) AND ID_Producto = 11) OR (ID_Pedido = 1 AND ID_Producto = 12);
    IF (SELECT Stock FROM dbo.Productos WHERE ID_Producto = 11) <> @Stock11
       OR (SELECT Stock FROM dbo.Productos WHERE ID_Producto = 12) <> @Stock12
        THROW 51015, N'Fallo en el trigger de DELETE múltiple.', 1;
    ROLLBACK TRANSACTION;
    PRINT N'OK: INSERT, UPDATE y DELETE de varias filas mantuvieron el stock.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

-- Un pedido imposible debe rechazar todas sus líneas, no solo la inválida.
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.DetallePedidos (ID_Pedido, ID_Producto, Cantidad, PrecioUnitario)
    VALUES (1,11,@Stock11 + 1,3200), (1,12,1,2900);
    ROLLBACK TRANSACTION;
    THROW 51016, N'Fallo: se permitió vender sin stock.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER() <> 547 OR CHARINDEX(N'CK_Productos_Stock', ERROR_MESSAGE()) = 0
        THROW;
    PRINT N'OK: stock insuficiente rechazó la venta completa.';
END CATCH;
IF (SELECT Stock FROM dbo.Productos WHERE ID_Producto = 11) <> @Stock11
   OR (SELECT Stock FROM dbo.Productos WHERE ID_Producto = 12) <> @Stock12
   OR EXISTS (SELECT 1 FROM dbo.DetallePedidos WHERE ID_Pedido = 1 AND ID_Producto IN (11,12))
    THROW 51017, N'Fallo: la venta rechazada dejó cambios.', 1;
GO

-- Auditoría multifila: tres precios cambiados generan tres registros.
DECLARE @Antes INT = (SELECT COUNT(*) FROM dbo.AuditoriaPrecios);
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.Productos SET Precio = Precio + 10 WHERE ID_Producto IN (1,2,3);
    IF (SELECT COUNT(*) FROM dbo.AuditoriaPrecios) <> @Antes + 3
        THROW 51018, N'Fallo en la auditoría de precios múltiples.', 1;
    UPDATE dbo.Productos SET Precio = Precio WHERE ID_Producto IN (1,2,3);
    IF (SELECT COUNT(*) FROM dbo.AuditoriaPrecios) <> @Antes + 3
        THROW 51019, N'Fallo: se auditaron precios sin cambio.', 1;
    SELECT ID_Producto, PrecioAnterior, PrecioNuevo, Usuario
    FROM dbo.AuditoriaPrecios WHERE PrecioNuevo - PrecioAnterior = 10;
    ROLLBACK TRANSACTION;
    PRINT N'OK: auditoría multifila; no registra actualizaciones sin cambio.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
GO


-- ============================================================
-- 5. USUARIO Y PERMISOS
-- Origen: 05_seguridad.sql
-- ============================================================
USE electrotech;
GO
SET NOCOUNT ON;
-- Usuario de demostración sin contraseña ni login de servidor.
-- Se prueba con EXECUTE AS; no permite iniciar sesión desde una aplicación.
-- EXEC prepara cada CREATE solo si falta el objeto. Evita los avisos de
-- duplicados del editor al revisar una base que ya está instalada.
IF DATABASE_PRINCIPAL_ID(N'rol_AnalistaVentas') IS NULL
    EXEC(N'CREATE ROLE rol_AnalistaVentas AUTHORIZATION dbo;');
IF DATABASE_PRINCIPAL_ID(N'AnalistaVentas') IS NULL
    EXEC(N'CREATE USER AnalistaVentas WITHOUT LOGIN;');
IF NOT EXISTS (
    SELECT 1 FROM sys.database_role_members
    WHERE role_principal_id = DATABASE_PRINCIPAL_ID(N'rol_AnalistaVentas')
      AND member_principal_id = DATABASE_PRINCIPAL_ID(N'AnalistaVentas')
)
    ALTER ROLE rol_AnalistaVentas ADD MEMBER AnalistaVentas;

GRANT SELECT ON OBJECT::dbo.vw_VentasDetalle TO rol_AnalistaVentas;

-- Reforzar el mínimo privilegio aunque el rol haya recibido permisos adicionales
-- en una instalación anterior o por una asignación administrativa posterior.
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.Categorias TO rol_AnalistaVentas;
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.Clientes TO rol_AnalistaVentas;
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.Sucursales TO rol_AnalistaVentas;
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.Productos TO rol_AnalistaVentas;
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.Pedidos TO rol_AnalistaVentas;
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.DetallePedidos TO rol_AnalistaVentas;
DENY SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.AuditoriaPrecios TO rol_AnalistaVentas;
DENY EXECUTE ON OBJECT::dbo.usp_VentasPorSucursal TO rol_AnalistaVentas;
GO

-- Permiso mínimo: únicamente lectura de la vista.
-- La cadena de propiedad dbo permite leerla sin otorgar acceso a las tablas.
DECLARE @LecturaBloqueada BIT = 0, @EscrituraBloqueada BIT = 0;
BEGIN TRY
    EXECUTE AS USER = N'AnalistaVentas';
    SELECT USER_NAME() AS UsuarioActual, COUNT(*) AS LineasVisibles
    FROM dbo.vw_VentasDetalle;
    IF ISNULL(HAS_PERMS_BY_NAME(N'dbo.vw_VentasDetalle', N'OBJECT', N'SELECT'), 0) <> 1
        THROW 51020, N'Fallo: falta permiso de lectura de la vista.', 1;

    BEGIN TRY
        EXEC(N'SELECT TOP (1) Email FROM dbo.Clientes;');
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 229 THROW;
        SET @LecturaBloqueada = 1;
        PRINT N'OK: el analista no puede leer directamente Clientes.';
    END CATCH;

    BEGIN TRY
        -- WHERE 1=0 prueba permisos sin modificar datos si hay una mala configuración.
        EXEC(N'UPDATE dbo.Productos SET Precio = 1 WHERE 1 = 0;');
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER() <> 229 THROW;
        SET @EscrituraBloqueada = 1;
        PRINT N'OK: el analista no puede modificar Productos.';
    END CATCH;

    IF ISNULL(HAS_PERMS_BY_NAME(N'dbo.Productos', N'OBJECT', N'INSERT'), 0) <> 0
       OR ISNULL(HAS_PERMS_BY_NAME(N'dbo.Productos', N'OBJECT', N'DELETE'), 0) <> 0
       OR ISNULL(HAS_PERMS_BY_NAME(N'dbo.usp_VentasPorSucursal', N'OBJECT', N'EXECUTE'), 0) <> 0
       OR ISNULL(HAS_PERMS_BY_NAME(N'dbo.Clientes', N'OBJECT', N'SELECT'), 0) <> 0
        THROW 51021, N'Fallo: el analista tiene permisos adicionales.', 1;
    REVERT;
END TRY
BEGIN CATCH
    IF USER_NAME() = N'AnalistaVentas' REVERT;
    THROW;
END CATCH;
IF @LecturaBloqueada = 0 OR @EscrituraBloqueada = 0
    THROW 51022, N'Fallo: se permitió acceso fuera de la vista.', 1;
SELECT USER_NAME() AS UsuarioRestaurado;
PRINT N'OK: usuario de mínimo privilegio verificado y contexto restaurado.';
GO
GO


-- ============================================================
-- 6. ÍNDICES
-- Origen: 06_indices.sql
-- ============================================================
USE electrotech;
GO
SET NOCOUNT ON;
-- EXEC prepara cada CREATE solo si falta el índice; el editor no lo trata
-- como una creación duplicada en la base ya instalada. El SQL es texto fijo.

-- FK y filtro por categoría: localizar productos sin recorrer todo el catálogo.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Productos') AND name = N'IX_Productos_Categoria')
    EXEC(N'CREATE INDEX IX_Productos_Categoria ON dbo.Productos(ID_Categoria);');
-- FK y consultas del historial de un cliente.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Pedidos') AND name = N'IX_Pedidos_Cliente')
    EXEC(N'CREATE INDEX IX_Pedidos_Cliente ON dbo.Pedidos(ID_Cliente);');
-- FK y reportes por sucursal; Fecha facilita filtrar dentro de una sucursal.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Pedidos') AND name = N'IX_Pedidos_Sucursal_Fecha')
    EXEC(N'CREATE INDEX IX_Pedidos_Sucursal_Fecha ON dbo.Pedidos(ID_Sucursal, Fecha);');
-- Filtros globales por intervalo de fechas sin aplicar funciones a la columna.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Pedidos') AND name = N'IX_Pedidos_Fecha')
    EXEC(N'CREATE INDEX IX_Pedidos_Fecha ON dbo.Pedidos(Fecha);');
-- La PK del detalle comienza por Pedido; este índice cubre la búsqueda inversa.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.DetallePedidos') AND name = N'IX_Detalle_Producto')
    EXEC(N'CREATE INDEX IX_Detalle_Producto ON dbo.DetallePedidos(ID_Producto)
        INCLUDE (Cantidad, PrecioUnitario);');
-- FK e historial cronológico de precios de un producto.
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.AuditoriaPrecios') AND name = N'IX_Auditoria_Producto_Fecha')
    EXEC(N'CREATE INDEX IX_Auditoria_Producto_Fecha ON dbo.AuditoriaPrecios(ID_Producto, FechaCambio);');
GO

-- Prueba de existencia: seis índices secundarios con nombre.
IF (SELECT COUNT(*) FROM sys.indexes
    WHERE object_id IN (OBJECT_ID(N'dbo.Productos'), OBJECT_ID(N'dbo.Pedidos'),
        OBJECT_ID(N'dbo.DetallePedidos'), OBJECT_ID(N'dbo.AuditoriaPrecios'))
    AND name IN (N'IX_Productos_Categoria', N'IX_Pedidos_Cliente',
        N'IX_Pedidos_Sucursal_Fecha', N'IX_Pedidos_Fecha',
        N'IX_Detalle_Producto', N'IX_Auditoria_Producto_Fecha')) <> 6
    THROW 51023, N'Fallo: faltan índices del proyecto.', 1;

SELECT SCHEMA_NAME(t.schema_id) AS Esquema, t.name AS Tabla, i.name AS Indice, i.type_desc AS Tipo
FROM sys.indexes AS i
INNER JOIN sys.tables AS t ON t.object_id = i.object_id
WHERE i.name LIKE N'IX[_]%' AND t.is_ms_shipped = 0 AND t.schema_id = SCHEMA_ID(N'dbo')
ORDER BY Tabla, Indice;

-- Prueba de consulta y plan real: abrir el XML del resultado en SSMS.
-- Con solo diez pedidos el optimizador puede preferir un Scan: es válido.
-- No se fuerza INDEX ni se afirma una mejora de tiempo con esta muestra.
SET STATISTICS IO ON;
SET STATISTICS XML ON;
SELECT ID_Pedido, Fecha
FROM dbo.Pedidos
WHERE Fecha >= '20260301' AND Fecha < '20260401'
ORDER BY Fecha;
SET STATISTICS XML OFF;
SET STATISTICS IO OFF;
PRINT N'OK: índices disponibles; los existentes se conservaron. Consulta ejecutada con plan real y lecturas lógicas.';
GO
GO


-- ============================================================
-- 7. VERIFICACIONES FINALES
-- Origen: pruebas/verificar.sql
-- ============================================================
USE electrotech;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
-- Ejecutar después de 01 a 06, antes de modificar los datos de demostración.
IF (SELECT COUNT(*) FROM dbo.Categorias) <> 10
   OR (SELECT COUNT(*) FROM dbo.Clientes) <> 10
   OR (SELECT COUNT(*) FROM dbo.Sucursales) <> 10
   OR (SELECT COUNT(*) FROM dbo.Productos) <> 12
   OR (SELECT COUNT(*) FROM dbo.Pedidos) <> 10
   OR (SELECT COUNT(*) FROM dbo.DetallePedidos) <> 20
   OR (SELECT COUNT(*) FROM dbo.AuditoriaPrecios) <> 12
    THROW 51100, N'Los conteos finales no coinciden con la carga inicial.', 1;
IF (SELECT SUM(Cantidad * PrecioUnitario) FROM dbo.DetallePedidos) <> 262050.00
   OR (SELECT SUM(Cantidad) FROM dbo.DetallePedidos) <> 29
    THROW 51101, N'Total de ventas o unidades incorrecto.', 1;
IF EXISTS (
    SELECT 1 FROM dbo.Productos AS p
    LEFT JOIN (SELECT ID_Producto, SUM(Cantidad) AS Vendidas FROM dbo.DetallePedidos GROUP BY ID_Producto) AS d
        ON d.ID_Producto = p.ID_Producto
    WHERE p.Stock <> 100 - COALESCE(d.Vendidas, 0)
)
    THROW 51102, N'El inventario no coincide con las ventas iniciales.', 1;
PRINT N'OK: conteos, 29 unidades, 262050.00 DOP e inventario inicial.';

-- UNIQUE impide dos clientes con el mismo correo.
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.Clientes (Nombre, Email) VALUES (N'Cliente duplicado', N'ana@example.com');
    ROLLBACK TRANSACTION;
    THROW 51103, N'UNIQUE permitió un correo repetido.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER() <> 2627 OR CHARINDEX(N'UQ_Clientes_Email', ERROR_MESSAGE()) = 0 THROW;
    PRINT N'OK: correo duplicado rechazado.';
END CATCH;

-- FK rechaza un pedido sin cliente existente.
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.Pedidos (ID_Cliente, ID_Sucursal) VALUES (-1, 1);
    ROLLBACK TRANSACTION;
    THROW 51104, N'FK permitió un cliente inexistente.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER() <> 547 OR CHARINDEX(N'FK_Pedidos_Clientes', ERROR_MESSAGE()) = 0 THROW;
    PRINT N'OK: cliente inexistente rechazado.';
END CATCH;

-- Operación real de varias tablas: cabecera + detalle + stock en una transacción.
-- Un fallo en la segunda línea debe revertir también la cabecera y la primera.
DECLARE @Pedido INT;
DECLARE @StockAntes INT = (SELECT Stock FROM dbo.Productos WHERE ID_Producto = 11);
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT dbo.Pedidos (ID_Cliente, ID_Sucursal) VALUES (1, 1);
    SET @Pedido = CONVERT(INT, SCOPE_IDENTITY());
    INSERT dbo.DetallePedidos (ID_Pedido, ID_Producto, Cantidad, PrecioUnitario)
    VALUES (@Pedido,11,1,3200);
    INSERT dbo.DetallePedidos (ID_Pedido, ID_Producto, Cantidad, PrecioUnitario)
    VALUES (@Pedido,12,0,2900);
    ROLLBACK TRANSACTION;
    THROW 51105, N'La segunda línea inválida no falló.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER() <> 547 OR CHARINDEX(N'CK_DetallePedidos_Cantidad', ERROR_MESSAGE()) = 0 THROW;
END CATCH;
IF EXISTS (SELECT 1 FROM dbo.Pedidos WHERE ID_Pedido = @Pedido)
   OR EXISTS (SELECT 1 FROM dbo.DetallePedidos WHERE ID_Pedido = @Pedido)
   OR (SELECT Stock FROM dbo.Productos WHERE ID_Producto = 11) <> @StockAntes
    THROW 51106, N'La transacción dejó cabecera, detalle o stock modificados.', 1;
PRINT N'OK: fallo de detalle revirtió cabecera, detalle y stock.';

-- Cambiar el producto de una línea devuelve el anterior y descuenta el nuevo.
DECLARE @Stock1 INT = (SELECT Stock FROM dbo.Productos WHERE ID_Producto = 1);
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.DetallePedidos SET ID_Producto = 11, PrecioUnitario = 3200
    WHERE ID_Pedido = 1 AND ID_Producto = 1;
    IF (SELECT Stock FROM dbo.Productos WHERE ID_Producto = 1) <> @Stock1 + 1
       OR (SELECT Stock FROM dbo.Productos WHERE ID_Producto = 11) <> @StockAntes - 1
        THROW 51107, N'El cambio de producto no ajustó ambos inventarios.', 1;
    ROLLBACK TRANSACTION;
    PRINT N'OK: cambiar el producto de una línea ajusta ambos stocks.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
IF @@TRANCOUNT <> 0 THROW 51108, N'Quedó una transacción abierta.', 1;
PRINT N'VALIDACIÓN COMPLETA: todas las comprobaciones pasaron.';
GO
GO


-- ============================================================
-- 8. VER TABLAS Y DATOS
-- Origen: consultas/ver_tablas.sql
-- ============================================================
-- Ejecutar completo para ver las siete tablas del proyecto instalado.
-- Solo lectura: no crea, modifica ni elimina datos.
USE [electrotech];
GO
SET NOCOUNT ON;

-- Lista de tablas y cantidad de registros.
SELECT SCHEMA_NAME(t.schema_id) AS Esquema, t.name AS Tabla, SUM(p.rows) AS Filas
FROM sys.tables AS t
INNER JOIN sys.partitions AS p ON p.object_id = t.object_id AND p.index_id IN (0,1)
WHERE t.is_ms_shipped = 0 AND t.schema_id = SCHEMA_ID(N'dbo')
GROUP BY t.schema_id, t.name
ORDER BY t.name;

-- Columnas, tipos y campos opcionales de cada tabla.
SELECT SCHEMA_NAME(t.schema_id) AS Esquema, t.name AS Tabla, c.column_id AS Orden, c.name AS Columna,
       TYPE_NAME(c.user_type_id) AS Tipo,
       CASE WHEN c.is_nullable = 1 THEN N'Sí' ELSE N'No' END AS PermiteNULL
FROM sys.tables AS t
INNER JOIN sys.columns AS c ON c.object_id = t.object_id
WHERE t.is_ms_shipped = 0 AND t.schema_id = SCHEMA_ID(N'dbo')
ORDER BY t.name, c.column_id;

-- Cada SELECT muestra una cuadrícula independiente de resultados.
SELECT * FROM dbo.Categorias ORDER BY ID_Categoria;
SELECT * FROM dbo.Clientes ORDER BY ID_Cliente;
SELECT * FROM dbo.Sucursales ORDER BY ID_Sucursal;
SELECT * FROM dbo.Productos ORDER BY ID_Producto;
SELECT * FROM dbo.Pedidos ORDER BY ID_Pedido;
SELECT * FROM dbo.DetallePedidos ORDER BY ID_Pedido, ID_Producto;
SELECT * FROM dbo.AuditoriaPrecios ORDER BY ID_Auditoria;
GO
GO
