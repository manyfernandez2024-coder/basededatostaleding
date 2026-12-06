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
