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
