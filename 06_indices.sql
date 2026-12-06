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
