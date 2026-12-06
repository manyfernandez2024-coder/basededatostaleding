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
