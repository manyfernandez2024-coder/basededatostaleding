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
