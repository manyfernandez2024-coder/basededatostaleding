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
