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
